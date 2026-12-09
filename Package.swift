// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AirConnectMacMenuBar",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "AirConnectMacMenuBar", path: "Sources/AirConnectMacMenuBar")
    ]
)
