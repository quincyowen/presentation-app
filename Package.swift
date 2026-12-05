// swift-tools-version: 6.0
import PackageDescription

let bibleTargets: [Target] = [
    .target(
        name: "CZLib",
        path: "Sources/CZLib",
        publicHeadersPath: "include",
        linkerSettings: [
            .linkedLibrary("z"),
        ]
    ),
    .target(
        name: "BibleText",
        dependencies: ["CZLib"],
        path: "Sources/BibleText",
        resources: [.copy("Resources")],
        swiftSettings: [.swiftLanguageMode(.v5)]
    ),
]

let bibleTests: [Target] = [
    .testTarget(
        name: "BibleTextTests",
        dependencies: ["BibleText"],
        path: "Tests/BibleTextTests",
        swiftSettings: [.swiftLanguageMode(.v5)]
    ),
]

#if os(Linux)
let packageDependencies: [Package.Dependency] = [
    .package(url: "https://github.com/apple/swift-crypto.git", from: "3.12.0"),
]
let platformProducts: [Product] = []
let platformTargets: [Target] = [
    .target(
        name: "CNDI",
        path: "Sources/CNDI",
        exclude: ["pa_ndi.c"],
        publicHeadersPath: "include"
    ),
    .target(
        name: "PresentationCore",
        dependencies: [
            "CNDI",
            "BibleText",
            .product(name: "Crypto", package: "swift-crypto"),
        ],
        swiftSettings: [.swiftLanguageMode(.v5)]
    ),
    .testTarget(
        name: "PresentationCoreTests",
        dependencies: ["PresentationCore"],
        swiftSettings: [.swiftLanguageMode(.v5)]
    ),
]
#else
let packageDependencies: [Package.Dependency] = []
let platformProducts: [Product] = [
    .executable(name: "PresentationApp", targets: ["PresentationApp"]),
    .executable(name: "ndi-sender", targets: ["NDISender"]),
    .executable(name: "ndi-receiver", targets: ["NDIReceiver"]),
    .executable(name: "ndi-receive-test", targets: ["NDIReceiveTest"]),
    .executable(name: "presentation-mcp", targets: ["PresentationMCP"]),
]
let platformTargets: [Target] = [
    .target(
        name: "CNDI",
        path: "Sources/CNDI",
        exclude: ["pa_ndi_linux.c"],
        publicHeadersPath: "include",
        cSettings: [
            .unsafeFlags(["-I/Library/NDI SDK for Apple/include"]),
            .unsafeFlags(["-Wno-unused-function"]),
        ],
        linkerSettings: [
            .linkedFramework("CoreFoundation"),
        ]
    ),
    .target(
        name: "PresentationCore",
        dependencies: ["CNDI", "BibleText"],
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
#endif

let package = Package(
    name: "PresentationApp",
    platforms: [.macOS(.v14)],
    products: [.library(name: "BibleText", targets: ["BibleText"])] + platformProducts,
    dependencies: packageDependencies,
    targets: bibleTargets + bibleTests + platformTargets
)
