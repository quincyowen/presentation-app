import Foundation

public struct ShowShortcut: Equatable, Identifiable {
    public var id: String { keys }
    public var keys: String
    public var action: String

    public init(keys: String, action: String) {
        self.keys = keys
        self.action = action
    }
}

public enum ShowHelp {
    public static let shortcuts: [ShowShortcut] = [
        ShowShortcut(keys: "Space or Right arrow", action: "Next slide"),
        ShowShortcut(keys: "Left arrow", action: "Previous slide"),
        ShowShortcut(keys: "Escape", action: "Clear all"),
        ShowShortcut(keys: "L", action: "Show or hide the logo"),
    ]

    public static let emptyService = "No songs in this service yet. Add one from the library."
    public static let emptySlides = "This item has no slides yet."
}
