import Foundation
import Observation

/// Holds tasks and sessions, runs the stopwatch tick, and saves to disk.
@MainActor
@Observable
final class TimeStore {
    private(set) var tasks: [TaskItem] = []
    private(set) var sessions: [Session] = []

    /// Updated every second while a timer runs, so views showing elapsed time refresh.
    var now = Date()

    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private let fileURL: URL

    init(fileURL: URL = TimeStore.defaultFileURL) {
        self.fileURL = fileURL
        load()
        if runningSession != nil { startTicker() }
    }

    static var defaultFileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("TimeClock", isDirectory: true)
            .appendingPathComponent("data.json")
    }

    // MARK: - Current timer

    var runningSession: Session? { sessions.last(where: \.isRunning) }

    var runningTask: TaskItem? {
        guard let s = runningSession else { return nil }
        return tasks.first { $0.id == s.taskID }
    }

    var runningElapsed: TimeInterval { runningSession?.duration(now: now) ?? 0 }

    func isRunning(_ task: TaskItem) -> Bool { runningSession?.taskID == task.id }

    // MARK: - Actions

    /// Adds a task, or returns the existing one if the name is already used.
    @discardableResult
    func addTask(named rawName: String) -> TaskItem? {
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        if let existing = tasks.first(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) {
            return existing
        }
        let task = TaskItem(name: name)
        tasks.append(task)
        save()
        return task
    }

    /// Starts timing `task`. Any other running timer is stopped first.
    func start(_ task: TaskItem, at date: Date = Date()) {
        guard !isRunning(task) else { return }
        closeRunningSession(at: date)
        sessions.append(Session(taskID: task.id, start: date))
        now = date
        save()
        startTicker()
    }

    func stop(at date: Date = Date()) {
        closeRunningSession(at: date)
        now = date
        save()
        stopTicker()
    }

    func toggle(_ task: TaskItem) {
        isRunning(task) ? stop() : start(task)
    }

    /// Throws away the running timer without recording it (for accidental starts).
    func discardRunning() {
        sessions.removeAll(where: \.isRunning)
        save()
        stopTicker()
    }

    func rename(_ task: TaskItem, to rawName: String) {
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let i = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[i].name = name
        save()
    }

    /// Deletes the task and all of its recorded time.
    func delete(_ task: TaskItem) {
        if isRunning(task) { stopTicker() }
        sessions.removeAll { $0.taskID == task.id }
        tasks.removeAll { $0.id == task.id }
        save()
    }

    // MARK: - Stats

    func total(for task: TaskItem, in period: StatsPeriod) -> TimeInterval {
        let interval = period.interval(now: now)
        return sessions
            .filter { $0.taskID == task.id }
            .reduce(0) { $0 + $1.overlap(with: interval, now: now) }
    }

    func grandTotal(in period: StatsPeriod) -> TimeInterval {
        let interval = period.interval(now: now)
        return sessions.reduce(0) { $0 + $1.overlap(with: interval, now: now) }
    }

    /// All sessions as CSV: task, start, end, minutes.
    func csv() -> String {
        let iso = ISO8601DateFormatter()
        let names = Dictionary(uniqueKeysWithValues: tasks.map { ($0.id, $0.name) })
        var lines = ["task,start,end,minutes"]
        for s in sessions.sorted(by: { $0.start < $1.start }) {
            let name = (names[s.taskID] ?? "?").replacingOccurrences(of: "\"", with: "\"\"")
            let end = s.end.map { iso.string(from: $0) } ?? ""
            let minutes = String(format: "%.1f", s.duration(now: now) / 60)
            lines.append("\"\(name)\",\(iso.string(from: s.start)),\(end),\(minutes)")
        }
        return lines.joined(separator: "\n") + "\n"
    }

    // MARK: - Private

    private func closeRunningSession(at date: Date) {
        for i in sessions.indices where sessions[i].isRunning {
            sessions[i].end = max(date, sessions[i].start)
        }
    }

    private func startTicker() {
        guard ticker == nil else { return }
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.now = Date() }
        }
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    private func stopTicker() {
        ticker?.invalidate()
        ticker = nil
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        do {
            let decoded = try JSONDecoder.store.decode(AppData.self, from: data)
            tasks = decoded.tasks
            sessions = decoded.sessions
        } catch {
            // Keep the unreadable file instead of overwriting it with empty data.
            let backup = fileURL.deletingPathExtension()
                .appendingPathExtension("corrupt-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: fileURL, to: backup)
            NSLog("TimeClock: could not read \(fileURL.path), moved it to \(backup.path): \(error)")
        }
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try JSONEncoder.store.encode(AppData(tasks: tasks, sessions: sessions))
            try data.write(to: fileURL, options: .atomic)
        } catch {
            NSLog("TimeClock: could not save to \(fileURL.path): \(error)")
        }
    }
}

private extension JSONEncoder {
    static var store: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }
}

private extension JSONDecoder {
    static var store: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }
}
