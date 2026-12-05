// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "SemVer",
    products: [
        .library(name: "SemVer", targets: ["SemVer"]),
    ],
    targets: [
        .target(name: "SemVer", path: "Sources/SemVer"),
        .executableTarget(
            name: "Bench",
            dependencies: ["SemVer"],
            path: "Sources/Bench"
        ),
        .testTarget(
            name: "SemVerTests",
            dependencies: ["SemVer"],
            path: "Tests",
            sources: ["SemVerTests"],
            resources: [
                .copy("Conformance/node-semver"),
                .copy("Conformance/expected-failures.txt"),
                .copy("Conformance/cargo-semver"),
            ]
        ),
    ]
)
