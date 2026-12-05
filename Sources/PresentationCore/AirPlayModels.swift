import Foundation

/// An AirPlay receiver (Apple TV or AirPlay-capable display) found on the network. No real device is touched here.
public struct AirPlayReceiver: Identifiable, Equatable {
    public var id: String
    public var name: String
    public var model: String
    public var isAvailable: Bool

    public init(id: String, name: String, model: String = "", isAvailable: Bool = true) {
        self.id = id
        self.name = name
        self.model = model
        self.isAvailable = isAvailable
    }
}

/// Settings for one AirPlay screen output.
public struct AirPlayConfig: Equatable {
    public var receiverID: String
    public var name: String
    /// 720p, 1080p or 4k.
    public var resolution: String
    /// 30 or 60.
    public var frameRate: Int

    public init(receiverID: String, name: String, resolution: String, frameRate: Int) {
        self.receiverID = receiverID
        self.name = name
        self.resolution = resolution
        self.frameRate = frameRate
    }
}
