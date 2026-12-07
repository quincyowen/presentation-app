import XCTest
@testable import PresentationCore

final class OperatorKeyRouterTests: XCTestCase {
    private let free = OperatorKeyContext()

    func testArrowsSpaceAndPagingMapToNextAndPrevious() {
        XCTAssertEqual(OperatorKeyRouter.action(keyCode: 124, charactersIgnoringModifiers: nil, context: free), .next)
        XCTAssertEqual(OperatorKeyRouter.action(keyCode: 49, charactersIgnoringModifiers: " ", context: free), .next)
        XCTAssertEqual(OperatorKeyRouter.action(keyCode: 121, charactersIgnoringModifiers: nil, context: free), .next)
        XCTAssertEqual(OperatorKeyRouter.action(keyCode: 123, charactersIgnoringModifiers: nil, context: free), .previous)
        XCTAssertEqual(OperatorKeyRouter.action(keyCode: 116, charactersIgnoringModifiers: nil, context: free), .previous)
    }

    func testEscapeClearsAllAndLTogglesLogo() {
        XCTAssertEqual(OperatorKeyRouter.action(keyCode: 53, charactersIgnoringModifiers: "\u{1b}", context: free), .clearAll)
        XCTAssertEqual(OperatorKeyRouter.action(keyCode: 37, charactersIgnoringModifiers: "l", context: free), .toggleLogo)
        XCTAssertEqual(OperatorKeyRouter.action(keyCode: 37, charactersIgnoringModifiers: "L", context: free), .toggleLogo)
    }

    func testTypingInATextFieldKeepsTheKeys() {
        let typing = OperatorKeyContext(textEditing: true)
        XCTAssertNil(OperatorKeyRouter.action(keyCode: 124, charactersIgnoringModifiers: nil, context: typing))
        XCTAssertNil(OperatorKeyRouter.action(keyCode: 49, charactersIgnoringModifiers: " ", context: typing))
        XCTAssertNil(OperatorKeyRouter.action(keyCode: 37, charactersIgnoringModifiers: "l", context: typing))
    }

    func testSheetsAndCommandModifiersKeepTheKeys() {
        XCTAssertNil(OperatorKeyRouter.action(keyCode: 53, charactersIgnoringModifiers: nil, context: OperatorKeyContext(sheetAttached: true)))
        XCTAssertNil(OperatorKeyRouter.action(keyCode: 124, charactersIgnoringModifiers: nil, context: OperatorKeyContext(hasCommandModifiers: true)))
        XCTAssertNil(OperatorKeyRouter.action(keyCode: 0, charactersIgnoringModifiers: "a", context: free))
    }
}
