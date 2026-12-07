import Foundation

/// Something you spend time on, e.g. "Email" or "Project X".
struct TaskItem: Identifiable, Codable, Hashable, Sendable {
    var id = UUID()
    var name: String
    var createdAt = Date()
}

/// One stretch of tracked time. `end == nil` means the timer is still running.
///
/// Only the start time is stored, never a running counter, so a timer keeps
/// correct time across sleep, quitting the app and restarting the Mac.
struct Session: Identifiable, Codable, Hashable, Sendable {
    var id = UUID()
    var taskID: UUID
    var start: Date
    var end: Date?

    var isRunning: Bool { end == nil }

    func duration(now: Date) -> TimeInterval {
        max(0, (end ?? now).timeIntervalSince(start))
    }

    /// The part of this session that falls inside `interval`.
    func overlap(with interval: DateInterval, now: Date) -> TimeInterval {
        let s = max(start, interval.start)
        let e = min(end ?? now, interval.end)
        return max(0, e.timeIntervalSince(s))
    }
}

/// Everything that gets saved to disk.
struct AppData: Codable, Sendable {
    var tasks: [TaskItem] = []
    var sessions: [Session] = []
}

enum StatsPeriod: String, CaseIterable, Identifiable, Sendable {
    case today = "Today"
    case week = "This Week"
    case all = "All Time"

    var id: String { rawValue }

    func interval(now: Date, calendar: Calendar = .current) -> DateInterval {
        switch self {
        case .today:
            return calendar.dateInterval(of: .day, for: now)
                ?? DateInterval(start: calendar.startOfDay(for: now), duration: 86_400)
        case .week:
            return calendar.dateInterval(of: .weekOfYear, for: now)
                ?? DateInterval(start: calendar.startOfDay(for: now), duration: 7 * 86_400)
        case .all:
            return DateInterval(start: .distantPast, end: .distantFuture)
        }
    }
}

enum DurationFormat {
    /// Stopwatch style: "0:42:15".
    static func clock(_ t: TimeInterval) -> String {
        let total = Int(max(0, t))
        return String(format: "%d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }

    /// Compact total: "2h 05m", "12m", "45s", "—" for nothing.
    static func short(_ t: TimeInterval) -> String {
        let total = Int(max(0, t))
        if total == 0 { return "—" }
        let h = total / 3600, m = (total % 3600) / 60
        if h > 0 { return String(format: "%dh %02dm", h, m) }
        if m > 0 { return "\(m)m" }
        return "\(total)s"
    }
}
