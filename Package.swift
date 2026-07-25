// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "MNDPadMac",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "MNDPad Mac", targets: ["MNDPadMac"])
    ],
    targets: [
        .executableTarget(
            name: "MNDPadMac",
            path: "Sources/NotepadMac",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "MNDPadMacTests",
            dependencies: ["MNDPadMac"],
            path: "Tests/NotepadMacTests"
        )
    ]
)
