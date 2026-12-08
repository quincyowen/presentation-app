import Foundation

public enum LayerKind: String, Codable, CaseIterable, Identifiable, Equatable {
    case screenColor
    case background
    case liveInput
    case slide
    case announcements
    case overlay
    case lowerThird
    case messages
    case mask
    case audio

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .screenColor: return "Screen color"
        case .background: return "Background"
        case .liveInput: return "Live input"
        case .slide: return "Slide"
        case .announcements: return "Announcements"
        case .overlay: return "Overlay"
        case .lowerThird: return "Lower third"
        case .messages: return "Messages"
        case .mask: return "Mask"
        case .audio: return "Audio"
        }
    }

    public var isVisual: Bool { self != .audio }

    /// Bottom to top. Audio is not composited.
    public static let stackOrder: [LayerKind] = [
        .screenColor, .background, .liveInput, .slide, .announcements,
        .overlay, .lowerThird, .messages, .mask,
    ]
}

public enum TransitionKind: String, Codable, CaseIterable, Equatable {
    case cut
    case dissolve
    case wipe

    public var title: String {
        switch self {
        case .cut: return "Cut"
        case .dissolve: return "Dissolve"
        case .wipe: return "Wipe"
        }
    }
}

public struct TransitionHook: Codable, Equatable {
    public var kind: TransitionKind
    public var duration: Double

    public init(kind: TransitionKind, duration: Double) {
        self.kind = kind
        self.duration = duration
    }

    public static let cut = TransitionHook(kind: .cut, duration: 0)

    public func clamped() -> TransitionHook {
        TransitionHook(kind: kind, duration: max(0, min(duration, 10)))
    }
}

public enum AlphaMode: String, Codable, CaseIterable, Equatable {
    case straight
    case premultiplied

    public var title: String {
        switch self {
        case .straight: return "Straight"
        case .premultiplied: return "Premultiplied"
        }
    }
}

public enum OutputKind: String, Codable, CaseIterable, Equatable {
    case ndiFull
    case ndiHX3
    case virtualOutput
    case physicalDisplay
    case window
    case decklink
    case aja
    case airPlay

    public var title: String {
        switch self {
        case .ndiFull: return "NDI"
        case .ndiHX3: return "NDI HX3"
        case .virtualOutput: return "Virtual"
        case .physicalDisplay: return "Display"
        case .window: return "Window"
        case .decklink: return "DeckLink SDI"
        case .aja: return "AJA SDI"
        case .airPlay: return "AirPlay"
        }
    }
}

public struct FrameRate: Codable, Equatable {
    public init(numerator: Int, denominator: Int) {
        self.numerator = numerator
        self.denominator = denominator
    }

    public var numerator: Int
    public var denominator: Int

    public var fps: Double {
        guard denominator != 0 else { return 0 }
        return Double(numerator) / Double(denominator)
    }

    public var label: String {
        if denominator == 1 { return "\(numerator)" }
        return String(format: "%.2f", fps)
    }

    public static let p60 = FrameRate(numerator: 60, denominator: 1)
    public static let p5994 = FrameRate(numerator: 60000, denominator: 1001)
    public static let p30 = FrameRate(numerator: 30, denominator: 1)
    public static let p2997 = FrameRate(numerator: 30000, denominator: 1001)
}

public struct RGBAColor: Codable, Equatable {
    public var r: Double
    public var g: Double
    public var b: Double
    public var a: Double

    public init(r: Double, g: Double, b: Double, a: Double) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }

    public static let clear = RGBAColor(r: 0, g: 0, b: 0, a: 0)
    public static let black = RGBAColor(r: 0, g: 0, b: 0, a: 1)
    public static let white = RGBAColor(r: 1, g: 1, b: 1, a: 1)
}

public struct OutputPreset: Identifiable, Codable, Equatable {
    public var id: UUID
    public var name: String
    public var layers: [LayerKind]
    public var builtIn: Bool

    public func visualLayers() -> [LayerKind] {
        LayerKind.stackOrder.filter { layers.contains($0) }
    }
}

public enum PresetLibrary {
    public static let audienceID = UUID(uuidString: "11111111-1111-4111-8111-111111111111")!
    public static let lowerThirdID = UUID(uuidString: "22222222-2222-4222-8222-222222222222")!
    public static let fullMixID = UUID(uuidString: "33333333-3333-4333-8333-333333333333")!
    public static let lobbyID = UUID(uuidString: "44444444-4444-4444-8444-444444444444")!

    public static func builtIns() -> [OutputPreset] {
        [
            OutputPreset(
                id: audienceID,
                name: "Audience",
                layers: [.screenColor, .background, .liveInput, .slide, .announcements, .overlay, .messages, .mask],
                builtIn: true
            ),
            OutputPreset(
                id: lowerThirdID,
                name: "Lower third",
                layers: [.lowerThird],
                builtIn: true
            ),
            OutputPreset(
                id: fullMixID,
                name: "Full mix",
                layers: LayerKind.stackOrder,
                builtIn: true
            ),
            OutputPreset(
                id: lobbyID,
                name: "Lobby",
                layers: [.screenColor, .background, .announcements, .overlay],
                builtIn: true
            ),
        ]
    }
}

public struct OutputDescriptor: Identifiable, Codable, Equatable {
    public var id: UUID
    public var name: String
    public var kind: OutputKind
    public var width: Int
    public var height: Int
    public var frameRate: FrameRate
    public var includeAlpha: Bool
    public var alphaMode: AlphaMode
    public var ndiSourceName: String
    public var ndiGroups: String
    public var displayUUID: String?
    public var presetID: UUID?
    public var presetName: String
    public var layers: [LayerKind]
    public var enabled: Bool
    public var timingMark: Bool

    public func shows(_ layer: LayerKind) -> Bool {
        layers.contains(layer)
    }

    public init(id: UUID, name: String, kind: OutputKind, width: Int, height: Int, frameRate: FrameRate, includeAlpha: Bool, alphaMode: AlphaMode, ndiSourceName: String, ndiGroups: String, displayUUID: String?, presetID: UUID?, presetName: String, layers: [LayerKind], enabled: Bool, timingMark: Bool) {
        self.id = id
        self.name = name
        self.kind = kind
        self.width = width
        self.height = height
        self.frameRate = frameRate
        self.includeAlpha = includeAlpha
        self.alphaMode = alphaMode
        self.ndiSourceName = ndiSourceName
        self.ndiGroups = ndiGroups
        self.displayUUID = displayUUID
        self.presetID = presetID
        self.presetName = presetName
        self.layers = layers
        self.enabled = enabled
        self.timingMark = timingMark
    }
}

public enum InputKind: String, Codable, Equatable {
    case none
    case ndi
    case avFoundation
    case virtualOutput
    case decklink
    case aja
}

public struct LiveInputSelection: Codable, Equatable {
    public var kind: InputKind
    public var name: String
    public var url: String
    public var deviceID: String

    public static let empty = LiveInputSelection(kind: .none, name: "", url: "", deviceID: "")

    public init(kind: InputKind, name: String, url: String, deviceID: String) {
        self.kind = kind
        self.name = name
        self.url = url
        self.deviceID = deviceID
    }
}

public enum ItemType: String, Codable, Equatable {
    case song
    case scripture
    case sermon
    case announcement
    case header
    case media
    case other
}

public enum MediaKind {
    public static func isVideo(_ path: String) -> Bool {
        ["mp4", "mov", "m4v"].contains((path as NSString).pathExtension.lowercased())
    }
}

public struct PlanSlide: Identifiable, Codable, Equatable {
    public var id: UUID
    public var itemID: UUID
    public var itemTitle: String
    public var itemType: ItemType
    public var sectionLabel: String
    public var lines: [String]
    public var reference: String?
    /// 0-based index of the plan item this slide belongs to.
    public var itemIndex: Int = 0
    /// Rasterized page or still, when the slide is not text.
    public var imagePath: String?
    /// Planning song id, when this slide came from a song.
    public var songID: String?

    public init(id: UUID, itemID: UUID, itemTitle: String, itemType: ItemType, sectionLabel: String, lines: [String], reference: String?, itemIndex: Int = 0, imagePath: String? = nil, songID: String? = nil) {
        self.id = id
        self.itemID = itemID
        self.itemTitle = itemTitle
        self.itemType = itemType
        self.sectionLabel = sectionLabel
        self.lines = lines
        self.reference = reference
        self.itemIndex = itemIndex
        self.imagePath = imagePath
        self.songID = songID
    }
}

public struct ServicePlan: Codable, Equatable {
    public var id: String
    public var organizationName: String
    public var title: String
    public var slides: [PlanSlide]

    public init(id: String = "", organizationName: String, title: String, slides: [PlanSlide]) {
        self.id = id
        self.organizationName = organizationName
        self.title = title
        self.slides = slides
    }
}

public struct ContentStyle: Codable, Equatable {
    public var fontName: String
    public var fontSize: Double
    public var textColor: RGBAColor
    public var accentColor: RGBAColor
    public var barColor: RGBAColor
    public var lineCap: Int
}

public struct StyleLibrary: Codable, Equatable {
    public var songSlide: ContentStyle
    public var scriptureSlide: ContentStyle
    public var songLowerThird: ContentStyle
    public var scriptureLowerThird: ContentStyle
    public var announcement: ContentStyle
    public var overlay: ContentStyle
    public var message: ContentStyle
    public var screenColor: RGBAColor
    public var backgroundColor: RGBAColor

    public static func standard() -> StyleLibrary {
        let white = RGBAColor.white
        let ink = RGBAColor(r: 0.96, g: 0.96, b: 0.94, a: 1)
        let amber = RGBAColor(r: 0.96, g: 0.72, b: 0.28, a: 1)
        let gold = RGBAColor(r: 0.86, g: 0.75, b: 0.46, a: 1)
        let songBar = RGBAColor(r: 0.05, g: 0.05, b: 0.06, a: 0.78)
        let scriptureBar = RGBAColor(r: 0.08, g: 0.16, b: 0.32, a: 0.86)
        return StyleLibrary(
            songSlide: ContentStyle(fontName: "Helvetica Neue", fontSize: 72, textColor: ink, accentColor: amber, barColor: .clear, lineCap: 4),
            scriptureSlide: ContentStyle(fontName: "Helvetica Neue", fontSize: 60, textColor: ink, accentColor: gold, barColor: .clear, lineCap: 4),
            songLowerThird: ContentStyle(fontName: "Helvetica Neue", fontSize: 42, textColor: white, accentColor: amber, barColor: songBar, lineCap: 2),
            scriptureLowerThird: ContentStyle(fontName: "Helvetica Neue", fontSize: 36, textColor: white, accentColor: gold, barColor: scriptureBar, lineCap: 2),
            announcement: ContentStyle(fontName: "Helvetica Neue", fontSize: 64, textColor: ink, accentColor: amber, barColor: RGBAColor(r: 0.1, g: 0.1, b: 0.12, a: 0.88), lineCap: 4),
            overlay: ContentStyle(fontName: "Helvetica Neue", fontSize: 28, textColor: white, accentColor: amber, barColor: RGBAColor(r: 0, g: 0, b: 0, a: 0.55), lineCap: 2),
            message: ContentStyle(fontName: "Helvetica Neue", fontSize: 40, textColor: RGBAColor(r: 0.08, g: 0.05, b: 0.02, a: 1), accentColor: amber, barColor: RGBAColor(r: 0.98, g: 0.84, b: 0.35, a: 0.95), lineCap: 2),
            screenColor: .black,
            backgroundColor: RGBAColor(r: 0.02, g: 0.03, b: 0.05, a: 1)
        )
    }

    public func slideStyle(for type: ItemType) -> ContentStyle {
        type == .scripture ? scriptureSlide : songSlide
    }

    public func lowerThirdStyle(for type: ItemType) -> ContentStyle {
        type == .scripture ? scriptureLowerThird : songLowerThird
    }
}

public struct Cue: Identifiable, Codable, Equatable {
    public var id: String
    public var name: String
    public var detail: String
}

public enum CueLibrary {
    public static let all: [Cue] = [
        Cue(id: "clear-all", name: "Clear all", detail: "Hide every layer and fade the audio out."),
        Cue(id: "clear-lyrics", name: "Clear lyrics", detail: "Clear the slide and the lower third."),
        Cue(id: "clear-lower-third", name: "Clear lower third", detail: "Clear only the lower third."),
        Cue(id: "blackout", name: "Blackout", detail: "Clear all and hold a black screen color."),
    ]
}

public struct PluginDeviceInfo: Identifiable, Equatable, Codable {
    public var id: String
    public var name: String
    public var available: Bool
    public var note: String
}

public struct PluginProbeResult: Equatable, Codable {
    public var identifier: String
    public var displayName: String
    public var available: Bool
    public var note: String
    public var devices: [PluginDeviceInfo]
}

public protocol VideoOutputPlugin: AnyObject {
    static var identifier: String { get }
    static var displayName: String { get }
    static func probe() -> PluginProbeResult
    func start(output: OutputDescriptor) throws
    func stop()
    func submitNonBlocking()
}

public protocol VideoInputPlugin: AnyObject {
    static var identifier: String { get }
    static var displayName: String { get }
    static func probe() -> PluginProbeResult
    func start(selection: LiveInputSelection) throws
    func stop()
}

public enum PluginError: LocalizedError {
    case unavailable(String)

    public var errorDescription: String? {
        switch self {
        case .unavailable(let note): return note
        }
    }
}
