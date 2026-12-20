import XCTest
import StoreKitTest
@testable import MasterMechanic

final class MasterMechanicTests: XCTestCase {
    func testOriginalRepairOrdersArePreserved() {
        XCTAssertEqual(ClassicCases.count, 80)
    }

    func testPlayableCaseIDsAreUnique() {
        let ids = AppData.shared.playableCases.map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count)
    }

    func testEveryDifficultyHasPlayableCases() {
        for difficulty in Difficulty.allCases {
            let count = AppData.shared.playableCases.filter { $0.difficulty == difficulty }.count
            XCTAssertGreaterThanOrEqual(count, 100, "No playable cases for \(difficulty.rawValue)")
        }
    }

    func testEveryCaseHasAPlayableDiagnosticPath() {
        for diagnosticCase in AppData.shared.playableCases {
            XCTAssertFalse(diagnosticCase.repairOrder.vehicle.isEmpty)
            XCTAssertFalse(diagnosticCase.repairOrder.complaint.isEmpty)
            XCTAssertFalse(diagnosticCase.inspections.isEmpty)
            XCTAssertGreaterThanOrEqual(diagnosticCase.inspections.filter { !$0.productive }.count,
                                        diagnosticCase.difficulty.minimumNonProductiveTests, diagnosticCase.id)
            XCTAssertEqual(Set(diagnosticCase.inspections.map(\.id)).count, diagnosticCase.inspections.count, diagnosticCase.id)
            XCTAssertEqual(diagnosticCase.causes.filter(\.correct).count, 1, diagnosticCase.id)
            XCTAssertEqual(diagnosticCase.repairs.filter(\.correct).count, 1, diagnosticCase.id)

            let toolIDs = Set(diagnosticCase.tools.map(\.id))
            for inspection in diagnosticCase.inspections {
                XCTAssertTrue(toolIDs.contains(inspection.toolID), "\(diagnosticCase.id) is missing tool \(inspection.toolID)")
            }
        }
    }

    func testRecentCaseExclusionWorksWhenAlternativesExist() {
        for difficulty in Difficulty.allCases {
            let pool = AppData.shared.playableCases.filter { $0.difficulty == difficulty }
            guard pool.count > 1, let first = pool.first else { continue }
            for _ in 0..<25 {
                let next = AppData.shared.nextCase(difficulty: difficulty, isPro: true, lastID: first.rotationID)
                XCTAssertNotEqual(next?.id, first.id)
            }
        }
    }

    func testProOrdersHaveDistinctPlayableEvidence() {
        let orders = AppData.shared.playableCases.filter { $0.proVehicle != nil }
        XCTAssertEqual(Set(orders.map(\.rootCause)).count, orders.count)
        XCTAssertEqual(Set(orders.map(\.correctRepair)).count, orders.count)
        XCTAssertEqual(Set(orders.map(\.repairOrder.complaint)).count, orders.count)
        for item in orders {
            let launched = item.forSession()
            XCTAssertEqual(Set(launched.causes.map(\.text)).count, 4, item.id)
            XCTAssertEqual(Set(launched.repairs.map(\.text)).count, 4, item.id)
            XCTAssertEqual(launched.causes.first(where: \.correct)?.text, item.rootCause)
            XCTAssertEqual(launched.repairs.first(where: \.correct)?.text, item.correctRepair)
            XCTAssertFalse(item.explanation.isEmpty)
            XCTAssertEqual(Set(item.inspections.map(\.id)).count, item.inspections.count)
            XCTAssertGreaterThanOrEqual(Set(item.inspections.map(\.view)).count, 2)
            XCTAssertGreaterThanOrEqual(item.tools.count, 2)
            let minimum = item.difficulty == .diagnostic ? 4 : (item.difficulty.isPro ? 3 : 2)
            XCTAssertGreaterThanOrEqual(item.inspections.filter(\.productive).count, minimum, item.id)
            XCTAssertGreaterThanOrEqual(item.inspections.filter { !$0.productive }.count,
                                        item.difficulty.minimumNonProductiveTests, item.id)
        }
    }

    func testEveryProLevelAndDealerHasTheFullPack() {
        let data = AppData.shared
        let mixed = data.rotation(isPro: true)
        for difficulty in Difficulty.allCases {
            let pack = mixed.filter { $0.difficulty == difficulty && $0.proVehicle != nil }
            XCTAssertGreaterThanOrEqual(pack.count, 100, difficulty.rawValue)
            XCTAssertEqual(Set(pack.compactMap(\.brand)), Set(data.brands.map(\.id)))
            for dealer in data.brands {
                let orders = data.rotation(isPro: true, dealerBrand: dealer.id).filter { $0.difficulty == difficulty }
                XCTAssertTrue(orders.allSatisfy { $0.brand == dealer.id })
                let localized = orders.filter { $0.proVehicle != nil }
                XCTAssertEqual(Set(localized.map(\.id)), Set(pack.map(\.id)))
                XCTAssertTrue(localized.allSatisfy { $0.repairOrder.vehicle.contains(dealer.shortName) })
            }
        }
    }

    func testLibraryGroupsRepeatedRepairsWithoutHidingVehicleSearchResults() throws {
        let data = AppData.shared
        let groups = data.libraryCases(isPro: true)
        let all = groups.flatMap { [$0.primary] + $0.alternates }
        XCTAssertEqual(Set(all.map(\.id)), Set(data.playableCases.map(\.id)))
        XCTAssertEqual(Set(groups.map(\.id)).count, groups.count)
        XCTAssertEqual(Set(groups.map { $0.primary.correctRepair.lowercased() }).count, groups.count)
        XCTAssertEqual(Set(groups.map { $0.primary.rootCause.lowercased() }).count, groups.count)
        let example = try XCTUnwrap(groups.first { $0.alternates.count > 2 }?.alternates.last)
        let search = data.libraryCases(isPro: true, difficulty: example.difficulty, search: example.repairOrder.complaint)
        let match = try XCTUnwrap(search.first { $0.id == example.rotationID })
        XCTAssertTrue(([match.primary] + match.alternates).contains { $0.id == example.id })
    }

    func testDrawPrefersLastUnfinishedOrderToAnyRepeat() throws {
        let pool = AppData.shared.rotation(isPro: true, difficulty: .senior)
        let unfinished = try XCTUnwrap(pool.last)
        let prior = pool.dropLast().map(\.rotationID)
        XCTAssertEqual(AppData.draw(from: pool, played: prior, lastID: unfinished.rotationID)?.id, unfinished.id)
        XCTAssertNil(AppData.draw(from: [], played: prior, lastID: nil))
    }

    func testFreeRotationAndLibraryStayFree() {
        let data = AppData.shared
        let freeGroups = data.libraryCases(isPro: false)
        XCTAssertEqual(freeGroups.count, 28)
        XCTAssertEqual(freeGroups.reduce(0) { $0 + 1 + $1.alternates.count }, 87)
        for brand in [nil] + data.brands.map({ Optional($0.id) }) {
            let free = data.libraryCases(isPro: false, dealerBrand: brand).flatMap { [$0.primary] + $0.alternates }
            XCTAssertEqual(Set(free.map(\.difficulty)), [.entry, .apprentice])
            XCTAssertTrue(free.allSatisfy { !$0.requiresPro && $0.proVehicle == nil })
            for level in Difficulty.allCases {
                let next = data.nextCase(difficulty: level, isPro: false, dealerBrand: brand)
                if level.isPro {
                    XCTAssertNil(next)
                } else {
                    XCTAssertEqual(next?.requiresPro, false)
                    if let brand { XCTAssertEqual(next?.brand, brand) }
                }
            }
        }
    }

    func testCareerExhaustsEveryFamilyBeforeRepeating() throws {
        let data = AppData.shared
        for brand in [nil] + data.brands.map({ Optional($0.id) }) {
            let catalog = data.rotation(isPro: true, dealerBrand: brand)
            for level in Difficulty.allCases {
                var played: [String] = []
                for _ in catalog.filter({ $0.difficulty == level }) {
                    let item = try XCTUnwrap(data.nextCase(difficulty: level, isPro: true, dealerBrand: brand,
                                                         played: played, lastID: played.last))
                    XCTAssertFalse(played.contains(item.rotationID))
                    played.append(item.rotationID)
                }
                XCTAssertEqual(data.nextCase(difficulty: level, isPro: true, dealerBrand: brand,
                                             played: played, lastID: played.last)?.rotationID, played.first)
            }
        }
    }

    @MainActor
    func testHistoryMigrationAndRetention() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let original = try XCTUnwrap(ClassicCases.load().first)
        let oldID = original.id.replacingOccurrences(of: "classic-", with: "source-")
        let previous = CaseHistoryEntry(id: UUID(), caseID: oldID, vehicle: original.repairOrder.vehicle,
                                        difficulty: original.difficulty, brand: original.brand, score: 78,
                                        xp: 585, solved: true, tests: 2, wastedTests: 1, replay: false, date: Date())
        defaults.set(try JSONEncoder().encode([previous]), forKey: "progress.history")
        let progress = ProgressStore(defaults: defaults)
        XCTAssertEqual(progress.history.first?.caseID, original.id)
        XCTAssertEqual(progress.played, [original.rotationID])
        let item = try XCTUnwrap(AppData.shared.playableCases.first { $0.proVehicle != nil })
        for _ in 0..<250 {
            progress.record(case: item, score: 95, solved: true, tests: 2, wastedTests: 0, replay: true)
        }
        let restored = ProgressStore(defaults: defaults)
        XCTAssertEqual(restored.history.count, 250)
        XCTAssertEqual(restored.bestScore(for: original.id), 78)
        XCTAssertEqual(restored.attempts(for: item.id), 250)
        XCTAssertEqual(restored.played, [original.rotationID])
        restored.reset()
        XCTAssertTrue(restored.played.isEmpty)
        XCTAssertNil(restored.bestScore(for: item.id))
    }

    func testTrainingBankHasAtLeastSixtyQuestionsPerArea() {
        for area in ["A1", "A2", "A3", "A4", "A5", "A6", "A7", "A8"] {
            XCTAssertGreaterThanOrEqual(AppData.shared.trainingQuestions.filter { $0.area == area }.count, 60, area)
        }
    }

    func testPracticeTestsUseTwentyUniqueQuestionFamilies() {
        for area in ["A1", "A2", "A3", "A4", "A5", "A6", "A7", "A8"] {
            let questions = AppData.shared.practiceTest(area: area, questionCount: 20)
            XCTAssertEqual(questions.count, 20, area)
            XCTAssertEqual(Set(questions.map(\.id)).count, 20, area)

            let families = questions.map { question -> String in
                let parts = question.id.split(separator: "-")
                if question.id.hasPrefix("bank-"), parts.count >= 3 {
                    return parts.prefix(3).joined(separator: "-")
                }
                return question.id
            }
            XCTAssertEqual(Set(families).count, 20, "Duplicate concept family in \(area) practice test")
        }
    }

    func testDealerModeAlwaysReturnsSelectedBrand() {
        for brand in AppData.shared.brands {
            for difficulty in Difficulty.allCases {
                let next = AppData.shared.nextCase(difficulty: difficulty, isPro: true, dealerBrand: brand.id)
                XCTAssertEqual(next?.brand, brand.id, "Dealer Mode failed for \(brand.id) / \(difficulty.rawValue)")
            }
        }
    }

    @MainActor
    func testReplayDoesNotInflateCareerProgress() {
        let progress = ProgressStore()
        progress.reset()
        guard let diagnosticCase = AppData.shared.playableCases.first else {
            XCTFail("No playable case")
            return
        }

        let xp = progress.record(case: diagnosticCase, score: 100, solved: true, tests: 2, wastedTests: 0, replay: true)
        XCTAssertEqual(xp, 0)
        XCTAssertEqual(progress.points, 0)
        XCTAssertEqual(progress.completedCases, 0)
        XCTAssertEqual(progress.correctCases, 0)
        XCTAssertEqual(progress.streak, 0)
        XCTAssertEqual(progress.history.first?.replay, true)
        progress.reset()
    }

    func testProductionURLsAreNotPlaceholders() {
        XCTAssertFalse(AppConfig.privacyURL.absoluteString.contains("example.com"))
        XCTAssertFalse(AppConfig.supportURL.absoluteString.contains("example.com"))
        XCTAssertEqual(AppConfig.proProductID, "com.revpointstudios.mastermechanic.pro")
    }

    func testLocalStoreKitConfigurationIsOneTimeNonConsumable() throws {
        let configurationURL = localStoreKitURL()
        XCTAssertTrue(FileManager.default.fileExists(atPath: configurationURL.path))

        let data = try Data(contentsOf: configurationURL)
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let products = try XCTUnwrap(root["products"] as? [[String: Any]])
        let product = try XCTUnwrap(products.first { ($0["productID"] as? String) == AppConfig.proProductID })
        XCTAssertEqual(product["type"] as? String, "NonConsumable")
        XCTAssertTrue((root["subscriptionGroups"] as? [[String: Any]])?.isEmpty ?? true)
    }

    func testLocalStoreKitConfigurationCanCreateProUnlockTransaction() throws {
        let session = try SKTestSession(contentsOf: localStoreKitURL())
        session.disableDialogs = true
        session.clearTransactions()
        try session.buyProduct(productIdentifier: AppConfig.proProductID)

        XCTAssertTrue(
            session.allTransactions().contains { $0.productIdentifier == AppConfig.proProductID },
            "Local StoreKit configuration did not create the one-time Pro unlock transaction."
        )
    }

    @MainActor
    func testProgressScoringPersistsExpectedXPAndCanReset() {
        let progress = ProgressStore()
        progress.reset()
        guard let diagnosticCase = AppData.shared.playableCases.first else {
            XCTFail("No playable case")
            return
        }

        let xp = progress.record(case: diagnosticCase, score: 80, solved: true, tests: 3, wastedTests: 0)
        let expected = Int((80.0 * diagnosticCase.difficulty.multiplier * 5.0).rounded())
        XCTAssertEqual(xp, expected)
        XCTAssertEqual(progress.points, expected)
        XCTAssertEqual(progress.completedCases, 1)
        XCTAssertEqual(progress.correctCases, 1)
        XCTAssertEqual(progress.streak, 1)

        progress.reset()
        XCTAssertEqual(progress.points, 0)
        XCTAssertEqual(progress.completedCases, 0)
        XCTAssertTrue(progress.history.isEmpty)
    }

    func testInteractiveInstrumentsAcrossAdvancedDifficulties() throws {
        let advanced: [Difficulty] = [.technician, .senior, .master, .diagnostic]
        var kinds: Set<InteractiveDiagnostic.Kind> = []
        var instrumentCount = 0
        for difficulty in advanced {
            let cases = AppData.shared.playableCases.filter { $0.difficulty == difficulty }
            let tests = cases.flatMap(\.inspections).filter { $0.interactive != nil }
            XCTAssertGreaterThanOrEqual(tests.count, 5, difficulty.rawValue)
            for test in tests {
                let instrument = try XCTUnwrap(test.interactive)
                kinds.insert(instrument.kind)
                instrumentCount += 1
                XCTAssertEqual(test.toolID, instrument.kind.toolID)
                XCTAssertTrue(test.productive)
                XCTAssertGreaterThanOrEqual(instrument.readings.count, 2)
                XCTAssertEqual(Set(instrument.readings.map(\.label)).count, instrument.readings.count)
                for reading in instrument.readings {
                    XCTAssertFalse(reading.value.isEmpty)
                    XCTAssertFalse(reading.reference.isEmpty)
                    if instrument.kind == .scope {
                        let samples = try XCTUnwrap(reading.samples)
                        XCTAssertGreaterThanOrEqual(samples.count, 3)
                        XCTAssertTrue(samples.allSatisfy { (0...1).contains($0) })
                    }
                }

                var capture = InteractiveCapture()
                XCTAssertFalse(capture.isComplete(for: instrument))
                capture.record(index: -1, in: instrument)
                XCTAssertTrue(capture.captured.isEmpty)
                capture.record(index: 0, in: instrument)
                capture.record(index: 0, in: instrument)
                XCTAssertEqual(capture.captured.count, 1)
                XCTAssertFalse(capture.isComplete(for: instrument))
                for index in instrument.readings.indices { capture.record(index: index, in: instrument) }
                XCTAssertTrue(capture.isComplete(for: instrument))
            }
        }
        XCTAssertGreaterThanOrEqual(instrumentCount, 32)
        XCTAssertEqual(kinds, [.meter, .scan, .scope])
    }

    @MainActor
    func testAchievementsRemainEarnedAfterStreakLossAndHistoryRollover() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let item = try XCTUnwrap(AppData.shared.playableCases.first { $0.difficulty == .diagnostic })
        let progress = ProgressStore(defaults: defaults)
        for _ in 0..<8 {
            progress.record(case: item, score: 100, solved: true, tests: 4, wastedTests: 0)
        }
        let unlocked = progress.earnedAchievementIDs
        XCTAssertTrue(["first_ro", "flawless", "flawless5", "streak5", "streak8", "big_ticket"].allSatisfy { unlocked.contains($0) })

        progress.record(case: item, score: 0, solved: false, tests: 5, wastedTests: 5)
        XCTAssertEqual(progress.streak, 0)
        XCTAssertTrue(unlocked.isSubset(of: progress.earnedAchievementIDs))
        XCTAssertTrue(progress.earnedAchievementIDs.contains("goose_egg"))
        XCTAssertTrue(progress.earnedAchievementIDs.contains("parts_cannon"))
        let earnedBeforeReplays = progress.earnedAchievementIDs
        for _ in 0..<250 {
            progress.record(case: item, score: 0, solved: false, tests: 5, wastedTests: 5, replay: true)
        }
        let restored = ProgressStore(defaults: defaults)
        XCTAssertEqual(restored.history.count, 250)
        XCTAssertEqual(restored.earnedAchievementIDs, earnedBeforeReplays)
        XCTAssertEqual(restored.totalWastedTests, 5)
        restored.reset()
        XCTAssertTrue(restored.earnedAchievementIDs.isEmpty)
        XCTAssertEqual(restored.totalWastedTests, 0)
        XCTAssertTrue(ProgressStore(defaults: defaults).earnedAchievementIDs.isEmpty)
    }

    @MainActor
    func testLifetimeAchievementCountersSurviveRollover() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let item = try XCTUnwrap(AppData.shared.playableCases.first)
        let progress = ProgressStore(defaults: defaults)
        for _ in 0..<4 {
            progress.record(case: item, score: 95, solved: true, tests: 2, wastedTests: 0)
        }
        progress.record(case: item, score: 0, solved: false, tests: 49, wastedTests: 49)
        XCTAssertFalse(progress.earnedAchievementIDs.contains("flawless5"))
        XCTAssertFalse(progress.earnedAchievementIDs.contains("grease_monkey"))
        for _ in 0..<250 {
            progress.record(case: item, score: 100, solved: true, tests: 2, wastedTests: 0, replay: true)
        }
        let restored = ProgressStore(defaults: defaults)
        restored.record(case: item, score: 95, solved: true, tests: 2, wastedTests: 0)
        XCTAssertTrue(restored.earnedAchievementIDs.contains("flawless5"))
        restored.record(case: item, score: 80, solved: true, tests: 3, wastedTests: 1)
        XCTAssertTrue(restored.earnedAchievementIDs.contains("grease_monkey"))
    }

    @MainActor
    func testLegacyAchievementMigrationRecoversHistoricalStreak() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let item = try XCTUnwrap(AppData.shared.playableCases.first)
        var oldHistory: [CaseHistoryEntry] = []
        for index in (0..<9).reversed() {
            let solved = index < 8
            let score = solved ? 95 : 0
            let xp = solved ? 475 : 0
            let date = Date(timeIntervalSince1970: Double(index))
            let entry = CaseHistoryEntry(id: UUID(), caseID: item.id, vehicle: item.repairOrder.vehicle,
                                         difficulty: item.difficulty, brand: item.brand,
                                         score: score, xp: xp, solved: solved, tests: 2,
                                         wastedTests: 0, replay: false, date: date)
            oldHistory.append(entry)
        }
        defaults.set(try JSONEncoder().encode(oldHistory), forKey: "progress.history")
        defaults.set(9, forKey: "progress.completed")
        defaults.set(8, forKey: "progress.correct")
        defaults.set(3800, forKey: "progress.points")
        defaults.set(0, forKey: "progress.streak")
        let migrated = ProgressStore(defaults: defaults)
        XCTAssertEqual(migrated.streak, 0)
        XCTAssertTrue(migrated.earnedAchievementIDs.contains("streak8"))
        XCTAssertTrue(migrated.earnedAchievementIDs.contains("flawless5"))
        XCTAssertTrue(migrated.earnedAchievementIDs.contains("goose_egg"))
        XCTAssertNotNil(defaults.stringArray(forKey: "progress.earnedAchievements"))
        XCTAssertEqual(ProgressStore(defaults: defaults).earnedAchievementIDs, migrated.earnedAchievementIDs)
    }

    func testWiringLabsAttachToExistingMultimeterInspections() {
        var seen: Set<String> = []
        for item in AppData.shared.playableCases {
            for inspection in item.inspections {
                guard let lab = WiringLabCatalog.lab(caseID: item.id, inspection: inspection) else { continue }
                seen.insert("\(item.id)/\(inspection.id)")
                XCTAssertTrue(item.difficulty.isPro)
                XCTAssertEqual(inspection.toolID, "multimeter")
                XCTAssertTrue(inspection.productive)
                let ids = Set(lab.nodes.map(\.id))
                XCTAssertEqual(ids.count, lab.nodes.count)
                XCTAssertFalse(lab.conditions.isEmpty)
                XCTAssertFalse(lab.readings.isEmpty)
                for edge in lab.edges {
                    XCTAssertTrue(ids.contains(edge.from) && ids.contains(edge.to))
                }
                for reading in lab.readings {
                    XCTAssertTrue(ids.contains(reading.red) && ids.contains(reading.black))
                    XCTAssertNotEqual(reading.red, reading.black)
                    XCTAssertFalse(reading.value.isEmpty)
                    let match = lab.reading(condition: reading.condition, mode: reading.mode,
                                            red: reading.red, black: reading.black)
                    XCTAssertEqual(match?.id, reading.id)
                }
            }
        }
        XCTAssertEqual(seen, Set(WiringLabCatalog.labs.keys))
        XCTAssertGreaterThanOrEqual(seen.count, 22)
    }

    func testWiringMeasurementRequiresMatchingModeProbesAndCondition() throws {
        let lab = try XCTUnwrap(WiringLabCatalog.labs["pro-oxygen-feed-crimp/3"])
        var capture = WiringCapture()
        XCTAssertFalse(capture.isComplete(in: lab))
        capture.record(in: lab, condition: "Wet • loaded", mode: .resistance, red: 1, black: 2)
        capture.record(in: lab, condition: "Wet • loaded", mode: .drop, red: 2, black: 1)
        capture.record(in: lab, condition: "Wet • loaded", mode: .drop, red: nil, black: 2)
        XCTAssertTrue(capture.recorded.isEmpty)
        for reading in lab.readings {
            capture.record(in: lab, condition: reading.condition, mode: reading.mode,
                           red: reading.red, black: reading.black)
        }
        XCTAssertTrue(capture.isComplete(in: lab))
        capture.record(in: lab, condition: "Wet • loaded", mode: .drop, red: 1, black: 2)
        XCTAssertEqual(capture.recorded.count, lab.readings.count)
    }

    func testIsolatedResistanceAllowsReversedProbesButNoVoltageReading() throws {
        let lab = try XCTUnwrap(WiringLabCatalog.labs["pro-injector-hot-open/4"])
        let reading = lab.reading(condition: "Cylinder 2 • hot", mode: .resistance, red: 1, black: 0)
        XCTAssertEqual(reading?.value, "OL")
        XCTAssertNil(lab.reading(condition: "Cylinder 2 • hot", mode: .voltage, red: 0, black: 1))
        XCTAssertNil(lab.reading(condition: "Cylinder 2 • hot", mode: .resistance, red: 0, black: 0))
    }

    @MainActor
    func testSpecialtyCertificationAndVerificationPersistWithoutReplayProgress() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let groups = AppData.shared.libraryCases(isPro: true)
        let electrical = groups.map(\.primary).filter { $0.specialty == .electrical }
        XCTAssertGreaterThanOrEqual(electrical.count, 5)
        let item = try XCTUnwrap(electrical.first)
        let store = ProgressStore(defaults: defaults)
        store.record(case: item, score: 100, solved: true, tests: 2, wastedTests: 0, replay: true)
        store.recordVerification(case: item, solved: true, replay: true)
        XCTAssertEqual(store.specialtyRecord(.electrical).attempts, 0)
        XCTAssertTrue(store.verifiedRepairIDs.isEmpty)
        store.record(case: item, score: 100, solved: true, tests: 2, wastedTests: 0)
        store.record(case: item, score: 90, solved: true, tests: 2, wastedTests: 0)
        XCTAssertEqual(store.specialtyRecord(.electrical).masteredRepairs.count, 1)
        for other in electrical.dropFirst().prefix(4) {
            store.record(case: other, score: 85, solved: true, tests: 2, wastedTests: 0)
        }
        XCTAssertTrue(store.specialtyRecord(.electrical).certified)
        store.recordVerification(case: item, solved: false, replay: false)
        XCTAssertTrue(store.verifiedRepairIDs.isEmpty)
        let xp = store.points
        store.recordVerification(case: item, solved: true, replay: false)
        XCTAssertEqual(store.points, xp)
        let restored = ProgressStore(defaults: defaults)
        XCTAssertTrue(restored.specialtyRecord(.electrical).certified)
        XCTAssertEqual(restored.verifiedRepairIDs, Set([item.rotationID]))
        restored.record(case: item, score: 0, solved: false, tests: 1, wastedTests: 1)
        XCTAssertTrue(restored.specialtyRecord(.electrical).certified)
        restored.reset()
        XCTAssertFalse(restored.specialtyRecord(.electrical).certified)
        XCTAssertTrue(restored.verifiedRepairIDs.isEmpty)
    }

    func testSpecialtyFiltersPreserveEntitlementsAndGroupMatchingRepairs() {
        let data = AppData.shared
        for specialty in DiagnosticSpecialty.allCases {
            let pro = data.libraryCases(isPro: true, specialty: specialty)
            XCTAssertGreaterThanOrEqual(pro.count, 5, specialty.rawValue)
            XCTAssertTrue(pro.flatMap { [$0.primary] + $0.alternates }.allSatisfy { $0.specialty == specialty })
            let free = data.libraryCases(isPro: false, specialty: specialty)
            XCTAssertTrue(free.flatMap { [$0.primary] + $0.alternates }.allSatisfy { !$0.requiresPro && $0.specialty == specialty })
        }
        XCTAssertEqual(data.playableCases.first { $0.id == "pro-wiper-park" }?.specialty, .body)
        XCTAssertEqual(data.playableCases.first { $0.id == "pro-spring-float" }?.specialty, .engineMechanical)
        XCTAssertEqual(data.playableCases.first { $0.id == "pro-hybrid-air-door" }?.specialty, .hybrid)
    }

    func testSpecialtyThresholdAndIntakeNeverUsesHiddenEvidence() {
        var record = SpecialtyRecord()
        record.add(score: 84, solved: true, rotationID: "a")
        record.add(score: 100, solved: false, rotationID: "b")
        XCTAssertEqual(record.attempts, 2)
        XCTAssertEqual(record.accuracy, 50)
        XCTAssertEqual(record.averageScore, 92)
        XCTAssertFalse(record.certified)
        XCTAssertTrue(record.masteredRepairs.isEmpty)
        let order = RepairOrder(vehicle: "Test", mileage: 100, complaint: "Lamp on, P0301.", notes: "Spark plugs replaced last week. Only happens cold.")
        let intake = RepairOrderIntake(order: order)
        XCTAssertEqual(intake.intakeCodes, ["P0301"])
        XCTAssertTrue(intake.priorService.contains("Spark plugs replaced"))
        XCTAssertTrue(intake.advisorNotes.contains("Only happens cold"))
    }

    func testSimulatedVerificationOutcomesFollowActualResult() throws {
        let item = try XCTUnwrap(AppData.shared.playableCases.first)
        let pass = RepairVerificationPlan(item: item, solved: true)
        let fail = RepairVerificationPlan(item: item, solved: false)
        XCTAssertEqual(Set(pass.steps.map(\.id)), Set(fail.steps.map(\.id)))
        XCTAssertTrue(pass.steps.contains { $0.id == "complaint" })
        XCTAssertTrue(pass.steps.contains { $0.id == "repeat" })
        XCTAssertTrue(zip(pass.steps, fail.steps).allSatisfy { pair in pair.0.outcome != pair.1.outcome })
    }

    @MainActor
    func testRepairAutosaveRestoresExactSessionAndKeepsModesSeparate() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let item = try XCTUnwrap(AppData.shared.playableCases.first { $0.proVehicle != nil })
        let dealer = try XCTUnwrap(AppData.shared.brands.last)
        let session = item.atDealer(dealer).forSession()
        let store = ProgressStore(defaults: defaults)
        XCTAssertNil(store.startDraft(item: session, replay: false, isPro: false))
        var career = try XCTUnwrap(store.startDraft(item: session, replay: false, isPro: true, dealerFilter: dealer.id))
        career.revealed = Set(session.inspections.prefix(2).map(\.id))
        career.causeID = session.causes.last?.id
        career.repairID = session.repairs.last?.id
        career.bay = .cockpit
        career.toolID = session.tools.first?.id
        career.intakeRead = true
        store.saveDraft(career)
        XCTAssertNil(store.startDraft(item: session, replay: false, isPro: true))
        let practice = try XCTUnwrap(store.startDraft(item: session, replay: true, isPro: true,
                                                        dealerFilter: dealer.id, specialtyFilter: item.specialty,
                                                        search: "test", replayed: ["previous"]))
        let restored = ProgressStore(defaults: defaults)
        let saved = try XCTUnwrap(restored.careerDraft)
        XCTAssertEqual(saved.id, career.id)
        XCTAssertEqual(saved.diagnosticCase, career.diagnosticCase)
        XCTAssertEqual(saved.revealed, career.revealed)
        XCTAssertEqual(saved.causeID, career.causeID)
        XCTAssertEqual(saved.repairID, career.repairID)
        XCTAssertEqual(saved.bay, career.bay)
        XCTAssertEqual(saved.toolID, career.toolID)
        XCTAssertTrue(saved.intakeRead)
        XCTAssertEqual(saved.dealerFilter, dealer.id)
        XCTAssertFalse(saved.canResume(isPro: false, catalog: AppData.shared.playableCases))
        XCTAssertEqual(restored.replayDraft?.id, practice.id)
        XCTAssertEqual(restored.replayDraft?.specialtyFilter, item.specialty)
        XCTAssertEqual(restored.replayDraft?.search, "test")
        XCTAssertEqual(restored.replayDraft?.replayed, ["previous"])
        XCTAssertEqual(restored.points, 0)
        XCTAssertEqual(restored.completedCases, 0)
        restored.discardDraft(saved)
        restored.saveDraft(saved) // stale session callbacks must not recreate discarded saves
        XCTAssertNil(restored.careerDraft)
        XCTAssertNotNil(restored.replayDraft)
        restored.reset()
        XCTAssertNil(ProgressStore(defaults: defaults).replayDraft)
    }

    @MainActor
    func testFinishAutosavedRepairAwardsCreditOnlyOnceAndClearsSavedOrder() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let item = try XCTUnwrap(AppData.shared.playableCases.first { !$0.requiresPro })
        let store = ProgressStore(defaults: defaults)
        var draft = try XCTUnwrap(store.startDraft(item: item.forSession(), replay: false, isPro: false))
        XCTAssertNil(store.finishDraft(draft, isPro: false))
        draft.revealed = Set(item.inspections.filter(\.productive).map(\.id))
        draft.causeID = item.causes.first(where: \.correct)?.id
        draft.repairID = item.repairs.first(where: \.correct)?.id
        store.saveDraft(draft)
        let result = try XCTUnwrap(store.finishDraft(draft, isPro: false))
        XCTAssertEqual(result.score, 100)
        XCTAssertTrue(result.solved)
        XCTAssertEqual(store.completedCases, 1)
        XCTAssertEqual(store.attempts(for: item.id), 1)
        XCTAssertNil(store.careerDraft)
        XCTAssertNil(store.finishDraft(draft, isPro: false))
        let xp = store.points
        // Simulate interruption after recording result but before removing the draft.
        defaults.set(try JSONEncoder().encode(draft), forKey: "progress.careerDraft")
        let restored = ProgressStore(defaults: defaults)
        XCTAssertNil(restored.careerDraft)
        XCTAssertEqual(restored.points, xp)
        XCTAssertEqual(restored.completedCases, 1)
        var practice = try XCTUnwrap(restored.startDraft(item: item, replay: true, isPro: false))
        practice.causeID = draft.causeID
        practice.repairID = draft.repairID
        practice.revealed = draft.revealed
        restored.saveDraft(practice)
        XCTAssertEqual(restored.finishDraft(practice, isPro: false)?.xp, 0)
        XCTAssertEqual(restored.points, xp)
        XCTAssertEqual(restored.completedCases, 1)
        XCTAssertNil(ProgressStore(defaults: defaults).replayDraft)
    }

    func testLockedDifficultyOpensProWithoutDiscardingDraft() {
        for difficulty in Difficulty.allCases {
            if difficulty.isPro {
                XCTAssertEqual(difficulty.selectionAction(hasPro: false, hasUnfinishedRepair: false, hasCases: true), .showPro)
                XCTAssertEqual(difficulty.selectionAction(hasPro: false, hasUnfinishedRepair: true, hasCases: false), .showPro)
            } else {
                XCTAssertEqual(difficulty.selectionAction(hasPro: false, hasUnfinishedRepair: false, hasCases: true), .start)
                XCTAssertEqual(difficulty.selectionAction(hasPro: false, hasUnfinishedRepair: true, hasCases: true), .unavailable)
            }
            XCTAssertEqual(difficulty.selectionAction(hasPro: true, hasUnfinishedRepair: false, hasCases: true), .start)
            XCTAssertEqual(difficulty.selectionAction(hasPro: true, hasUnfinishedRepair: true, hasCases: true), .unavailable)
            XCTAssertEqual(difficulty.selectionAction(hasPro: true, hasUnfinishedRepair: false, hasCases: false), .unavailable)
        }
    }

    private func localStoreKitURL() -> URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("MasterMechanic")
            .appendingPathComponent("MasterMechanic.storekit")
    }
}
