import Foundation
import UserNotifications

enum NotificationPermissionState: Equatable, Sendable {
    case notDetermined
    case authorized
    case denied
}

@MainActor
final class NotificationScheduler {
    static let reminderPrefix = "water.reminder."
    static let testReminderID = "water.reminder.test"

    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    /// Computes fire times in minutes from midnight within [startMinutes, endMinutes].
    nonisolated static func reminderFireMinutes(
        startMinutes: Int,
        endMinutes: Int,
        intervalMinutes: Int
    ) -> [Int] {
        let safeInterval = max(15, intervalMinutes)
        let clampedStart = max(0, min(23 * 60 + 59, startMinutes))
        let clampedEnd = max(clampedStart, min(23 * 60 + 59, endMinutes))

        var times: [Int] = []
        var current = clampedStart
        while current <= clampedEnd && times.count < 48 {
            times.append(current)
            current += safeInterval
        }
        return times
    }

    nonisolated static func nextFireDate(
        after now: Date,
        startMinutes: Int,
        endMinutes: Int,
        intervalMinutes: Int,
        calendar: Calendar = .current
    ) -> Date? {
        let fireMinutes = reminderFireMinutes(
            startMinutes: startMinutes,
            endMinutes: endMinutes,
            intervalMinutes: intervalMinutes
        )
        guard !fireMinutes.isEmpty else { return nil }

        let todayStart = calendar.startOfDay(for: now)
        for minutes in fireMinutes {
            if let candidate = calendar.date(byAdding: .minute, value: minutes, to: todayStart),
               candidate > now {
                return candidate
            }
        }

        if let first = fireMinutes.first,
           let tomorrowStart = calendar.date(byAdding: .day, value: 1, to: todayStart) {
            return calendar.date(byAdding: .minute, value: first, to: tomorrowStart)
        }
        return nil
    }

    func fetchPermissionState() async -> NotificationPermissionState {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return .authorized
        case .denied:
            return .denied
        case .notDetermined:
            return .notDetermined
        @unknown default:
            return .notDetermined
        }
    }

    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func syncReminders(with settings: HydrationSettings) async -> NotificationPermissionState {
        await cancelScheduledReminders()

        let permission = await fetchPermissionState()
        guard settings.remindersEnabled, permission == .authorized else {
            return permission
        }

        let times = Self.reminderFireMinutes(
            startMinutes: settings.startMinutesFromMidnight,
            endMinutes: settings.endMinutesFromMidnight,
            intervalMinutes: settings.intervalMinutes
        )

        let messages = [
            "Time for a refreshing glass of water!",
            "Stay hydrated, \(settings.userName) — take a few sips.",
            "Hydration check-in: your body will thank you.",
            "A quick water break keeps your energy steady."
        ]

        for (index, totalMinutes) in times.enumerated() {
            var components = DateComponents()
            components.hour = totalMinutes / 60
            components.minute = totalMinutes % 60

            let content = UNMutableNotificationContent()
            content.title = "Water Reminder"
            content.body = messages[index % messages.count]
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            let request = UNNotificationRequest(
                identifier: "\(Self.reminderPrefix)\(totalMinutes)",
                content: content,
                trigger: trigger
            )

            try? await center.add(request)
        }

        return permission
    }

    func cancelScheduledReminders() async {
        let pending = await center.pendingNotificationRequests()
        let ids = pending
            .map(\.identifier)
            .filter { $0.hasPrefix(Self.reminderPrefix) }
        if !ids.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    func sendTestNotification(userName: String) async -> Bool {
        var permission = await fetchPermissionState()
        if permission == .notDetermined {
            let granted = await requestAuthorization()
            permission = granted ? .authorized : .denied
        }
        guard permission == .authorized else { return false }

        let content = UNMutableNotificationContent()
        content.title = "Water Reminder"
        content.body = "Hey \(userName), your water reminders are working!"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        let request = UNNotificationRequest(
            identifier: Self.testReminderID,
            content: content,
            trigger: trigger
        )
        do {
            try await center.add(request)
            return true
        } catch {
            return false
        }
    }
}
