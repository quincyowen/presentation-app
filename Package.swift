// swift-tools-version: 6.0
import PackageDescription

#if os(Linux)
let cndiExcluded = ["pa_ndi.c"]
let cndiSettings: [CSetting] = []
let cndiLinker: [LinkerSetting] = []
let packageDependencies: [Package.Dependency] = [
    .package(url: "https://github.com/apple/swift-crypto.git", from: "3.12.0"),
]
let coreDependencies: [Target.Dependency] = [
    "CNDI",
    .product(name: "Crypto", package: "swift-crypto"),
]
let appProducts: [Product] = []
let appTargets: [Target] = []
#else
let cndiExcluded = ["pa_ndi_linux.c"]
let cndiSettings: [CSetting] = [
    .unsafeFlags(["-I/Library/NDI SDK for Apple/include"]),
    .unsafeFlags(["-Wno-unused-function"]),
]
let cndiLinker: [LinkerSetting] = [
    .linkedFramework("CoreFoundation"),
]
let packageDependencies: [Package.Dependency] = []
let coreDependencies: [Target.Dependency] = ["CNDI"]
let appProducts: [Product] = [
    .executable(name: "PresentationApp", targets: ["PresentationApp"]),
]
let appTargets: [Target] = [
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
]
#endif

let package = Package(
    name: "PresentationApp",
    platforms: [.macOS(.v14)],
    products: appProducts + [
        .executable(name: "ndi-sender", targets: ["NDISender"]),
        .executable(name: "ndi-receiver", targets: ["NDIReceiver"]),
        .executable(name: "ndi-receive-test", targets: ["NDIReceiveTest"]),
        .executable(name: "presentation-mcp", targets: ["PresentationMCP"]),
    ],
    dependencies: packageDependencies,
    targets: [
        .target(
            name: "CNDI",
            path: "Sources/CNDI",
            exclude: cndiExcluded,
            publicHeadersPath: "include",
            cSettings: cndiSettings,
            linkerSettings: cndiLinker
        ),
        // PDFKit is linked by the app target.
        .target(
            name: "PresentationCore",
            dependencies: coreDependencies,
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ] + appTargets + [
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
