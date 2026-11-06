// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MacBridge",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "MacBridge", targets: ["MacBridge"])],
    targets: [.executableTarget(name: "MacBridge")]
)
