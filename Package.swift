// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PresentationApp",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "PresentationApp", targets: ["PresentationApp"]),
        .executable(name: "ndi-sender", targets: ["NDISender"]),
        .executable(name: "ndi-receiver", targets: ["NDIReceiver"]),
        .executable(name: "ndi-receive-test", targets: ["NDIReceiveTest"]),
        .executable(name: "presentation-mcp", targets: ["PresentationMCP"]),
    ],
    targets: [
        .target(
            name: "CNDI",
            path: "Sources/CNDI",
            publicHeadersPath: "include",
            cSettings: [
                .unsafeFlags(["-I/Library/NDI SDK for Apple/include"]),
                .unsafeFlags(["-Wno-unused-function"]),
            ],
            linkerSettings: [
                .linkedFramework("CoreFoundation"),
            ]
        ),
        // PDFKit is linked by the app target.
        .target(
            name: "PresentationCore",
            dependencies: ["CNDI"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .executableTarget(
            name: "PresentationApp",
            dependencies: ["PresentationCore", "CNDI"],
            resources: [.copy("Resources")],
            swiftSettings: [.swiftLanguageMode(.v5)],
            linkerSettings: [
                .linkedFramework("Metal"),
                .linkedFramework("MetalKit"),
                .linkedFramework("IOSurface"),
                .linkedFramework("CoreVideo"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("CoreAudio"),
                .linkedFramework("AudioToolbox"),
                .linkedFramework("IOKit"),
                .linkedFramework("PDFKit"),
                .linkedFramework("AppKit"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("CoreText"),
            ]
        ),
        .executableTarget(
            name: "NDISender",
            dependencies: ["CNDI"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .executableTarget(
            name: "NDIReceiver",
            dependencies: ["CNDI"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .executableTarget(
            name: "NDIReceiveTest",
            dependencies: ["CNDI"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .executableTarget(
            name: "PresentationMCP",
            dependencies: ["PresentationCore"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "PresentationCoreTests",
            dependencies: ["PresentationCore"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
