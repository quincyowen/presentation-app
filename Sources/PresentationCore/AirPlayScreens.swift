import Foundation

/// Which outputs get a full-screen window on a Mac screen. An AirPlay screen joined as a separate display is a
/// screen like any other, so the audience picture is drawn into a window on it.
public enum OutputWindowPolicy {
    public static func needsWindow(_ kind: OutputKind) -> Bool {
        kind == .physicalDisplay || kind == .window || kind == .airPlay
    }

    /// Outputs that only show while their screen is connected.
    public static func needsScreen(_ kind: OutputKind) -> Bool {
        kind == .physicalDisplay || kind == .airPlay
    }
}

/// Routing to AirPlay must never turn an NDI or hardware output into something else: that is what silently stopped
/// the "Main" NDI source when its picture was "routed" to AirPlay.
public enum AirPlayRouteGuard {
    public static func canRoute(_ kind: OutputKind) -> Bool {
        kind == .airPlay || kind == .physicalDisplay || kind == .window || kind == .virtualOutput
    }
}

public struct ScreenFact: Equatable {
    public var id: String
    public var name: String
    public var builtIn: Bool
    public init(id: String, name: String, builtIn: Bool) {
        self.id = id
        self.name = name
        self.builtIn = builtIn
    }
}

public enum AirPlayAttach {
    /// The screen that joined after the operator picked an AirPlay screen: a new, non built-in display.
    public static func newScreen(before: Set<String>, now: [ScreenFact]) -> ScreenFact? {
        now.first { !$0.builtIn && !before.contains($0.id) }
    }

    /// Screens the operator can send the audience output to right away (already connected AirPlay or cabled).
    public static func externalScreens(_ now: [ScreenFact]) -> [ScreenFact] {
        now.filter { !$0.builtIn }
    }
}
