import Foundation
import Observation

@Observable
@MainActor
final class HydrationStore {
    private static let entriesKey = "water_reminder_entries_v1"
    private static let settingsKey = "water_reminder_settings_v1"

    private let userDefaults: UserDefaults
    private let calendar: Calendar

    var entries: [WaterEntry] {
        didSet { persistEntries() }
    }

    var settings: HydrationSettings {
        didSet { persistSettings() }
    }

    init(
        userDefaults: UserDefaults = .standard,
        calendar: Calendar = .current
    ) {
        self.userDefaults = userDefaults
        self.calendar = calendar

        if let data = userDefaults.data(forKey: Self.entriesKey),
           let decoded = try? JSONDecoder().decode([WaterEntry].self, from: data) {
            self.entries = decoded.sorted { $0.timestamp > $1.timestamp }
        } else {
            self.entries = []
        }

        if let data = userDefaults.data(forKey: Self.settingsKey),
           let decoded = try? JSONDecoder().decode(HydrationSettings.self, from: data) {
            self.settings = decoded
        } else {
            self.settings = HydrationSettings()
        }
    }

    // MARK: - Today Metrics

    func entries(on date: Date) -> [WaterEntry] {
        entries
            .filter { calendar.isDate($0.timestamp, inSameDayAs: date) }
            .sorted { $0.timestamp > $1.timestamp }
    }

    func todayEntries(now: Date = Date()) -> [WaterEntry] {
        entries(on: now)
    }

    func totalMl(on date: Date) -> Int {
        entries(on: date).reduce(0) { $0 + $1.amountMl }
    }

    func todayTotalMl(now: Date = Date()) -> Int {
        totalMl(on: now)
    }

    func todayProgress(now: Date = Date()) -> Double {
        guard settings.dailyGoalMl > 0 else { return 0 }
        return Double(todayTotalMl(now: now)) / Double(settings.dailyGoalMl)
    }

    func remainingMl(now: Date = Date()) -> Int {
        max(0, settings.dailyGoalMl - todayTotalMl(now: now))
    }

    func isGoalMetToday(now: Date = Date()) -> Bool {
        todayTotalMl(now: now) >= settings.dailyGoalMl && settings.dailyGoalMl > 0
    }

    // MARK: - History & Streaks

    func weeklySummaries(days: Int = 7, endingOn referenceDate: Date = Date()) -> [DailySummary] {
        let count = max(1, days)
        let todayStart = calendar.startOfDay(for: referenceDate)

        return (0..<count).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: todayStart) else {
                return nil
            }
            let dayEntries = entries(on: day)
            let total = dayEntries.reduce(0) { $0 + $1.amountMl }
            return DailySummary(
                date: day,
                totalMl: total,
                goalMl: settings.dailyGoalMl,
                entryCount: dayEntries.count
            )
        }
    }

    func currentStreak(asOf referenceDate: Date = Date()) -> Int {
        let todayStart = calendar.startOfDay(for: referenceDate)
        var streak = 0

        // If today's goal is already met, count today and walk backward;
        // otherwise start checking from yesterday so an in-progress day doesn't break an existing streak.
        let startOffset = totalMl(on: todayStart) >= settings.dailyGoalMl ? 0 : 1
        var offset = startOffset

        while offset < 365 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: todayStart) else {
                break
            }
            if totalMl(on: day) >= settings.dailyGoalMl && settings.dailyGoalMl > 0 {
                streak += 1
                offset += 1
            } else {
                break
            }
        }
        return streak
    }

    func sevenDayAverageMl(asOf referenceDate: Date = Date()) -> Int {
        let summaries = weeklySummaries(days: 7, endingOn: referenceDate)
        guard !summaries.isEmpty else { return 0 }
        let total = summaries.reduce(0) { $0 + $1.totalMl }
        return total / summaries.count
    }

    func bestDayMl(asOf referenceDate: Date = Date()) -> Int {
        weeklySummaries(days: 7, endingOn: referenceDate)
            .map(\.totalMl)
            .max() ?? 0
    }

    func nextReminderDate(now: Date = Date()) -> Date? {
        guard settings.remindersEnabled else { return nil }
        return NotificationScheduler.nextFireDate(
            after: now,
            startMinutes: settings.startMinutesFromMidnight,
            endMinutes: settings.endMinutesFromMidnight,
            intervalMinutes: settings.intervalMinutes,
            calendar: calendar
        )
    }

    // MARK: - Mutations

    func addEntry(
        amountMl: Int,
        drinkType: DrinkType = .water,
        note: String? = nil,
        timestamp: Date = Date()
    ) {
        let entry = WaterEntry(
            amountMl: amountMl,
            drinkType: drinkType,
            timestamp: timestamp,
            note: note?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true ? nil : note
        )
        entries.insert(entry, at: 0)
        entries.sort { $0.timestamp > $1.timestamp }
    }

    func deleteEntry(_ entry: WaterEntry) {
        entries.removeAll { $0.id == entry.id }
    }

    func deleteTodayEntries(at offsets: IndexSet, now: Date = Date()) {
        let current = todayEntries(now: now)
        let idsToRemove = Set(offsets.map { current[$0].id })
        entries.removeAll { idsToRemove.contains($0.id) }
    }

    func undoLastTodayEntry(now: Date = Date()) {
        guard let latest = todayEntries(now: now).first else { return }
        deleteEntry(latest)
    }

    func resetToday(now: Date = Date()) {
        entries.removeAll { calendar.isDate($0.timestamp, inSameDayAs: now) }
    }

    func loadSampleWeek(now: Date = Date()) {
        let todayStart = calendar.startOfDay(for: now)
        let sampleTotals = [2100, 2600, 2500, 1900, 2750, 2550, 1250]
        var generated: [WaterEntry] = []

        for (index, total) in sampleTotals.enumerated() {
            let dayOffset = -(sampleTotals.count - 1 - index)
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: todayStart) else { continue }
            let morning = calendar.date(byAdding: .hour, value: 9, to: day) ?? day
            let afternoon = calendar.date(byAdding: .hour, value: 14, to: day) ?? day
            let evening = calendar.date(byAdding: .hour, value: 19, to: day) ?? day

            let first = total / 3
            let second = total / 3
            let third = total - first - second

            generated.append(WaterEntry(amountMl: first, drinkType: .water, timestamp: morning))
            generated.append(WaterEntry(amountMl: second, drinkType: .herbalTea, timestamp: afternoon))
            generated.append(WaterEntry(amountMl: third, drinkType: .water, timestamp: evening))
        }

        entries = generated.sorted { $0.timestamp > $1.timestamp }
    }

    // MARK: - Persistence

    private func persistEntries() {
        if let data = try? JSONEncoder().encode(entries) {
            userDefaults.set(data, forKey: Self.entriesKey)
        }
    }

    private func persistSettings() {
        if let data = try? JSONEncoder().encode(settings) {
            userDefaults.set(data, forKey: Self.settingsKey)
        }
    }
}
