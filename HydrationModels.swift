import Foundation
import SwiftUI

enum DrinkType: String, Codable, CaseIterable, Identifiable, Sendable {
    case water
    case sparkling
    case herbalTea
    case electrolytes

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .water: "Water"
        case .sparkling: "Sparkling"
        case .herbalTea: "Herbal Tea"
        case .electrolytes: "Electrolytes"
        }
    }

    var systemImage: String {
        switch self {
        case .water: "drop.fill"
        case .sparkling: "bubbles.and.sparkles.fill"
        case .herbalTea: "leaf.fill"
        case .electrolytes: "bolt.heart.fill"
        }
    }

    var tintColor: Color {
        switch self {
        case .water: Color(red: 0.055, green: 0.608, blue: 0.918)
        case .sparkling: Color.cyan
        case .herbalTea: Color.mint
        case .electrolytes: Color.indigo
        }
    }
}

struct WaterEntry: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let amountMl: Int
    let drinkType: DrinkType
    let timestamp: Date
    let note: String?

    init(
        id: UUID = UUID(),
        amountMl: Int,
        drinkType: DrinkType = .water,
        timestamp: Date = Date(),
        note: String? = nil
    ) {
        self.id = id
        self.amountMl = max(1, amountMl)
        self.drinkType = drinkType
        self.timestamp = timestamp
        self.note = note
    }
}

enum VolumeUnit: String, Codable, CaseIterable, Identifiable, Sendable {
    case ml
    case oz

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .ml: "ml"
        case .oz: "oz"
        }
    }

    func format(_ ml: Int) -> String {
        switch self {
        case .ml:
            return "\(ml) ml"
        case .oz:
            let ounces = Double(ml) / 29.5735
            return String(format: "%.1f oz", ounces)
        }
    }

    func formatShortValue(_ ml: Int) -> String {
        switch self {
        case .ml:
            return "\(ml)"
        case .oz:
            let ounces = Double(ml) / 29.5735
            return String(format: "%.1f", ounces)
        }
    }

    func toMilliliters(fromDisplayValue value: Double) -> Int {
        switch self {
        case .ml:
            return max(1, Int(value.rounded()))
        case .oz:
            return max(1, Int((value * 29.5735).rounded()))
        }
    }
}

enum ReminderInterval: Int, CaseIterable, Identifiable, Sendable {
    case thirtyMinutes = 30
    case oneHour = 60
    case ninetyMinutes = 90
    case twoHours = 120
    case threeHours = 180

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .thirtyMinutes: "Every 30 min"
        case .oneHour: "Every 1 hour"
        case .ninetyMinutes: "Every 90 min"
        case .twoHours: "Every 2 hours"
        case .threeHours: "Every 3 hours"
        }
    }
}

struct HydrationSettings: Codable, Equatable, Sendable {
    var userName: String = "Suretha"
    var dailyGoalMl: Int = 2500
    var unit: VolumeUnit = .ml
    var remindersEnabled: Bool = false
    var intervalMinutes: Int = 60
    /// Minutes from midnight (default 8:00 AM = 480)
    var startMinutesFromMidnight: Int = 8 * 60
    /// Minutes from midnight (default 10:00 PM = 1320)
    var endMinutesFromMidnight: Int = 22 * 60
}

struct DailySummary: Identifiable, Equatable, Sendable {
    let date: Date
    let totalMl: Int
    let goalMl: Int
    let entryCount: Int

    var id: Date { date }

    var progress: Double {
        guard goalMl > 0 else { return 0 }
        return Double(totalMl) / Double(goalMl)
    }

    var isGoalMet: Bool {
        totalMl >= goalMl && goalMl > 0
    }
}
