import Foundation
import Combine

struct CaseHistoryEntry: Identifiable, Codable, Hashable {
    let id: UUID
    var caseID: String
    let vehicle: String
    let difficulty: Difficulty
    let brand: String?
    let score: Int
    let xp: Int
    let solved: Bool
    let tests: Int
    let wastedTests: Int
    let replay: Bool
    let date: Date
}

struct DifficultyStats: Identifiable {
    let difficulty: Difficulty
    let cases: Int
    let averageScore: Int
    let xp: Int
    var id: String { difficulty.id }
}

struct FictionalBrand: Identifiable, Hashable {
    let id: String
    let shortName: String
    let car: String
    let utility: String
    let electric: String
}

struct AchievementDefinition: Identifiable, Hashable {
    let id: String
    let name: String
    let detail: String
    let symbol: String
    let negative: Bool
}

@MainActor
final class ProgressStore: ObservableObject {
    @Published private(set) var points: Int
    @Published private(set) var completedCases: Int
    @Published private(set) var correctCases: Int
    @Published private(set) var streak: Int
    @Published private(set) var lastScore: Int
    @Published private(set) var history: [CaseHistoryEntry]
    @Published private(set) var earnedAchievementIDs: Set<String> = []
    @Published private(set) var specialtyRecords: [String: SpecialtyRecord] = [:]
    @Published private(set) var verifiedRepairIDs: Set<String> = []
    @Published private(set) var careerDraft: RepairDraft?
    @Published private(set) var replayDraft: RepairDraft?
    private var careerFlawless = 0
    private var careerWastedTests = 0

    // Keep a compact index even after a job falls out of the 250 most recent attempts.
    private struct Record: Codable {
        var attempts = 0
        var best = 0
    }
    private var records: [String: Record] = [:]
    @Published private(set) var played: [String] = [] // oldest career completion first
    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        points = defaults.integer(forKey: "progress.points")
        completedCases = defaults.integer(forKey: "progress.completed")
        correctCases = defaults.integer(forKey: "progress.correct")
        streak = defaults.integer(forKey: "progress.streak")
        lastScore = defaults.integer(forKey: "progress.lastScore")
        if let data = defaults.data(forKey: "progress.history"), let decoded = try? decoder.decode([CaseHistoryEntry].self, from: data) {
            history = decoded.map { entry in
                var updated = entry
                updated.caseID = Self.canonicalID(entry.caseID)
                return updated
            }
        } else {
            history = []
        }
        if let data = defaults.data(forKey: "progress.records"),
           let index = try? decoder.decode([String: Record].self, from: data),
           let order = defaults.stringArray(forKey: "progress.played") {
            records = index
            played = order
        } else if !history.isEmpty {
            let catalog = Dictionary(uniqueKeysWithValues: AppData.shared.playableCases.map { ($0.id, $0.rotationID) })
            for entry in history.reversed() {
                indexAttempt(id: entry.caseID, score: entry.score)
                if !entry.replay { markPlayed(catalog[entry.caseID] ?? entry.caseID) }
            }
        }
        let career = history.filter { !$0.replay }
        if let data = defaults.data(forKey: "progress.specialtyRecords"),
           let decoded = try? decoder.decode([String: SpecialtyRecord].self, from: data) {
            specialtyRecords = decoded
        } else if !career.isEmpty {
            let catalog = Dictionary(uniqueKeysWithValues: AppData.shared.playableCases.map { ($0.id, $0) })
            for entry in career.reversed() {
                if let item = catalog[entry.caseID] { indexSpecialty(item, score: entry.score, solved: entry.solved) }
            }
        }
        verifiedRepairIDs = Set(defaults.stringArray(forKey: "progress.verifiedRepairs") ?? [])
        careerFlawless = defaults.object(forKey: "progress.careerFlawless") == nil
            ? career.filter { $0.solved && $0.wastedTests == 0 && $0.score >= 90 }.count
            : defaults.integer(forKey: "progress.careerFlawless")
        careerWastedTests = defaults.object(forKey: "progress.careerWastedTests") == nil
            ? career.reduce(0) { $0 + $1.wastedTests }
            : defaults.integer(forKey: "progress.careerWastedTests")

        let stored = defaults.stringArray(forKey: "progress.earnedAchievements")
        earnedAchievementIDs = Set(stored ?? [])
        if stored == nil {
            recoverHistoricalAchievements(from: Array(career.reversed()))
        }
        earnedAchievementIDs.formUnion(eligibleAchievementIDs)
        if let data = defaults.data(forKey: "progress.careerDraft"),
           let draft = try? decoder.decode(RepairDraft.self, from: data),
           !draft.isReplay, !history.contains(where: { $0.id == draft.id }) {
            careerDraft = draft
        }
        if let data = defaults.data(forKey: "progress.replayDraft"),
           let draft = try? decoder.decode(RepairDraft.self, from: data),
           draft.isReplay, !history.contains(where: { $0.id == draft.id }) {
            replayDraft = draft
        }
        persistDrafts()
        persist()
    }

    // Older builds only kept the latest 250 attempts, so recovery is limited
    // to saved counters and the history that is still available.
    private func recoverHistoricalAchievements(from career: [CaseHistoryEntry]) {
        var run = 0
        var previousCompleted = max(0, completedCases - career.count)
        var previousCorrect = max(0, correctCases - career.filter(\.solved).count)
        var levelScores: [Difficulty: (count: Int, sum: Int)] = [:]
        let fullHistory = previousCompleted == 0
        for entry in career {
            run = entry.solved ? run + 1 : 0
            if run >= 5 { earnedAchievementIDs.insert("streak5") }
            if run >= 8 { earnedAchievementIDs.insert("streak8") }
            previousCompleted += 1
            previousCorrect += entry.solved ? 1 : 0
            let priorAccuracy = Int((Double(previousCorrect) / Double(previousCompleted) * 100).rounded())
            if previousCompleted >= 5 && priorAccuracy < 20 { earnedAchievementIDs.insert("wrong_way") }
            if fullHistory {
                let prior = levelScores[entry.difficulty] ?? (count: 0, sum: 0)
                let updated = (count: prior.count + 1, sum: prior.sum + entry.score)
                levelScores[entry.difficulty] = updated
                if updated.count >= 2,
                   Int((Double(updated.sum) / Double(updated.count)).rounded()) < 20 {
                    earnedAchievementIDs.insert(Self.comebackAchievementID(entry.difficulty))
                }
            }
        }
    }

    private static func comebackAchievementID(_ difficulty: Difficulty) -> String {
        switch difficulty {
        case .entry: "comeback_entry"
        case .apprentice: "comeback_apprentice"
        case .technician: "comeback_technician"
        case .senior: "comeback_senior"
        case .master: "comeback_master"
        case .diagnostic: "comeback_specialist"
        }
    }

    private static func canonicalID(_ id: String) -> String {
        // Previous catalog IDs used a source prefix and a 24-digit hexadecimal key.
        let base = id.components(separatedBy: "-dealer-")[0]
        if let key = base.split(separator: "-").last, key.count == 24, key.allSatisfy(\.isHexDigit) {
            return "classic-\(key)"
        }
        return base
    }

    private func indexAttempt(id: String, score: Int) {
        var record = records[id] ?? Record()
        record.attempts += 1
        record.best = max(score, record.best)
        records[id] = record
    }

    private func indexSpecialty(_ item: DiagnosticCase, score: Int, solved: Bool) {
        let key = item.specialty.rawValue
        var record = specialtyRecords[key] ?? SpecialtyRecord()
        record.add(score: score, solved: solved, rotationID: item.rotationID)
        specialtyRecords[key] = record
    }

    func specialtyRecord(_ specialty: DiagnosticSpecialty) -> SpecialtyRecord {
        specialtyRecords[specialty.rawValue] ?? SpecialtyRecord()
    }

    func recordVerification(case item: DiagnosticCase, solved: Bool, replay: Bool) {
        guard solved, !replay else { return }
        verifiedRepairIDs.insert(item.rotationID)
        persist()
    }

    private func markPlayed(_ key: String) {
        played.removeAll { $0 == key }
        played.append(key)
    }

    var accuracy: Int {
        completedCases == 0 ? 0 : Int((Double(correctCases) / Double(completedCases) * 100).rounded())
    }

    var averageScore: Int {
        history.isEmpty ? lastScore : Int((Double(history.reduce(0) { $0 + $1.score }) / Double(history.count)).rounded())
    }

    var totalComebacks: Int { history.filter { !$0.replay && !$0.solved }.count }
    var totalWastedTests: Int { careerWastedTests }

    var rank: String {
        switch points {
        case 0..<500: "Lube Tech"
        case 500..<1500: "Apprentice"
        case 1500..<3500: "Line Technician"
        case 3500..<7000: "Senior Technician"
        case 7000..<12000: "Master Technician"
        default: "Diagnostic Specialist"
        }
    }

    var difficultyStats: [DifficultyStats] {
        Difficulty.allCases.compactMap { difficulty in
            let rows = history.filter { $0.difficulty == difficulty && !$0.replay }
            guard !rows.isEmpty else { return nil }
            return DifficultyStats(
                difficulty: difficulty,
                cases: rows.count,
                averageScore: Int((Double(rows.reduce(0) { $0 + $1.score }) / Double(rows.count)).rounded()),
                xp: rows.reduce(0) { $0 + $1.xp }
            )
        }
    }

    private var eligibleAchievementIDs: Set<String> {
        var ids = Set<String>()
        let careerHistory = history.filter { !$0.replay }
        let flawless = careerFlawless
        let highestAdvancedScore = careerHistory.filter { $0.difficulty == .master || $0.difficulty == .diagnostic }.map(\.score).max() ?? 0

        if completedCases >= 1 { ids.insert("first_ro") }
        if flawless >= 1 { ids.insert("flawless") }
        if flawless >= 5 { ids.insert("flawless5") }
        if streak >= 5 { ids.insert("streak5") }
        if streak >= 8 { ids.insert("streak8") }
        if points >= 7000 { ids.insert("master") }
        if points >= 10000 { ids.insert("century") }
        if highestAdvancedScore >= 95 { ids.insert("big_ticket") }
        if careerHistory.contains(where: { $0.score == 0 }) { ids.insert("goose_egg") }
        if careerHistory.contains(where: { $0.wastedTests >= 5 }) { ids.insert("parts_cannon") }
        if totalWastedTests >= 50 { ids.insert("grease_monkey") }
        if completedCases >= 5 && accuracy < 20 { ids.insert("wrong_way") }

        for stats in difficultyStats where stats.cases >= 2 && stats.averageScore < 20 {
            ids.insert(Self.comebackAchievementID(stats.difficulty))
        }
        return ids
    }

    func startDraft(item: DiagnosticCase, replay: Bool, isPro: Bool,
                    dealerFilter: String? = nil, specialtyFilter: DiagnosticSpecialty? = nil,
                    search: String = "", replayed: [String] = []) -> RepairDraft? {
        guard (replay ? replayDraft : careerDraft) == nil else { return nil }
        let draft = RepairDraft(item: item, replay: replay, dealerFilter: dealerFilter,
                                specialtyFilter: specialtyFilter, search: search, replayed: replayed)
        guard draft.canResume(isPro: isPro, catalog: AppData.shared.playableCases) else { return nil }
        if replay { replayDraft = draft } else { careerDraft = draft }
        persistDrafts()
        return draft
    }

    func saveDraft(_ draft: RepairDraft) {
        guard (draft.isReplay ? replayDraft : careerDraft)?.id == draft.id else { return }
        var saved = draft
        saved.savedAt = Date()
        if draft.isReplay { replayDraft = saved } else { careerDraft = saved }
        persistDrafts()
    }

    func discardDraft(_ draft: RepairDraft) {
        guard (draft.isReplay ? replayDraft : careerDraft)?.id == draft.id else { return }
        if draft.isReplay { replayDraft = nil } else { careerDraft = nil }
        persistDrafts()
    }

    private func persistDrafts() {
        if let draft = careerDraft, let data = try? encoder.encode(draft) {
            defaults.set(data, forKey: "progress.careerDraft")
        } else { defaults.removeObject(forKey: "progress.careerDraft") }
        if let draft = replayDraft, let data = try? encoder.encode(draft) {
            defaults.set(data, forKey: "progress.replayDraft")
        } else { defaults.removeObject(forKey: "progress.replayDraft") }
    }

    func finishDraft(_ draft: RepairDraft, isPro: Bool) -> CaseResult? {
        guard (draft.isReplay ? replayDraft : careerDraft)?.id == draft.id,
              draft.readyToSubmit, draft.canResume(isPro: isPro, catalog: AppData.shared.playableCases),
              !history.contains(where: { $0.id == draft.id }) else { return nil }
        let item = draft.diagnosticCase
        let cause = item.causes.first { $0.id == draft.causeID }?.correct == true
        let repair = item.repairs.first { $0.id == draft.repairID }?.correct == true
        let revealed = draft.revealed.intersection(Set(item.inspections.map(\.id)))
        let productive = item.inspections.filter { revealed.contains($0.id) && $0.productive }.count
        let total = max(item.inspections.filter(\.productive).count, 1)
        let wasted = item.inspections.filter { revealed.contains($0.id) && !$0.productive }.count
        let score = max(0, min(100, (cause ? 45 : 0) + (repair ? 35 : 0) + Int(20 * Double(productive) / Double(total)) - wasted * 2))
        let xp = record(case: item, score: score, solved: cause && repair, tests: revealed.count,
                        wastedTests: wasted, replay: draft.isReplay, sessionID: draft.id)
        discardDraft(draft)
        return CaseResult(score: score, solved: cause && repair, correctCause: cause, correctRepair: repair,
                          tests: revealed.count, wastedTests: wasted, xp: xp)
    }

    @discardableResult
    func record(case diagnosticCase: DiagnosticCase, score: Int, solved: Bool, tests: Int, wastedTests: Int, replay: Bool = false, sessionID: UUID? = nil) -> Int {
        if let sessionID, let prior = history.first(where: { $0.id == sessionID }) { return prior.xp }
        let xp = replay ? 0 : Int((Double(max(0, score)) * diagnosticCase.difficulty.multiplier * 5).rounded())

        indexAttempt(id: diagnosticCase.id, score: score)
        if !replay {
            markPlayed(diagnosticCase.rotationID)
            indexSpecialty(diagnosticCase, score: score, solved: solved)
            completedCases += 1
            correctCases += solved ? 1 : 0
            streak = solved ? streak + 1 : 0
            lastScore = score
            points += xp
            if solved && wastedTests == 0 && score >= 90 { careerFlawless += 1 }
            careerWastedTests += wastedTests
        }

        history.insert(
            CaseHistoryEntry(
                id: sessionID ?? UUID(),
                caseID: diagnosticCase.id,
                vehicle: diagnosticCase.repairOrder.vehicle,
                difficulty: diagnosticCase.difficulty,
                brand: diagnosticCase.brand,
                score: score,
                xp: xp,
                solved: solved,
                tests: tests,
                wastedTests: wastedTests,
                replay: replay,
                date: Date()
            ),
            at: 0
        )
        history = Array(history.prefix(250))
        if !replay { earnedAchievementIDs.formUnion(eligibleAchievementIDs) }
        persist()
        return xp
    }

    func bestScore(for caseID: String) -> Int? {
        records[caseID]?.best
    }

    func attempts(for caseID: String) -> Int {
        records[caseID]?.attempts ?? 0
    }

    func reset() {
        points = 0
        completedCases = 0
        correctCases = 0
        streak = 0
        lastScore = 0
        history = []
        records = [:]
        played = []
        earnedAchievementIDs = []
        specialtyRecords = [:]
        verifiedRepairIDs = []
        careerDraft = nil
        replayDraft = nil
        persistDrafts()
        careerFlawless = 0
        careerWastedTests = 0
        persist()
    }

    private func persist() {
        defaults.set(played, forKey: "progress.played")
        if let data = try? encoder.encode(specialtyRecords) { defaults.set(data, forKey: "progress.specialtyRecords") }
        defaults.set(verifiedRepairIDs.sorted(), forKey: "progress.verifiedRepairs")
        defaults.set(earnedAchievementIDs.sorted(), forKey: "progress.earnedAchievements")
        defaults.set(careerFlawless, forKey: "progress.careerFlawless")
        defaults.set(careerWastedTests, forKey: "progress.careerWastedTests")
        if let data = try? encoder.encode(records) { defaults.set(data, forKey: "progress.records") }
        defaults.set(points, forKey: "progress.points")
        defaults.set(completedCases, forKey: "progress.completed")
        defaults.set(correctCases, forKey: "progress.correct")
        defaults.set(streak, forKey: "progress.streak")
        defaults.set(lastScore, forKey: "progress.lastScore")
        if let data = try? encoder.encode(history) { defaults.set(data, forKey: "progress.history") }
    }
}

extension Difficulty {
    var multiplier: Double {
        switch self {
        case .entry: 1
        case .apprentice: 1.5
        case .technician: 2
        case .senior: 2.5
        case .master: 3.5
        case .diagnostic: 5
        }
    }
}

struct AppData {
    static let shared = AppData()

    let brands: [FictionalBrand] = [
        .init(id: "Nisshin Motors", shortName: "Nisshin", car: "Kaze", utility: "Trail-X", electric: "Nova"),
        .init(id: "Stellar Motors Corp", shortName: "SMC", car: "Zenith", utility: "Vanguard", electric: "Pulse"),
        .init(id: "Bayern Werke", shortName: "Bayern", car: "R4", utility: "X5", electric: "E6"),
        .init(id: "Kestrel Automotive", shortName: "Kestrel", car: "Vector", utility: "Atlas", electric: "Ion"),
        .init(id: "Aeon Mobility", shortName: "Aeon", car: "Meridian", utility: "Summit", electric: "Flux")
    ]

    let achievements: [AchievementDefinition] = [
        .init(id:"first_ro", name:"First Ticket", detail:"Close your first repair order.", symbol:"clipboard.fill", negative:false),
        .init(id:"flawless", name:"Spotless", detail:"Solve a case with no wasted tests.", symbol:"sparkles", negative:false),
        .init(id:"flawless5", name:"Consistent", detail:"Five nearly flawless diagnoses.", symbol:"medal.fill", negative:false),
        .init(id:"streak5", name:"Streak King", detail:"Solve five repair orders in a row.", symbol:"flame.fill", negative:false),
        .init(id:"streak8", name:"In The Zone", detail:"Solve eight repair orders in a row.", symbol:"bolt.fill", negative:false),
        .init(id:"master", name:"Master Calling", detail:"Reach Master Technician rank.", symbol:"crown.fill", negative:false),
        .init(id:"century", name:"Century Club", detail:"Earn 10,000 total XP.", symbol:"trophy.fill", negative:false),
        .init(id:"big_ticket", name:"Big Ticket", detail:"Score 95+ on a Master or Diagnostic case.", symbol:"star.fill", negative:false),
        .init(id:"goose_egg", name:"Goose Egg", detail:"Score zero on a repair order. Bold strategy.", symbol:"xmark.seal.fill", negative:true),
        .init(id:"parts_cannon", name:"Parts Cannon", detail:"Make five or more wasted test moves in one case.", symbol:"hammer.fill", negative:true),
        .init(id:"grease_monkey", name:"Grease Monkey", detail:"Rack up 50 wasted tests across your career.", symbol:"drop.fill", negative:true),
        .init(id:"wrong_way", name:"Wrong Way", detail:"Stay below 20% case accuracy after five jobs.", symbol:"wrongwaysign.fill", negative:true),
        .init(id:"comeback_entry", name:"Comeback King — Entry", detail:"Average under 20 on Entry after multiple jobs.", symbol:"arrow.up.right.circle.fill", negative:true),
        .init(id:"comeback_apprentice", name:"Comeback King — Apprentice", detail:"Average under 20 on Apprentice after multiple jobs.", symbol:"arrow.up.right.circle.fill", negative:true),
        .init(id:"comeback_technician", name:"Comeback King — Technician", detail:"Average under 20 on Technician after multiple jobs.", symbol:"arrow.up.right.circle.fill", negative:true),
        .init(id:"comeback_senior", name:"Comeback King — Senior", detail:"Average under 20 on Senior after multiple jobs.", symbol:"arrow.up.right.circle.fill", negative:true),
        .init(id:"comeback_master", name:"Comeback King — Master", detail:"Average under 20 on Master after multiple jobs.", symbol:"arrow.up.right.circle.fill", negative:true),
        .init(id:"comeback_specialist", name:"Comeback King — Diagnostic", detail:"Average under 20 on Diagnostic after multiple jobs.", symbol:"arrow.up.right.circle.fill", negative:true)
    ]

    let tools: [DiagnosticTool] = [
        .init(id:"flashlight", name:"Inspection Light", symbol:"flashlight.on.fill", hint:"Visual inspection of leaks, wiring, wear and damage."),
        .init(id:"scan_tool", name:"Scan Tool", symbol:"waveform.path.ecg.rectangle", hint:"Read DTCs, freeze-frame and live data."),
        .init(id:"multimeter", name:"Digital Multimeter", symbol:"gauge.with.dots.needle.33percent", hint:"Check voltage, resistance and voltage drop."),
        .init(id:"pressure_gauge", name:"Pressure Gauge", symbol:"gauge.open.with.lines.needle.33percent", hint:"Measure fuel, compression and hydraulic pressure."),
        .init(id:"stethoscope", name:"Stethoscope", symbol:"ear.fill", hint:"Pinpoint mechanical noises and injector activity."),
        .init(id:"smoke_machine", name:"Smoke Machine", symbol:"aqi.medium", hint:"Locate intake and EVAP leaks."),
        .init(id:"scope", name:"Oscilloscope", symbol:"waveform.path.ecg", hint:"Compare waveforms, timing, network signals and intermittent dropouts."),
        .init(id:"gauge", name:"Mechanical Gauges", symbol:"ruler", hint:"Check clearances, travel, runout and wear against specification."),
        .init(id:"infrared", name:"IR Thermometer", symbol:"thermometer.medium", hint:"Compare surface temperatures across components."),
        .init(id:"test_drive", name:"Road Test", symbol:"road.lanes", hint:"Reproduce the concern under load.")
    ]

    var toolReferences: [ToolReference] {
        tools.map { .init(id:$0.id, name:$0.name, symbol:$0.symbol, use:$0.hint, tip:"Use the least invasive test that can prove or eliminate a theory.") }
    }

    private(set) var playableCases: [DiagnosticCase] = []
    var aseQuestions: [ASEQuestion] = []

    init() {
        func t(_ id:String) -> DiagnosticTool { tools.first { $0.id == id }! }
        func i(_ id:String,_ view:BayView,_ label:String,_ tool:String,_ productive:Bool,_ finding:String) -> Inspection { .init(id:id, view:view, label:label, toolID:tool, productive:productive, finding:finding) }
        func c(_ id:String,_ text:String,_ correct:Bool=false) -> DiagnosisChoice { .init(id:id, text:text, correct:correct) }

        let originals: [DiagnosticCase] = [
            .init(id:"entry-battery", difficulty:.entry, brand:"Kestrel Automotive",
                  repairOrder:.init(vehicle:"2018 Kestrel Vector 2.0", mileage:71220, complaint:"Single click when starting in the morning; lights look normal.", notes:"Jump-started once last week."),
                  tools:[t("flashlight"),t("multimeter")],
                  inspections:[i("e1",.underHood,"Battery terminals","flashlight",true,"Negative terminal has heavy corrosion between the terminal and post."),i("e2",.underHood,"Battery voltage","multimeter",false,"Battery rests at 12.62 V."),i("e3",.underHood,"Ground-side voltage drop","multimeter",true,"1.84 V is measured during the crank attempt — excessive resistance in the ground path.")],
                  causes:[c("c1","High-resistance negative battery connection",true),c("c2","Failed starter"),c("c3","Immobilizer fault"),c("c4","Alternator failure")],
                  repairs:[c("r1","Service the negative terminal/cable and verify cranking voltage drop",true),c("r2","Replace starter"),c("r3","Replace battery without testing"),c("r4","Program new keys")],
                  explanation:"A charged battery and an excessive ground-side voltage drop prove resistance in the return path.", rootCause:"High-resistance negative battery terminal", correctRepair:"Clean/repair the connection and retest under load", takeaways:["Static battery voltage does not prove the starting circuit is healthy.","Voltage-drop testing finds resistance under load."]),

            .init(id:"apprentice-misfire", difficulty:.apprentice, brand:"Stellar Motors Corp",
                  repairOrder:.init(vehicle:"2019 SMC Zenith LT", mileage:84500, complaint:"Check-engine light and stumble at highway speed under light acceleration.", notes:"More noticeable on hills."),
                  tools:[t("scan_tool"),t("flashlight"),t("multimeter")],
                  inspections:[
                      i("a1",.cockpit,"Misfire counters","scan_tool",true,"Cylinder 1 counts rise under load. Swapping the coils leaves the fault on cylinder 1."),
                      i("a2",.underHood,"Plug well","flashlight",true,"Oil tracks from the tube seal down the outside of the plug. The firing end is dry. A temporary clean and dry restores smooth running."),
                      i("a3",.underHood,"Coil supply","multimeter",false,"Loaded supply and ground drops meet specifications."),
                      i("a4",.underHood,"Tube perimeter","flashlight",true,"Fresh oil beads around the hardened seal after the engine warms up.")
                  ],
                  causes:[c("c1","Plug tube seal leaking oil onto the boot",true),c("c2","Failed ignition coil winding"),c("c3","Injector restricted by debris"),c("c4","Oil entering through worn piston rings")],
                  repairs:[c("r1","Renew the tube seal and oil-soaked boot",true),c("r2","Fit a new cylinder 1 coil"),c("r3","Clean and balance the injectors"),c("r4","Replace piston rings and hone the bore")],
                  explanation:"The fault stays with the oily well when the coil moves. Fresh oil outside the plug traces the leak to the tube seal.", rootCause:"Oil leaking past the plug tube seal", correctRepair:"Renew the tube seal and contaminated boot, then recheck under load", takeaways:["Check both ends of the plug to identify where oil enters."]),

            .init(id:"technician-inverter", difficulty:.technician, brand:"Aeon Mobility",
                  repairOrder:.init(vehicle:"2021 Aeon Voltura Hybrid", mileage:78450, complaint:"Hybrid warning, front whine and power loss after highway driving.", notes:"Usually starts after about 20 minutes."),
                  tools:[t("scan_tool"),t("flashlight"),t("stethoscope"),t("test_drive")],
                  inspections:[i("t1",.cockpit,"Hybrid temperature data","scan_tool",true,"Inverter temperature rises rapidly as the fault appears."),i("t2",.underHood,"Inverter coolant","flashlight",true,"Reservoir is below MIN with residue near the cap."),i("t3",.underHood,"Cooling pump","stethoscope",true,"Grinding whine is isolated to the electric inverter coolant pump."),i("t4",.exterior,"Road test","test_drive",true,"Power is reduced exactly as inverter temperature spikes.")],
                  causes:[c("c1","Failed inverter cooling pump",true),c("c2","Traction motor failure"),c("c3","EVAP fault"),c("c4","Accessory belt")],
                  repairs:[c("r1","Replace pump, repair leak as needed, refill and bleed circuit",true),c("r2","Replace traction motor"),c("r3","Replace HV battery"),c("r4","Replace belt")],
                  explanation:"Temperature correlation plus the physically isolated pump noise points to loss of inverter cooling capacity.", rootCause:"Failed inverter cooling pump", correctRepair:"Replace pump and restore/bleed coolant circuit", takeaways:["Time and temperature are diagnostic variables.","Prove whether the warning code is cause or consequence."]),

            .init(id:"technician-bayern-brake", difficulty:.technician, brand:"Bayern Werke",
                  repairOrder:.init(vehicle:"2020 Bayern Werke R3 Touring", mileage:66940, complaint:"The ABS lamp comes on after a few blocks and cruise control shuts off.", notes:"A front hub was replaced on a road trip. Tires match."),
                  tools:[t("scan_tool"),t("flashlight"),t("scope"),t("gauge")],
                  inspections:[
                      i("b1",.cockpit,"Wheel-speed graph","scan_tool",true,"At a steady 48 mph the right front reports 44 mph. The error remains proportional at other speeds."),
                      i("b2",.underCar,"Hub identification","flashlight",true,"The replacement hub is marked for the smaller brake package. The sensor and connector are secure."),
                      i("b3",.exterior,"Disc thickness","gauge",false,"Both front discs measure within 0.1 mm of each other and above minimum thickness."),
                      i("b4",.underCar,"Encoder pulse count","scope",true,"One complete revolution produces 44 clean pulses on the right and the specified 48 on the left.")
                  ],
                  causes:[c("c1","Hub with the wrong encoder pole count",true),c("c2","Open wheel sensor supply"),c("c3","Tire circumference mismatch"),c("c4","Excessive sensor air gap")],
                  repairs:[c("r1","Install the specified 48-pulse hub assembly",true),c("r2","Renew the wheel sensor harness"),c("r3","Fit tires of matching circumference"),c("r4","Clean and reseat the sensor")],
                  explanation:"The ratio of the two speeds matches the pulse counts exactly. An incorrect hub can produce a clean waveform at the wrong frequency.", rootCause:"Incorrect wheel hub encoder pole count", correctRepair:"Fit the correct hub and compare all four speed traces", takeaways:["Count pulses per wheel revolution to separate encoder geometry from tire size."]),

            .init(id:"senior-can", difficulty:.senior, brand:"Kestrel Automotive",
                  repairOrder:.init(vehicle:"2020 Kestrel Vector AWD", mileage:63890, complaint:"Multiple warnings and briefly heavy steering after sharp bumps.", notes:"Intermittent; battery recently replaced."),
                  tools:[t("scan_tool"),t("multimeter"),t("flashlight"),t("test_drive")],
                  inspections:[i("s1",.cockpit,"Network scan","scan_tool",true,"Multiple modules store history U-codes for lost communication with power steering."),i("s2",.underHood,"CAN resistance","multimeter",false,"Network asleep resistance is approximately 60 ohms."),i("s3",.underHood,"Steering harness","flashlight",true,"Harness rubs a bracket and has a polished insulation witness mark."),i("s4",.underHood,"CAN while flexing harness","multimeter",true,"Moving the harness intermittently pulls CAN-H low and drops communication."),i("s5",.exterior,"Rough-road validation","test_drive",true,"After isolating the chafed branch, the event cannot be reproduced.")],
                  causes:[c("c1","Intermittent CAN-H short at chafed harness",true),c("c2","Failed steering module"),c("c3","Weak battery"),c("c4","Open terminator")],
                  repairs:[c("r1","Repair/reroute the chafed network wiring and validate",true),c("r2","Replace steering module"),c("r3","Replace battery/alternator"),c("r4","Add terminating resistor")],
                  explanation:"The static network looks normal, but harness stress reproduces the dropout and isolates the actual circuit fault.", rootCause:"Intermittent CAN-H short from harness chafing", correctRepair:"Repair/protect the network wiring and validate dynamically", takeaways:["Intermittent faults require dynamic testing.","History U-codes do not automatically condemn the named module."]),

            .init(id:"master-fuel", difficulty:.master, brand:"Nisshin Motors",
                  repairOrder:.init(vehicle:"2017 Nisshin Apex-S", mileage:98450, complaint:"Highway surge feels like CVT slip; no warning lights.", notes:"Most noticeable under moderate acceleration."),
                  tools:[t("scan_tool"),t("pressure_gauge"),t("test_drive")],
                  inspections:[i("m1",.cockpit,"CVT and fuel trims","scan_tool",true,"Commanded/actual CVT ratios agree while LTFT is +12%."),i("m2",.underHood,"Fuel pressure under load","pressure_gauge",true,"42 psi at idle falls to 28 psi under load; specification is 48–52 psi."),i("m3",.exterior,"Data-logged road test","test_drive",true,"Every surge coincides with fuel pressure dropping below 30 psi while CVT ratio stays stable.")],
                  causes:[c("c1","Fuel pump cannot maintain volume under load",true),c("c2","CVT speed sensor"),c("c3","Restricted catalyst"),c("c4","Timing chain")],
                  repairs:[c("r1","Replace pump/filter module and verify loaded pressure",true),c("r2","Replace CVT valve body"),c("r3","Replace catalyst"),c("r4","Replace timing chain")],
                  explanation:"Transmission data is normal; lean correction and pressure loss under the exact failure condition prove a fuel-delivery problem.", rootCause:"In-tank fuel-pump volume failure", correctRepair:"Replace pump/filter module and validate pressure under load", takeaways:["Do not let the customer's description choose the system.","Correlate live data streams under the failure condition."]),

            .init(id:"diagnostic-5v", difficulty:.diagnostic, brand:"Nisshin Motors",
                  repairOrder:.init(vehicle:"2022 Nisshin Trail-X 2.5T", mileage:54120, complaint:"Engine cuts out over sharp bumps; several sensor codes appear together.", notes:"Multiple sensors were previously replaced elsewhere."),
                  tools:[t("scan_tool"),t("multimeter"),t("flashlight"),t("test_drive")],
                  inspections:[i("d1",.cockpit,"DTC topology","scan_tool",true,"Low-voltage codes appear together for multiple sensors sharing the same 5 V reference."),i("d2",.underHood,"5 V reference stationary","multimeter",false,"Reference is stable at 5.01 V while parked."),i("d3",.underHood,"Pressure-sensor branch","flashlight",true,"Harness is tight against an A/C line with a polished rub-through spot."),i("d4",.underHood,"5 V while stressing branch","multimeter",true,"Moving the branch collapses reference to 0.4 V and the engine stumbles."),i("d5",.exterior,"Bump-road validation","test_drive",true,"With the branch isolated and secured, the original road segment no longer causes a dropout.")],
                  causes:[c("c1","Intermittent short on shared 5 V reference",true),c("c2","Failed PCM regulator"),c("c3","Three failed sensors"),c("c4","Crank sensor")],
                  repairs:[c("r1","Repair/reroute the chafed reference branch and stress-test",true),c("r2","Replace PCM"),c("r3","Replace all pressure sensors"),c("r4","Replace crank sensor")],
                  explanation:"The shared circuit is the common denominator. Dynamic harness stress reproduces the reference collapse even though static voltage is perfect.", rootCause:"Chafed shared 5 V reference shorting to ground", correctRepair:"Repair/reroute the damaged branch and validate dynamically", takeaways:["Unrelated sensor codes can share one power/reference fault.","A good static reading does not clear an intermittent circuit."])
        ]

        let originalCatalog = originals + Self.additionalCases(using: tools) + ClassicCases.load()
        playableCases = originalCatalog.map { $0.withLegacyDiagnosticDiversion(availableTools: tools) }
        playableCases += ProCatalog.load(brands: brands, tools: tools)

        func q(_ id:String,_ area:String,_ question:String,_ correct:String,_ a:String,_ b:String,_ cText:String,_ d:String,_ explanation:String) -> ASEQuestion {
            .init(id:id, area:area, question:question, choices:[.init(id:"A",text:a),.init(id:"B",text:b),.init(id:"C",text:cText),.init(id:"D",text:d)], correctID:correct, explanation:explanation)
        }
        aseQuestions = [
            q("a1","A1","Compression rises significantly during a wet compression test. What is most likely?","C","Burnt valve","Head gasket","Worn/stuck piston rings","Injector fault","Oil temporarily improves ring-to-wall sealing."),
            q("a2","A2","A transmission works cold but loses a clutch-applied gear hot. Likely cause?","B","Hot fluid too thick","Worn apply seal leaks with thinner hot ATF","Starter relay","Alignment","Internal leakage can increase as ATF thins with heat."),
            q("a3","A3","Clicking during sharp turns on a FWD vehicle most strongly suggests?","A","Outer CV joint","Pinion bearing","Clutch disc","Shift fork","Outer CV joints operate at high angle during turns."),
            q("a4","A4","Excessive negative camber most commonly wears which tire area?","B","Outer shoulder","Inner shoulder","Center","Both shoulders","Negative camber increases load on the inner tread."),
            q("a5","A5","Brake pedal slowly sinks under steady pressure at a stop. Most likely?","B","Air only","Internal master-cylinder bypass","Tires","Thermostat","Internal seal bypass lets the pedal continue moving."),
            q("a6","A6","A key-off draw stabilizes at 450 mA after modules should sleep. Normal?","B","Yes","No — excessive draw","Only in winter","Only with a new alternator","450 mA is far above a typical sleep-current range."),
            q("a7","A7","Both heater hoses are hot but cabin heat is poor. Most likely?","B","No coolant flow","Blend-door/air-side fault","Low engine oil","Bad spark plug","Hot hoses indicate hot coolant reaches the heater core."),
            q("a8","A8","Short-term fuel trim is -15%. What does it mean?","B","PCM adds fuel","PCM subtracts fuel for a rich condition","Battery is low","Catalyst is restricted","Negative trim means commanded fuel is being reduced.")
        ]
    }
}
