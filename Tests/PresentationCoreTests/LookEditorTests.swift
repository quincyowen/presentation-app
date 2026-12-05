import XCTest
@testable import PresentationCore

final class LookEditorTests: XCTestCase {
    func testValidDraft() {
        XCTAssertEqual(LookEditor.problems(LookDraft(name: " Youth ", outputs: ["Stage": "Lyrics", "Stream": "LT"]), existingNames: ["Sunday"], presets: ["Lyrics", "LT"]), [])
    }

    func testProblems() {
        XCTAssertEqual(LookEditor.problems(LookDraft(name: "sunday ", outputs: [:]), existingNames: [" Sunday"], presets: []), ["A Look named \"sunday\" already exists", "Pick a preset for at least one output"])
        XCTAssertEqual(LookEditor.problems(LookDraft(name: "", outputs: ["Stream": "Gone", "Lobby": "Lyrics", "Aux": "Nope"]), existingNames: [], presets: ["Lyrics"]), ["Name is required", "Unknown preset \"Nope\" for Aux", "Unknown preset \"Gone\" for Stream"])
    }
}
