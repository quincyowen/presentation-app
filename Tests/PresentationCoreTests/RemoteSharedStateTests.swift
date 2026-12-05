import XCTest
@testable import PresentationCore

final class RemoteSharedStateTests: XCTestCase {
    private func s(_ title: String, _ index: Int, _ count: Int, _ rev: Int) -> RemoteSharedState {
        RemoteSharedState(itemTitle: title, slideIndex: index, slideCount: count, revision: rev)
    }

    func testNewerRevisionsWin() {
        XCTAssertEqual(RemoteStateMerge.apply(nil, incoming: s("A", 0, 3, 1)), s("A", 0, 3, 1))
        XCTAssertNil(RemoteStateMerge.apply(s("A", 0, 3, 5), incoming: s("B", 1, 3, 4)))
        XCTAssertNil(RemoteStateMerge.apply(s("A", 0, 3, 5), incoming: s("B", 1, 3, 5)))
        XCTAssertEqual(RemoteStateMerge.apply(s("A", 0, 3, 5), incoming: s("B", 1, 3, 6)), s("B", 1, 3, 6))
    }

    func testProgressText() {
        XCTAssertEqual(RemoteStateMerge.progressText(s("Amazing Grace", 2, 10, 1)), "Amazing Grace · Slide 3 of 10")
        XCTAssertEqual(RemoteStateMerge.progressText(s(" ", 12, 4, 1)), "Slide 4 of 4")
        XCTAssertEqual(RemoteStateMerge.progressText(s("", -3, 4, 1)), "Slide 1 of 4")
        XCTAssertEqual(RemoteStateMerge.progressText(s("X", 0, 0, 1)), "No slides")
        XCTAssertEqual(RemoteStateMerge.progressText(nil), "No slides")
    }
}
