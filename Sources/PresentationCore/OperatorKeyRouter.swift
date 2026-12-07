import Foundation

/// What a booth key press should do on the Show screen.
public enum OperatorKeyAction: String, Equatable, Sendable, CaseIterable {
    case next
    case previous
    case clearAll
    case toggleLogo
}

/// Why operator shortcuts are held back for this key press.
public struct OperatorKeyContext: Equatable, Sendable {
    /// The key window's first responder is a text field or its field editor.
    public var textEditing: Bool
    /// A sheet (Setup, Add output, editors...) is attached to the key window.
    public var sheetAttached: Bool
    /// Command, Option or Control is held, so the key belongs to a menu shortcut.
    public var hasCommandModifiers: Bool

    public init(textEditing: Bool = false, sheetAttached: Bool = false, hasCommandModifiers: Bool = false) {
        self.textEditing = textEditing
        self.sheetAttached = sheetAttached
        self.hasCommandModifiers = hasCommandModifiers
    }

    public var blocksShortcuts: Bool {
        textEditing || sheetAttached || hasCommandModifiers
    }
}

public enum OperatorKeyRouter {
    /// macOS virtual key codes.
    public enum KeyCode {
        public static let leftArrow: UInt16 = 123
        public static let rightArrow: UInt16 = 124
        public static let pageDown: UInt16 = 121
        public static let pageUp: UInt16 = 116
        public static let space: UInt16 = 49
        public static let escape: UInt16 = 53
    }

    /// Returns the action for a key press, or nil when the key should go to whatever has focus.
    public static func action(
        keyCode: UInt16,
        charactersIgnoringModifiers: String?,
        context: OperatorKeyContext
    ) -> OperatorKeyAction? {
        if context.blocksShortcuts { return nil }
        switch keyCode {
        case KeyCode.rightArrow, KeyCode.space, KeyCode.pageDown:
            return .next
        case KeyCode.leftArrow, KeyCode.pageUp:
            return .previous
        case KeyCode.escape:
            return .clearAll
        default:
            if charactersIgnoringModifiers?.lowercased() == "l" {
                return .toggleLogo
            }
            return nil
        }
    }
}
