//
//  DrawingReminder.swift
//  TellMyTale
//
//  The daily "Time to draw your day!" notification.
//

import UserNotifications

enum DrawingReminder {
    private static let id = "drawing-reminder"

    /// Asks for permission if needed, then schedules the reminder every day.
    /// Returns false if notifications aren't allowed.
    static func schedule(atMinutes minutesAfterMidnight: Int) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let allowed = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard allowed else { return false }

        let content = UNMutableNotificationContent()
        content.title = "Tell My Tale"
        content.body = "Time to draw your day!"
        content.sound = .default

        var time = DateComponents()
        time.hour = minutesAfterMidnight / 60
        time.minute = minutesAfterMidnight % 60
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)

        center.removePendingNotificationRequests(withIdentifiers: [id])
        do {
            try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            return true
        } catch {
            return false
        }
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }
}
