// swift-tools-version:5.9
import PackageDescription

// The Model folder is pure Swift without any UI code. This package lets it be
// built and tested on its own (also on Linux/CI); the iOS app target will
// compile the same folder.
let package = Package(
    name: "MarblePar",
    products: [
        .library(name: "MarbleParModel", targets: ["MarbleParModel"])
    ],
    targets: [
        .target(name: "MarbleParModel", path: "MarblePar/Model"),
        .testTarget(
            name: "MarbleParModelTests",
            dependencies: ["MarbleParModel"],
            path: "Tests/MarbleParModelTests"
        )
    ]
)
