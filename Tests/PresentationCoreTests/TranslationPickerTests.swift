import XCTest
@testable import PresentationCore

final class TranslationPickerTests: XCTestCase {
    private let choices = [
        TranslationChoice(id: "kjv", abbreviation: "KJV", name: "King James Version", isDownloaded: true),
        TranslationChoice(id: "web", abbreviation: "WEB", name: "World English Bible", isDownloaded: true),
        TranslationChoice(id: "bsb", abbreviation: "BSB", name: "Berean Standard Bible", isDownloaded: false),
        TranslationChoice(id: "asv", abbreviation: "ASV", name: "American Standard Version", isDownloaded: true),
        TranslationChoice(id: "esv", abbreviation: "ESV", name: "English Standard Version", isDownloaded: false),
    ]

    func testRowsOrderAndSearch() {
        XCTAssertEqual(TranslationPicker.rows(choices, preferred: ["BSB", "web"], search: "").map { $0.id }, ["bsb", "web", "asv", "kjv", "esv"])
        XCTAssertEqual(TranslationPicker.rows(choices, preferred: ["BSB", "web"], search: " english ").map { $0.id }, ["web", "esv"])
    }

    func testDefaultTranslation() {
        XCTAssertEqual(TranslationPicker.defaultID(choices, preferred: ["BSB", "web"]), "web")
        XCTAssertEqual(TranslationPicker.defaultID(choices, preferred: []), "asv")
        XCTAssertNil(TranslationPicker.defaultID(choices.filter { !$0.isDownloaded }, preferred: ["BSB"]))
    }
}
