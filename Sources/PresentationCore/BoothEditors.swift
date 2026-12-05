import Foundation

public enum LookEdit {
    /// Layers the output will show, in stack order. Audio is never a picture layer.
    public static func layers(shown: [String]) -> [LayerKind] {
        let wanted = Set(shown.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
        return LayerKind.stackOrder.filter { wanted.contains($0.rawValue.lowercased()) || wanted.contains($0.title.lowercased()) }
    }

    public static func sentence(output: String, layers: [LayerKind]) -> String {
        let names = layers.map(\.title)
        if names.isEmpty { return "\(output) shows nothing." }
        return "\(output) shows \(names.joined(separator: ", "))."
    }
}

public struct PropDraft: Equatable, Identifiable {
    public var id: String
    public var name: String
    public var kind: String
    public var text: String
    public var enabled: Bool

    public init(id: String, name: String, kind: String, text: String, enabled: Bool) {
        self.id = id
        self.name = name
        self.kind = kind
        self.text = text
        self.enabled = enabled
    }

    public static func samples() -> [PropDraft] {
        [
            PropDraft(id: "lower", name: "Lower third", kind: "text", text: "Welcome", enabled: false),
            PropDraft(id: "logo", name: "Logo", kind: "image", text: "", enabled: false),
        ]
    }
}

public enum PropBoard {
    public static func toggle(_ props: [PropDraft], id: String) -> [PropDraft] {
        props.map { prop in
            guard prop.id == id else { return prop }
            var copy = prop
            copy.enabled.toggle()
            return copy
        }
    }

    public static func active(_ props: [PropDraft]) -> [PropDraft] {
        props.filter(\.enabled)
    }
}

public struct TimerDraft: Equatable {
    public var name: String
    public var mode: String
    public var seconds: Int
    public var until: String
    public var overrun: Bool

    public init(name: String, mode: String, seconds: Int, until: String = "", overrun: Bool = false) {
        self.name = name
        self.mode = TimerMode.clean(mode.replacingOccurrences(of: " ", with: ""))
        self.seconds = seconds
        self.until = until
        self.overrun = overrun
    }

    public var overrunColor: String { overrun ? "red" : "green" }

    public var sentence: String {
        switch mode {
        case "elapsed": return "\(name) counts up."
        case "until": return "\(name) runs until \(until)."
        default: return "\(name) counts down \(seconds / 60) minutes."
        }
    }

    public func requestBody() -> [String: Any] {
        var body: [String: Any] = ["name": name, "mode": mode, "seconds": seconds]
        if mode == "until" { body["until"] = until }
        return body
    }
}
