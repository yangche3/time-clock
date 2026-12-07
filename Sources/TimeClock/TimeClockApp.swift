import AppKit
import SwiftUI

@main
struct TimeClockApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    // Plain `let`s rather than @State: the App is created once, and @State needs a
    // compiler plugin that only ships with full Xcode, not the Command Line Tools.
    private let store = TimeStore()
    private let ui = MenuUIState()

    var body: some Scene {
        MenuBarExtra {
            MenuView(ui: ui)
                .environment(store)
        } label: {
            MenuBarLabel(store: store)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Menu bar only: no Dock icon, even when run with `swift run` outside the .app bundle.
        NSApp.setActivationPolicy(.accessory)
    }
}

/// The icon in the menu bar. While a timer runs, shows the running task's total
/// for the period selected in the panel, so it continues from earlier time.
struct MenuBarLabel: View {
    let store: TimeStore
    @AppStorage("statsPeriod") private var period: StatsPeriod = .today

    var body: some View {
        if let task = store.runningTask {
            HStack(spacing: 4) {
                Image(systemName: "timer")
                Text(DurationFormat.clock(store.total(for: task, in: period)))
                    .monospacedDigit()
            }
        } else {
            Image(systemName: "clock")
        }
    }
}
