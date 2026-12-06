// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AirCastMenuBar",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "AirCastMenuBar", path: "Sources/AirCastMenuBar")
    ]
)
