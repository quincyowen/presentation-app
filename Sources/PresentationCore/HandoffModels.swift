import Foundation

/// What the app knows about one output at one moment, used to decide an automatic handoff when a device drops.
public struct OutputSnapshot: Equatable {
    public var id: String
    public var name: String
    public var kind: OutputKind
    public var enabled: Bool
    public var available: Bool
    public var width: Int
    public var height: Int
    public var layers: [LayerKind]

    public init(id: String, name: String, kind: OutputKind, enabled: Bool = true, available: Bool = true, width: Int = 1920, height: Int = 1080, layers: [LayerKind] = []) {
        self.id = id
        self.name = name
        self.kind = kind
        self.enabled = enabled
        self.available = available
        self.width = width
        self.height = height
        self.layers = layers
    }
}
