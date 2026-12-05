import Foundation

// Written by the Mac worker (pa14-swift-clear-all).
public enum ClearMode: String, CaseIterable {
    case all
    case slides
    case media
}

public enum ClearAll {
    public static func layers(_ mode: ClearMode) -> [LayerKind] {
        switch mode {
        case .all:
            return LayerKind.allCases.filter { $0 != .screenColor && $0 != .mask }
        case .slides:
            return [.slide, .lowerThird]
        case .media:
            return [.background, .liveInput, .audio]
        }
    }

    public static func lit(active: [LayerKind], mode: ClearMode) -> Bool {
        let cleared = layers(mode)
        return active.contains { cleared.contains($0) }
    }

    public static func remaining(active: [LayerKind], mode: ClearMode) -> [LayerKind] {
        let cleared = layers(mode)
        return LayerKind.allCases.filter { active.contains($0) && !cleared.contains($0) }
    }
}
