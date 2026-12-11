// swift-tools-version:5.10
import PackageDescription
let package = Package(
    name: "mZSH",
    platforms: [.macOS(.v14)],
    dependencies: [.package(url: "https://github.com/migueldeicaza/SwiftTerm", from: "1.2.0")],
    targets: [
        .target(name: "mZSHCore"),
        .executableTarget(name: "mZSH", dependencies: ["mZSHCore", .product(name: "SwiftTerm", package: "SwiftTerm")]),
        .testTarget(name: "mZSHCoreTests", dependencies: ["mZSHCore"]),
    ]
)
