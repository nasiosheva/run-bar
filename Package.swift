// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Runbar",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "Runbar", targets: ["Runbar"])
    ],
    targets: [
        .executableTarget(name: "Runbar"),
        .testTarget(name: "RunbarTests", dependencies: ["Runbar"])
    ],
    swiftLanguageVersions: [.v5]
)
