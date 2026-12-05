import XCTest
@testable import PresentationCore

final class UUIDTextTests: XCTestCase {
    func testValidIDIsUppercased() {
        XCTAssertEqual(UUIDText.parse(" 6f9619ff-8b86-d011-b42d-00c04fc964ff "), "6F9619FF-8B86-D011-B42D-00C04FC964FF")
        XCTAssertEqual(UUIDText.parse("6F9619FF-8B86-D011-B42D-00C04FC964FF"), "6F9619FF-8B86-D011-B42D-00C04FC964FF")
    }

    func testBadValuesAreNil() {
        XCTAssertNil(UUIDText.parse(""))
        XCTAssertNil(UUIDText.parse("abc"))
        XCTAssertNil(UUIDText.parse("6F9619FF-8B86-D011-B42D"))
        XCTAssertNil(UUIDText.parse(nil))
    }
}
