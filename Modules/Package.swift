// swift-tools-version: 6.2

import PackageDescription

let atlas: Target.Dependency = .product(name: "AtlasDesign", package: "atlas-design")

// The same rules as the app target.
let appSettings: [SwiftSetting] = [
    .defaultIsolation(MainActor.self),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("MemberImportVisibility"),
]

let package = Package(
    name: "Modules",
    platforms: [.iOS("26.5")],
    products: [
        .library(name: "AppTheme", targets: ["AppTheme"]),
        .library(name: "AppSettings", targets: ["AppSettings"]),
        .library(name: "Tracking", targets: ["Tracking"]),
        .library(name: "PlacesMap", targets: ["PlacesMap"]),
        .library(name: "ReinstallReminder", targets: ["ReinstallReminder"]),
    ],
    dependencies: [
        // Pinned to a commit because no release has the Atlas Design name yet.
        .package(
            url: "https://github.com/anhhuy-ton/atlas-design",
            revision: "11da0d18a4ec46652919e0759485bc86654ba67b"
        ),
    ],
    targets: [
        .target(name: "AppTheme", dependencies: [atlas]),
        .target(name: "Tracking", swiftSettings: appSettings),
        .target(name: "PlaceSearch", dependencies: [atlas], swiftSettings: appSettings),
        .target(
            name: "PlacesMap",
            dependencies: ["AppTheme", "PlaceSearch", "Tracking", atlas],
            swiftSettings: appSettings
        ),
        .target(name: "AppSettings", dependencies: ["ReinstallReminder", atlas], swiftSettings: appSettings),
        .target(name: "ReinstallReminder", dependencies: ["AppTheme", atlas]),
    ],
    swiftLanguageModes: [.v5]
)
