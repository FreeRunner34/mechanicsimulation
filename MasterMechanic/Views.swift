import SwiftUI
import StoreKit
import UIKit

private let accent = Color.orange
private let panel = Color.white.opacity(0.07)
private let outline = Color.white.opacity(0.12)

struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack { DashboardView() }.tabItem { Label("Garage", systemImage:"house.fill") }
            NavigationStack { SimulatorView() }.tabItem { Label("Simulator", systemImage:"wrench.and.screwdriver.fill") }
            NavigationStack { TrainingView() }.tabItem { Label("Training", systemImage:"graduationcap.fill") }
            NavigationStack { ToolboxView() }.tabItem { Label("Toolbox", systemImage:"shippingbox.fill") }
            NavigationStack { ProfileView() }.tabItem { Label("Profile", systemImage:"person.crop.circle.fill") }
        }.tint(accent)
    }
}

struct DashboardView: View {
    @EnvironmentObject var progress: ProgressStore
    @EnvironmentObject var purchases: PurchaseManager
    var body: some View {
        ScrollView {
            VStack(spacing:16) {
                HStack(alignment:.bottom) {
                    VStack(alignment:.leading,spacing:3) {
                        Text("SERVICE DEPARTMENT").font(.caption2.weight(.black)).tracking(2).foregroundStyle(accent)
                        Text("Diagnostic Bay").font(.largeTitle.bold())
                    }
                    Spacer(); Text(progress.rank.uppercased()).font(.caption2.bold()).foregroundStyle(accent)
                }
                HStack(spacing:8) {
                    StatTile(value:"\(progress.points)",label:"XP",symbol:"bolt.fill")
                    StatTile(value:"\(progress.accuracy)%",label:"Accuracy",symbol:"scope")
                    StatTile(value:"\(progress.streak)",label:"Streak",symbol:"flame.fill")
                }
                NavigationLink { SimulatorView() } label: {
                    ZStack(alignment:.bottomLeading) {
                        RadialGradient(colors:[accent.opacity(0.35),.black],center:.topTrailing,startRadius:0,endRadius:380)
                        Image(systemName:"car.rear.and.tire.marks").font(.system(size:96,weight:.thin)).foregroundStyle(.white.opacity(0.12)).frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topTrailing).padding()
                        VStack(alignment:.leading,spacing:7) {
                            Text("OPEN BAY").font(.caption.weight(.black)).tracking(2).foregroundStyle(accent)
                            Text(progress.careerDraft == nil ? "Diagnose the next vehicle" : "Resume your repair order").font(.title2.bold()).foregroundStyle(.white)
                            Text("Read the RO. Pick tests. Prove the fault. Make the repair call.").font(.subheadline).foregroundStyle(.white.opacity(0.72))
                            Label(progress.careerDraft == nil ? "Start diagnostic case" : "Open saved repair order",systemImage:"arrow.right.circle.fill").font(.headline).foregroundStyle(.white).padding(.top,8)
                        }.padding(22)
                    }.frame(minHeight:230).clipShape(RoundedRectangle(cornerRadius:26))
                }.buttonStyle(.plain)
                VStack(alignment:.leading,spacing:10) {
                    SectionHeader("CAREER",progress.rank.uppercased())
                    ProgressView(value:min(Double(progress.points % 1500)/1500,1)).tint(accent)
                    Text("Cases score the diagnosis, repair choice, and how efficiently you gather evidence.").font(.footnote).foregroundStyle(.secondary)
                }.card()
                HStack(spacing:10) {
                    NavigationLink { LibraryView() } label: { QuickLinkCard(title:"RO Library", subtitle:"Replay & review", symbol:"books.vertical.fill") }
                    NavigationLink { StatsAchievementsView() } label: { QuickLinkCard(title:"Career Stats", subtitle:"History & badges", symbol:"chart.bar.fill") }
                }.buttonStyle(.plain)
                if !purchases.isPro {
                    NavigationLink { ProView() } label: {
                        HStack { Image(systemName:"crown.fill").foregroundStyle(accent); VStack(alignment:.leading) { Text("MasterMechanic Pro").font(.headline).foregroundStyle(.white); Text("Unlock 600 new repair orders").font(.caption).foregroundStyle(.secondary) }; Spacer(); Image(systemName:"chevron.right") }
                            .padding(16).background(panel).clipShape(RoundedRectangle(cornerRadius:18))
                    }.buttonStyle(.plain)
                }
            }.padding()
        }.background(Color.black.ignoresSafeArea()).navigationTitle("MasterMechanic").navigationBarTitleDisplayMode(.inline)
    }
}

struct SimulatorView: View {
    @EnvironmentObject var purchases: PurchaseManager
    @EnvironmentObject var progress: ProgressStore
    @State private var selectedCase: RepairDraft?
    @State private var showProPurchase = false
    @State private var confirmDiscard = false
    @State private var pendingNextDifficulty: Difficulty?
    @State private var lastLaunchedCaseID: String?
    @State private var selectedDealerBrand: String?
    private let data = AppData.shared

    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:12) {
                Text("Pick a difficulty").font(.title.bold())
                Text(purchases.isPro ? "Pro • 100 additional repairs at every level. Unplayed faults come first." : "Start free with Entry Level and Apprentice. Pro adds 100 repairs at each level and unlocks four advanced levels.").foregroundStyle(.secondary).padding(.bottom,4)

                if let draft = progress.careerDraft {
                    SavedRepairCard(draft: draft, canResume: draft.canResume(isPro: purchases.isPro, catalog: data.playableCases),
                                    resume: { resume(draft) }, discard: { confirmDiscard = true })
                }

                VStack(alignment:.leading,spacing:10) {
                    SectionHeader("DEALER MODE", selectedDealerBrand == nil ? "MIXED BRAND" : "LOCKED TO BRAND")
                    ScrollView(.horizontal,showsIndicators:false) {
                        HStack(spacing:8) {
                            Button { selectedDealerBrand = nil } label: { DealerChip(title:"Mixed", selected:selectedDealerBrand == nil) }.buttonStyle(.plain)
                            ForEach(data.brands) { brand in
                                Button { selectedDealerBrand = brand.id } label: { DealerChip(title:brand.shortName, selected:selectedDealerBrand == brand.id) }.buttonStyle(.plain)
                            }
                        }
                    }
                    Text(selectedDealerBrand == nil ? "Rotate through every fictional manufacturer." : "Stay with one manufacturer. Progress follows the repair across dealers.")
                        .font(.caption).foregroundStyle(.secondary)
                }.card()

                let catalog = data.rotation(isPro: true, dealerBrand: selectedDealerBrand)
                let played = Set(progress.played)
                ForEach(Difficulty.allCases) { level in
                    let locked = level.isPro && !purchases.isPro
                    let levelCases = catalog.filter { $0.difficulty == level && (locked || purchases.isPro || !$0.requiresPro) }
                    let closed = levelCases.filter { played.contains($0.rotationID) }.count
                    let action = level.selectionAction(hasPro: purchases.isPro, hasUnfinishedRepair: progress.careerDraft != nil, hasCases: !levelCases.isEmpty)
                    Button {
                        switch action {
                        case .showPro: showProPurchase = true
                        case .start: beginCase(level)
                        case .unavailable: break
                        }
                    } label: {
                        HStack(spacing:14) {
                            Circle().fill(locked ? Color.white.opacity(0.07):accent.opacity(0.14)).frame(width:48,height:48).overlay(Image(systemName:locked ? "lock.fill":"wrench.adjustable.fill").foregroundStyle(locked ? Color.secondary:accent))
                            VStack(alignment:.leading,spacing:4) {
                                Text(level.rawValue).font(.headline).foregroundStyle(.white)
                                Text(description(level)).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                                if !levelCases.isEmpty {
                                    Text(locked ? "\(levelCases.count) repairs with Pro" : "\(closed) of \(levelCases.count) repairs closed").font(.caption2).foregroundStyle(accent.opacity(0.8))
                                }
                            }
                            Spacer()
                            if locked {
                                Label("UNLOCK PRO", systemImage: "chevron.right").font(.caption2.bold()).foregroundStyle(accent)
                            } else {
                                Text("OPEN").font(.caption2.bold()).foregroundStyle(Color.secondary)
                            }
                        }.padding(15).background(panel).clipShape(RoundedRectangle(cornerRadius:18))
                    }.buttonStyle(.plain).disabled(action == .unavailable)
                        .accessibilityHint(locked ? "Opens Pro purchase options" : "Starts a repair order")
                }
                if !purchases.isPro { NavigationLink("Unlock advanced levels") { ProView() }.buttonStyle(PrimaryButtonStyle()).padding(.top,6) }
            }.padding()
        }
        .background(Color.black.ignoresSafeArea())
        .navigationTitle("Simulator")
        .sheet(isPresented: $showProPurchase) {
            NavigationStack {
                ProView()
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") { showProPurchase = false }.tint(accent)
                        }
                    }
            }
        }
        .confirmationDialog("Discard unfinished career repair?", isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button("Discard repair order", role: .destructive) {
                if let draft = progress.careerDraft { progress.discardDraft(draft) }
            }
        } message: { Text("Completed career jobs and XP will not be affected.") }
        .fullScreenCover(item:$selectedCase, onDismiss: {
            guard let level = pendingNextDifficulty else { return }
            pendingNextDifficulty = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                beginCase(level)
            }
        }) { value in
            NavigationStack {
                CaseSessionView(draft: value, onNext: {
                    pendingNextDifficulty = value.diagnosticCase.difficulty
                    lastLaunchedCaseID = value.diagnosticCase.rotationID
                    selectedCase = nil
                })
            }
        }
    }

    private func beginCase(_ level: Difficulty) {
        guard progress.careerDraft == nil,
              let item = data.nextCase(difficulty: level, isPro: purchases.isPro, dealerBrand: selectedDealerBrand,
                                       played: progress.played, lastID: lastLaunchedCaseID) else { return }
        selectedCase = progress.startDraft(item: item, replay: false, isPro: purchases.isPro, dealerFilter: selectedDealerBrand)
        lastLaunchedCaseID = selectedCase?.diagnosticCase.rotationID
    }

    private func resume(_ draft: RepairDraft) {
        guard draft.canResume(isPro: purchases.isPro, catalog: data.playableCases) else { return }
        selectedDealerBrand = draft.dealerFilter
        lastLaunchedCaseID = draft.diagnosticCase.rotationID
        selectedCase = draft
    }

    private func description(_ d:Difficulty)->String { switch d { case .entry:"Single-system faults and obvious evidence."; case .apprentice:"Scan data and basic electrical proof."; case .technician:"Multi-symptom system diagnosis."; case .senior:"Intermittent network and circuit faults."; case .master:"Symptoms that imitate another system."; case .diagnostic:"Shared circuits and dynamic proof tests." } }
}

private struct SavedRepairCard: View {
    let draft: RepairDraft
    let canResume: Bool
    let resume: () -> Void
    let discard: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("UNFINISHED REPAIR", draft.diagnosticCase.difficulty.shortLabel)
            Text(draft.diagnosticCase.repairOrder.vehicle).font(.headline)
            Text("\(draft.revealed.count) tests saved · \(draft.savedAt.formatted(date: .abbreviated, time: .shortened))")
                .font(.caption).foregroundStyle(.secondary)
            if canResume {
                Button("Resume repair order", action: resume).buttonStyle(PrimaryButtonStyle())
            } else {
                Text("This saved repair is unavailable with the current catalog or Pro access. Restore access or discard it.").font(.caption).foregroundStyle(.secondary)
            }
            Button("Discard unfinished repair", role: .destructive, action: discard).font(.caption)
        }.card()
    }
}

struct CaseSessionView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var progress: ProgressStore
    @EnvironmentObject var purchases: PurchaseManager
    @State private var draft: RepairDraft
    let onNext: () -> Void
    private var diagnosticCase: DiagnosticCase { draft.diagnosticCase }
    private var isReplay: Bool { draft.isReplay }
    private var bay: BayView { draft.bay }
    private var toolID: String? { draft.toolID }
    private var revealed: Set<String> { draft.revealed }
    private var causeID: String? { draft.causeID }
    private var repairID: String? { draft.repairID }
    @State private var showRO: Bool
    @State private var submitError = false
    init(draft: RepairDraft, onNext: @escaping () -> Void) {
        _draft = State(initialValue: draft)
        _showRO = State(initialValue: !draft.intakeRead)
        self.onNext = onNext
    }
    @State private var result:CaseResult?
    @State private var activeInstrument: Inspection?
    @State private var activeWiring: Inspection?

    var body: some View {
        ScrollView {
            VStack(spacing:14) {
                VStack(alignment:.leading,spacing:7) {
                    HStack { Text(diagnosticCase.difficulty.shortLabel).font(.caption2.weight(.black)).tracking(1.5).foregroundStyle(accent); Spacer(); Label("\(revealed.count) tests",systemImage:"checklist").font(.caption).foregroundStyle(.secondary) }
                    Text(diagnosticCase.repairOrder.vehicle).font(.title2.bold())
                    Text(diagnosticCase.repairOrder.complaint).font(.subheadline).foregroundStyle(.secondary)
                }.card()
                SectionHeader("BAY VIEW",bay.rawValue.uppercased())
                HStack(spacing:7) { ForEach(BayView.allCases) { view in Button { draft.bay = view; progress.saveDraft(draft) } label: { VStack(spacing:5) { Image(systemName:view.symbol); Text(short(view)).font(.caption2.bold()) }.frame(maxWidth:.infinity).padding(.vertical,10).foregroundStyle(bay == view ? .black:.white).background(bay == view ? accent:panel).clipShape(RoundedRectangle(cornerRadius:12)) }.buttonStyle(.plain) } }
                SectionHeader("TOOL CART",selectedToolName)
                ScrollView(.horizontal,showsIndicators:false) { HStack { ForEach(diagnosticCase.tools) { tool in Button { draft.toolID = tool.id; progress.saveDraft(draft) } label: { Label(tool.name,systemImage:tool.symbol).font(.caption.bold()).padding(.horizontal,12).padding(.vertical,9).foregroundStyle(toolID == tool.id ? .black:.white).background(toolID == tool.id ? accent:panel).clipShape(Capsule()) }.buttonStyle(.plain) } } }
                SectionHeader("INSPECTION","CHOOSE TESTS, NOT PARTS")
                let visible = diagnosticCase.inspections.filter { $0.view == bay }
                if visible.isEmpty { Text("No available tests from this view.").foregroundStyle(.secondary).frame(maxWidth:.infinity).padding(35).background(panel).clipShape(RoundedRectangle(cornerRadius:16)) }
                ForEach(visible) { item in
                    let wiring = WiringLabCatalog.lab(caseID: diagnosticCase.id, inspection: item)
                    VStack(alignment: .leading, spacing: 7) {
                    Button { run(item) } label: {
                        VStack(alignment:.leading,spacing:8) {
                            HStack { Text(item.label).font(.headline).foregroundStyle(.white); Spacer(); if revealed.contains(item.id) { Image(systemName:item.productive ? "checkmark.seal.fill":"minus.circle.fill").foregroundStyle(item.productive ? accent:Color.secondary) } }
                            if revealed.contains(item.id) { Text(item.finding).font(.subheadline).foregroundStyle(.white.opacity(0.78)).multilineTextAlignment(.leading) }
                            else { Text(toolID == item.toolID ? (wiring != nil ? "Open wiring diagram" : (item.interactive != nil ? "Open interactive instrument" : "Run test")) : "Select \(toolName(item.toolID))").font(.caption).foregroundStyle(toolID == item.toolID ? accent:Color.secondary) }
                        }.padding(14).background(panel).clipShape(RoundedRectangle(cornerRadius:15))
                    }.buttonStyle(.plain)
                    if wiring != nil, !revealed.contains(item.id), toolID == item.toolID, item.interactive != nil {
                        Button("Use standard instrument instead") { activeInstrument = item }
                            .font(.caption).foregroundStyle(accent).padding(.horizontal, 14)
                    }
                    }
                }
                SectionHeader("FINAL CALL","DIAGNOSIS + REPAIR")
                Text("Root cause").font(.caption.bold()).foregroundStyle(.secondary).frame(maxWidth:.infinity,alignment:.leading)
                ForEach(diagnosticCase.causes) { option in ChoiceRow(text:option.text,selected:causeID == option.id) { draft.causeID = option.id; progress.saveDraft(draft) } }
                Text("Repair").font(.caption.bold()).foregroundStyle(.secondary).frame(maxWidth:.infinity,alignment:.leading).padding(.top,3)
                ForEach(diagnosticCase.repairs) { option in ChoiceRow(text:option.text,selected:repairID == option.id) { draft.repairID = option.id; progress.saveDraft(draft) } }
                Button("Submit repair order") { submit() }.buttonStyle(PrimaryButtonStyle()).disabled(causeID == nil || repairID == nil).opacity(causeID == nil || repairID == nil ? 0.45:1)
            }.padding()
        }.background(Color.black.ignoresSafeArea()).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement:.topBarLeading){Button("Save & Exit"){progress.saveDraft(draft); dismiss()}.foregroundStyle(.secondary)}; ToolbarItem(placement:.topBarTrailing){Button{showRO=true}label:{Image(systemName:"doc.text.fill")}.tint(accent)} }
            .sheet(isPresented: $showRO, onDismiss: {
                draft.intakeRead = true
                progress.saveDraft(draft)
            }) { RepairOrderView(order: diagnosticCase.repairOrder) }
            .alert("Repair order unavailable", isPresented: $submitError) {
                Button("OK", role: .cancel) {}
            } message: { Text("The saved order or its access changed. Return to the garage or library to resume an available saved order.") }
            .sheet(item: $activeInstrument) { item in
                if let instrument = item.interactive {
                    InteractiveInstrumentView(inspection: item, instrument: instrument) {
                        completeInspection(item)
                    }
                }
            }
            .sheet(item: $activeWiring) { item in
                if let lab = WiringLabCatalog.lab(caseID: diagnosticCase.id, inspection: item) {
                    WiringLabView(lab: lab) { completeInspection(item) }
                }
            }
            .fullScreenCover(item:$result){ value in ResultView(result:value,diagnosticCase:diagnosticCase,revealed:revealed,isReplay:isReplay,next:onNext){dismiss()} }
    }
    private func run(_ item: Inspection) {
        guard toolID == item.toolID, !revealed.contains(item.id) else { return }
        if WiringLabCatalog.lab(caseID: diagnosticCase.id, inspection: item) != nil {
            activeWiring = item
        } else if item.interactive != nil {
            activeInstrument = item
        } else {
            completeInspection(item)
        }
    }

    private func completeInspection(_ item: Inspection) {
        guard draft.revealed.insert(item.id).inserted else { return }
        progress.saveDraft(draft)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    private func submit() {
        guard result == nil else { return }
        guard let completed = progress.finishDraft(draft, isPro: purchases.isPro) else {
            submitError = true
            return
        }
        result = completed
    }
    private var selectedToolName:String { diagnosticCase.tools.first{$0.id==toolID}?.name.uppercased() ?? "SELECT A TOOL" }
    private func toolName(_ id:String)->String{diagnosticCase.tools.first{$0.id==id}?.name ?? id}
    private func short(_ v:BayView)->String{switch v{case .underHood:"HOOD";case .underCar:"LIFT";case .cockpit:"CAB";case .exterior:"EXT"}}
}

// MARK: - Simulated interactive diagnostic tools

struct InteractiveInstrumentView: View {
    @Environment(\.dismiss) private var dismiss
    let inspection: Inspection
    let instrument: InteractiveDiagnostic
    let onComplete: () -> Void
    @State private var selected = 0
    @State private var capture = InteractiveCapture()
    @State private var zoomed = false

    private let displayGreen = Color(red: 0.64, green: 0.96, blue: 0.50)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Label(instrument.kind.title, systemImage: instrument.kind.symbol)
                        .font(.title2.bold())
                    Text(inspection.label)
                        .font(.headline)
                    Text("Switch between the simulated test conditions or channels. Capture each reading, then save the inspection to the repair order.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    if instrument.readings.indices.contains(selected) {
                        readingDisplay(instrument.readings[selected])
                    }

                    VStack(alignment: .leading, spacing: 9) {
                        SectionHeader("TEST CONDITIONS", "\(capture.captured.count) / \(instrument.readings.count) CAPTURED")
                        ForEach(instrument.readings.indices, id: \.self) { index in
                            let reading = instrument.readings[index]
                            Button {
                                selected = index
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: capture.captured.contains(index) ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(capture.captured.contains(index) ? displayGreen : Color.secondary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(reading.label).font(.subheadline.bold())
                                        if capture.captured.contains(index) {
                                            Text(reading.value).font(.caption.monospaced()).foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    if selected == index {
                                        Image(systemName: "chevron.right.circle.fill").foregroundStyle(accent)
                                    }
                                }
                                .padding(12)
                                .foregroundStyle(Color.white)
                                .background(selected == index ? accent.opacity(0.16) : panel)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected == index ? accent : Color.clear))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(selected == index ? .isSelected : [])
                        }
                    }

                    Button(capture.captured.contains(selected) ? "Reading captured" : "Capture reading") {
                        guard !capture.captured.contains(selected) else { return }
                        capture.record(index: selected, in: instrument)
                        UISelectionFeedbackGenerator().selectionChanged()
                        if let next = instrument.readings.indices.first(where: { !capture.captured.contains($0) }) {
                            selected = next
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(capture.captured.contains(selected) || !instrument.readings.indices.contains(selected))
                    .opacity(capture.captured.contains(selected) ? 0.55 : 1)

                    Button("Save inspection results") {
                        guard capture.isComplete(for: instrument) else { return }
                        onComplete()
                        dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(!capture.isComplete(for: instrument))
                    .opacity(capture.isComplete(for: instrument) ? 1 : 0.45)

                    Text("Training simulation only. Readings are specific to this fictional repair order, not service specifications for a real vehicle.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Diagnostic instrument")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }.foregroundStyle(.secondary)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func readingDisplay(_ reading: InteractiveDiagnostic.Reading) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: instrument.kind.symbol)
                Text(instrument.kind.title.uppercased())
                    .font(.caption.bold().monospaced())
                Spacer()
                Text("SIM")
                    .font(.caption2.bold().monospaced())
            }
            .foregroundStyle(displayGreen)
            Text(reading.label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(reading.value)
                .font(.system(size: instrument.kind == .meter ? 42 : 30, weight: .bold, design: .monospaced))
                .foregroundStyle(displayGreen)
                .minimumScaleFactor(0.6)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
            if instrument.kind == .scope, let samples = reading.samples {
                ScopeTrace(samples: samples, zoomed: zoomed, traceColor: displayGreen)
                    .frame(height: 145)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .accessibilityLabel("Illustrative relative waveform for \(reading.label): \(reading.value)")
                HStack {
                    Text("Illustrative relative trace")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(zoomed ? "1× view" : "2× zoom") { zoomed.toggle() }
                        .font(.caption.bold())
                        .tint(displayGreen)
                }
            }
            Text(reading.reference)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.8))
        }
        .padding(16)
        .background(Color(red: 0.06, green: 0.12, blue: 0.09))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(displayGreen.opacity(0.4)))
    }
}

private struct ScopeTrace: View {
    let samples: [Double]
    let zoomed: Bool
    let traceColor: Color

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let displayed = zoomed && samples.count > 6 ? Array(samples.prefix((samples.count + 1) / 2)) : samples
            ZStack {
                Color.black.opacity(0.75)
                Path { path in
                    for column in 0...10 {
                        let x = width * CGFloat(column) / 10
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: height))
                    }
                    for row in 0...6 {
                        let y = height * CGFloat(row) / 6
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: width, y: y))
                    }
                }
                .stroke(traceColor.opacity(0.20), lineWidth: 0.7)
                Path { path in
                    guard displayed.count > 1 else { return }
                    for (index, sample) in displayed.enumerated() {
                        let x = width * CGFloat(index) / CGFloat(displayed.count - 1)
                        let y = height * (1 - CGFloat(min(1, max(0, sample))))
                        let point = CGPoint(x: x, y: y)
                        if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                    }
                }
                .stroke(traceColor, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            }
        }
    }
}

// MARK: - Interactive electrical schematic / probe simulation

struct WiringLabView: View {
    @Environment(\.dismiss) private var dismiss
    let lab: WiringLab
    let onComplete: () -> Void
    @State private var condition: String
    @State private var mode: WiringLab.Mode = .voltage
    @State private var red: Int?
    @State private var black: Int?
    @State private var selectingRed = true
    @State private var capture = WiringCapture()

    init(lab: WiringLab, onComplete: @escaping () -> Void) {
        self.lab = lab
        self.onComplete = onComplete
        _condition = State(initialValue: lab.conditions.first ?? "")
        _mode = State(initialValue: lab.readings.first?.mode ?? .voltage)
    }

    private var measurement: WiringLab.Reading? {
        lab.reading(condition: condition, mode: mode, red: red, black: black)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(lab.title).font(.title2.bold())
                    Text(lab.note).font(.caption).foregroundStyle(.secondary)
                    Picker("Operating condition", selection: $condition) {
                        ForEach(lab.conditions, id: \.self) { Text($0).tag($0) }
                    }.pickerStyle(.menu).frame(maxWidth: .infinity, alignment: .leading)
                    Picker("Meter mode", selection: $mode) {
                        ForEach(WiringLab.Mode.allCases) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.segmented)

                    Text("Select a probe, then tap a labelled circuit point.")
                        .font(.caption).foregroundStyle(.secondary)
                    HStack(spacing: 8) {
                        probeButton(isRed: true, point: red)
                        probeButton(isRed: false, point: black)
                    }
                    diagram
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Label("DIGITAL MULTIMETER", systemImage: "gauge.with.dots.needle.33percent")
                                .font(.caption.bold().monospaced())
                            Spacer()
                            Text("SIM").font(.caption2.bold())
                        }.foregroundStyle(.green)
                        Text(measurement?.value ?? "— —")
                            .font(.system(size: 40, weight: .bold, design: .monospaced))
                            .foregroundStyle(.green)
                            .minimumScaleFactor(0.5)
                            .lineLimit(1)
                        Text(measurement != nil ? "Reading available" : (red == nil || black == nil ? "Place both probes" : "No supported reading at this setting"))
                            .font(.caption).foregroundStyle(.secondary)
                    }.padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(red: 0.06, green: 0.13, blue: 0.09))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.green.opacity(0.4)))
                    Button("Capture measurement") {
                        capture.record(in: lab, condition: condition, mode: mode, red: red, black: black)
                        UISelectionFeedbackGenerator().selectionChanged()
                    }.buttonStyle(PrimaryButtonStyle())
                        .disabled(measurement == nil || (measurement.map { capture.recorded.contains($0.id) } ?? false))
                    SectionHeader("MEASUREMENT WORKSHEET", "\(capture.recorded.count) / \(lab.readings.count)")
                    ForEach(lab.readings) { reading in
                        HStack(alignment: .top, spacing: 9) {
                            Image(systemName: capture.recorded.contains(reading.id) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(capture.recorded.contains(reading.id) ? Color.green : Color.secondary)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(reading.condition).font(.subheadline.bold())
                                Text("\(reading.mode.rawValue) · \(lab.nodeLabel(reading.red)) to \(lab.nodeLabel(reading.black))")
                                    .font(.caption).foregroundStyle(.secondary)
                                if capture.recorded.contains(reading.id) {
                                    Text(reading.value).font(.caption.monospaced()).foregroundStyle(.green)
                                }
                            }
                            Spacer()
                        }.padding(10).background(panel).clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    Button("Save inspection results") {
                        guard capture.isComplete(in: lab) else { return }
                        onComplete()
                        dismiss()
                    }.buttonStyle(PrimaryButtonStyle())
                        .disabled(!capture.isComplete(in: lab))
                        .opacity(capture.isComplete(in: lab) ? 1 : 0.45)
                    Text("Original fictional training schematic. Not a service wiring diagram or instructions for a real vehicle. Only listed measurements are modeled.")
                        .font(.caption).foregroundStyle(.secondary)
                }.padding()
            }.background(Color.black.ignoresSafeArea())
                .navigationTitle("Wiring diagnostic")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Cancel") { dismiss() }.foregroundStyle(.secondary)
                    }
                }
        }.preferredColorScheme(.dark)
    }

    private func probeButton(isRed: Bool, point: Int?) -> some View {
        Button {
            selectingRed = isRed
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Label(isRed ? "RED (+)" : "BLACK (−)", systemImage: "circle.fill")
                    .font(.caption.bold())
                    .foregroundStyle(isRed ? Color.red : Color.white)
                Text(point.map { lab.nodeLabel($0) } ?? "Not connected")
                    .font(.caption2).foregroundStyle(.secondary).lineLimit(2)
            }.frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(panel)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(selectingRed == isRed ? accent : Color.clear))
        }.buttonStyle(.plain)
    }

    private var diagram: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            ZStack {
                Color(red: 0.07, green: 0.10, blue: 0.13)
                ForEach(lab.edges) { edge in
                    if let from = lab.nodes.first(where: { $0.id == edge.from }),
                       let to = lab.nodes.first(where: { $0.id == edge.to }) {
                        Path { path in
                            path.move(to: CGPoint(x: width * CGFloat(from.x), y: height * CGFloat(from.y)))
                            path.addLine(to: CGPoint(x: width * CGFloat(to.x), y: height * CGFloat(to.y)))
                        }.stroke(Color.cyan.opacity(0.8), lineWidth: 2)
                        Text(edge.label)
                            .font(.system(size: 10, weight: .semibold))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.cyan)
                            .padding(4)
                            .background(Color(red: 0.07, green: 0.10, blue: 0.13))
                            .position(x: width * CGFloat((from.x + to.x) / 2),
                                      y: height * CGFloat((from.y + to.y) / 2))
                    }
                }
                ForEach(lab.nodes) { node in
                    Button {
                        if selectingRed {
                            red = node.id
                            selectingRed = false
                        } else {
                            black = node.id
                            selectingRed = true
                        }
                    } label: {
                        VStack(spacing: 4) {
                            HStack(spacing: 3) {
                                if red == node.id { Text("+").foregroundStyle(.red) }
                                Image(systemName: "circle.inset.filled")
                                    .foregroundStyle(.cyan)
                                if black == node.id { Text("−").foregroundStyle(.white) }
                            }.font(.caption.bold())
                            Text(node.label)
                                .font(.caption2.bold())
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .lineLimit(3)
                        }.padding(5)
                            .frame(width: min(width * 0.30, 105))
                            .frame(minHeight: 52)
                            .background(Color(red: 0.14, green: 0.20, blue: 0.25))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(red == node.id ? Color.red : (black == node.id ? Color.white : Color.cyan.opacity(0.55))))
                    }.buttonStyle(.plain)
                        .accessibilityLabel("Test point: \(node.label)")
                        .position(x: width * CGFloat(node.x), y: height * CGFloat(node.y))
                }
            }
        }.frame(height: 220)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.cyan.opacity(0.3)))
    }
}

struct CaseResult:Identifiable{let id=UUID();let score:Int;let solved:Bool;let correctCause:Bool;let correctRepair:Bool;let tests:Int;let wastedTests:Int;let xp:Int}
struct ResultView: View {
    @EnvironmentObject var progress: ProgressStore
    @State private var showVerification = false
    @State private var verificationDone = false
    let result:CaseResult
    let diagnosticCase:DiagnosticCase
    let revealed: Set<String>
    let isReplay: Bool
    let next:()->Void
    let done:()->Void
    var body: some View { ZStack { Color.black.ignoresSafeArea(); ScrollView { VStack(spacing:18) {
        ZStack { Circle().stroke(outline,lineWidth:12); Circle().trim(from:0,to:Double(result.score)/100).stroke(accent,style:StrokeStyle(lineWidth:12,lineCap:.round)).rotationEffect(.degrees(-90)); Text("\(result.score)").font(.system(size:52,weight:.black,design:.rounded)) }.frame(width:170,height:170).padding(.top,22)
        Text(result.solved ? "COMEBACK AVOIDED":"CUSTOMER CAME BACK").font(.title2.weight(.black)).foregroundStyle(result.solved ? accent:.red)
        Text(isReplay ? "Replay — no career XP" : "+\(result.xp) XP").font(.headline).foregroundStyle(result.xp > 0 ? accent : Color.secondary)
        VStack(alignment:.leading,spacing:12){ResultLine(label:"Root cause",value:diagnosticCase.rootCause,pass:result.correctCause);ResultLine(label:"Repair",value:diagnosticCase.correctRepair,pass:result.correctRepair);ResultLine(label:"Tests",value:"\(result.tests) (\(result.wastedTests) non-productive)",pass:nil)}.card()
        VStack(alignment:.leading,spacing:9){SectionHeader("WHY","DIAGNOSTIC LOGIC");Text(diagnosticCase.explanation).foregroundStyle(.white.opacity(0.8));ForEach(diagnosticCase.takeaways,id:\.self){Label($0,systemImage:"checkmark.circle.fill").font(.subheadline).foregroundStyle(.secondary)}}.card()
        if diagnosticCase.proVehicle != nil {
            evidenceReview
        }
        Button {
            showVerification = true
        } label: {
            Label(verificationDone ? "Review completed verification" : "Verify repair (optional)", systemImage: verificationDone ? "checkmark.shield.fill" : "checkmark.shield")
                .font(.headline).foregroundStyle(accent).frame(maxWidth: .infinity).padding(14).background(panel).clipShape(RoundedRectangle(cornerRadius: 14))
        }.buttonStyle(.plain)
        Button("Next repair order",action:next).buttonStyle(PrimaryButtonStyle())
        Button("Return to garage",action:done).font(.headline).foregroundStyle(.secondary).padding(.vertical,8)
    }.padding() } }
        .sheet(isPresented: $showVerification) {
            RepairVerificationView(item: diagnosticCase, solved: result.solved, alreadyComplete: verificationDone) {
                verificationDone = true
                progress.recordVerification(case: diagnosticCase, solved: result.solved, replay: isReplay)
            }
        }
    }

    private var evidenceReview: some View {
        let evidence = diagnosticCase.inspections.filter(\.productive)
        let missed = evidence.filter { !revealed.contains($0.id) }.count
        return DisclosureGroup(missed == 0 ? "Review the evidence" : "Review evidence • \(missed) missed") {
            ForEach(evidence) { test in
                VStack(alignment: .leading, spacing: 5) {
                    let ran = revealed.contains(test.id)
                    Label(test.label, systemImage: ran ? "checkmark.circle.fill" : "circle.dashed")
                        .font(.subheadline.bold()).foregroundStyle(ran ? Color.white : accent)
                    let tool = diagnosticCase.tools.first { $0.id == test.toolID }
                    Text("\(test.view.rawValue) · \(tool?.name ?? test.toolID)")
                        .font(.caption).foregroundStyle(.secondary)
                    Text(test.finding).font(.subheadline)
                }.frame(maxWidth: .infinity, alignment: .leading).padding(.top, 10)
            }
        }.tint(accent).card()
    }
}

struct RepairVerificationView: View {
    @Environment(\.dismiss) private var dismiss
    let item: DiagnosticCase
    let solved: Bool
    let alreadyComplete: Bool
    let onComplete: () -> Void
    @State private var captured: Set<String> = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Post-repair verification").font(.title.bold())
                    Text("Repeat the evidence and confirm the concern. These are simulated outcomes; verification does not change your score or XP.").font(.subheadline).foregroundStyle(.secondary)
                    let plan = RepairVerificationPlan(item: item, solved: solved)
                    ForEach(plan.steps) { step in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(step.title).font(.headline)
                            Text(step.instruction).font(.subheadline).foregroundStyle(.secondary)
                            if alreadyComplete || captured.contains(step.id) {
                                Label(step.outcome, systemImage: solved ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .font(.subheadline).foregroundStyle(solved ? accent : Color.red)
                            } else {
                                Button("Run simulated check") { captured.insert(step.id) }.font(.subheadline.bold()).foregroundStyle(accent)
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading).card()
                    }
                    Button(alreadyComplete ? "Done" : "Save verification") {
                        if !alreadyComplete { onComplete() }
                        dismiss()
                    }.buttonStyle(PrimaryButtonStyle())
                        .disabled(!alreadyComplete && captured.count != plan.steps.count)
                        .opacity(alreadyComplete || captured.count == plan.steps.count ? 1 : 0.5)
                }.padding()
            }.background(Color.black.ignoresSafeArea()).navigationTitle("Verification").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Close") { dismiss() }.tint(accent) } }
        }
    }
}

struct RepairOrderView: View {
    @Environment(\.dismiss) private var dismiss
    let order: RepairOrder

    var body: some View {
        NavigationStack {
            ScrollView {
                let intake = RepairOrderIntake(order: order)
                VStack(alignment: .leading, spacing: 0) {
                    Text("REPAIR ORDER").font(.caption.weight(.black)).tracking(3).foregroundStyle(.black.opacity(0.5))
                    Text(order.vehicle).font(.title.bold()).foregroundStyle(.black).padding(.top, 7)
                    Text("\(order.mileage.formatted()) miles").foregroundStyle(.black.opacity(0.6))
                    ROField(title: "CUSTOMER STATES", text: order.complaint)
                    ROField(title: "PRIOR SERVICE", text: intake.priorService)
                    ROField(title: "ADVISOR OBSERVATIONS", text: intake.advisorNotes)
                    ROField(title: "INTAKE DTCs", text: intake.intakeCodes.isEmpty ? "No specific trouble codes documented at intake." : intake.intakeCodes.joined(separator: ", "))
                    ROField(title: "ORIGINAL SERVICE WRITER NOTES", text: order.notes)
                    Text("Verify the concern, gather evidence, identify the root cause, and choose the repair that fixes it.").font(.footnote).foregroundStyle(.black.opacity(0.55)).padding(.top, 20)
                }.padding(25).background(Color(red: 0.95, green: 0.92, blue: 0.82)).clipShape(RoundedRectangle(cornerRadius: 22)).padding()
            }.background(Color.black).navigationTitle("Work Order").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Start") { dismiss() }.fontWeight(.bold).tint(accent) } }
        }
    }
}

struct TrainingView:View{
    @State private var quiz:QuizSeed?; let areas=[("A1","Engine Repair"),("A2","Automatic Transmission"),("A3","Manual Drivetrain"),("A4","Steering & Suspension"),("A5","Brakes"),("A6","Electrical"),("A7","HVAC"),("A8","Engine Performance")]
    var body:some View{ScrollView{VStack(alignment:.leading,spacing:11){Text("ASE-style practice").font(.title.bold());Text("20-question tests drawn randomly from a 60+ question bank in each category. Independent practice content; not affiliated with or endorsed by ASE.").font(.footnote).foregroundStyle(.secondary).padding(.bottom,5);ForEach(areas,id:\.0){area in Button{quiz = .init(area:area.0,title:area.1,questions:AppData.shared.practiceTest(area:area.0, questionCount:20))}label:{HStack{Text(area.0).font(.headline.monospaced()).foregroundStyle(accent).frame(width:38);Text(area.1).font(.headline).foregroundStyle(.white);Spacer();Image(systemName:"chevron.right").foregroundStyle(.secondary)}.padding(15).background(panel).clipShape(RoundedRectangle(cornerRadius:16))}.buttonStyle(.plain)}}.padding()}.background(Color.black.ignoresSafeArea()).navigationTitle("Training").fullScreenCover(item:$quiz){seed in NavigationStack{QuizView(seed:seed)}}}
}
struct QuizSeed:Identifiable{let id=UUID();let area:String;let title:String;let questions:[ASEQuestion]}
struct QuizView: View {
    @Environment(\.dismiss) private var dismiss
    let seed: QuizSeed
    @State private var index = 0
    @State private var selected: String?
    @State private var correct = 0
    @State private var finished = false
    @State private var answered = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if seed.questions.isEmpty {
                ContentUnavailableView("No questions loaded", systemImage: "questionmark.folder")
            } else if finished {
                VStack(spacing: 16) {
                    Image(systemName: "checkmark.seal.fill").font(.system(size: 70)).foregroundStyle(accent)
                    Text("\(correct) / \(seed.questions.count)").font(.system(size: 48, weight: .black))
                    Text(seed.title).foregroundStyle(.secondary)
                    Button("Done") { dismiss() }.buttonStyle(PrimaryButtonStyle())
                }.padding()
            } else {
                let question = seed.questions[index]
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text(seed.area).foregroundStyle(accent).font(.headline.monospaced())
                            Spacer()
                            Text("\(index + 1) / \(seed.questions.count)").foregroundStyle(.secondary)
                        }
                        Text(question.question).font(.title3.bold()).padding(.vertical, 5)
                        ForEach(question.choices) { choice in
                            ChoiceRow(text: "\(choice.id). \(choice.text)", selected: selected == choice.id) {
                                if !answered { selected = choice.id }
                            }
                            .allowsHitTesting(!answered)
                        }

                        if answered {
                            let passed = selected?.lowercased() == question.correctID.lowercased()
                            let correctText = question.choices.first { $0.id.lowercased() == question.correctID.lowercased() }?.text ?? question.correctID
                            VStack(alignment:.leading,spacing:8) {
                                Label(passed ? "Correct" : "Not quite", systemImage: passed ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .font(.headline).foregroundStyle(passed ? accent : Color.red)
                                if !passed { Text("Correct answer: \(question.correctID). \(correctText)").font(.subheadline.bold()) }
                                Text(question.explanation).font(.subheadline).foregroundStyle(.white.opacity(0.78))
                            }.card()
                        }

                        Button(answered ? (index == seed.questions.count - 1 ? "Finish" : "Next question") : "Check answer") {
                            if !answered {
                                if selected?.lowercased() == question.correctID.lowercased() { correct += 1 }
                                answered = true
                            } else {
                                selected = nil
                                answered = false
                                if index == seed.questions.count - 1 { finished = true } else { index += 1 }
                            }
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(selected == nil)
                        .opacity(selected == nil ? 0.45 : 1)
                    }.padding()
                }
            }
        }
        .navigationTitle(seed.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Exit") { dismiss() }.foregroundStyle(.secondary) } }
    }
}

struct LibraryView: View {
    @EnvironmentObject var purchases: PurchaseManager
    @State private var dealerBrand: String?
    @State private var replayed: [String] = []
    @EnvironmentObject var progress: ProgressStore
    @State private var difficultyFilter: Difficulty?
    @State private var specialtyFilter: DiagnosticSpecialty?
    @State private var query = ""
    @State private var selectedCase: RepairDraft?
    @State private var confirmDiscard = false
    @State private var pendingNextDifficulty: Difficulty?
    private let data = AppData.shared

    init(initialSpecialty: DiagnosticSpecialty? = nil) {
        _specialtyFilter = State(initialValue: initialSpecialty)
    }

    private var filteredGroups: [RepairGroup] {
        data.libraryCases(isPro: purchases.isPro, dealerBrand: dealerBrand, difficulty: difficultyFilter, search: query, specialty: specialtyFilter)
            .sorted { lhs, rhs in
                let left = lhs.primary
                let right = rhs.primary
                if left.difficulty == right.difficulty {
                    return left.repairOrder.vehicle < right.repairOrder.vehicle
                }
                let levels = Difficulty.allCases
                return (levels.firstIndex(of: left.difficulty) ?? 0) < (levels.firstIndex(of: right.difficulty) ?? 0)
            }
    }

    private func launch(_ item: DiagnosticCase) {
        guard progress.replayDraft == nil else { return }
        replayed = []
        openReplay(item.forSession())
    }

    private func openReplay(_ item: DiagnosticCase) {
        selectedCase = progress.startDraft(item: item, replay: true, isPro: purchases.isPro,
                                           dealerFilter: dealerBrand, specialtyFilter: specialtyFilter,
                                           search: query, replayed: replayed)
    }

    private func resumeReplay(_ draft: RepairDraft) {
        guard draft.canResume(isPro: purchases.isPro, catalog: data.playableCases) else { return }
        dealerBrand = draft.dealerFilter
        specialtyFilter = draft.specialtyFilter
        query = draft.search
        replayed = draft.replayed
        selectedCase = draft
    }

    private func libraryCard(_ group: RepairGroup) -> some View {
        let item = group.primary
        let versions = [item] + group.alternates
        let attempts = versions.reduce(0) { $0 + progress.attempts(for: $1.id) }
        let best = versions.compactMap { progress.bestScore(for: $0.id) }.max()
        return VStack(alignment: .leading, spacing: 10) {
            Button { launch(item) } label: {
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text(item.repairOrder.vehicle).font(.headline).foregroundStyle(.white)
                        Spacer()
                        Text(item.difficulty.shortLabel).font(.caption2.bold()).foregroundStyle(accent)
                    }
                    Text(item.repairOrder.complaint).font(.subheadline).foregroundStyle(.secondary).lineLimit(3)
                    HStack(spacing: 12) {
                        if let brand = item.brand { Label(brand, systemImage: "building.2.fill") }
                        Label(attempts == 0 ? "New" : "\(attempts) attempts", systemImage: "arrow.counterclockwise")
                        if let best { Label("Best \(best)", systemImage: "star.fill") }
                    }.font(.caption2).foregroundStyle(.secondary)
                }.multilineTextAlignment(.leading).contentShape(Rectangle())
            }.buttonStyle(.plain)
            if !group.alternates.isEmpty {
                Menu {
                    ForEach(group.alternates) { other in
                        Button { launch(other) } label: {
                            Text(other.repairOrder.vehicle)
                            Text(other.repairOrder.complaint)
                        }
                    }
                } label: {
                    Label("Other examples of this repair (\(group.alternates.count))", systemImage: "car.2")
                        .font(.caption).foregroundStyle(accent)
                }
            }
        }.padding(14).background(panel).clipShape(RoundedRectangle(cornerRadius: 16))
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment:.leading,spacing:11) {
                Text("Repair Order Library").font(.title.bold())
                Text("Replays save your best score without changing career XP or rotation.").font(.subheadline).foregroundStyle(.secondary)
                if let draft = progress.replayDraft {
                    SavedRepairCard(draft: draft, canResume: draft.canResume(isPro: purchases.isPro, catalog: data.playableCases),
                                    resume: { resumeReplay(draft) }, discard: { confirmDiscard = true })
                }
                ScrollView(.horizontal,showsIndicators:false) {
                    HStack(spacing:8) {
                        Button { difficultyFilter = nil } label: { FilterChip(title:"All", selected:difficultyFilter == nil) }.buttonStyle(.plain)
                        ForEach(Difficulty.allCases) { difficulty in
                            Button { difficultyFilter = difficulty } label: { FilterChip(title:difficulty.shortLabel, selected:difficultyFilter?.rawValue == difficulty.rawValue) }.buttonStyle(.plain)
                        }
                    }
                }
                Picker("Specialty", selection: $specialtyFilter) {
                    Text("All specialties").tag(nil as DiagnosticSpecialty?)
                    ForEach(DiagnosticSpecialty.allCases) { specialty in
                        Text(specialty.rawValue).tag(Optional(specialty))
                    }
                }.pickerStyle(.menu).tint(accent)
                let orders = filteredGroups
                if orders.isEmpty {
                    Text("No repair orders match these filters. Try another specialty, dealer or difficulty.").font(.subheadline).foregroundStyle(.secondary).card()
                }
                HStack {
                    Text("\(orders.count) unique repairs").font(.caption.bold()).foregroundStyle(accent)
                    Spacer()
                    Picker("Dealer", selection: $dealerBrand) {
                        Text("Mixed").tag(nil as String?)
                        ForEach(data.brands) { brand in Text(brand.shortName).tag(Optional(brand.id)) }
                    }.pickerStyle(.menu).tint(accent)
                }
                if !purchases.isPro {
                    NavigationLink("Unlock the full Pro library") { ProView() }.foregroundStyle(accent)
                }
                ForEach(orders) { group in libraryCard(group).disabled(progress.replayDraft != nil) }
            }.padding()
        }
        .background(Color.black.ignoresSafeArea())
        .navigationTitle("Library")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text:$query,prompt:"Vehicle, brand, or complaint")
        .confirmationDialog("Discard unfinished practice repair?", isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button("Discard practice order", role: .destructive) {
                if let draft = progress.replayDraft { progress.discardDraft(draft) }
            }
        } message: { Text("Your completed practice scores will not be affected.") }
        .fullScreenCover(item:$selectedCase,onDismiss:{
            guard let difficulty = pendingNextDifficulty else { return }
            pendingNextDifficulty = nil
            DispatchQueue.main.asyncAfter(deadline:.now()+0.15) {
                let matches = data.libraryCases(isPro: purchases.isPro, dealerBrand: dealerBrand,
                                                difficulty: difficulty, search: query, specialty: specialtyFilter)
                if let item = AppData.draw(from: matches.map(\.primary), played: replayed, lastID: replayed.last) {
                    openReplay(item)
                }
            }
        }) { value in
            NavigationStack {
                CaseSessionView(draft:value,onNext:{
                    replayed.removeAll { $0 == value.diagnosticCase.rotationID }
                    replayed.append(value.diagnosticCase.rotationID)
                    pendingNextDifficulty = value.diagnosticCase.difficulty
                    selectedCase = nil
                })
            }
        }
    }
}

struct SpecialtyStatsSection: View {
    @EnvironmentObject var progress: ProgressStore

    var body: some View {
        let certified = DiagnosticSpecialty.allCases.filter { progress.specialtyRecord($0).certified }.count
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader("DIAGNOSTIC SPECIALTIES", "\(certified) / \(DiagnosticSpecialty.allCases.count) CERTIFIED")
            Text("Earn an in-game specialty certification by solving five distinct career repairs in that specialty with a score of 85 or higher. Library replays are practice only.").font(.caption).foregroundStyle(.secondary)
            if certified >= 5 {
                Label("Multi-Specialty Master", systemImage: "rosette").font(.headline).foregroundStyle(accent).card()
            }
            Label("\(progress.verifiedRepairIDs.count) distinct career repairs verified", systemImage: "checkmark.shield").font(.subheadline).foregroundStyle(.secondary)
            ForEach(DiagnosticSpecialty.allCases) { specialty in
                NavigationLink {
                    LibraryView(initialSpecialty: specialty)
                } label: {
                    SpecialtyStatRow(specialty: specialty, record: progress.specialtyRecord(specialty))
                }.buttonStyle(.plain)
            }
        }
    }
}

private struct SpecialtyStatRow: View {
    let specialty: DiagnosticSpecialty
    let record: SpecialtyRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(specialty.rawValue, systemImage: specialty.symbol).font(.headline).foregroundStyle(.white)
                Spacer()
                Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.secondary)
            }
            Text(record.attempts == 0 ? "No career jobs yet" : "\(record.attempts) jobs · \(record.accuracy ?? 0)% accuracy · Avg \(record.averageScore ?? 0)")
                .font(.caption).foregroundStyle(.secondary)
            ProgressView(value: Double(min(5, record.masteredRepairs.count)), total: 5).tint(accent)
            HStack {
                Label(record.certified ? "CERTIFIED" : "\(min(5, record.masteredRepairs.count))/5 qualifying repairs", systemImage: record.certified ? "rosette" : "lock")
                    .foregroundStyle(record.certified ? accent : Color.secondary)
                Spacer()
                Text("Practice").foregroundStyle(accent)
            }.font(.caption.bold())
        }.padding(14).background(panel).clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct StatsAchievementsView: View {
    @EnvironmentObject var progress: ProgressStore
    private let data = AppData.shared
    private let columns = [GridItem(.flexible()),GridItem(.flexible())]

    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:14) {
                Text("Career Overview").font(.title.bold())
                HStack(spacing:8) {
                    StatTile(value:"\(progress.points)",label:"XP",symbol:"bolt.fill")
                    StatTile(value:"\(progress.completedCases)",label:"Closed ROs",symbol:"clipboard.fill")
                    StatTile(value:"\(progress.accuracy)%",label:"Accuracy",symbol:"scope")
                }
                HStack(spacing:8) {
                    StatTile(value:"\(progress.averageScore)",label:"Avg Score",symbol:"gauge.with.dots.needle.50percent")
                    StatTile(value:"\(progress.streak)",label:"Streak",symbol:"flame.fill")
                    StatTile(value:"\(progress.totalComebacks)",label:"Comebacks",symbol:"arrow.uturn.backward.circle.fill")
                }

                SectionHeader("BY DIFFICULTY","CAREER JOBS")
                if progress.difficultyStats.isEmpty {
                    Text("Close a repair order to start building your career stats.").foregroundStyle(.secondary).card()
                } else {
                    ForEach(progress.difficultyStats) { stats in
                        HStack {
                            VStack(alignment:.leading,spacing:3) {
                                Text(stats.difficulty.rawValue).font(.headline)
                                Text("\(stats.cases) jobs · \(stats.xp) XP").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(stats.averageScore)").font(.title3.bold().monospacedDigit()).foregroundStyle(accent)
                        }.padding(14).background(panel).clipShape(RoundedRectangle(cornerRadius:16))
                    }
                }

                SpecialtyStatsSection()
                SectionHeader("ACHIEVEMENTS","\(progress.earnedAchievementIDs.count) / \(data.achievements.count)")
                LazyVGrid(columns:columns,spacing:10) {
                    ForEach(data.achievements) { achievement in
                        let earned = progress.earnedAchievementIDs.contains(achievement.id)
                        VStack(alignment:.leading,spacing:7) {
                            Image(systemName:achievement.symbol).font(.title2).foregroundStyle(earned ? (achievement.negative ? Color.red : accent) : Color.secondary)
                            Text(achievement.name).font(.headline).foregroundStyle(earned ? .white : .secondary)
                            Text(achievement.detail).font(.caption).foregroundStyle(.secondary)
                            Spacer(minLength:0)
                            Text(earned ? "EARNED" : "LOCKED").font(.caption2.weight(.black)).foregroundStyle(earned ? (achievement.negative ? Color.red : accent) : Color.secondary)
                        }.frame(maxWidth:.infinity,minHeight:145,alignment:.topLeading).padding(13).background(panel).clipShape(RoundedRectangle(cornerRadius:16))
                    }
                }

                SectionHeader("RECENT REPAIR ORDERS","LAST 10")
                if progress.history.isEmpty {
                    Text("No repair-order history yet.").foregroundStyle(.secondary).card()
                } else {
                    ForEach(Array(progress.history.prefix(10))) { entry in
                        HStack(spacing:12) {
                            Circle().fill(entry.solved ? accent.opacity(0.18) : Color.red.opacity(0.16)).frame(width:42,height:42).overlay(Image(systemName:entry.solved ? "checkmark.wrench.fill":"arrow.uturn.backward").foregroundStyle(entry.solved ? accent : Color.red))
                            VStack(alignment:.leading,spacing:3) {
                                Text(entry.vehicle).font(.subheadline.bold())
                                Text("\(entry.difficulty.shortLabel) · \(entry.date.formatted(date:.abbreviated,time:.omitted))\(entry.replay ? " · REPLAY" : "")").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment:.trailing,spacing:2) {
                                Text("\(entry.score)").font(.headline.monospacedDigit())
                                Text(entry.xp > 0 ? "+\(entry.xp) XP" : "No XP").font(.caption2).foregroundStyle(entry.xp > 0 ? accent : Color.secondary)
                            }
                        }.padding(12).background(panel).clipShape(RoundedRectangle(cornerRadius:15))
                    }
                }
            }.padding()
        }.background(Color.black.ignoresSafeArea()).navigationTitle("Stats & Achievements").navigationBarTitleDisplayMode(.inline)
    }
}

struct ToolboxView:View{var body:some View{List(AppData.shared.toolReferences){tool in VStack(alignment:.leading,spacing:7){Label(tool.name,systemImage:tool.symbol).font(.headline).foregroundStyle(.white);Text(tool.use).font(.subheadline).foregroundStyle(.secondary);Text("SHOP TIP  ·  \(tool.tip)").font(.caption).foregroundStyle(accent)}.padding(.vertical,7).listRowBackground(Color.white.opacity(0.05))}.scrollContentBackground(.hidden).background(Color.black).navigationTitle("Toolbox")}}

struct ProfileView:View{
    @EnvironmentObject var progress:ProgressStore; @EnvironmentObject var purchases:PurchaseManager; @State private var confirmReset=false
    var body:some View{List{Section{VStack(alignment:.leading,spacing:6){Text(progress.rank).font(.title2.bold());Text("\(progress.points) XP · \(progress.completedCases) cases · \(progress.accuracy)% accuracy").foregroundStyle(.secondary)}};Section("CAREER"){NavigationLink("Repair Order Library"){LibraryView()};NavigationLink("Stats & Achievements"){StatsAchievementsView()}};Section("ACCESS"){if purchases.isPro{Label("MasterMechanic Pro unlocked",systemImage:"crown.fill").foregroundStyle(accent)}else{NavigationLink("Unlock Pro permanently"){ProView()}};Button("Restore purchases"){Task{await purchases.restore()}}};Section("PRIVACY & SUPPORT"){NavigationLink("Privacy"){PrivacyView()};Link("Support",destination:AppConfig.supportURL);Text("No MasterMechanic account is required. Progress is stored on this device.").font(.footnote).foregroundStyle(.secondary)};Section("DATA"){Button("Reset local progress",role:.destructive){confirmReset=true}};Section{Text("Independent educational simulator. Always use vehicle-specific service information and safety procedures for real repairs.").font(.footnote).foregroundStyle(.secondary)}}.scrollContentBackground(.hidden).background(Color.black).navigationTitle("Profile").confirmationDialog("Reset all local progress?",isPresented:$confirmReset,titleVisibility:.visible){Button("Reset progress",role:.destructive){progress.reset()}}.alert("Store",isPresented:Binding(get:{purchases.message != nil},set:{if !$0{purchases.message=nil}})){Button("OK"){purchases.message=nil}}message:{Text(purchases.message ?? "")}}
}

struct ProView:View{
    @EnvironmentObject var purchases:PurchaseManager
    var body:some View{ScrollView{VStack(spacing:18){Image(systemName:"crown.fill").font(.system(size:62)).foregroundStyle(accent).padding(.top,20);Text("MasterMechanic Pro").font(.largeTitle.bold());Text("Get 600 new repair orders across all six levels with one purchase.").foregroundStyle(.secondary).multilineTextAlignment(.center);VStack(alignment:.leading,spacing:10){Label("100 extra repairs per level in Mixed and Dealer modes",systemImage:"checkmark.circle.fill");Label("Technician through Diagnostic Specialist",systemImage:"checkmark.circle.fill");Label("Oscilloscope readings and a guided evidence review",systemImage:"checkmark.circle.fill")}.card();Group{if let product=purchases.product{Text("\(product.displayPrice) one-time").font(.title2.bold())}else if purchases.isLoadingProduct{ProgressView("Loading App Store price…")}else{Text("App Store price unavailable").font(.headline).foregroundStyle(.secondary)}};Text("One-time purchase billed through Apple. No recurring charge. Restore it on supported devices using the same Apple ID.").font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center);Button(purchases.isPro ? "Pro is unlocked":(purchases.product == nil ? "Pro unavailable":"Unlock Pro")){Task{await purchases.buyPro()}}.buttonStyle(PrimaryButtonStyle()).disabled(purchases.isPro || purchases.product == nil);Button("Restore purchases"){Task{await purchases.restore()}}.foregroundStyle(accent);HStack(spacing:18){NavigationLink("Privacy policy"){PrivacyView()};Link("Support",destination:AppConfig.supportURL);Link("Terms of Use",destination:AppConfig.termsURL)}.font(.footnote)}.padding()}.background(Color.black.ignoresSafeArea()).navigationTitle("Pro").navigationBarTitleDisplayMode(.inline)}
}

struct PrivacyView:View{var body:some View{ScrollView{VStack(alignment:.leading,spacing:15){Text("Privacy").font(.largeTitle.bold());Text("MasterMechanic does not require an app account. Simulator progress and settings are stored locally on the device. StoreKit supplies purchase entitlement status so the app can determine whether Pro is active.");Text("MasterMechanic does not use third-party advertising SDKs, analytics SDKs, or cross-app tracking.");Text("MasterMechanic does not sell personal information. Local simulator progress can be removed from Profile by resetting local progress or by deleting the app.");Link("Open published privacy policy",destination:AppConfig.privacyURL).foregroundStyle(accent)}.foregroundStyle(.white.opacity(0.85)).padding()}.background(Color.black.ignoresSafeArea())}}

struct QuickLinkCard:View{let title:String;let subtitle:String;let symbol:String;var body:some View{VStack(alignment:.leading,spacing:7){Image(systemName:symbol).font(.title2).foregroundStyle(accent);Text(title).font(.headline).foregroundStyle(.white);Text(subtitle).font(.caption).foregroundStyle(.secondary)}.frame(maxWidth:.infinity,alignment:.leading).padding(14).background(panel).clipShape(RoundedRectangle(cornerRadius:16))}}
struct DealerChip:View{let title:String;let selected:Bool;var body:some View{Text(title).font(.caption.bold()).padding(.horizontal,13).padding(.vertical,9).foregroundStyle(selected ? .black:.white).background(selected ? accent:panel).clipShape(Capsule()).overlay(Capsule().stroke(selected ? Color.clear:outline))}}
struct FilterChip:View{let title:String;let selected:Bool;var body:some View{Text(title).font(.caption2.bold()).padding(.horizontal,12).padding(.vertical,8).foregroundStyle(selected ? .black:.white).background(selected ? accent:panel).clipShape(Capsule())}}
struct StatTile:View{let value:String;let label:String;let symbol:String;var body:some View{VStack(spacing:5){Image(systemName:symbol).foregroundStyle(accent);Text(value).font(.headline.monospacedDigit());Text(label).font(.caption2).foregroundStyle(.secondary)}.frame(maxWidth:.infinity).padding(.vertical,13).background(panel).clipShape(RoundedRectangle(cornerRadius:15))}}
struct SectionHeader:View{let title:String;let subtitle:String;init(_ title:String,_ subtitle:String){self.title=title;self.subtitle=subtitle};var body:some View{HStack{Text(title).font(.caption.weight(.black)).tracking(1.7);Spacer();Text(subtitle).font(.caption2.bold()).foregroundStyle(.secondary)}}}
struct ChoiceRow:View{let text:String;let selected:Bool;let action:()->Void;var body:some View{Button(action:action){HStack(spacing:11){Image(systemName:selected ? "largecircle.fill.circle":"circle").foregroundStyle(selected ? accent:Color.secondary);Text(text).foregroundStyle(.white).multilineTextAlignment(.leading);Spacer()}.padding(13).background(selected ? accent.opacity(0.09):panel).overlay(RoundedRectangle(cornerRadius:14).stroke(selected ? accent.opacity(0.65):outline)).clipShape(RoundedRectangle(cornerRadius:14))}.buttonStyle(.plain)}}
struct ResultLine:View{let label:String;let value:String;let pass:Bool?;var body:some View{HStack(alignment:.top){VStack(alignment:.leading,spacing:2){Text(label.uppercased()).font(.caption2.bold()).foregroundStyle(.secondary);Text(value).font(.subheadline)};Spacer();if let pass{Image(systemName:pass ? "checkmark.circle.fill":"xmark.circle.fill").foregroundStyle(pass ? accent:.red)}}}}
struct ROField:View{let title:String;let text:String;var body:some View{VStack(alignment:.leading,spacing:6){Text(title).font(.caption.weight(.black)).tracking(1.3).foregroundStyle(.black.opacity(0.5));Text(text).foregroundStyle(.black)}.padding(.top,21)}}
struct PrimaryButtonStyle:ButtonStyle{func makeBody(configuration:Configuration)->some View{configuration.label.font(.headline).frame(maxWidth:.infinity).padding(.vertical,14).background(accent.opacity(configuration.isPressed ? 0.72:1)).foregroundStyle(.black).clipShape(RoundedRectangle(cornerRadius:15))}}
private extension View{func card()->some View{padding(16).background(panel).clipShape(RoundedRectangle(cornerRadius:19)).overlay(RoundedRectangle(cornerRadius:19).stroke(outline))}}
