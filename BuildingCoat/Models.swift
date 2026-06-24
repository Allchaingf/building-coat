//
//  Models.swift
//  BuildingCoat
//
//  All Codable data models + the layer / mix / weather engines.
//

import SwiftUI

// MARK: - Enums

enum Substrate: String, Codable, CaseIterable, Identifiable {
    case brickBlock = "Brick/Block"
    case concrete = "Concrete"
    case insulation = "Insulation (EWI)"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .brickBlock: return "square.grid.3x3.fill"
        case .concrete:   return "square.fill"
        case .insulation: return "square.stack.3d.up.fill"
        }
    }
    /// Recommended substrate primer coverage, litres / m².
    var primerLitresPerM2: Double {
        switch self {
        case .brickBlock: return 0.20
        case .concrete:   return 0.25
        case .insulation: return 0.10
        }
    }
}

enum CoatSystemType: String, Codable, CaseIterable, Identifiable {
    case two = "Two-coat", three = "Three-coat", thin = "Thin-coat"
    var id: String { rawValue }
}

enum CoatKind: String, Codable, CaseIterable, Identifiable {
    case scratch = "Scratch Coat"   // обрызг
    case base = "Base Coat"         // грунтовый
    case top = "Top Coat"           // накрывочный
    var id: String { rawValue }
    var short: String {
        switch self {
        case .scratch: return "Scratch"
        case .base: return "Base"
        case .top: return "Top"
        }
    }
    var defaultThickness: Double {
        switch self {
        case .scratch: return 4
        case .base: return 10
        case .top: return 3
        }
    }
    /// kg of dry mix per m² per mm of thickness.
    var coveragePerMM: Double {
        switch self {
        case .scratch: return 1.6
        case .base: return 1.5
        case .top: return 1.4
        }
    }
    /// Default cure time (hours) before the next coat.
    var defaultCureHours: Double {
        switch self {
        case .scratch: return 24
        case .base: return 48
        case .top: return 24
        }
    }
    var color: Color {
        switch self {
        case .scratch: return Palette.plaster
        case .base: return Palette.primary
        case .top: return Palette.plasterLight
        }
    }
}

enum Units: String, Codable, CaseIterable, Identifiable {
    case metric = "Metric"
    case imperial = "Imperial"
    var id: String { rawValue }
    var area: String { self == .metric ? "m²" : "ft²" }
    var length: String { self == .metric ? "m" : "ft" }
    var weight: String { self == .metric ? "kg" : "lb" }
    var thickness: String { self == .metric ? "mm" : "in" }
}

enum ClimatePreset: String, Codable, CaseIterable, Identifiable {
    case mild = "Mild", hotDry = "Hot/Dry", coldWet = "Cold/Wet"
    var id: String { rawValue }
    var minTemp: Double { self == .coldWet ? 8 : 5 }
    var maxTemp: Double { self == .hotDry ? 30 : 32 }
    var maxHumidity: Double { self == .coldWet ? 85 : 80 }
    var maxRainRisk: Double { self == .coldWet ? 20 : 40 }
    var icon: String {
        switch self {
        case .mild: return "cloud.sun.fill"
        case .hotDry: return "sun.max.fill"
        case .coldWet: return "cloud.rain.fill"
        }
    }
}

enum Priority: String, Codable, CaseIterable, Identifiable {
    case low = "Low", medium = "Medium", high = "High"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .low: return Palette.textMuted
        case .medium: return Palette.primary
        case .high: return Palette.action
        }
    }
}

enum WallStatus: String, Codable, CaseIterable, Identifiable {
    case planned = "Planned"
    case prepping = "Prepping"
    case rendering = "Rendering"
    case curing = "Curing"
    case completed = "Completed"
    case defect = "Defect"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .planned: return Palette.textMuted
        case .prepping: return Palette.secondary
        case .rendering: return Palette.primary
        case .curing: return Palette.warn
        case .completed: return Palette.ok
        case .defect: return Palette.defect
        }
    }
    var icon: String {
        switch self {
        case .planned: return "calendar"
        case .prepping: return "wrench.fill"
        case .rendering: return "paintbrush.fill"
        case .curing: return "hourglass"
        case .completed: return "checkmark.seal.fill"
        case .defect: return "exclamationmark.triangle.fill"
        }
    }
}

enum SunWind: String, Codable, CaseIterable, Identifiable {
    case shadeCalm = "Shade / Calm"
    case directSun = "Direct Sun"
    case windy = "Windy"
    case sunAndWind = "Sun + Wind"
    var id: String { rawValue }
    var risky: Bool { self != .shadeCalm }
}

enum FinishTexture: String, Codable, CaseIterable, Identifiable {
    case smooth = "Smooth"
    case floated = "Floated"
    case roughcast = "Roughcast (Shuba)"
    case pebbledash = "Pebbledash"
    var id: String { rawValue }
    var grainMM: Double {
        switch self {
        case .smooth: return 0.5
        case .floated: return 1.5
        case .roughcast: return 2.5
        case .pebbledash: return 4.0
        }
    }
}

enum AccessType: String, Codable, CaseIterable, Identifiable {
    case trestle = "Trestle / Hop-up"
    case tower = "Tower Scaffold"
    case fullScaffold = "Full Scaffold"
    case mewp = "MEWP / Cherry Picker"
    var id: String { rawValue }
}

enum DefectType: String, Codable, CaseIterable, Identifiable {
    case crack = "Crack"
    case debonding = "Debonding"
    case efflorescence = "Efflorescence"
    case unevenFinish = "Uneven Finish"
    case staining = "Staining"
    var id: String { rawValue }
}

enum ReminderType: String, Codable, CaseIterable, Identifiable {
    case nextCoat = "Coat dried — apply next"
    case weatherPause = "Weather hold — don't render"
    case dampenSubstrate = "Dampen the substrate"
    case inspect = "Inspect / snag check"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .nextCoat: return "square.stack.3d.up.fill"
        case .weatherPause: return "cloud.rain.fill"
        case .dampenSubstrate: return "drop.fill"
        case .inspect: return "magnifyingglass"
        }
    }
}

enum SignDecision: String, Codable, CaseIterable, Identifiable {
    case approved = "Approved"
    case conditional = "Conditional"
    case rejected = "Rejected"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .approved: return Palette.ok
        case .conditional: return Palette.warn
        case .rejected: return Palette.defect
        }
    }
}

// MARK: - Nested specs

struct Coat: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: CoatKind
    var thicknessMM: Double
    var order: Int
    var hasMesh: Bool = false
    var cureHours: Double
    var cureStartedAt: Date? = nil

    init(kind: CoatKind, order: Int) {
        self.kind = kind
        self.thicknessMM = kind.defaultThickness
        self.order = order
        self.hasMesh = (kind == .base)
        self.cureHours = kind.defaultCureHours
    }

    var cureEndsAt: Date? {
        guard let s = cureStartedAt else { return nil }
        return s.addingTimeInterval(cureHours * 3600)
    }
    var isCuring: Bool {
        guard let end = cureEndsAt else { return false }
        return Date() < end
    }
    var isCured: Bool {
        guard let end = cureEndsAt else { return false }
        return Date() >= end
    }
}

struct BeadSpec: Codable, Equatable {
    var cornerBeadsM: Double = 0
    var stopBeadsM: Double = 0
    var bellcastM: Double = 0
    var note: String = ""
    var total: Double { cornerBeadsM + stopBeadsM + bellcastM }
}

struct PrepSpec: Codable, Equatable {
    var cleaned = false
    var primed = false
    var dampened = false
    var repaired = false
    var done: Int { [cleaned, primed, dampened, repaired].filter { $0 }.count }
    var ready: Bool { done == 4 }
}

struct FinishSpec: Codable, Equatable {
    var texture: FinishTexture = .floated
    var grainMM: Double = 1.5
    var colorName: String = "Natural White"
    var tool: String = "Plastic Float"
}

struct AccessSpec: Codable, Equatable {
    var type: AccessType = .tower
    var liftHeight: Double = 4
    var reachZones: Int = 2
    var safetyChecked = false
}

/// Pricing inputs for the Cost Estimate screen.
struct CostSpec: Codable, Equatable {
    var mixPricePerBag: Double = 8
    var meshPricePerM2: Double = 2.5
    var beadPricePerM: Double = 3
    var finishPricePerM2: Double = 4
    var laborPerM2: Double = 12
    var accessCost: Double = 200
    var contingencyPct: Double = 10
    var currency: String = "USD"

    var symbol: String {
        switch currency {
        case "EUR": return "€"
        case "GBP": return "£"
        case "PLN": return "zł"
        case "UAH": return "₴"
        default: return "$"
        }
    }
}

/// An item placed on the Layout Board canvas (normalised 0…1 position).
struct LayoutItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: LayoutKind
    var x: Double
    var y: Double
}

enum LayoutKind: String, Codable, CaseIterable, Identifiable {
    case zone = "Render Zone"
    case mesh = "Mesh"
    case bead = "Bead"
    case opening = "Opening"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .zone: return "square.dashed"
        case .mesh: return "square.grid.3x3.fill"
        case .bead: return "l.square.fill"
        case .opening: return "rectangle.portrait.fill"
        }
    }
    var color: Color {
        switch self {
        case .zone: return Palette.primary
        case .mesh: return Palette.secondary
        case .bead: return Palette.action
        case .opening: return Palette.textMuted
        }
    }
}

struct DefectNote: Identifiable, Codable, Equatable {
    var id = UUID()
    var type: DefectType
    var severity: Int   // 1...5
    var fixAction: String
    var caption: String
    var photoData: Data? = nil
    var date: Date = Date()
}

struct Markup: Identifiable, Codable, Equatable {
    var id = UUID()
    var label: String
    var severity: Int
    var caption: String
    /// Normalised position on the photo (0...1).
    var x: Double
    var y: Double
}

struct Signoff: Codable, Equatable {
    var reviewer: String = ""
    var decision: SignDecision = .approved
    var comment: String = ""
    var date: Date = Date()
    /// Signature strokes as normalised points.
    var strokes: [[CGPointCodable]] = []
}

struct CGPointCodable: Codable, Equatable {
    var x: Double
    var y: Double
    init(_ p: CGPoint) { x = Double(p.x); y = Double(p.y) }
    var cg: CGPoint { CGPoint(x: x, y: y) }
}

struct WeatherReading: Codable, Equatable {
    var tempC: Double = 18
    var humidity: Double = 60
    var rainRiskPct: Double = 10
    var sunWind: SunWind = .shadeCalm
}

// MARK: - Wall

struct Wall: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var substrate: Substrate = .brickBlock
    var systemType: CoatSystemType = .three

    // geometry (stored in metric internally)
    var width: Double = 6
    var height: Double = 3
    var openingsArea: Double = 2
    var tolerancePct: Double = 5

    var priority: Priority = .medium
    var status: WallStatus = .planned
    var date: Date = Date()
    var notes: String = ""
    var photoData: Data? = nil

    // coats
    var coats: [Coat] = []

    // mesh
    var meshEnabled: Bool = true
    var meshOverlapCM: Double = 10
    var cornerPatches: Int = 4
    var crackZones: Int = 0

    // primer / mix
    var bagSizeKg: Double = 25

    // weather
    var climate: ClimatePreset = .mild
    var weather: WeatherReading = WeatherReading()

    var beads: BeadSpec = BeadSpec()
    var prep: PrepSpec = PrepSpec()
    var finish: FinishSpec = FinishSpec()
    var access: AccessSpec = AccessSpec()
    var defects: [DefectNote] = []
    var markups: [Markup] = []
    var signoff: Signoff? = nil

    // cost + layout
    var cost: CostSpec = CostSpec()
    var layout: [LayoutItem] = []
    var canvasNote: String = ""

    // MARK: derived

    var grossArea: Double { width * height }
    var netArea: Double { max(0, grossArea - openingsArea) }
    /// Area used for ordering material (adds tolerance/waste).
    var orderArea: Double { netArea * (1 + tolerancePct / 100) }

    var meshArea: Double {
        guard meshEnabled else { return 0 }
        // base area + overlap waste (~ overlap as % of area)
        let overlapFactor = 1 + (meshOverlapCM / 100) * 0.15 + 0.10
        return netArea * overlapFactor
    }

    var totalThicknessMM: Double { coats.reduce(0) { $0 + $1.thicknessMM } }

    var primerLitres: Double { netArea * substrate.primerLitresPerM2 }

    /// Bags per coat -> (coat, kg, bags).
    func mix(for coat: Coat) -> (kg: Double, bags: Int) {
        let kg = orderArea * coat.thicknessMM * coat.kind.coveragePerMM
        let bags = Int(ceil(kg / max(1, bagSizeKg)))
        return (kg, bags)
    }
    var totalMixKg: Double { coats.reduce(0) { $0 + mix(for: $1).kg } }
    var totalBags: Int { coats.reduce(0) { $0 + mix(for: $1).bags } }

    var readiness: Double {
        var score = 0.0
        let checks: [Bool] = [
            netArea > 0,
            !coats.isEmpty,
            prep.ready,
            beads.total > 0,
            totalBags > 0,
            access.safetyChecked,
            signoff != nil
        ]
        score = Double(checks.filter { $0 }.count) / Double(checks.count)
        return score
    }

    /// Index of the next coat that can be applied (others locked by cure).
    var nextApplicableOrder: Int? {
        let sorted = coats.sorted { $0.order < $1.order }
        for c in sorted {
            if c.cureStartedAt == nil { return c.order }
            if c.isCuring { return nil }  // waiting on this coat
        }
        return nil
    }

    // MARK: cost

    var mixCost: Double { Double(totalBags) * cost.mixPricePerBag }
    var meshCost: Double { meshArea * cost.meshPricePerM2 }
    var beadsCost: Double { beads.total * cost.beadPricePerM }
    var finishCost: Double { netArea * cost.finishPricePerM2 }
    var laborCost: Double { netArea * cost.laborPerM2 }
    var accessCostValue: Double { cost.accessCost }
    var costSubtotal: Double { mixCost + meshCost + beadsCost + finishCost + laborCost + accessCostValue }
    var costContingency: Double { costSubtotal * cost.contingencyPct / 100 }
    var costTotal: Double { costSubtotal + costContingency }
}

// MARK: - Reminder

struct ReminderItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var type: ReminderType
    var wallTitle: String
    var fireDate: Date
    var repeats: Bool = false
    var notificationID: String = UUID().uuidString
}

// MARK: - Weather engine

enum WeatherVerdict: String {
    case go = "Render Now"
    case caution = "Render with Care"
    case stop = "Do Not Render"
    var color: Color {
        switch self {
        case .go: return Palette.ok
        case .caution: return Palette.warn
        case .stop: return Palette.weatherStop
        }
    }
    var icon: String {
        switch self {
        case .go: return "checkmark.circle.fill"
        case .caution: return "exclamationmark.triangle.fill"
        case .stop: return "xmark.octagon.fill"
        }
    }
}

struct WeatherResult {
    var verdict: WeatherVerdict
    var reasons: [String]
}

enum WeatherEngine {
    static func evaluate(_ w: WeatherReading, climate: ClimatePreset) -> WeatherResult {
        var reasons: [String] = []
        var stop = false
        var caution = false

        if w.tempC < climate.minTemp {
            stop = true
            reasons.append("Too cold (\(trimNum(w.tempC))°C < \(trimNum(climate.minTemp))°C) — render won't cure, frost risk.")
        } else if w.tempC > climate.maxTemp {
            stop = true
            reasons.append("Too hot (\(trimNum(w.tempC))°C > \(trimNum(climate.maxTemp))°C) — render dries too fast and cracks.")
        } else if w.tempC > climate.maxTemp - 4 {
            caution = true
            reasons.append("Warm — keep the face shaded and mist to slow drying.")
        }

        if w.rainRiskPct > climate.maxRainRisk {
            stop = true
            reasons.append("Rain risk \(trimNum(w.rainRiskPct))% — fresh render will wash out.")
        } else if w.rainRiskPct > climate.maxRainRisk - 15 {
            caution = true
            reasons.append("Some rain risk — have sheeting ready.")
        }

        if w.humidity > climate.maxHumidity {
            caution = true
            reasons.append("High humidity (\(trimNum(w.humidity))%) — drying will be slow, extend cure.")
        }

        if w.sunWind == .directSun || w.sunWind == .sunAndWind {
            caution = true
            reasons.append("Direct sun — work in shade or follow the sun around the building.")
        }
        if w.sunWind == .windy || w.sunWind == .sunAndWind {
            caution = true
            reasons.append("Wind pulls moisture out fast — mist the wall and work small areas.")
        }

        if stop { return WeatherResult(verdict: .stop, reasons: reasons) }
        if caution { return WeatherResult(verdict: .caution, reasons: reasons) }
        reasons.append("Conditions are inside the window — good to render.")
        return WeatherResult(verdict: .go, reasons: reasons)
    }
}
