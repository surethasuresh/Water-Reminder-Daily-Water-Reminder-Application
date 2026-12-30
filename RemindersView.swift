import SwiftUI
import UIKit

struct RemindersView: View {
    @Bindable var store: HydrationStore
    let scheduler: NotificationScheduler

    @State private var permissionState: NotificationPermissionState = .notDetermined
    @State private var testStatusMessage: String?

    private var startDateBinding: Binding<Date> {
        Binding(
            get: { dateFromMinutes(store.settings.startMinutesFromMidnight) },
            set: { newDate in
                let mins = minutesFromDate(newDate)
                store.settings.startMinutesFromMidnight = mins
                if store.settings.endMinutesFromMidnight <= mins {
                    store.settings.endMinutesFromMidnight = min(23 * 60 + 45, mins + 60)
                }
                Task { await syncReminders() }
            }
        )
    }

    private var endDateBinding: Binding<Date> {
        Binding(
            get: { dateFromMinutes(store.settings.endMinutesFromMidnight) },
            set: { newDate in
                let mins = minutesFromDate(newDate)
                store.settings.endMinutesFromMidnight = max(mins, store.settings.startMinutesFromMidnight + 30)
                Task { await syncReminders() }
            }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Profile & Daily Goal") {
                    HStack {
                        Text("Name")
                        Spacer()
                        TextField("Your name", text: $store.settings.userName)
                            .multilineTextAlignment(.trailing)
                    }

                    Picker("Units", selection: $store.settings.unit) {
                        ForEach(VolumeUnit.allCases) { unit in
                            Text(unit.symbol.uppercased()).tag(unit)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Daily Goal")
                            Spacer()
                            Text(store.settings.unit.format(store.settings.dailyGoalMl))
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.accentColor)
                        }
                        Slider(
                            value: Binding(
                                get: { Double(store.settings.dailyGoalMl) },
                                set: { store.settings.dailyGoalMl = Int($0) }
                            ),
                            in: 1000...4500,
                            step: 100
                        )
                    }
                }

                Section {
                    Toggle("Enable Water Reminders", isOn: Binding(
                        get: { store.settings.remindersEnabled },
                        set: { newValue in
                            Task { await toggleReminders(enabled: newValue) }
                        }
                    ))

                    if permissionState == .denied {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Notifications are disabled in iOS Settings.")
                                .font(.caption)
                                .foregroundStyle(.red)
                            Button("Open Settings") {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            }
                            .font(.caption.weight(.semibold))
                        }
                    }

                    if store.settings.remindersEnabled {
                        Picker("Frequency", selection: $store.settings.intervalMinutes) {
                            ForEach(ReminderInterval.allCases) { interval in
                                Text(interval.label).tag(interval.rawValue)
                            }
                        }
                        .onChange(of: store.settings.intervalMinutes) { _, _ in
                            Task { await syncReminders() }
                        }

                        DatePicker("Start Time", selection: startDateBinding, displayedComponents: .hourAndMinute)
                        DatePicker("End Time", selection: endDateBinding, displayedComponents: .hourAndMinute)

                        Button("Send Test Notification (5s)") {
                            Task {
                                let sent = await scheduler.sendTestNotification(userName: store.settings.userName)
                                testStatusMessage = sent
                                    ? "Test notification scheduled for 5 seconds from now."
                                    : "Enable notification permissions in Settings to test."
                            }
                        }

                        if let testStatusMessage {
                            Text(testStatusMessage)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Reminders")
                } footer: {
                    if store.settings.remindersEnabled {
                        let count = NotificationScheduler.reminderFireMinutes(
                            startMinutes: store.settings.startMinutesFromMidnight,
                            endMinutes: store.settings.endMinutesFromMidnight,
                            intervalMinutes: store.settings.intervalMinutes
                        ).count
                        Text("\(count) daily reminders scheduled within your active hours.")
                    }
                }

                Section("Data") {
                    Button("Load Sample 7-Day History") {
                        store.loadSampleWeek()
                    }
                    Button("Reset Today's Intake", role: .destructive) {
                        store.resetToday()
                    }
                }
            }
            .navigationTitle("Reminders")
            .task {
                permissionState = await scheduler.fetchPermissionState()
            }
        }
    }

    private func toggleReminders(enabled: Bool) async {
        if enabled {
            var current = await scheduler.fetchPermissionState()
            if current == .notDetermined {
                let granted = await scheduler.requestAuthorization()
                current = granted ? .authorized : .denied
            }
            permissionState = current
            store.settings.remindersEnabled = (current == .authorized)
        } else {
            store.settings.remindersEnabled = false
        }
        await syncReminders()
    }

    private func syncReminders() async {
        permissionState = await scheduler.syncReminders(with: store.settings)
    }

    private func dateFromMinutes(_ minutes: Int) -> Date {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        return Calendar.current.date(byAdding: .minute, value: minutes, to: startOfDay) ?? Date()
    }

    private func minutesFromDate(_ date: Date) -> Int {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
    }
}
