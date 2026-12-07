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

/// The icon in the menu bar. Shows the stopwatch next to it while a timer runs.
struct MenuBarLabel: View {
    let store: TimeStore

    var body: some View {
        if store.runningSession != nil {
            HStack(spacing: 4) {
                Image(systemName: "timer")
                Text(DurationFormat.clock(store.runningElapsed))
                    .monospacedDigit()
            }
        } else {
            Image(systemName: "clock")
        }
    }
}
