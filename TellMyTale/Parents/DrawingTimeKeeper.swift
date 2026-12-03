//
//  DrawingTimeKeeper.swift
//  TellMyTale
//
//  Counts today's drawing time and decides when drawing locks for the Daily
//  time limit or the Bedtime lock. A grown-up unlocks it with the parent
//  password, which adds 15 minutes.
//

import Foundation
import Observation

@Observable
final class DrawingTimeKeeper {
    enum Lock {
        case timeUp, bedtime
    }

    /// Time a grown-up adds by entering the password.
    static let extraTime: TimeInterval = 15 * 60
    /// The friendly warning comes this long before drawing locks.
    static let warningLead: TimeInterval = 2 * 60
    /// Bedtime lasts until 6:00 AM.
    static let wakeMinutes = 6 * 60

    private(set) var secondsUsedToday: TimeInterval
    private(set) var extraTimeUntil: Date?
    private var today: Date

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        today = defaults.object(forKey: Key.day) as? Date ?? Calendar.current.startOfDay(for: .now)
        secondsUsedToday = defaults.double(forKey: Key.secondsUsed)
        extraTimeUntil = defaults.object(forKey: Key.extraTimeUntil) as? Date
    }

    /// Why drawing is locked right now, if it is.
    func lock(_ settings: ParentSettings, now: Date = .now) -> Lock? {
        if let extraTimeUntil, now < extraTimeUntil { return nil }
        return lockIgnoringExtraTime(settings, now: now)
    }

    /// Seconds until drawing locks, or nil if nothing will lock it.
    func secondsLeft(_ settings: ParentSettings, now: Date = .now) -> TimeInterval? {
        guard ParentPassword.isSet else { return nil }
        if let extraTimeUntil, now < extraTimeUntil {
            // Extra time ends in a lock only if a lock would apply anyway.
            return lockIgnoringExtraTime(settings, now: now) == nil
                ? nil
                : extraTimeUntil.timeIntervalSince(now)
        }
        var left: [TimeInterval] = []
        if settings.timeLimitOn {
            left.append(limit(settings) - secondsUsed(on: now))
        }
        if settings.bedtimeLockOn, let bedtime = nextBedtime(after: now, settings) {
            left.append(bedtime.timeIntervalSince(now))
        }
        return left.min()
    }

    func addDrawingTime(_ seconds: TimeInterval, now: Date = .now) {
        if !Calendar.current.isDate(now, inSameDayAs: today) {
            today = Calendar.current.startOfDay(for: now)
            secondsUsedToday = 0
        }
        secondsUsedToday += seconds
        // Saved together, so tomorrow's launch knows these seconds are old.
        defaults.set(today, forKey: Key.day)
        defaults.set(secondsUsedToday, forKey: Key.secondsUsed)
    }

    func grantExtraTime(now: Date = .now) {
        let until = now.addingTimeInterval(Self.extraTime)
        extraTimeUntil = until
        defaults.set(until, forKey: Key.extraTimeUntil)
    }

    static func isBedtime(_ now: Date, _ settings: ParentSettings) -> Bool {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: now)
        let minute = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        let start = settings.bedtimeMinutes
        return start > wakeMinutes
            ? minute >= start || minute < wakeMinutes
            : minute >= start && minute < wakeMinutes
    }

    private func lockIgnoringExtraTime(_ settings: ParentSettings, now: Date) -> Lock? {
        // Until a grown-up makes a password, no one could unlock it.
        guard ParentPassword.isSet else { return nil }
        if settings.bedtimeLockOn && Self.isBedtime(now, settings) { return .bedtime }
        if settings.timeLimitOn && secondsUsed(on: now) >= limit(settings) { return .timeUp }
        return nil
    }

    private func secondsUsed(on now: Date) -> TimeInterval {
        Calendar.current.isDate(now, inSameDayAs: today) ? secondsUsedToday : 0
    }

    private func limit(_ settings: ParentSettings) -> TimeInterval {
        TimeInterval(settings.timeLimitMinutes * 60)
    }

    private func nextBedtime(after now: Date, _ settings: ParentSettings) -> Date? {
        if Self.isBedtime(now, settings) { return now }
        return Calendar.current.nextDate(
            after: now,
            matching: DateComponents(hour: settings.bedtimeMinutes / 60, minute: settings.bedtimeMinutes % 60),
            matchingPolicy: .nextTime
        )
    }

    private enum Key {
        static let day = "drawingTime.day"
        static let secondsUsed = "drawingTime.secondsUsed"
        static let extraTimeUntil = "drawingTime.extraTimeUntil"
    }
}
