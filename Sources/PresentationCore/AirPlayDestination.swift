import Foundation

/// Picks an AirPlay screen from the receivers we already know. No device is contacted.
public enum AirPlayDestination {
    public static func label(preferred: String?, receivers: [AirPlayReceiver], routePickerAvailable: Bool) -> String {
        if let receiver = AirPlayPicker.pick(preferred: preferred, receivers: receivers) {
            return receiver.name
        }
        return routePickerAvailable ? "AirPlay screen" : "No AirPlay screen"
    }

    public static func config(preferred: String?, receivers: [AirPlayReceiver], resolution: String = "1080p", frameRate: Int = 30) -> AirPlayConfig? {
        guard let receiver = AirPlayPicker.pick(preferred: preferred, receivers: receivers) else { return nil }
        return AirPlayConfig(receiverID: receiver.id, name: receiver.name, resolution: resolution, frameRate: frameRate)
    }
}
