// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Dracula",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Dracula"),
        .testTarget(name: "DraculaTests", dependencies: ["Dracula"]),
    ]
)
