// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ScopeReceiptCore",
    platforms: [.iOS(.v18), .macOS(.v14)],
    products: [.library(name: "ScopeReceiptCore", targets: ["ScopeReceiptCore"])],
    targets: [
        .target(name: "ScopeReceiptCore"),
        .testTarget(name: "ScopeReceiptCoreTests", dependencies: ["ScopeReceiptCore"])
    ],
    swiftLanguageModes: [.v6]
)
