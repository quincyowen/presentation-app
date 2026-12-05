import Foundation

// Written by the Mac worker (pa14-swift-midi-message).
public enum MidiCommand: Equatable {
    case noteOn(channel: Int, note: Int, velocity: Int)
    case noteOff(channel: Int, note: Int)
    case programChange(channel: Int, program: Int)
    case controlChange(channel: Int, controller: Int, value: Int)
}

public enum MidiMessage {
    public static func bytes(_ command: MidiCommand) -> [UInt8]? {
        switch command {
        case let .noteOn(channel, note, velocity):
            guard okChannel(channel), okData(note), okData(velocity) else { return nil }
            return [UInt8(0x90 + channel - 1), UInt8(note), UInt8(velocity)]
        case let .noteOff(channel, note):
            guard okChannel(channel), okData(note) else { return nil }
            return [UInt8(0x80 + channel - 1), UInt8(note), 0]
        case let .programChange(channel, program):
            guard okChannel(channel), okData(program) else { return nil }
            return [UInt8(0xC0 + channel - 1), UInt8(program)]
        case let .controlChange(channel, controller, value):
            guard okChannel(channel), okData(controller), okData(value) else { return nil }
            return [UInt8(0xB0 + channel - 1), UInt8(controller), UInt8(value)]
        }
    }
    
    private static func okChannel(_ c: Int) -> Bool { c >= 1 && c <= 16 }
    private static func okData(_ v: Int) -> Bool { v >= 0 && v <= 127 }
}
