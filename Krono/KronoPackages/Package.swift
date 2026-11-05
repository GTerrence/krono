// swift-tools-version: 6.3
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "KronoPackages",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "KronoPackages",
            targets: ["CoreDomain", "CoreCurrencyEngine", "CorePersistence", "CoreReceiptParser"]
        ),
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .target(
            name: "CoreDomain"
        ),
        .testTarget(
            name: "CoreDomainTests",
            dependencies: ["CoreDomain"]
        ),
        .target(
            name: "CoreCurrencyEngine",
            dependencies: ["CoreDomain"]
        ),
        .testTarget(
            name: "CoreCurrencyEngineTests",
            dependencies: ["CoreCurrencyEngine", "TestSupport"]
        ),
        .target(
            name: "CorePersistence",
            dependencies: ["CoreDomain"]
        ),
        .testTarget(
            name: "CorePersistenceTests",
            dependencies: ["CorePersistence", "CoreDomain"]
        ),
        .target(
            name: "CoreReceiptParser",
            dependencies: ["CoreDomain"]
        ),
        .testTarget(
            name: "CoreReceiptParserTests",
            dependencies: ["CoreReceiptParser"],
            resources: [.process("SampleImages")]
        ),
        .target(
            name: "TestSupport",
            path: "Tests/TestSupport"
        ),
    ],
    swiftLanguageModes: [.v6]
)
