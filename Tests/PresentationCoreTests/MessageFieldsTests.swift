import XCTest
@testable import PresentationCore

final class MessageFieldsTests: XCTestCase {
    func testKeepsTextAndWholeNumbers() {
        let value: [String: Any] = ["Name": "Ana", " Row ": 3, "": "x", "Bad": [1]]
        XCTAssertEqual(MessageFields.clean(value), ["Name": "Ana", "Row": "3"])
    }

    func testOtherInputsAreEmpty() {
        XCTAssertEqual(MessageFields.clean(nil), [:])
        XCTAssertEqual(MessageFields.clean("x"), [:])
    }
}
