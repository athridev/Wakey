// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Wakey",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "Wakey", targets: ["Wakey"])
    ],
    targets: [
        .executableTarget(
            name: "Wakey",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("IOKit"),
                .linkedFramework("ServiceManagement"),
                .linkedFramework("SwiftUI")
            ]
        )
    ]
)
