import Foundation

// Written by the PC worker (pa8-swift-audio-device-number).
public enum AudioDeviceNumber {
    public static func clean(_ value: Int?) -> UInt32 {
        guard let value = value, value >= 0, value <= Int(UInt32.max) else {
            return 0
        }
        return UInt32(value)
    }
}
