// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "TimeClock",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "TimeClock", path: "Sources/TimeClock"),
        .testTarget(name: "TimeClockTests", dependencies: ["TimeClock"], path: "Tests/TimeClockTests"),
    ]
)
