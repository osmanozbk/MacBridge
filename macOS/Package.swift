// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MacBridge",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "MacBridge", targets: ["MacBridge"])],
    targets: [
        .target(
            name: "VirtualDisplayBridge",
            publicHeadersPath: "include",
            cSettings: [.unsafeFlags(["-fobjc-arc"])],
            linkerSettings: [.linkedFramework("CoreGraphics")]
        ),
        .executableTarget(name: "MacBridge", dependencies: ["VirtualDisplayBridge"]),
        .testTarget(name: "VirtualDisplayTests", dependencies: ["VirtualDisplayBridge", "MacBridge"])
    ]
)
