// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SensorScope",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "SensorScope",
            path: "Sources/SensorApp",
            linkerSettings: [
                .linkedFramework("IOKit"),
            ]
        ),
    ]
)
