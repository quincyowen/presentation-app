import XCTest
@testable import PresentationCore

final class MidiMessageTests: XCTestCase {
    func testBytes() {
        XCTAssertEqual(MidiMessage.bytes(.noteOn(channel: 1, note: 60, velocity: 100)), [0x90, 60, 100])
        XCTAssertEqual(MidiMessage.bytes(.noteOff(channel: 16, note: 60)), [0x8F, 60, 0])
        XCTAssertEqual(MidiMessage.bytes(.programChange(channel: 10, program: 5)), [0xC9, 5])
        XCTAssertEqual(MidiMessage.bytes(.controlChange(channel: 2, controller: 7, value: 127)), [0xB1, 7, 127])
    }

    func testOutOfRangeIsRejected() {
        XCTAssertNil(MidiMessage.bytes(.noteOn(channel: 0, note: 60, velocity: 100)))
        XCTAssertNil(MidiMessage.bytes(.noteOff(channel: 17, note: 60)))
        XCTAssertNil(MidiMessage.bytes(.noteOn(channel: 1, note: 128, velocity: 1)))
        XCTAssertNil(MidiMessage.bytes(.noteOn(channel: 1, note: 1, velocity: -1)))
        XCTAssertNil(MidiMessage.bytes(.programChange(channel: 1, program: 200)))
    }
}
