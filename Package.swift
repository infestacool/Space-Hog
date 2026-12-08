// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "DiskGoblin",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "DiskGoblin",
            path: "Sources/DiskGoblin"
        )
    ]
)
