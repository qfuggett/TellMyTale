//
//  ParentSettings.swift
//  TellMyTale
//
//  The grown-up choices from the For Parents screen, saved on this iPad.
//

import Foundation
import Observation

@Observable
final class ParentSettings {
    /// Off means the child should stay in Tell My Tale. iPad's Guided Access
    /// does the actual locking; the app can't.
    var childCanLeaveApp: Bool {
        didSet { defaults.set(childCanLeaveApp, forKey: Key.childCanLeaveApp) }
    }

    var timeLimitOn: Bool {
        didSet { defaults.set(timeLimitOn, forKey: Key.timeLimitOn) }
    }

    /// Minutes of drawing allowed each day.
    var timeLimitMinutes: Int {
        didSet { defaults.set(timeLimitMinutes, forKey: Key.timeLimitMinutes) }
    }

    /// The grown-up wants other apps quiet while the child draws. iPad's
    /// Do Not Disturb does the silencing; the app can't.
    var silenceOtherNotifications: Bool {
        didSet { defaults.set(silenceOtherNotifications, forKey: Key.silenceOtherNotifications) }
    }

    var bedtimeLockOn: Bool {
        didSet { defaults.set(bedtimeLockOn, forKey: Key.bedtimeLockOn) }
    }

    /// When bedtime starts, in minutes after midnight.
    var bedtimeMinutes: Int {
        didSet { defaults.set(bedtimeMinutes, forKey: Key.bedtimeMinutes) }
    }

    /// Whether "Today I felt…" opens with the Sketchpad.
    var moodCheckInOn: Bool {
        didSet { defaults.set(moodCheckInOn, forKey: Key.moodCheckInOn) }
    }

    var soundsOn: Bool {
        didSet { defaults.set(soundsOn, forKey: Key.soundsOn) }
    }

    var drawingReminderOn: Bool {
        didSet { defaults.set(drawingReminderOn, forKey: Key.drawingReminderOn) }
    }

    /// When the daily reminder arrives, in minutes after midnight.
    var reminderMinutes: Int {
        didSet { defaults.set(reminderMinutes, forKey: Key.reminderMinutes) }
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        func stored<T>(_ key: String, _ fallback: T) -> T {
            defaults.object(forKey: key) as? T ?? fallback
        }
        // Defaults follow the design, except the two that need the parent to
        // finish setup in iPad Settings first and the reminder, which needs
        // permission to send notifications.
        childCanLeaveApp = stored(Key.childCanLeaveApp, false)
        timeLimitOn = stored(Key.timeLimitOn, true)
        timeLimitMinutes = stored(Key.timeLimitMinutes, 30)
        silenceOtherNotifications = stored(Key.silenceOtherNotifications, false)
        bedtimeLockOn = stored(Key.bedtimeLockOn, true)
        bedtimeMinutes = stored(Key.bedtimeMinutes, 19 * 60 + 30)
        moodCheckInOn = stored(Key.moodCheckInOn, true)
        soundsOn = stored(Key.soundsOn, false)
        drawingReminderOn = stored(Key.drawingReminderOn, false)
        reminderMinutes = stored(Key.reminderMinutes, 16 * 60)
    }

    /// "7:30 PM" for 1170 minutes after midnight, in the iPad's clock style.
    static func clockTime(_ minutesAfterMidnight: Int) -> String {
        let date = Calendar.current.date(
            bySettingHour: minutesAfterMidnight / 60,
            minute: minutesAfterMidnight % 60,
            second: 0,
            of: .now
        ) ?? .now
        return date.formatted(date: .omitted, time: .shortened)
    }

    private enum Key {
        static let childCanLeaveApp = "parents.childCanLeaveApp"
        static let timeLimitOn = "parents.timeLimitOn"
        static let timeLimitMinutes = "parents.timeLimitMinutes"
        static let silenceOtherNotifications = "parents.silenceOtherNotifications"
        static let bedtimeLockOn = "parents.bedtimeLockOn"
        static let bedtimeMinutes = "parents.bedtimeMinutes"
        static let moodCheckInOn = "parents.moodCheckInOn"
        static let soundsOn = "parents.soundsOn"
        static let drawingReminderOn = "parents.drawingReminderOn"
        static let reminderMinutes = "parents.reminderMinutes"
    }
}
