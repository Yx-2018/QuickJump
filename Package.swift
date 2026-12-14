// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "QuickJump",
    defaultLocalization: "zh-Hans",
    platforms: [.macOS(.v13)],
    targets: [.executableTarget(name: "QuickJump", path: "Sources", resources: [.process("Resources")])]
)
