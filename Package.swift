// swift-tools-version:5.10
import PackageDescription
let package = Package(
    name: "Kenar",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "CKenar"),
        .target(name: "KenarCore"),
        .executableTarget(name: "Kenar", dependencies: ["CKenar", "KenarCore"]),
        .testTarget(name: "KenarCoreTests", dependencies: ["KenarCore"]),
    ]
)
