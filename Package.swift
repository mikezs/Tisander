// swift-tools-version: 5.7
import PackageDescription

let package = Package(
    name: "Tisander",
    products: [
        .library(name: "Tisander", targets: ["Tisander"])
    ],
    targets: [
        .target(name: "Tisander", path: "Source", exclude: ["Info.plist", "Tisander.h"]),
        .testTarget(name: "TisanderTests", dependencies: ["Tisander"], path: "Tests", exclude: ["Info.plist"]),
        .testTarget(name: "TisanderClientTests", dependencies: ["Tisander"], path: "ClientTests")
    ]
)
