import Foundation

struct RepairOrder: Hashable, Codable {
    let vehicle: String
    let mileage: Int
    let complaint: String
    let notes: String
}

// MARK: - Specialty progress and repair verification

enum DiagnosticSpecialty: String, CaseIterable, Codable, Identifiable {
    case engineMechanical = "Engine Mechanical"
    case performance = "Engine Performance"
    case drivetrain = "Transmission & Drivetrain"
    case brakes = "Brakes"
    case chassis = "Steering & Suspension"
    case electrical = "Electrical"
    case hvac = "Heating & Air Conditioning"
    case network = "Network & Modules"
    case hybrid = "Hybrid & EV"
    case body = "Body & Accessories"
    case general = "General Diagnostics"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .engineMechanical: "engine.combustion"
        case .performance: "gauge.with.dots.needle.33percent"
        case .drivetrain: "gearshape.2"
        case .brakes: "circle.dashed"
        case .chassis: "steeringwheel"
        case .electrical: "bolt"
        case .hvac: "fan"
        case .network: "point.3.connected.trianglepath.dotted"
        case .hybrid: "ev.charger"
        case .body: "car.side"
        case .general: "wrench.and.screwdriver"
        }
    }

    // The Pro cases are curated by stable repair ID. The fallback below covers legacy cases.
    private static let curated: [String: DiagnosticSpecialty] = {
        let groups: [(DiagnosticSpecialty, String)] = [
        (.body, """
        window-motor lumbar-air wiper-park door-latch-input mirror-heat seat-memory horn-coil audio-speaker
        sunroof-learn washer-level park-aid glove-light washer-pump wiper-high fold-mirror window-spool
        power-slide seat-height nozzle-heater audio-antenna display-backlight usb-charge park-sound
        wiper-edge short-blade washer-hose washer-jet mirror-glass door-seal door-drains roof-drain
        trunk-gasket hood-rattle door-check plate-rattle window-channel undertray door-handle belt-return
        seat-track glove-damper radio-mast visor-hinge wiper-spline washer-grommet washer-freeze arm-spring
        windshield-star camera-film roof-strip antenna-seal door-membrane hinge-pin door-striker
        lift-support cargo-latch hood-release fuel-popper mirror-base window-clamp weather-belt roof-screen
        body-plug cowl-drain seatback-latch seat-cable belt-fray headrest pedal-mat cavity-foam
        bass-feedback mirror-whistle roof-drum trunk-siphon shade-current seat-pad-break rain-optical-pad
        mirror-heater-pcb seat-memory-switch window-hall-magnet keyless-antenna visor-microphone
        radio-noise-usb trunk-touch-pad seat-massage headrest-limit door-handle-wake kick-lift running-board
        sliding-door liftgate-spindle power-tailgate-glass cinch-latch fold-seat wash-reed auto-dim
        wireless-pad audio-thermal speaker-woofer lcd-ribbon radio-antenna radio-knob camera-shutter
        garage-remote nav-card
        """),
        (.hvac, """
        blower-resistor cabin-aspirator blend-gear ambient-probe evap-sensor condenser-pin clutch-coil
        heater-valve mode-cable blower-wheel climate-panel sun-probe coolant-circulator evaporator-mat
        expansion-bulb vent-vac seat-cooling humidity-bus blower-alias cabin-filter evaporator-drain
        blower-leaves vent-vacuum heater-clock soak-load condensing-load bleed-orifice air-recycle
        blower-heat-sink compressor-gap pressure-switch-fretting heat-pump-defrost heater-restriction
        compressor-stroke dryer-desiccant evaporator-seal duct-separation reversing-valve heat-recovery
        """),
        (.engineMechanical, """
        coolant-sender fan-relay pressure-cap idler-bearing oil-pressure-input oil-level coolant-float
        oil-temperature drain-washer coolant-hose belt-ribs exhaust-hanger oil-cap oil-overfill
        filter-gasket valve-seep coolant-mix radiator-seam fan-shroud cover-buzz engine-mount exhaust-shield
        dip-tube decoupler-rattle damper-index starter-ring spring-float guide-seals wrist-pin
        cam-phaser-lock lash-recession oil-stack hose-collapse impeller-slip coolant-return oil-drain
        thrust-face dipstick-rise crankcase-whistle oil-prime balance-marks bent-rod cold-skirt oil-rails
        rocker-axle cam-bearing oil-jet baffle-trap wet-belt drive-hex relief-stop cover-dowel
        valley-gallery fan-fluid liner-pinhole sleeve-seep oil-stage-ground fan-resistance exhaust-seat
        cam-index combustion-seal ring-land cooler-seam
        """),
        (.performance, """
        firing-order throttle-idle mass-air-film map-offset oxygen-heater glow-element diesel-filter-drop
        soot-pressure-hose primer-valve bypass-diaphragm flex-joint intake-air fuel-arm tps-set knock-torque
        power-demand air-pump idle-stepper phase-key cam-slew coil-command coil-dwell injector-clamp
        oxygen-cross boost-volume sync-airgap knock-bracket throttle-tooth diesel-code-map scr-swap
        rail-beat pump-reference pedal-skew fuel-starve wideband-trim air-meter boost-sent pressure-edge
        oxygen-wave evap-polarity air-cleaner muffler-hole spark-gap diesel-water air-box vacuum-elbow
        egr-jacket vane-ring muffler-baffle exhaust-reversion manifold-pool diesel-noise valve-carbon
        intake-bridge metering-drift rail-seat filter-tee regen-ash oxidation-lightoff urea-quality
        scr-mixer exhaust-brake turbine-crack compressor-erosion oil-feed intercooler-core tip-in
        recirc-seal idle-coolant saddle-jet fuel-scale pressure-residual injection-timing intake-housing
        catalyst-storage air-check canister-dust vent-roll purge-check egr-gallery phaser-screen heat-range
        injector-hot-open phaser-current oxygen-feed-crimp pedal-track-wear boost-terminal sender-wiper
        vane-motor-commutator reductant-freeze glow-lin-coupler afterrun-relay nox-can-local
        soot-regeneration-clutch evap-tank-signal flex-fuel-drop runner-feedback secondary-air-power
        purge-wire leak-monitor-water pump-speed egt-coupler water-sensor intake-grid injector-seat
        runner-coupling filter-empty crankcase-regulator egr-pintle substrate-collapse injector-washer
        dpf-port glow-channel nozzle-return doser-crystals wastegate-clip diesel-wax temperature-probe
        boost-solenoid
        """),
        (.brakes, """
        brake-bypass parking-cable yaw-scale vacuum-priority brake-wear shield-rub drum-leak pad-knockback
        hub-lead-flex park-motor-wet yaw-bracket abs-pump-ground brake-fluid-float trailer-brake-gain
        rotor-transfer rear-adjuster caliper-guide vacuum-reserve brake-moisture booster-shell abs-inlet
        caliper-position drum-return brake-load-link brake-shoe-oil brake-reservoir-swelling brake-pedal-rod
        parking-spindle
        """),
        (.chassis, """
        front-toe rim-runout tie-rod-play rear-spring-sag rear-hub-play bar-link alignment-angle-zero
        pressure-id rack-phase air-level-map damper-drive tread-puncture valve-core sidewall-bulge
        tread-depth mud-buildup shock-leak liner-contact spare-hoist lug-seat bead-leak tire-direction
        wheel-cap conicity-pull bush-windup crosswind-steer rack-fusible-link damper-pin-fit
        air-compressor-thermal height-arm steering-telescope tire-receiver eccentric-bushing strut-bearing
        subframe-offset rack-bypass column-cross rack-sleeve pump-aeration steering-relief rack-boot-fluid
        inner-rod-socket steering-angle-stop idler-arm gear-box caster-rod ball-joint-wear strut-rebound
        bar-collar spring-pad air-spring-fold torsion-index leaf-bolt stop-block radius-arm wheel-pilot
        """),
        (.hybrid, """
        charge-port-lock charge-door-cable hybrid-air-door hybrid-mode-switch pilot-diode port-thermal
        cell-sense resolver-quad coolant-routing hybrid-repeat dc-bias hybrid-vector rotor-origin
        regen-voltage battery-rest hybrid-phase oil-fault generator-clamp pack-timing charge-rate ccs-link
        charge-unlock heater-leak ev-ground rear-disconnect interlock-fit chiller-icing motor-temp
        compressor-tone charge-door regen-bias chiller-diversion damper-stop regen-paddle ev-warning-speaker
        charge-schedule-zone hybrid-hood-input hybrid-cooling-tach delayed-charge reduction-rumble
        shutter-link battery-loop-air heater-bank park-release fuel-isolation
        """),
        (.electrical, """
        starter-contacts charging-limit starter-drive starter-brushes starter-shim ignition-start
        starter-relay charge-lead field-brush charge-tension battery-profile lamp-relay lamp-auto
        hazard-switch fog-switch heater-ripple fan-kick ground-loop fog-feedback fan-fuse-link sleep-contact
        sensor-shield relay-chatter battery-sync radio-gain low-beam hazy-lenses turn-socket headlamp-aim
        rear-grid fob-cell outlet-obstruction lamp-cap brake-lens marker-bulb fog-bracket battery-retainer
        rear-grid-tab convenience-lamp license-led cornering-led matrix-lamp cargo-lamp headlight-stalk
        tail-light-earth
        """),
        (.drivetrain, """
        clutch-slave gear-cable axle-vent reverse-plunger lock-clutch shift-dither clutch-fill speed-pattern
        axle-bind cv-boot bellhousing-knock rolling-circumference inner-tripod shaft-phase pinion-depth
        stator-overrun apply-seal cooler-bypass brake-blend selector-ejection clutch-creep reverse-pump
        bypass-disc converter-brake-input selector-can-stub shift-solenoid-insulator transfer-encoder
        trans-temp-connector clutch-motor-carbon reverse-lock tow-selector awd-current short-axle prop-angle
        friction-modifier clutch-drag dual-mass reverse-servo aerated-fluid cooler-crossflow second-synchro
        clutch-fork clutch-oil pressure-plate countershaft kickdown-band shift-accumulator governor
        dual-clutch trans-park cv-outer carrier-rubber joint-brinelling slip-yoke transfer-chain freewheel
        front-ratio cross-pin pinion-flange driveshaft-weight
        """),
        (.network, """
        missing-end telematics-stub radar-bus-bias mirror-lin wiper-identity time-sync reverse-stream
        parking-radar wake-clock gateway-rate fd-rating pair-polarity thermistor-end split-cap common-core
        gateway-clock star-port door-baud sunroof-rise link-master audio-slot optic-direction
        media-attenuation modem-wake rear-zone camera-clock seat-id vent-lin-slave tow-module-wake
        audio-ring-bend lamp-moisture-lin cluster-reset-ground door-address-collision lamp-load-coding
        """),
        (.general, """
        scan-clamp winter-split sensor-offset load-shed baro-collision ecm-noise
        """)
        ]
        var result: [String: DiagnosticSpecialty] = [:]
        for (specialty, ids) in groups {
            for id in ids.split(whereSeparator: { $0.isWhitespace }) {
                result["pro-" + String(id)] = specialty
            }
        }
        return result
    }()

    static func classify(_ item: DiagnosticCase) -> Self {
        if let assigned = curated[item.id] { return assigned }
        let subject = item.rootCause.lowercased()
        let context = (item.repairOrder.complaint + " " + item.repairOrder.notes).lowercased()
        let rules: [(Self, String)] = [
            (.hybrid, "traction battery|high.voltage|inverter|charge.port|onboard charger|electric drive|hybrid|battery pack|resolver|ccs|interlock|dc.dc|regenerative"),
            (.network, "\\bcan\\b|\\blin\\b|ethernet|network|gateway|transceiver|communication bus|optical ring|clock sync|bus termination"),
            (.brakes, "brake|caliper|brake rotor|drum shoe|wheel cylinder|abs |pad knockback|parking spindle"),
            (.hvac, "refrigerant|evaporator|condenser|climate|cabin heat|blower|blend door|heater core|air conditioning|compressor clutch|heat pump"),
            (.drivetrain, "transmission|gearbox|synchronizer|torque converter|clutch|driveshaft|propeller shaft|differential|transfer case|pinion|axle|universal joint|cv joint|flexplate"),
            (.chassis, "steering|suspension|tie rod|wheel bearing|wheel hub|shock absorber|strut|alignment|\\btire\\b|\\btyre\\b|shock damper|coil spring|leaf spring|ball joint|toe link|steering rack|yaw sensor|sway bar"),
            (.engineMechanical, "head gasket|piston|connecting rod|rod bearing|valve spring|camshaft|crankshaft|timing chain|timing belt|valve stem|valve seat|oil pressure|oil pump|engine mount|coolant|radiator|water pump|cylinder compression|exhaust valve"),
            (.performance, "fuel|injector|ignition|spark plug|misfire|boost|turbo|throttle|intake|airflow|oxygen sensor|egr|evap|catalyst|particulate|glow plug|nox|reductant|air injection|combustion|engine performance"),
            (.body, "door|window|wiper|washer|seat|mirror|roof|liftgate|tailgate|trunk|latch|trim|radio|audio|speaker|antenna|visor|cargo|fob"),
            (.electrical, "voltage|resistance|ground|battery|relay|fuse|circuit|wiring|connector|terminal|winding|alternator|starter|lamp|bulb|sensor|switch|electrical|power supply|controller|module")
        ]
        func match(_ text: String) -> Self? {
            rules.first { text.range(of: $0.1, options: .regularExpression) != nil }?.0
        }
        return match(subject) ?? match(item.correctRepair.lowercased()) ?? match(context) ?? .general
    }
}

struct SpecialtyRecord: Codable, Equatable {
    var attempts = 0
    var solved = 0
    var scoreTotal = 0
    var masteredRepairs: Set<String> = []
    var averageScore: Int? { attempts == 0 ? nil : Int((Double(scoreTotal) / Double(attempts)).rounded()) }
    var accuracy: Int? { attempts == 0 ? nil : Int((100 * Double(solved) / Double(attempts)).rounded()) }
    var certified: Bool { masteredRepairs.count >= 5 }

    mutating func add(score: Int, solved: Bool, rotationID: String) {
        attempts += 1
        scoreTotal += max(0, min(100, score))
        if solved {
            self.solved += 1
            if score >= 85 { masteredRepairs.insert(rotationID) }
        }
    }
}

struct RepairOrderIntake {
    let priorService: String
    let advisorNotes: String
    let intakeCodes: [String]

    init(order: RepairOrder) {
        // Only intake information is used; hidden evidence is never exposed here.
        let pieces = order.notes.components(separatedBy: ". ").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let servicePattern = "replac|repair|servic|install|changed|fitted|recently|previous|last month|last week|tune.up|overhaul"
        let prior = pieces.filter { $0.range(of: servicePattern, options: [.regularExpression, .caseInsensitive]) != nil }
        let other = pieces.filter { !prior.contains($0) }
        priorService = prior.isEmpty ? "No previous work documented at intake." : prior.joined(separator: ". ")
        advisorNotes = other.isEmpty ? "No additional intake observations documented." : other.joined(separator: ". ")
        let intake = order.complaint + " " + order.notes
        if let regex = try? NSRegularExpression(pattern: "\\b[PCBU][0-9A-F]{4}\\b", options: .caseInsensitive) {
            let matches = regex.matches(in: intake, range: NSRange(intake.startIndex..., in: intake))
            intakeCodes = Array(Set(matches.compactMap { Range($0.range, in: intake).map { String(intake[$0]).uppercased() } })).sorted()
        } else { intakeCodes = [] }
    }
}

struct RepairVerificationPlan {
    struct Step: Identifiable {
        let id: String
        let title: String
        let instruction: String
        let outcome: String
    }
    let steps: [Step]

    init(item: DiagnosticCase, solved: Bool) {
        let evidence = item.inspections.filter(\.productive).sorted { $0.id < $1.id }.first
        var result: [Step] = []
        if !RepairOrderIntake(order: item.repairOrder).intakeCodes.isEmpty {
            result.append(.init(id: "fault-memory", title: "Simulated fault memory",
                                instruction: "Clear the recorded fault memory and recheck the original concern.",
                                outcome: solved ? "Original simulated fault does not return after confirmation." : "Original simulated fault remains or returns."))
        }
        result.append(.init(id: "repeat", title: evidence.map { "Repeat: \($0.label)" } ?? "Repeat diagnostic test",
                            instruction: evidence.map { "Before repair: \($0.finding)" } ?? "Repeat the original simulated inspection.",
                            outcome: solved ? "After repair: the fault-related abnormality is no longer present in this simulation." : "After repair: the fault-related abnormality remains in this simulation."))
        result.append(.init(id: "complaint", title: "Confirm customer concern", instruction: item.repairOrder.complaint,
                            outcome: solved ? "The original concern is resolved in this simulated case." : "The original concern is still present in this simulated case."))
        steps = result
    }
}

extension DiagnosticCase {
    var specialty: DiagnosticSpecialty { DiagnosticSpecialty.classify(self) }
}

enum DifficultySelectionAction: Equatable {
    case showPro, start, unavailable
}

enum Difficulty: String, CaseIterable, Identifiable, Codable {
    case entry = "Entry Level"
    case apprentice = "Apprentice"
    case technician = "Technician"
    case senior = "Senior Specialist"
    case master = "Master Technician"
    case diagnostic = "Diagnostic Specialist"

    var id: String { rawValue }
    var isPro: Bool { self != .entry && self != .apprentice }

    func selectionAction(hasPro: Bool, hasUnfinishedRepair: Bool, hasCases: Bool) -> DifficultySelectionAction {
        if isPro && !hasPro { return .showPro }
        return hasCases && !hasUnfinishedRepair ? .start : .unavailable
    }
    var minimumNonProductiveTests: Int {
        switch self {
        case .entry, .apprentice: 2
        case .technician, .senior: 3
        case .master: 4
        case .diagnostic: 5
        }
    }
    var shortLabel: String {
        switch self {
        case .entry: return "ENTRY"
        case .apprentice: return "APPRENTICE"
        case .technician: return "TECH"
        case .senior: return "SENIOR"
        case .master: return "MASTER"
        case .diagnostic: return "DIAGNOSTIC"
        }
    }
}

enum BayView: String, CaseIterable, Identifiable, Codable {
    case underHood = "Under Hood"
    case underCar = "Under Vehicle"
    case cockpit = "Driver Seat"
    case exterior = "Exterior"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .underHood: return "engine.combustion"
        case .underCar: return "wrench.and.screwdriver.fill"
        case .cockpit: return "steeringwheel"
        case .exterior: return "car.side.fill"
        }
    }
}

struct DiagnosticTool: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let symbol: String
    let hint: String
}

// Optional instrument data. Older cases remain decodable without this field.
struct InteractiveDiagnostic: Hashable, Codable {
    enum Kind: String, Hashable, Codable {
        case meter, scan, scope
        var title: String {
            switch self {
            case .meter: "Digital Multimeter"
            case .scan: "Scan Tool"
            case .scope: "Oscilloscope"
            }
        }
        var symbol: String {
            switch self {
            case .meter: "gauge.with.dots.needle.33percent"
            case .scan: "waveform.path.ecg.rectangle"
            case .scope: "waveform.path.ecg"
            }
        }
        var toolID: String {
            switch self {
            case .meter: "multimeter"
            case .scan: "scan_tool"
            case .scope: "scope"
            }
        }
    }
    struct Reading: Hashable, Codable {
        let label: String
        let value: String
        let reference: String
        // Normalized illustrative waveform, not an OEM waveform or physical measurement.
        let samples: [Double]?
    }
    let kind: Kind
    let readings: [Reading]
}

struct InteractiveCapture {
    private(set) var captured: Set<Int> = []

    mutating func record(index: Int, in instrument: InteractiveDiagnostic) {
        guard instrument.readings.indices.contains(index) else { return }
        captured.insert(index)
    }

    func isComplete(for instrument: InteractiveDiagnostic) -> Bool {
        !instrument.readings.isEmpty && instrument.readings.indices.allSatisfy { captured.contains($0) }
    }
}

struct Inspection: Identifiable, Hashable, Codable {
    let id: String
    let view: BayView
    let label: String
    let toolID: String
    let productive: Bool
    let finding: String
    var interactive: InteractiveDiagnostic? = nil
}

// MARK: - Fictional electrical schematics

struct WiringLab {
    enum Mode: String, CaseIterable, Identifiable {
        case voltage = "Voltage", drop = "Voltage drop", resistance = "Resistance"
        var id: String { rawValue }
    }

    struct Node: Identifiable {
        let id: Int
        let label: String
        let x: Double
        let y: Double
    }

    struct Edge: Identifiable {
        let id: Int
        let from: Int
        let to: Int
        let label: String
    }

    struct Reading: Identifiable {
        let id: Int
        let condition: String
        let mode: Mode
        let red: Int
        let black: Int
        let value: String
    }

    let title: String
    let note: String
    let nodes: [Node]
    let edges: [Edge]
    let readings: [Reading]

    var conditions: [String] {
        readings.reduce(into: [String]()) { result, reading in
            if !result.contains(reading.condition) { result.append(reading.condition) }
        }
    }

    func reading(condition: String, mode: Mode, red: Int?, black: Int?) -> Reading? {
        guard let red, let black, red != black else { return nil }
        return readings.first {
            $0.condition == condition && $0.mode == mode &&
            (($0.red == red && $0.black == black) ||
             (mode == .resistance && $0.red == black && $0.black == red))
        }
    }

    func nodeLabel(_ id: Int) -> String {
        nodes.first { $0.id == id }?.label ?? "Test point"
    }
}

struct WiringCapture {
    private(set) var recorded: Set<Int> = []

    mutating func record(in lab: WiringLab, condition: String, mode: WiringLab.Mode, red: Int?, black: Int?) {
        guard let reading = lab.reading(condition: condition, mode: mode, red: red, black: black) else { return }
        recorded.insert(reading.id)
    }

    func isComplete(in lab: WiringLab) -> Bool {
        !lab.readings.isEmpty && lab.readings.allSatisfy { recorded.contains($0.id) }
    }
}

enum WiringLabCatalog {
    typealias Spec = (condition: String, mode: WiringLab.Mode, red: Int, black: Int, value: String)

    private static func readings(_ specs: [Spec]) -> [WiringLab.Reading] {
        specs.enumerated().map { index, spec in
            .init(id: index, condition: spec.condition, mode: spec.mode,
                  red: spec.red, black: spec.black, value: spec.value)
        }
    }

    // An isolated two-terminal component. The labelled edge represents a component,
    // not a direct conductor. The recorded resistance is never measured on a powered circuit.
    private static func pair(_ title: String, _ a: String, _ b: String, _ component: String, _ specs: [Spec]) -> WiringLab {
        .init(title: title, note: specs.allSatisfy { $0.mode == .resistance } ? "Isolated circuit • power OFF in every condition" : "Powered simulated circuit • select operating condition",
              nodes: [.init(id: 0, label: a, x: 0.19, y: 0.52), .init(id: 1, label: b, x: 0.81, y: 0.52)],
              edges: [.init(id: 0, from: 0, to: 1, label: component)], readings: readings(specs))
    }

    // Simplified supply path: source, upstream test point, downstream point, return.
    private static func series(_ title: String, _ source: String, _ before: String, _ after: String,
                               _ link: String, _ load: String, _ specs: [Spec]) -> WiringLab {
        .init(title: title, note: "Powered simulated circuit • select the recorded operating condition",
              nodes: [.init(id: 0, label: source, x: 0.18, y: 0.22),
                      .init(id: 1, label: before, x: 0.18, y: 0.69),
                      .init(id: 2, label: after, x: 0.82, y: 0.69),
                      .init(id: 3, label: "Return / ground", x: 0.82, y: 0.22)],
              edges: [.init(id: 0, from: 0, to: 1, label: "Feed"),
                      .init(id: 1, from: 1, to: 2, label: link),
                      .init(id: 2, from: 2, to: 3, label: load)], readings: readings(specs))
    }

    private static func reference(_ title: String, _ a: String, _ b: String, _ link: String,
                                  _ reference: String, _ specs: [Spec]) -> WiringLab {
        .init(title: title, note: "Signal / reference test points • simulated breakout diagram",
              nodes: [.init(id: 0, label: a, x: 0.18, y: 0.28),
                      .init(id: 1, label: b, x: 0.82, y: 0.28),
                      .init(id: 2, label: reference, x: 0.50, y: 0.78)],
              edges: link.contains("separate") ? [] : [.init(id: 0, from: 0, to: 1, label: link)],
              readings: readings(specs))
    }

    // Keys are stable repair-order and inspection identifiers, independent of dealer.
    static let labs: [String: WiringLab] = [
        "pro-temperature-probe/3": pair("Exhaust temperature sensor", "Probe pin A", "Probe pin B", "Thermistor", [
            ("Observed • 19 °C", .resistance, 0, 1, "325 Ω"),
            ("Specified • 19 °C", .resistance, 0, 1, "108 ± 4 Ω")
        ]),
        "pro-glow-channel/2": pair("Glow plug comparison", "Plug terminal", "Plug body", "Glow element", [
            ("Cylinder 1", .resistance, 0, 1, "0.7 Ω"),
            ("Cylinder 4", .resistance, 0, 1, "0.7 Ω")
        ]),
        "pro-injector-hot-open/4": pair("Injector winding", "Injector pin 1", "Injector pin 2", "Coil", [
            ("Cylinder 2 • cold", .resistance, 0, 1, "13 Ω"),
            ("Cylinder 2 • hot", .resistance, 0, 1, "OL"),
            ("Other cylinders • hot", .resistance, 0, 1, "≈15 Ω")
        ]),
        "pro-phaser-current/3": pair("Cam oil control valve", "Valve pin A", "Valve pin B", "Solenoid winding", [
            ("Exhaust • cold", .resistance, 0, 1, "8 Ω"),
            ("Exhaust • hot", .resistance, 0, 1, "1.2 Ω"),
            ("Intake • hot", .resistance, 0, 1, "9 Ω")
        ]),
        "pro-oxygen-feed-crimp/3": series("Rear oxygen sensor heater feed", "Battery feed", "Splice input", "Splice output", "Harness splice", "Heater load", [
            ("Dry • loaded", .drop, 1, 2, "0.1 V"),
            ("Wet • loaded", .drop, 1, 2, "8.4 V")
        ]),
        "pro-boost-terminal/2": reference("Boost sensor signal", "Sensor side", "Harness side", "Mated terminal", "Signal return", [
            ("Connector movement", .voltage, 0, 2, "1.6 V"),
            ("Connector movement", .voltage, 1, 2, "0 V")
        ]),
        "pro-reductant-freeze/4": pair("Tank heater element", "Heater pin A", "Heater pin B", "Heater mat", [
            ("Below freezing", .resistance, 0, 1, "OL"),
            ("Warmed in shop", .resistance, 0, 1, "2.8 Ω")
        ]),
        "pro-afterrun-relay/4": series("After-run pump relay", "Battery feed", "Input blade", "Output blade", "Relay contact", "Pump", [
            ("Relay cool • loaded", .drop, 1, 2, "0.08 V"),
            ("Relay hot • loaded", .drop, 1, 2, "12.4 V")
        ]),
        "pro-shift-solenoid-insulator/3": pair("Transmission harness isolation", "Control wire B", "Transmission case", "Insulation path", [
            ("Harness cold", .resistance, 0, 1, "OL"),
            ("Harness hot", .resistance, 0, 1, "2 Ω")
        ]),
        "pro-hub-lead-flex/4": pair("Wheel sensor return extension", "Harness end", "Sensor end", "Return conductor", [
            ("Loop relaxed", .resistance, 0, 1, "0.3 Ω"),
            ("Loop flexed", .resistance, 0, 1, "OL")
        ]),
        "pro-rack-fusible-link/3": series("Electric steering feed", "Battery positive", "Fuse input", "Fuse output", "Fusible strip", "Steering load", [
            ("Assist requested", .voltage, 0, 3, "13.6 V"),
            ("Assist requested", .drop, 1, 2, "6.4 V")
        ]),
        "pro-rear-grid-tab/2": reference("Rear window heater feed", "Supply tab", "Printed bus", "Tab connection", "Window return", [
            ("Hatch movement", .voltage, 0, 2, "13.7 V"),
            ("Hatch movement", .voltage, 1, 2, "0.1 V")
        ]),
        "pro-seat-pad-break/3": pair("Seat heater mat", "Mat pin A", "Mat pin B", "Heating element", [
            ("Bolster unloaded", .resistance, 0, 1, "2.4 Ω"),
            ("Bolster loaded", .resistance, 0, 1, "OL")
        ]),
        "pro-park-motor-wet/4": pair("Parking motor insulation", "Motor terminal", "Motor housing", "Insulation path", [
            ("Wet • disconnected", .resistance, 0, 1, "35 Ω"),
            ("Dry • disconnected", .resistance, 0, 1, ">10 MΩ")
        ]),
        "pro-evap-tank-signal/3": reference("Tank pressure sensor fixture", "5 V reference", "Sensor output", "Sensor electronics", "Sensor return", [
            ("Cold • zero gauge pressure", .voltage, 0, 2, "5 V"),
            ("Cold • zero gauge pressure", .voltage, 1, 2, "1.1 V"),
            ("Warm • zero gauge pressure", .voltage, 1, 2, "2.5 V")
        ]),
        "pro-missing-end/3": pair("CAN termination comparison", "CAN-H", "CAN-L", "Equivalent termination", [
            ("Network sleeping", .resistance, 0, 1, "120 Ω"),
            ("Specified network", .resistance, 0, 1, "60 Ω")
        ]),
        "pro-ground-loop/3": pair("Amplifier ground path", "Amplifier ground", "Chassis ground", "Earth connection", [
            ("Bass peak • powered", .drop, 0, 1, "2.2 V")
        ]),
        "pro-sleep-contact/3": pair("Tailgate latch resistor ladder", "Latch pin A", "Latch pin B", "Resistor ladder", [
            ("Detached latch • closed", .resistance, 0, 1, "4.7 kΩ"),
            ("Specified closed latch", .resistance, 0, 1, "1 kΩ")
        ]),
        "pro-relay-chatter/3": series("Ignition relay socket", "Relay supply", "Output blade", "Connector crimp", "Socket contact", "Downstream load", [
            ("Preheat current", .drop, 1, 2, "5.7 V")
        ]),
        "pro-thermistor-end/3": pair("Network termination isolation", "Bus high", "Bus low", "Equivalent termination", [
            ("Unpowered • display fitted", .resistance, 0, 1, "40 Ω"),
            ("Unpowered • display removed", .resistance, 0, 1, "60 Ω")
        ]),
        "pro-baro-collision/1": reference("Sensor supply rails", "3.3 V rail", "5 V rail", "Harness supplies (separate)", "Controller ground", [
            ("Fault present", .voltage, 0, 2, "4.1 V"),
            ("Fault present", .voltage, 1, 2, "4.1 V")
        ]),
        "diagnostic-5v/d4": reference("Shared sensor reference", "5 V reference", "Affected branch", "Shared feed", "Controller ground", [
            ("Stationary reference", .voltage, 0, 2, "5.01 V"),
            ("Branch stressed", .voltage, 0, 2, "0.4 V")
        ])
    ]

    static func lab(caseID: String, inspection: Inspection) -> WiringLab? {
        guard inspection.toolID == "multimeter" else { return nil }
        return labs["\(caseID)/\(inspection.id)"]
    }
}

struct DiagnosisChoice: Identifiable, Hashable, Codable {
    let id: String
    let text: String
    let correct: Bool
}

struct DiagnosticCase: Identifiable, Hashable, Codable {
    let id: String
    let difficulty: Difficulty
    var brand: String?
    var repairOrder: RepairOrder
    var tools: [DiagnosticTool]
    var inspections: [Inspection]
    var causes: [DiagnosisChoice]
    var repairs: [DiagnosisChoice]
    let explanation: String
    let rootCause: String
    let correctRepair: String
    let takeaways: [String]
    var familyID: String? = nil
    var proVehicle: ProVehicle? = nil

    var rotationID: String { familyID ?? id }
    var requiresPro: Bool { difficulty.isPro || proVehicle != nil }

    func forSession() -> DiagnosticCase {
        var copy = self
        copy.causes.shuffle()
        copy.repairs.shuffle()
        copy.inspections.shuffle()
        return copy
    }

    // Original orders use a mix of old templates. Give them additional low-value
    // checks without altering their original fault, productive evidence or ID.
    func withLegacyDiagnosticDiversion(availableTools: [DiagnosticTool]) -> DiagnosticCase {
        var copy = self
        let needed = max(0, difficulty.minimumNonProductiveTests - inspections.filter { !$0.productive }.count)
        guard needed > 0 else { return copy }
        let subject = ([repairOrder.complaint, repairOrder.notes, rootCause, correctRepair]
                       + causes.map(\.text) + repairs.map(\.text)
                       + inspections.flatMap { [$0.label, $0.finding] }).joined(separator: " ")
        struct Candidate {
            let key: String
            let view: BayView
            let label: String
            let tool: String
            let finding: String
            let excluded: String
        }
        let options: [Candidate] = [
            .init(key: "monitor", view: .cockpit, label: "Other monitor status", tool: "scan_tool", finding: "Monitors outside the affected system add no new fault data.", excluded: "monitor|readiness|pending fault"),
            .init(key: "snapshot", view: .cockpit, label: "Stationary data snapshot", tool: "scan_tool", finding: "A stationary snapshot adds nothing to the observations already recorded.", excluded: "stationary|snapshot|at rest|parked"),
            .init(key: "freeze", view: .cockpit, label: "Earlier event review", tool: "scan_tool", finding: "Earlier event information does not add another symptom-specific clue.", excluded: "event|history|freeze.frame|stored"),
            .init(key: "temp", view: .cockpit, label: "Ambient reading comparison", tool: "scan_tool", finding: "Ambient reading agrees with shop temperature.", excluded: "ambient|temperature|cool|hot|cold|heat|therm"),
            .init(key: "cover", view: .underHood, label: "Fuse enclosure inspection", tool: "flashlight", finding: "Enclosure is secure and dry; this does not test circuit operation.", excluded: "fuse|relay|moisture|water|rain|enclosure"),
            .init(key: "loom", view: .underHood, label: "Adjacent harness supports", tool: "flashlight", finding: "Visible outer supports in an unaffected area are secure.", excluded: "harness|wire|connector|chaf|rub|bracket"),
            .init(key: "mount", view: .underCar, label: "Mount visual check", tool: "flashlight", finding: "Accessible mounts show no obvious separation at rest.", excluded: "mount|vibrat|rattle|noise|knock|shudder|clunk|movement"),
            .init(key: "shield", view: .underCar, label: "Underbody shield survey", tool: "flashlight", finding: "Adjacent shield is seated without loose fasteners.", excluded: "shield|undertray|contact|noise|rattle|vibrat"),
            .init(key: "belt", view: .underHood, label: "Belt surface survey", tool: "flashlight", finding: "Visible belt surface has no obvious cracking.", excluded: "belt|alternat|pulley|starter|charge|hybrid|electric|compressor"),
            .init(key: "lamp", view: .exterior, label: "Exterior marker lamp check", tool: "flashlight", finding: "Marker lamps illuminate normally.", excluded: "lamp|light|bulb|voltage|battery"),
            .init(key: "filter", view: .cockpit, label: "Cabin filter survey", tool: "flashlight", finding: "The filter is visibly clear of debris.", excluded: "filter|blower|cabin|airflow|hvac|climate"),
            .init(key: "trim", view: .cockpit, label: "Control panel trim", tool: "flashlight", finding: "The panel bezel is seated normally.", excluded: "panel|dash|trim|rattle|noise|switch"),
            .init(key: "profile", view: .cockpit, label: "Vehicle profile confirmation", tool: "scan_tool", finding: "The vehicle selection matches the repair order but supplies no new fault information.", excluded: "profile|coding|vin|software|program|calibration"),
            .init(key: "sill", view: .exterior, label: "Door sill trim survey", tool: "flashlight", finding: "The sill trim is firmly seated.", excluded: "door|trim|sill|body|rattle|noise"),
            .init(key: "visor", view: .cockpit, label: "Visor retention check", tool: "flashlight", finding: "The visor stays secured in its normal stowed position.", excluded: "visor|interior|rattle|noise"),
            .init(key: "rearview", view: .cockpit, label: "Rearview mirror mounting", tool: "flashlight", finding: "The interior mirror mount is secure.", excluded: "mirror|noise|rattle|vibrat|camera"),
            .init(key: "grille", view: .exterior, label: "Grille retention survey", tool: "flashlight", finding: "Visible grille fasteners are seated.", excluded: "grille|cooling|radiator|rattle|noise"),
            .init(key: "seat", view: .cockpit, label: "Seat adjustment check", tool: "flashlight", finding: "Front seat adjustment operates normally.", excluded: "seat|headrest|occupant|restraint")
        ]
        let salt = id.utf8.reduce(0) { ($0 + Int($1)) % options.count }
        let rotated = Array(options[salt...]) + Array(options[..<salt])
        let eligible = rotated.filter { candidate in
            subject.range(of: candidate.excluded, options: [.regularExpression, .caseInsensitive]) == nil
            && !inspections.contains { $0.label.caseInsensitiveCompare(candidate.label) == .orderedSame }
        }
        for candidate in eligible.prefix(needed) {
            guard let tool = availableTools.first(where: { $0.id == candidate.tool }) else { continue }
            copy.inspections.append(.init(id: "legacy-extra-\(candidate.key)", view: candidate.view,
                                          label: candidate.label, toolID: tool.id,
                                          productive: false, finding: candidate.finding))
            if !copy.tools.contains(where: { $0.id == tool.id }) { copy.tools.append(tool) }
        }
        return copy
    }

    func atDealer(_ dealer: FictionalBrand) -> DiagnosticCase {
        var copy = self
        let order = repairOrder
        // The free Apprentice catalog has no native orders at two dealers.
        let fallback = ProVehicle(year: Int(order.vehicle.prefix(4)) ?? 2020, line: .car,
                                  trim: id == "apprentice-hybrid-fan" ? "Hybrid" : "LX")
        copy.brand = dealer.id
        copy.repairOrder = RepairOrder(vehicle: (proVehicle ?? fallback).name(at: dealer),
                                       mileage: order.mileage, complaint: order.complaint, notes: order.notes)
        return copy
    }
}

// One saved unfinished order per mode. A snapshot preserves the exact
// shuffled choice/inspection order and the dealer-localized vehicle.
struct RepairDraft: Identifiable, Codable, Equatable {
    let id: UUID
    let diagnosticCase: DiagnosticCase
    let isReplay: Bool
    let dealerFilter: String?
    let specialtyFilter: DiagnosticSpecialty?
    let search: String
    let replayed: [String]
    var bay: BayView
    var toolID: String?
    var revealed: Set<String> = []
    var causeID: String?
    var repairID: String?
    var intakeRead = false
    var savedAt = Date()

    init(item: DiagnosticCase, replay: Bool, dealerFilter: String? = nil,
         specialtyFilter: DiagnosticSpecialty? = nil, search: String = "", replayed: [String] = []) {
        id = UUID()
        diagnosticCase = item
        isReplay = replay
        self.dealerFilter = dealerFilter
        self.specialtyFilter = specialtyFilter
        self.search = search
        self.replayed = replayed
        bay = item.inspections.contains { $0.view == .underHood } ? .underHood : (item.inspections.first?.view ?? .underHood)
    }

    func canResume(isPro: Bool, catalog: [DiagnosticCase]) -> Bool {
        guard let current = catalog.first(where: { $0.id == diagnosticCase.id }) else { return false }
        return isPro || (!current.requiresPro && !diagnosticCase.requiresPro)
    }

    var readyToSubmit: Bool {
        diagnosticCase.causes.contains { $0.id == causeID } &&
        diagnosticCase.repairs.contains { $0.id == repairID }
    }
}

struct ASEChoice: Identifiable, Hashable, Codable {
    let id: String
    let text: String
}

struct ASEQuestion: Identifiable, Hashable, Codable {
    let id: String
    let area: String
    let question: String
    let choices: [ASEChoice]
    let correctID: String
    let explanation: String
}

struct ToolReference: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    let use: String
    let tip: String
}

enum AppConfig {
    static let proProductID = "com.revpointstudios.mastermechanic.pro"
    static let privacyURL = URL(string: "https://github.com/FreeRunner34/mechanicsimulation/blob/main/PRIVACY.md")!
    static let supportURL = URL(string: "https://github.com/FreeRunner34/mechanicsimulation/blob/main/SUPPORT.md")!
    static let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
}

// MARK: - Repair order selection

struct RepairGroup: Identifiable {
    let primary: DiagnosticCase
    var alternates: [DiagnosticCase] = []
    var id: String { primary.rotationID }
}

extension AppData {
    /// Filter first so a matching vehicle can represent its family in a search or dealership.
    func libraryCases(isPro: Bool, dealerBrand: String? = nil, difficulty: Difficulty? = nil,
                      search: String = "", specialty: DiagnosticSpecialty? = nil) -> [RepairGroup] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let dealer = brands.first { $0.id == dealerBrand }
        if dealerBrand != nil && dealer == nil { return [] }
        let needsApprentice = dealer != nil && !playableCases.contains {
            $0.difficulty == .apprentice && !$0.requiresPro && $0.brand == dealerBrand
        }

        var groups = [RepairGroup]()
        var positions = [String: Int]()
        for item in playableCases {
            guard (difficulty == nil || item.difficulty == difficulty), isPro || !item.requiresPro else { continue }
            guard specialty == nil || item.specialty == specialty else { continue }
            var order = item
            if let dealer, item.brand != dealer.id {
                // Keep the free Apprentice fallback for dealers with no original case.
                let fallback = needsApprentice && item.difficulty == .apprentice && !item.requiresPro && item.familyID == nil
                guard item.proVehicle != nil || fallback else { continue }
                order = item.atDealer(dealer)
            }
            if !query.isEmpty {
                guard order.repairOrder.vehicle.localizedCaseInsensitiveContains(query)
                    || order.repairOrder.complaint.localizedCaseInsensitiveContains(query)
                    || order.brand?.localizedCaseInsensitiveContains(query) == true else { continue }
            }
            if let index = positions[order.rotationID] {
                groups[index].alternates.append(order)
            } else {
                positions[order.rotationID] = groups.count
                groups.append(RepairGroup(primary: order))
            }
        }
        return groups
    }

    func rotation(isPro: Bool, dealerBrand: String? = nil, difficulty: Difficulty? = nil) -> [DiagnosticCase] {
        libraryCases(isPro: isPro, dealerBrand: dealerBrand, difficulty: difficulty).map(\.primary)
    }

    func nextCase(difficulty: Difficulty, isPro: Bool, dealerBrand: String? = nil,
                  played: [String] = [], lastID: String? = nil) -> DiagnosticCase? {
        let pool = rotation(isPro: isPro, dealerBrand: dealerBrand, difficulty: difficulty)
        return Self.draw(from: pool, played: played, lastID: lastID)
    }

    /// Both career and sequential replays exhaust the selected pool before repeating.
    static func draw(from pool: [DiagnosticCase], played: [String], lastID: String?) -> DiagnosticCase? {
        let seen = Set(played)
        let fresh = pool.filter { !seen.contains($0.rotationID) }
        if !fresh.isEmpty {
            let other = fresh.filter { $0.rotationID != lastID }
            return (other.isEmpty ? fresh : other).randomElement()?.forSession()
        }
        let byID = Dictionary(uniqueKeysWithValues: pool.map { ($0.rotationID, $0) })
        return played.lazy.compactMap { byID[$0] }.first?.forSession()
    }

    static func additionalCases(using tools: [DiagnosticTool]) -> [DiagnosticCase] {
        func tool(_ id: String) -> DiagnosticTool { tools.first { $0.id == id }! }
        func inspection(_ id: String, _ view: BayView, _ label: String, _ toolID: String, _ productive: Bool, _ finding: String) -> Inspection {
            .init(id: id, view: view, label: label, toolID: toolID, productive: productive, finding: finding)
        }
        func choice(_ id: String, _ text: String, _ correct: Bool = false) -> DiagnosisChoice {
            .init(id: id, text: text, correct: correct)
        }

        return [
            // ENTRY LEVEL
            .init(
                id: "entry-evap-canister",
                difficulty: .entry,
                brand: "Stellar Motors Corp",
                repairOrder: .init(vehicle: "2019 SMC Voyager LX", mileage: 82450, complaint: "Check-engine light is on and there is a strong raw-fuel smell near the rear of the vehicle.", notes: "Fuel cap is tight. No liquid fuel leak is visible."),
                tools: [tool("scan_tool"), tool("flashlight"), tool("smoke_machine")],
                inspections: [
                    inspection("ee1", .cockpit, "Stored DTCs", "scan_tool", true, "P0442 EVAP small-leak code is stored."),
                    inspection("ee2", .exterior, "Fuel cap seal", "flashlight", false, "Cap seal is pliable and the cap seats correctly."),
                    inspection("ee3", .underCar, "Charcoal canister smoke test", "smoke_machine", true, "Smoke escapes from a hairline crack in the canister housing."),
                    inspection("ee4", .underHood, "Purge valve", "flashlight", false, "Purge valve and visible hoses appear intact.")
                ],
                causes: [choice("c1", "Cracked charcoal canister", true), choice("c2", "Fuel pump failure"), choice("c3", "Oxygen sensor failure"), choice("c4", "Loose fuel cap")],
                repairs: [choice("r1", "Replace the cracked charcoal canister and verify EVAP integrity", true), choice("r2", "Replace the fuel pump"), choice("r3", "Replace oxygen sensors"), choice("r4", "Replace the fuel injectors")],
                explanation: "The DTC identifies the system and the smoke test physically proves the leak at the canister.",
                rootCause: "Cracked charcoal canister",
                correctRepair: "Replace the charcoal canister and verify the EVAP system seals",
                takeaways: ["EVAP codes identify a system, not automatically a component.", "Smoke testing turns an invisible vapor leak into visible evidence."]
            ),
            .init(
                id: "entry-intake-boot",
                difficulty: .entry,
                brand: "Nisshin Motors",
                repairOrder: .init(vehicle: "2018 Nisshin Kaze LX", mileage: 94500, complaint: "Vehicle is sluggish on acceleration and the Service Engine Soon lamp came on this morning.", notes: "Concern began after a long commute."),
                tools: [tool("scan_tool"), tool("flashlight"), tool("smoke_machine"), tool("pressure_gauge")],
                inspections: [
                    inspection("ei1", .cockpit, "Fuel-trim DTCs", "scan_tool", true, "P0171 System Too Lean Bank 1 is stored."),
                    inspection("ei2", .underHood, "Air-intake boot", "flashlight", true, "A crack is visible in the accordion section after the airflow sensor."),
                    inspection("ei3", .underHood, "Intake smoke test", "smoke_machine", true, "Smoke pours from the crack in the intake boot."),
                    inspection("ei4", .underHood, "Fuel pressure", "pressure_gauge", false, "Fuel pressure is within specification.")
                ],
                causes: [choice("c1", "Cracked intake boot allowing unmetered air", true), choice("c2", "Weak fuel pump"), choice("c3", "Failed catalytic converter"), choice("c4", "Transmission failure")],
                repairs: [choice("r1", "Replace the damaged intake boot and clear/adapt fuel trims", true), choice("r2", "Replace fuel pump"), choice("r3", "Replace MAF without testing"), choice("r4", "Replace catalytic converter")],
                explanation: "The lean code plus a confirmed post-MAF air leak proves unmetered air is creating the drivability concern.",
                rootCause: "Cracked air-intake boot",
                correctRepair: "Replace the damaged intake boot and verify fuel trims",
                takeaways: ["A lean code can be too much air, not just too little fuel.", "Always inspect rubber intake plumbing before condemning sensors."]
            ),
            .init(
                id: "entry-ev-12v",
                difficulty: .entry,
                brand: "Aeon Mobility",
                repairOrder: .init(vehicle: "2021 Aeon Flux EV", mileage: 42150, complaint: "Vehicle will not enter Ready mode; dash flickers and several system warnings appear.", notes: "It worked yesterday and has been sitting overnight."),
                tools: [tool("scan_tool"), tool("multimeter"), tool("flashlight")],
                inspections: [
                    inspection("ev1", .cockpit, "Module scan", "scan_tool", true, "Multiple low-voltage and communication codes are stored across unrelated modules."),
                    inspection("ev2", .underHood, "12-volt battery", "multimeter", true, "Battery measures 9.2 V at rest and collapses further when the start button is pressed."),
                    inspection("ev3", .underHood, "Battery terminals", "flashlight", false, "Connections are clean and tight."),
                    inspection("ev4", .underCar, "High-voltage battery case", "flashlight", false, "HV battery enclosure is undamaged and dry.")
                ],
                causes: [choice("c1", "Failed 12-volt auxiliary battery", true), choice("c2", "Failed HV battery pack"), choice("c3", "Inverter failure"), choice("c4", "Start-button failure")],
                repairs: [choice("r1", "Replace/test the 12-volt auxiliary battery and clear low-voltage codes", true), choice("r2", "Replace HV battery"), choice("r3", "Replace inverter"), choice("r4", "Replace start button")],
                explanation: "EV control modules still depend on the 12-volt system to wake up and close the high-voltage contactors.",
                rootCause: "Failed 12-volt auxiliary battery",
                correctRepair: "Replace the failed 12-volt battery and verify system initialization",
                takeaways: ["An EV can have a charged traction battery and still be disabled by its 12-volt battery.", "Low voltage often creates many misleading communication codes."]
            ),
            .init(
                id: "entry-range-sensor-wiring",
                difficulty: .entry,
                brand: "Nisshin Motors",
                repairOrder: .init(vehicle: "2018 Nisshin Kaze", mileage: 94200, complaint: "Vehicle jerks from a stop and sometimes the gear indicator does not match the shifter position.", notes: "Service Engine Soon lamp came on yesterday."),
                tools: [tool("scan_tool"), tool("flashlight"), tool("multimeter"), tool("test_drive")],
                inspections: [
                    inspection("er1", .cockpit, "Transmission codes", "scan_tool", true, "P0705 Transmission Range Sensor Circuit Malfunction is stored."),
                    inspection("er2", .underHood, "Range-sensor harness", "flashlight", true, "Harness insulation is heat-damaged where it contacts a shield."),
                    inspection("er3", .underHood, "Range sensor", "multimeter", false, "Sensor resistance changes correctly through PRNDL when tested directly."),
                    inspection("er4", .exterior, "Road validation", "test_drive", true, "Moving the damaged harness causes the gear display to flicker and the vehicle to enter fail-safe mode.")
                ],
                causes: [choice("c1", "Damaged transmission range-sensor wiring", true), choice("c2", "Failed CVT belt"), choice("c3", "Fuel injector failure"), choice("c4", "Torque converter failure")],
                repairs: [choice("r1", "Repair and reroute the damaged harness, then verify range data", true), choice("r2", "Replace CVT"), choice("r3", "Replace range sensor despite passing test"), choice("r4", "Flush transmission")],
                explanation: "The sensor itself passes, while harness movement reproduces the fault. That isolates the circuit rather than the transmission internals.",
                rootCause: "Heat-damaged transmission range-sensor harness",
                correctRepair: "Repair/reroute the damaged wiring and validate PRNDL data",
                takeaways: ["A sensor DTC does not automatically mean the sensor failed.", "Reproduce intermittent electrical faults while monitoring the circuit."]
            ),
            .init(
                id: "entry-bayern-thermostat",
                difficulty: .entry,
                brand: "Bayern Werke",
                repairOrder: .init(vehicle: "2018 Bayern Werke 330i", mileage: 82450, complaint: "Cooling fan runs at full speed and an engine-temperature warning appears shortly after startup.", notes: "Coolant level appears normal."),
                tools: [tool("scan_tool"), tool("multimeter"), tool("pressure_gauge"), tool("flashlight")],
                inspections: [
                    inspection("et1", .cockpit, "Cooling-system DTC", "scan_tool", true, "P0597 thermostat-heater circuit open is stored."),
                    inspection("et2", .underHood, "Thermostat circuit", "multimeter", true, "Power is present, but the thermostat heater measures open circuit."),
                    inspection("et3", .underHood, "Cooling-system pressure", "pressure_gauge", false, "System holds pressure and no external leak is found."),
                    inspection("et4", .underHood, "Coolant level", "flashlight", false, "Coolant is at the correct level.")
                ],
                causes: [choice("c1", "Failed electronic thermostat", true), choice("c2", "Blown head gasket"), choice("c3", "Low coolant"), choice("c4", "Radiator restriction")],
                repairs: [choice("r1", "Replace the electronic thermostat assembly and bleed cooling system", true), choice("r2", "Replace cooling fan"), choice("r3", "Replace radiator"), choice("r4", "Replace engine")],
                explanation: "The PCM sees an open heater circuit and power is present at the component, proving the thermostat assembly has failed electrically.",
                rootCause: "Open electronic thermostat heater",
                correctRepair: "Replace thermostat assembly and bleed/verify cooling operation",
                takeaways: ["Fail-safe fan operation can be a response to a control fault, not proof the fan is bad.", "Verify power and component resistance before replacing parts."]
            ),

            // APPRENTICE
            .init(
                id: "apprentice-hybrid-fan",
                difficulty: .apprentice,
                brand: "Aeon Mobility",
                repairOrder: .init(vehicle: "2019 Aeon Zenith Hybrid", mileage: 82450, complaint: "System Fault warning appears and a very loud cooling fan runs after longer drives.", notes: "Owner transports pets frequently."),
                tools: [tool("scan_tool"), tool("flashlight"), tool("multimeter")],
                inspections: [
                    inspection("ah1", .cockpit, "Hybrid DTCs", "scan_tool", true, "Battery cooling fan performance and circuit codes are stored."),
                    inspection("ah2", .underHood, "Battery cooling intake", "flashlight", true, "Cooling intake is packed with pet hair and dust."),
                    inspection("ah3", .underHood, "Cooling fan current path", "multimeter", true, "Supply voltage is correct, but fan motor resistance/current behavior is abnormal."),
                    inspection("ah4", .underCar, "Battery case", "flashlight", false, "HV battery enclosure shows no impact or moisture damage.")
                ],
                causes: [choice("c1", "Failed battery cooling fan from restricted intake", true), choice("c2", "HV battery pack failure"), choice("c3", "DC-DC converter failure"), choice("c4", "Engine radiator fan")],
                repairs: [choice("r1", "Clear the duct and replace the damaged battery cooling fan", true), choice("r2", "Replace HV battery"), choice("r3", "Replace inverter"), choice("r4", "Replace engine radiator")],
                explanation: "The physical restriction overloaded the fan, and electrical testing confirms the motor has been damaged.",
                rootCause: "Restricted HV-battery cooling duct and failed fan motor",
                correctRepair: "Clean the duct and replace the damaged cooling fan",
                takeaways: ["Inspect airflow paths before condemning expensive hybrid components.", "A root cause can include both the failed part and what caused it to fail."]
            ),
            .init(
                id: "apprentice-purge-stall",
                difficulty: .apprentice,
                brand: "Stellar Motors Corp",
                repairOrder: .init(vehicle: "2020 SMC Titan V8", mileage: 73110, complaint: "After filling the tank, the engine is hard to restart and sometimes stalls at the first stoplight.", notes: "Concern is strongest immediately after refueling."),
                tools: [tool("scan_tool"), tool("smoke_machine"), tool("multimeter"), tool("flashlight")],
                inspections: [
                    inspection("ap1", .cockpit, "EVAP data", "scan_tool", true, "P0496 is current. Trims drop to −24% after refueling with purge commanded off."),
                    inspection("ap2", .underHood, "Isolated purge valve", "smoke_machine", true, "The valve seals completely without a command."),
                    inspection("ap3", .underHood, "Charging voltage", "multimeter", false, "System voltage is 14.1 V at idle."),
                    inspection("ap4", .underHood, "Vapor line routing", "flashlight", true, "The tank line runs directly to a manifold tee. A cap covers the inlet of the purge valve.")
                ],
                causes: [choice("c1", "Tank vapor line bypasses the purge valve", true), choice("c2", "Purge valve leaking internally"), choice("c3", "Fuel pump output low"), choice("c4", "Restricted vapor vent")],
                repairs: [choice("r1", "Restore factory vapor hose routing and cap the tee", true), choice("r2", "Replace the purge solenoid and clear codes"), choice("r3", "Install a new fuel supply module"), choice("r4", "Clean the vent and renew its filter")],
                explanation: "The valve seals, but manifold vacuum pulls vapor through a second path. Refueling increases the vapor load, explaining the rich restart.",
                rootCause: "Misrouted vapor line bypassing purge control",
                correctRepair: "Restore the vapor circuit and verify no flow at zero command",
                takeaways: ["Trace both ends of a hose before condemning its control valve."]
            ),
            .init(
                id: "apprentice-wheel-speed",
                difficulty: .apprentice,
                brand: "Bayern Werke",
                repairOrder: .init(vehicle: "2020 Bayern Werke R3 Touring", mileage: 66940, complaint: "ABS activates just before the vehicle stops on dry pavement, but no warning lamp stays on.", notes: "Right-front wheel bearing was recently replaced."),
                tools: [tool("scan_tool"), tool("flashlight"), tool("multimeter"), tool("test_drive")],
                inspections: [
                    inspection("aw1", .cockpit, "Wheel-speed graph", "scan_tool", true, "Right-front speed drops to zero intermittently at 4–5 mph while the other wheels still report speed."),
                    inspection("aw2", .underCar, "Right-front encoder", "flashlight", true, "Metallic debris is stuck to the magnetic encoder surface."),
                    inspection("aw3", .underCar, "Wheel-speed circuit", "multimeter", false, "Sensor power, ground and wiring pass static checks."),
                    inspection("aw4", .exterior, "Low-speed validation", "test_drive", true, "After cleaning the encoder area, all four wheel speeds track evenly and false ABS activation stops.")
                ],
                causes: [choice("c1", "Contaminated right-front magnetic encoder signal", true), choice("c2", "ABS hydraulic unit failure"), choice("c3", "Brake booster failure"), choice("c4", "Rear wheel-speed sensor")],
                repairs: [choice("r1", "Correct encoder contamination/damage and verify live wheel speeds", true), choice("r2", "Replace ABS module"), choice("r3", "Replace master cylinder"), choice("r4", "Flush brake fluid")],
                explanation: "One wheel-speed input drops out at walking speed and cleaning the encoder restores the signal, proving the false ABS event source.",
                rootCause: "Right-front magnetic wheel-speed encoder contamination",
                correctRepair: "Correct the encoder/sensor interface and validate wheel-speed data",
                takeaways: ["Graph related sensors together so one outlier is obvious.", "Recent repairs near the concern deserve inspection."]
            ),

            // TECHNICIAN
            .init(
                id: "technician-lifter",
                difficulty: .technician,
                brand: "Stellar Motors Corp",
                repairOrder: .init(vehicle: "2018 SMC Sentinel V8", mileage: 92450, complaint: "Warm engine develops a rhythmic passenger-side tick, check-engine light and slight power loss.", notes: "Noise is difficult to reproduce cold."),
                tools: [tool("scan_tool"), tool("stethoscope"), tool("pressure_gauge"), tool("flashlight"), tool("test_drive")],
                inspections: [
                    inspection("tl1", .cockpit, "Misfire data", "scan_tool", true, "P0304 is stored and cylinder 4 misfire counts rise after warm-up."),
                    inspection("tl2", .underHood, "Valve-cover noise", "stethoscope", true, "Rhythmic metallic tap is localized over the cylinder 4 intake-lifter area."),
                    inspection("tl3", .underHood, "Cylinder 4 compression", "pressure_gauge", true, "Cylinder 4 is lower than companion cylinders, consistent with reduced valve lift."),
                    inspection("tl4", .underHood, "Spark plug", "flashlight", false, "Spark plug coloration and gap are normal."),
                    inspection("tl5", .exterior, "Warm road test", "test_drive", true, "Misfire increases at mid-range RPM after oil reaches operating temperature.")
                ],
                causes: [choice("c1", "Collapsed hydraulic lifter on cylinder 4", true), choice("c2", "Fuel injector restriction"), choice("c3", "EVAP leak"), choice("c4", "Crankshaft bearing")],
                repairs: [choice("r1", "Replace failed lifter and inspect associated cam lobe", true), choice("r2", "Replace injectors"), choice("r3", "Replace ignition coil"), choice("r4", "Replace complete engine without inspection")],
                explanation: "The misfire, localized mechanical tick and reduced compression all point to a valve-lift problem rather than an ignition or fuel fault.",
                rootCause: "Collapsed hydraulic valve lifter",
                correctRepair: "Replace the failed lifter and inspect the camshaft lobe",
                takeaways: ["Use sound location together with scan data.", "A cylinder misfire can be mechanical even when ignition parts look fine."]
            ),
            .init(
                id: "technician-hpfp",
                difficulty: .technician,
                brand: "Bayern Werke",
                repairOrder: .init(vehicle: "2018 Bayern Werke X5-Sport", mileage: 68420, complaint: "Power drops sharply during highway passing and the engine lamp appears only under heavy throttle.", notes: "Idle quality is normal."),
                tools: [tool("scan_tool"), tool("pressure_gauge"), tool("smoke_machine"), tool("gauge")],
                inspections: [
                    inspection("th1", .cockpit, "Pressure history", "scan_tool", true, "P0087 sets when rail pressure falls to 82 bar against a 150 bar command. The pump passes its bench test."),
                    inspection("th2", .underHood, "Feed pressure", "pressure_gauge", true, "Low-side pressure holds at the specified 5 bar through the event."),
                    inspection("th3", .underHood, "Intake leak test", "smoke_machine", false, "The induction system holds pressure."),
                    inspection("th4", .underHood, "Pump drive measurements", "gauge", true, "Cam lift and plunger length meet spec. The follower face is dished 1.6 mm against a 0.1 mm limit.")
                ],
                causes: [choice("c1", "Worn pump follower reduces plunger stroke", true), choice("c2", "Low-side pump losing volume"), choice("c3", "Excessive high-pressure pump leakage"), choice("c4", "Cam drive lobe worn flat")],
                repairs: [choice("r1", "Renew the follower and verify pump stroke", true), choice("r2", "Replace the in-tank feed module"), choice("r3", "Renew the high-pressure pump assembly"), choice("r4", "Replace the pump drive camshaft")],
                explanation: "The pump works on a fixture and has adequate supply. Lost travel at its follower limits displacement on the engine when demand rises.",
                rootCause: "Excessive high-pressure pump follower wear",
                correctRepair: "Replace the worn drive follower and recheck rail pressure under load",
                takeaways: ["Measure the drive mechanism as well as the pump it operates."]
            ),
            .init(
                id: "technician-tcc-shudder",
                difficulty: .technician,
                brand: "Kestrel Automotive",
                repairOrder: .init(vehicle: "2019 Kestrel Atlas AWD", mileage: 88750, complaint: "Light-throttle cruising at 45–55 mph produces a vibration like driving over rumble strips.", notes: "No vibration during hard acceleration."),
                tools: [tool("scan_tool"), tool("test_drive"), tool("flashlight")],
                inspections: [
                    inspection("tt1", .cockpit, "Torque-converter slip data", "scan_tool", true, "Vibration occurs while TCC is commanded applied and slip oscillates 80–220 rpm."),
                    inspection("tt2", .exterior, "TCC road test", "test_drive", true, "Light brake-pedal input releases TCC and the vibration immediately disappears."),
                    inspection("tt3", .underCar, "Driveshaft and mounts", "flashlight", false, "Driveshaft joints and mounts show no abnormal play or damage."),
                    inspection("tt4", .cockpit, "Engine misfire counters", "scan_tool", false, "No cylinder misfire counts increase during the vibration.")
                ],
                causes: [choice("c1", "Torque-converter clutch shudder", true), choice("c2", "Engine misfire"), choice("c3", "Wheel imbalance"), choice("c4", "Rear differential failure")],
                repairs: [choice("r1", "Perform the specified TCC fluid/service procedure and repair converter if shudder remains", true), choice("r2", "Replace ignition coils"), choice("r3", "Balance tires only"), choice("r4", "Replace differential")],
                explanation: "The vibration is tied directly to TCC application and disappears the instant the clutch is commanded off.",
                rootCause: "Torque-converter clutch shudder",
                correctRepair: "Perform the correct transmission/TCC service path and replace converter if required",
                takeaways: ["Use control commands to make a symptom appear and disappear.", "A vibration can originate from drivetrain control rather than tires or engine misfire."]
            ),

            // SENIOR SPECIALIST
            .init(
                id: "senior-parasitic-draw",
                difficulty: .senior,
                brand: "Bayern Werke",
                repairOrder: .init(vehicle: "2021 Bayern Werke X5", mileage: 51200, complaint: "Battery is dead every two or three mornings even though the battery and alternator were recently replaced.", notes: "No warning lamps while driving."),
                tools: [tool("multimeter"), tool("scan_tool"), tool("flashlight")],
                inspections: [
                    inspection("sp1", .underHood, "Key-off current after sleep", "multimeter", true, "Current remains at 620 mA more than 30 minutes after shutdown."),
                    inspection("sp2", .cockpit, "Module sleep status", "scan_tool", true, "Infotainment gateway repeatedly wakes on the body network."),
                    inspection("sp3", .underCar, "Alternator diode leakage", "multimeter", false, "Alternator backfeed is within normal limits."),
                    inspection("sp4", .cockpit, "Center-console USB hub", "flashlight", true, "Liquid residue and corrosion are visible inside the USB hub connector."),
                    inspection("sp5", .cockpit, "Draw with USB hub disconnected", "multimeter", true, "Key-off draw falls to 28 mA and the network remains asleep.")
                ],
                causes: [choice("c1", "Corroded USB hub keeping the infotainment network awake", true), choice("c2", "Bad new battery"), choice("c3", "Alternator diode leak"), choice("c4", "Starter short")],
                repairs: [choice("r1", "Replace/repair the corroded hub and verify sleep current", true), choice("r2", "Replace battery again"), choice("r3", "Replace alternator"), choice("r4", "Replace starter")],
                explanation: "The draw persists after normal sleep time, scan data identifies the waking network, and disconnecting the corroded hub proves the source.",
                rootCause: "Corroded infotainment USB hub preventing network sleep",
                correctRepair: "Replace/repair the USB hub and confirm normal sleep current",
                takeaways: ["Parasitic-draw diagnosis requires waiting for module sleep.", "Use fuse/component isolation only after proving the draw is abnormal."]
            ),
            .init(
                id: "senior-crank-sensor-harness",
                difficulty: .senior,
                brand: "Nisshin Motors",
                repairOrder: .init(vehicle: "2020 Nisshin Sentier", mileage: 76300, complaint: "Engine shuts off over rough railroad crossings and usually restarts immediately.", notes: "No symptom on smooth roads."),
                tools: [tool("scan_tool"), tool("multimeter"), tool("flashlight"), tool("test_drive")],
                inspections: [
                    inspection("sc1", .cockpit, "Event data", "scan_tool", true, "RPM signal drops instantly to zero during the stall while cam position remains plausible."),
                    inspection("sc2", .underHood, "Crank-sensor harness", "flashlight", true, "Harness is stretched tightly across a bracket near the lower engine mount."),
                    inspection("sc3", .underHood, "Crank signal static", "multimeter", false, "Circuit reads normally while the vehicle is stationary."),
                    inspection("sc4", .underHood, "Harness wiggle signal", "multimeter", true, "Flexing the harness opens the signal circuit momentarily."),
                    inspection("sc5", .exterior, "Rough-road validation", "test_drive", true, "After harness repair/reroute, the original railroad crossing no longer causes a stall.")
                ],
                causes: [choice("c1", "Intermittent open in crank-sensor harness", true), choice("c2", "Failed fuel pump"), choice("c3", "PCM software"), choice("c4", "Camshaft sensor")],
                repairs: [choice("r1", "Repair/reroute the damaged crank-sensor circuit and stress-test it", true), choice("r2", "Replace PCM"), choice("r3", "Replace fuel pump"), choice("r4", "Replace both cam sensors")],
                explanation: "Only crank RPM disappears during the event, and harness stress reproduces the open circuit even though static testing passes.",
                rootCause: "Intermittent crankshaft-position sensor harness open",
                correctRepair: "Repair and reroute the damaged crank-sensor wiring",
                takeaways: ["Intermittent faults often pass stationary resistance tests.", "Capture what data disappears at the exact moment of failure."]
            ),
            .init(
                id: "senior-fuel-pump-control",
                difficulty: .senior,
                brand: "Kestrel Automotive",
                repairOrder: .init(vehicle: "2021 Kestrel Vector Turbo", mileage: 59200, complaint: "Long crank occurs only after a hot soak; cold starts are always normal.", notes: "No current DTCs."),
                tools: [tool("scan_tool"), tool("pressure_gauge"), tool("multimeter"), tool("flashlight"), tool("test_drive")],
                inspections: [
                    inspection("sf1", .underHood, "Hot-soak fuel pressure", "pressure_gauge", true, "Rail pressure bleeds to nearly zero within minutes of shutdown when hot."),
                    inspection("sf2", .cockpit, "Pump command during hot restart", "scan_tool", true, "PCM commands normal pump duty during the extended crank."),
                    inspection("sf3", .underCar, "Pump supply voltage", "multimeter", true, "Voltage at the pump drops several volts only when the fuel-pump control module is heat soaked."),
                    inspection("sf4", .exterior, "Cold-start comparison", "test_drive", false, "Cold restart is immediate and pressure builds normally."),
                    inspection("sf5", .underCar, "Control module connector", "flashlight", true, "Connector terminals show heat discoloration and loss of pin tension.")
                ],
                causes: [choice("c1", "Heat-sensitive resistance at fuel-pump control module connector", true), choice("c2", "Leaking injector"), choice("c3", "Starter failure"), choice("c4", "Crank sensor")],
                repairs: [choice("r1", "Repair the overheated connector/control circuit and verify hot restart pressure", true), choice("r2", "Replace all injectors"), choice("r3", "Replace starter"), choice("r4", "Replace crank sensor")],
                explanation: "The PCM is commanding the pump, but supply voltage collapses at a heat-damaged connector only after hot soak.",
                rootCause: "Heat-damaged fuel-pump control module connector",
                correctRepair: "Repair the connector/control circuit and verify hot-soak operation",
                takeaways: ["Temperature can be the trigger for electrical resistance.", "Compare command with what the component actually receives."]
            ),

            // MASTER TECHNICIAN
            .init(
                id: "master-false-trans-slip",
                difficulty: .master,
                brand: "Stellar Motors Corp",
                repairOrder: .init(vehicle: "2020 SMC Vanguard 3.6", mileage: 104200, complaint: "Feels like the transmission slips during long uphill pulls, but there are no transmission codes.", notes: "Transmission was serviced elsewhere with no improvement."),
                tools: [tool("scan_tool"), tool("pressure_gauge"), tool("test_drive"), tool("smoke_machine")],
                inspections: [
                    inspection("mf1", .cockpit, "Transmission ratio data", "scan_tool", true, "Commanded and actual gear/ratio remain matched while engine torque output falls."),
                    inspection("mf2", .cockpit, "Fuel trims and lambda", "scan_tool", true, "Fuel trims climb positive under sustained load and commanded enrichment cannot be maintained."),
                    inspection("mf3", .underHood, "Fuel pressure under sustained load", "pressure_gauge", true, "Pressure slowly decays after 20–30 seconds of high demand."),
                    inspection("mf4", .underHood, "Induction smoke test", "smoke_machine", false, "No intake or boost leaks are found."),
                    inspection("mf5", .exterior, "Hill-climb data log", "test_drive", true, "The perceived 'slip' begins exactly when fuel pressure decays, while transmission ratio remains stable.")
                ],
                causes: [choice("c1", "Restricted fuel-pump pickup causing sustained-load starvation", true), choice("c2", "Transmission clutch failure"), choice("c3", "Boost leak"), choice("c4", "Wheel-speed sensor")],
                repairs: [choice("r1", "Service/replace the restricted pump module and verify sustained fuel delivery", true), choice("r2", "Rebuild transmission"), choice("r3", "Replace turbo"), choice("r4", "Replace TCM")],
                explanation: "The transmission data never slips. Engine torque falls because fuel supply cannot sustain long-duration demand, creating a sensation that mimics transmission slip.",
                rootCause: "Fuel-pump pickup restriction under sustained load",
                correctRepair: "Repair the fuel-pump module/pickup restriction and validate on a sustained-load road test",
                takeaways: ["Customer-described 'slip' is a symptom, not a diagnosis.", "Long-duration load can expose volume problems that short tests miss."],
                familyID: "master-fuel"
            ),
            .init(
                id: "master-brake-drag",
                difficulty: .master,
                brand: "Bayern Werke",
                repairOrder: .init(vehicle: "2019 Bayern Werke X4", mileage: 79800, complaint: "Vehicle becomes sluggish after 30 minutes of driving and fuel economy has dropped. No warning lamps.", notes: "Concern disappears after the vehicle cools for an hour."),
                tools: [tool("scan_tool"), tool("test_drive"), tool("flashlight"), tool("pressure_gauge")],
                inspections: [
                    inspection("mb1", .cockpit, "Powertrain data", "scan_tool", false, "Engine load, trims and transmission ratios remain normal during the drag sensation."),
                    inspection("mb2", .exterior, "Extended road test", "test_drive", true, "Vehicle coasts normally cold but loses coast-down distance as the concern develops."),
                    inspection("mb3", .underCar, "Wheel temperature/inspection", "flashlight", true, "Right-front brake area is dramatically hotter than the other corners and the wheel is difficult to rotate."),
                    inspection("mb4", .underCar, "Hydraulic release check", "pressure_gauge", true, "Opening the right-front bleeder immediately frees the wheel, proving trapped hydraulic pressure rather than a seized bearing.")
                ],
                causes: [choice("c1", "Right-front brake hose internally restricting return flow", true), choice("c2", "Transmission overheating"), choice("c3", "Wheel bearing seizure"), choice("c4", "Fuel trim fault")],
                repairs: [choice("r1", "Replace the restricted brake hose, inspect pads/rotor and flush/verify release", true), choice("r2", "Replace transmission"), choice("r3", "Replace wheel bearing only"), choice("r4", "Replace fuel pump")],
                explanation: "The brake applies normally but cannot release as heat builds. Cracking the bleeder releases the trapped pressure, separating a hydraulic restriction from a mechanical caliper/bearing problem.",
                rootCause: "Internally restricted right-front brake flex hose",
                correctRepair: "Replace the restricted hose and service any heat-damaged brake components",
                takeaways: ["A hot wheel does not automatically mean the caliper itself is seized.", "Use a pressure-release test to separate hydraulic from mechanical drag."]
            ),
            .init(
                id: "master-secondary-air",
                difficulty: .master,
                brand: "Kestrel Automotive",
                repairOrder: .init(vehicle: "2020 Kestrel Talon Turbo", mileage: 68300, complaint: "Cold-start check-engine lamp returns every few weeks, but the vehicle drives perfectly after warming up.", notes: "Secondary-air pump has already been replaced elsewhere."),
                tools: [tool("scan_tool"), tool("multimeter"), tool("flashlight"), tool("test_drive")],
                inspections: [
                    inspection("ma1", .cockpit, "Cold-start secondary-air data", "scan_tool", true, "PCM commands the air pump on, but front oxygen sensor response shows little added oxygen on Bank 1."),
                    inspection("ma2", .underHood, "Air-pump power/current", "multimeter", false, "Pump receives correct power and current draw is normal."),
                    inspection("ma3", .underHood, "Bank 1 air passage", "flashlight", true, "Heavy carbon is visible in the Bank 1 secondary-air feed passage."),
                    inspection("ma4", .exterior, "Warm road test", "test_drive", false, "Vehicle performs normally once secondary-air monitoring ends.")
                ],
                causes: [choice("c1", "Carbon-blocked Bank 1 secondary-air passage", true), choice("c2", "Failed replacement air pump"), choice("c3", "Transmission fault"), choice("c4", "Fuel pump")],
                repairs: [choice("r1", "Clean/repair the blocked secondary-air passage and verify cold-start monitor", true), choice("r2", "Replace air pump again"), choice("r3", "Replace oxygen sensors without testing"), choice("r4", "Replace catalytic converter")],
                explanation: "The pump is commanded and electrically healthy, but oxygen response is missing only on one bank and a physical passage restriction is present.",
                rootCause: "Carbon-blocked Bank 1 secondary-air injection passage",
                correctRepair: "Restore airflow through the blocked passage and verify the cold-start monitor",
                takeaways: ["A replaced component can be innocent when the system around it is restricted.", "Compare bank-to-bank sensor response during the exact monitor window."]
            ),

            // DIAGNOSTIC SPECIALIST
            .init(
                id: "diagnostic-shared-ground",
                difficulty: .diagnostic,
                brand: "Stellar Motors Corp",
                repairOrder: .init(vehicle: "2022 SMC Meridian", mileage: 48200, complaint: "Randomly loses throttle response, ABS warning appears and the transmission shifts harshly for a few seconds.", notes: "Several modules set unrelated voltage codes at the same timestamp."),
                tools: [tool("scan_tool"), tool("multimeter"), tool("flashlight"), tool("test_drive")],
                inspections: [
                    inspection("dg1", .cockpit, "Network code timestamp", "scan_tool", true, "Throttle, ABS and TCM all log low-reference/low-voltage events within the same second."),
                    inspection("dg2", .underHood, "Shared module ground static", "multimeter", false, "Ground resistance looks normal with the vehicle stationary."),
                    inspection("dg3", .underHood, "Ground splice inspection", "flashlight", true, "A common ground splice under the battery tray shows green corrosion hidden beneath tape."),
                    inspection("dg4", .underHood, "Loaded voltage drop at splice", "multimeter", true, "Ground drop spikes above 2 V when several modules are active simultaneously."),
                    inspection("dg5", .exterior, "Loaded road validation", "test_drive", true, "After repairing the splice, throttle/ABS/shift events no longer occur during the same route.")
                ],
                causes: [choice("c1", "High resistance in a shared module ground splice", true), choice("c2", "Three simultaneous module failures"), choice("c3", "CAN terminating resistor"), choice("c4", "Weak alternator")],
                repairs: [choice("r1", "Repair the corroded shared ground splice and validate voltage drop under load", true), choice("r2", "Replace throttle body, ABS module and TCM"), choice("r3", "Add a CAN terminator"), choice("r4", "Replace alternator")],
                explanation: "Multiple unrelated modules fail together because they share a ground. Static resistance hides the problem; loaded voltage-drop testing exposes it.",
                rootCause: "Corroded high-resistance shared module ground splice",
                correctRepair: "Repair the shared ground splice and verify loaded voltage drop",
                takeaways: ["Common power and ground paths explain simultaneous unrelated faults.", "Voltage-drop testing under load beats static resistance on high-current/shared circuits."]
            ),
            .init(
                id: "diagnostic-can-termination-intermit",
                difficulty: .diagnostic,
                brand: "Bayern Werke",
                repairOrder: .init(vehicle: "2021 Bayern Werke R5", mileage: 55700, complaint: "Entire instrument cluster occasionally resets when the passenger seat is moved fully rearward.", notes: "Vehicle otherwise drives normally."),
                tools: [tool("scan_tool"), tool("multimeter"), tool("flashlight")],
                inspections: [
                    inspection("dc1", .cockpit, "Network scan", "scan_tool", true, "Many modules record brief bus-off/lost-communication faults at the same timestamp."),
                    inspection("dc2", .cockpit, "CAN resistance seat forward", "multimeter", false, "The powered-down bus measures 60 Ω with the seat forward."),
                    inspection("dc3", .cockpit, "Under-seat harness", "flashlight", true, "Seat frame pinches a body-network branch when moved fully rearward."),
                    inspection("dc4", .cockpit, "CAN resistance with seat rearward", "multimeter", true, "On the powered-down bus the pair reads 1.2 Ω with the seat fully back. Neither conductor is shorted to ground."),
                    inspection("dc5", .cockpit, "Harness isolated", "scan_tool", true, "With the branch repaired and routed correctly, moving the seat no longer creates communication dropouts.")
                ],
                causes: [choice("c1", "Seat-frame pinch intermittently shorting the CAN branch", true), choice("c2", "Failed instrument cluster"), choice("c3", "Battery internal fault"), choice("c4", "Gateway software")],
                repairs: [choice("r1", "Repair/reroute the pinched CAN branch and validate full seat travel", true), choice("r2", "Replace cluster"), choice("r3", "Replace battery"), choice("r4", "Replace gateway module")],
                explanation: "The network is perfectly normal until a mechanical movement pinches the branch. The low resistance between the two lines only at full travel isolates a short across the pair.",
                rootCause: "Intermittently pinched CAN wiring under passenger seat",
                correctRepair: "Repair and reroute the CAN branch, then verify network integrity through full seat travel",
                takeaways: ["Physical movement can be the trigger for a digital network fault.", "A correct 60-ohm static reading does not clear an intermittent CAN problem."]
            ),
            .init(
                id: "diagnostic-reference-sensor-short",
                difficulty: .diagnostic,
                brand: "Kestrel Automotive",
                repairOrder: .init(vehicle: "2022 Kestrel Atlas 2.0T", mileage: 41800, complaint: "Engine intermittently stalls when turning left hard, then restarts with multiple sensor codes.", notes: "Codes involve pressure and position sensors on different systems."),
                tools: [tool("scan_tool"), tool("multimeter"), tool("flashlight"), tool("test_drive")],
                inspections: [
                    inspection("dr1", .cockpit, "DTC grouping", "scan_tool", true, "Several unrelated sensors report circuit-low faults and all share Reference 2 from the PCM."),
                    inspection("dr2", .underHood, "Reference 2 stationary", "multimeter", false, "Reference measures 5.01 V while parked."),
                    inspection("dr3", .underHood, "A/C pressure sensor branch", "flashlight", true, "Harness has a rub-through point where engine movement pulls it against a bracket."),
                    inspection("dr4", .underHood, "Reference during engine roll", "multimeter", true, "Loading the drivetrain to the left collapses Reference 2 below 1 V."),
                    inspection("dr5", .exterior, "Left-turn validation", "test_drive", true, "After harness repair, repeated hard-left maneuvers no longer cause a stall or sensor-code cluster.")
                ],
                causes: [choice("c1", "A/C pressure-sensor branch intermittently shorts shared 5-V Reference 2", true), choice("c2", "PCM internal regulator failure"), choice("c3", "Multiple failed sensors"), choice("c4", "Fuel pump")],
                repairs: [choice("r1", "Repair/reroute the chafed reference branch and dynamically stress-test it", true), choice("r2", "Replace PCM"), choice("r3", "Replace all sensors with circuit-low codes"), choice("r4", "Replace fuel pump")],
                explanation: "The common denominator is the shared reference. Engine movement during left turns lets one chafed sensor branch drag down every sensor on that reference.",
                rootCause: "Chafed A/C pressure-sensor branch shorting shared 5-V reference",
                correctRepair: "Repair/reroute the chafed reference circuit and validate under drivetrain movement",
                takeaways: ["Group DTCs by shared circuit rather than by component name.", "Reproduce the mechanical condition that moves the harness."],
                familyID: "diagnostic-5v"
            )
        ]
    }
}
