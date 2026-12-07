# Time Clock

<img src="Resources/AppIcon.png" width="128" alt="Time Clock icon">

A small macOS menu bar app for tracking how much time you spend on different tasks.

Click the clock icon in the menu bar, press ▶ on a task (or type a new one and press Return), and a stopwatch starts. While it runs, the elapsed time shows next to the icon.

## Features

- Lives in the menu bar only, with no Dock icon
- One timer at a time: starting a task stops the one that was running
- Totals per task for **Today**, **This Week** or **All Time**
- Right-click a task to rename it or delete it
- ✕ discards a timer you started by mistake
- ⚙ menu: Open at Login, Export CSV, Quit
- Keeps correct time through sleep, quitting the app and restarts, because it stores when a timer started instead of counting seconds. A timer that was running when you quit is still running when you reopen the app.

Data is saved to `~/Library/Application Support/TimeClock/data.json`.

## Build and run

Requires macOS 14 or later and Swift 6 (the Xcode Command Line Tools are enough).

```sh
./scripts/build-app.sh            # builds "build/Time Clock.app"
./scripts/build-app.sh --install  # also copies it to /Applications and opens it
```

For development:

```sh
swift run     # run without bundling
swift test    # run the tests
```

You can also open `Package.swift` in Xcode.

## Project layout

| File | What it does |
| --- | --- |
| `Sources/TimeClock/TimeClockApp.swift` | App entry point and the menu bar icon |
| `Sources/TimeClock/MenuView.swift` | The panel that opens when you click the icon |
| `Sources/TimeClock/TimeStore.swift` | Tasks, sessions, the timer, totals and saving |
| `Sources/TimeClock/Models.swift` | Data types and duration formatting |
| `Resources/Info.plist` | App bundle settings (`LSUIElement` hides the Dock icon) |
| `scripts/build-app.sh` | Builds the `.app` bundle |
| `scripts/make-icon.swift` | Draws the app icon; run `swift scripts/make-icon.swift` to regenerate `Resources/AppIcon.icns` |

## Note on `@State`

On recent macOS SDKs, SwiftUI's `@State` is a compiler macro whose plugin ships only with full Xcode. To keep the app buildable with just the Command Line Tools, view state lives in an `@Observable` object (`MenuUIState`) rather than in `@State`.
