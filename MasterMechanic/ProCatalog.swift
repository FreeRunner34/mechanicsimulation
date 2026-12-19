import Foundation

/// One fault has one ID across all dealerships. Only the vehicle name changes.
struct ProVehicle: Codable, Hashable {
    enum Line: String, Codable { case car, utility, electric }

    let year: Int
    let line: Line
    let trim: String

    func name(at brand: FictionalBrand) -> String {
        let model: String
        switch line {
        case .car: model = brand.car
        case .utility: model = brand.utility
        case .electric: model = brand.electric
        }
        return "\(year) \(brand.shortName) \(model) \(trim)"
    }
}

enum ProCatalog {
    private struct Answer: Decodable {
        let cause: String
        let repair: String
    }

    private struct Order: Decodable {
        let id: String
        let vehicle: ProVehicle
        let mileage: Int
        let complaint: String
        let notes: String
        let inspections: [Inspection]
        let correct: Answer
        let alternatives: [Answer]
        let explanation: String

        func makeCase(_ level: Difficulty, brand: FictionalBrand, tools: [DiagnosticTool]) -> DiagnosticCase {
            func choices(_ prefix: String, _ field: KeyPath<Answer, String>) -> [DiagnosisChoice] {
                ([correct] + alternatives).enumerated().map { index, option in
                    DiagnosisChoice(id: "\(prefix)\(index)", text: option[keyPath: field], correct: index == 0)
                }
            }
            let requiredTools = Set(inspections.map(\.toolID))
            return DiagnosticCase(
                id: "pro-\(id)", difficulty: level, brand: brand.id,
                repairOrder: RepairOrder(vehicle: vehicle.name(at: brand), mileage: mileage,
                                         complaint: complaint, notes: notes),
                tools: tools.filter { requiredTools.contains($0.id) },
                inspections: inspections, causes: choices("c", \.cause), repairs: choices("r", \.repair),
                explanation: explanation, rootCause: correct.cause, correctRepair: correct.repair,
                takeaways: [], proVehicle: vehicle
            )
        }
    }

    static func load(brands: [FictionalBrand], tools: [DiagnosticTool], bundle: Bundle = .main) -> [DiagnosticCase] {
        let decoder = JSONDecoder()
        var catalog: [DiagnosticCase] = []
        for level in Difficulty.allCases {
            let name = String(describing: level)
            do {
                guard let url = bundle.url(forResource: name, withExtension: "json", subdirectory: "Orders") else {
                    throw CocoaError(.fileNoSuchFile)
                }
                let orders = try decoder.decode([Order].self, from: Data(contentsOf: url))
                for (index, order) in orders.enumerated() {
                    catalog.append(order.makeCase(level, brand: brands[index % brands.count], tools: tools))
                }
            } catch {
                assertionFailure("Failed to load Orders/\(name).json: \(error)")
            }
        }
        return catalog
    }
}
