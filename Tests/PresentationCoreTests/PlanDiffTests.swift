import XCTest
@testable import PresentationCore

final class PlanDiffTests: XCTestCase {
    func testResyncChanges() {
        let old = [PlanItemRef(id: "a", title: "Welcome"), PlanItemRef(id: "b", title: "Song"), PlanItemRef(id: "c", title: "Sermon"), PlanItemRef(id: "d", title: "Offering")]
        let new = [PlanItemRef(id: "a", title: "Welcome"), PlanItemRef(id: "c", title: "Message"), PlanItemRef(id: "b", title: "Song"), PlanItemRef(id: "e", title: "Prayer")]
        XCTAssertEqual(PlanDiff.changes(old: old, new: new), PlanChanges(added: ["e"], removed: ["d"], moved: ["c", "b"], retitled: ["c"]))
    }

    func testNoChangesAndFirstSync() {
        let plan = [PlanItemRef(id: "a", title: "A"), PlanItemRef(id: "b", title: "B")]
        XCTAssertEqual(PlanDiff.changes(old: plan, new: plan), PlanChanges(added: [], removed: [], moved: [], retitled: []))
        XCTAssertEqual(PlanDiff.changes(old: [], new: [PlanItemRef(id: "x", title: "X")]), PlanChanges(added: ["x"], removed: [], moved: [], retitled: []))
        XCTAssertEqual(PlanDiff.changes(old: plan, new: [plan[0]]), PlanChanges(added: [], removed: ["b"], moved: [], retitled: []))
    }
}
