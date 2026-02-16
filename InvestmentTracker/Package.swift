// swift-tools-version: 5.9
// This Package.swift enables the project to be opened as a Swift Package.
// For full Xcode project usage, use the .xcodeproj file.

import PackageDescription

let package = Package(
    name: "InvestmentTracker",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "InvestmentTracker",
            targets: ["InvestmentTracker"]
        ),
    ],
    targets: [
        .target(
            name: "InvestmentTracker",
            path: ".",
            exclude: ["Resources/Config.xcconfig", "Resources/Info.plist"],
            sources: [
                "Models",
                "ViewModels",
                "Views",
                "Services",
                "Utilities",
                "Resources/MockData.swift",
                "InvestmentTrackerApp.swift",
            ]
        ),
        .testTarget(
            name: "InvestmentTrackerTests",
            dependencies: ["InvestmentTracker"],
            path: "Tests"
        ),
    ]
)
