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
            XCTAssertTrue(item.inspections.contains { !$0.productive })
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

    private func localStoreKitURL() -> URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("MasterMechanic")
            .appendingPathComponent("MasterMechanic.storekit")
    }
}
