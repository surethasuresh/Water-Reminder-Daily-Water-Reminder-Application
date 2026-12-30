import Foundation
import Testing
@testable import WaterReminder

@MainActor
struct WaterReminderTests {
    private func makeIsolatedStore() -> HydrationStore {
        let suiteName = "WaterReminderTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return HydrationStore(userDefaults: defaults)
    }

    @Test func addAndUndoEntriesUpdatesTotals() {
        let store = makeIsolatedStore()
        store.settings.dailyGoalMl = 2000

        store.addEntry(amountMl: 250, drinkType: .water)
        store.addEntry(amountMl: 500, drinkType: .electrolytes)

        #expect(store.todayTotalMl() == 750)
        #expect(store.remainingMl() == 1250)
        #expect(store.todayEntries().count == 2)

        store.undoLastTodayEntry()
        #expect(store.todayTotalMl() == 250)
        #expect(store.todayEntries().count == 1)
    }

    @Test func streakCountsConsecutiveGoalDays() {
        let store = makeIsolatedStore()
        store.settings.dailyGoalMl = 2000
        let calendar = Calendar.current
        let today = Date()

        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        let twoDaysAgo = calendar.date(byAdding: .day, value: -2, to: today)!

        store.addEntry(amountMl: 2200, timestamp: yesterday)
        store.addEntry(amountMl: 2000, timestamp: twoDaysAgo)

        #expect(store.currentStreak(asOf: today) == 2)

        store.addEntry(amountMl: 2100, timestamp: today)
        #expect(store.currentStreak(asOf: today) == 3)
    }

    @Test func volumeUnitFormatsMillilitersAndOunces() {
        #expect(VolumeUnit.ml.format(500) == "500 ml")
        #expect(VolumeUnit.oz.format(296) == "10.0 oz")
    }

    @Test func reminderFireMinutesRespectsWindowAndInterval() {
        let times = NotificationScheduler.reminderFireMinutes(
            startMinutes: 8 * 60,
            endMinutes: 12 * 60,
            intervalMinutes: 120
        )
        #expect(times == [480, 600, 720])
    }
}
