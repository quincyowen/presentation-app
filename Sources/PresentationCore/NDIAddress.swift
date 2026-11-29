import Foundation

// Stub for the PC worker: replace the bodies of parse and display. The API is final.
public struct NDIAddress: Equatable {
    public var host: String
    public var port: Int?

    public init(host: String, port: Int?) {
        self.host = host
        self.port = port
    }

    public static func parse(_ text: String) -> NDIAddress? {
        return nil
    }

    public var display: String {
        return ""
    }
}
