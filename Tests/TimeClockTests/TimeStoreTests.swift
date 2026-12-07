import Foundation
import Testing
@testable import TimeClock

@MainActor
struct TimeStoreTests {
    let fileURL = FileManager.default.temporaryDirectory
        .appendingPathComponent("timeclock-test-\(UUID().uuidString).json")

    @Test func startingAnotherTaskStopsTheFirst() throws {
        let store = TimeStore(fileURL: fileURL)
        let a = try #require(store.addTask(named: "Email"))
        let b = try #require(store.addTask(named: "Coding"))
        let t0 = Date()

        store.start(a, at: t0)
        store.start(b, at: t0.addingTimeInterval(600))
        store.stop(at: t0.addingTimeInterval(900))

        #expect(store.runningSession == nil)
        #expect(store.sessions.count == 2)
        #expect(store.sessions[0].duration(now: t0) == 600)
        #expect(store.sessions[1].duration(now: t0) == 300)
    }

    @Test func totalIncludesEarlierSessionsAndTheRunningOne() throws {
        let store = TimeStore(fileURL: fileURL)
        let a = try #require(store.addTask(named: "Email"))
        let t0 = Date()

        store.start(a, at: t0.addingTimeInterval(-1200))
        store.stop(at: t0.addingTimeInterval(-600))   // 10 min earlier
        store.start(a, at: t0.addingTimeInterval(-60)) // running for 1 min
        store.now = t0

        #expect(store.runningElapsed == 60)
        #expect(store.total(for: a, in: .all) == 660)
    }

    @Test func dataSurvivesRelaunchIncludingRunningTimer() throws {
        let store = TimeStore(fileURL: fileURL)
        let a = try #require(store.addTask(named: "Writing"))
        store.start(a)

        let reloaded = TimeStore(fileURL: fileURL)
        #expect(reloaded.tasks.map(\.name) == ["Writing"])
        #expect(reloaded.runningTask?.name == "Writing")
        reloaded.stop()
    }

    @Test func duplicateNamesReuseTheTask() {
        let store = TimeStore(fileURL: fileURL)
        let a = store.addTask(named: "Email")
        let b = store.addTask(named: "  email ")
        #expect(a?.id == b?.id)
        #expect(store.tasks.count == 1)
        #expect(store.addTask(named: "   ") == nil)
    }

    @Test func overlapClipsToPeriod() {
        let day = DateInterval(start: Date(timeIntervalSince1970: 1000), duration: 100)
        let crossesStart = Session(taskID: UUID(), start: Date(timeIntervalSince1970: 950),
                                   end: Date(timeIntervalSince1970: 1030))
        let outside = Session(taskID: UUID(), start: Date(timeIntervalSince1970: 0),
                              end: Date(timeIntervalSince1970: 10))
        #expect(crossesStart.overlap(with: day, now: .now) == 30)
        #expect(outside.overlap(with: day, now: .now) == 0)
    }

    @Test func formatting() {
        #expect(DurationFormat.clock(3725) == "1:02:05")
        #expect(DurationFormat.short(0) == "—")
        #expect(DurationFormat.short(45) == "45s")
        #expect(DurationFormat.short(720) == "12m")
        #expect(DurationFormat.short(7500) == "2h 05m")
    }
}
