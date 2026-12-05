import XCTest
@testable import PresentationCore

final class PCOItemMapperTests: XCTestCase {
    func testKinds() {
        XCTAssertEqual(PCOItemMapper.kind(itemType: "song", title: "x", hasSong: false), "song")
        XCTAssertEqual(PCOItemMapper.kind(itemType: "item", title: "Amazing Grace", hasSong: true), "song")
        XCTAssertEqual(PCOItemMapper.kind(itemType: " Header ", title: "Worship", hasSong: false), "header")
        XCTAssertEqual(PCOItemMapper.kind(itemType: "media", title: "Bumper", hasSong: false), "video")
        XCTAssertEqual(PCOItemMapper.kind(itemType: "item", title: "Scripture Reading", hasSong: false), "scripture")
        XCTAssertEqual(PCOItemMapper.kind(itemType: "item", title: "Announcements", hasSong: false), "announcement")
        XCTAssertEqual(PCOItemMapper.kind(itemType: "item", title: "Sermon: Hope", hasSong: false), "sermon")
        XCTAssertEqual(PCOItemMapper.kind(itemType: "item", title: "Welcome", hasSong: false), "item")
    }

    func testLengthText() {
        XCTAssertEqual(PCOItemMapper.lengthText(seconds: 245), "4:05")
        XCTAssertEqual(PCOItemMapper.lengthText(seconds: 59), "0:59")
        XCTAssertEqual(PCOItemMapper.lengthText(seconds: 3725), "1:02:05")
        XCTAssertEqual(PCOItemMapper.lengthText(seconds: nil), "")
        XCTAssertEqual(PCOItemMapper.lengthText(seconds: 0), "")
    }
}
