import SwiftUI

@main
struct WaterReminderApp: App {
    @State private var store = HydrationStore()
    @State private var scheduler = NotificationScheduler()
    @State private var selectedTab: AppTab = .today

    enum AppTab: Hashable {
        case today
        case history
        case reminders
    }

    var body: some Scene {
        WindowGroup {
            TabView(selection: $selectedTab) {
                Tab("Today", systemImage: "drop.fill", value: .today) {
                    TodayView(store: store) {
                        selectedTab = .reminders
                    }
                }

                Tab("History", systemImage: "chart.bar.fill", value: .history) {
                    HistoryView(store: store)
                }

                Tab("Reminders", systemImage: "bell.fill", value: .reminders) {
                    RemindersView(store: store, scheduler: scheduler)
                }
            }
        }
    }
}
