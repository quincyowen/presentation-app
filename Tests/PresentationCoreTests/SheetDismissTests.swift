import Foundation
import XCTest

/// Every sheet in the app must have a Close button that Esc triggers, so no sheet can trap the operator.
final class SheetDismissTests: XCTestCase {
    private var appSources: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/PresentationApp")
    }

    private func sourceFiles() throws -> [(String, String)] {
        let files = try FileManager.default.contentsOfDirectory(at: appSources, includingPropertiesForKeys: nil)
        return try files.filter { $0.pathExtension == "swift" }.map { ($0.lastPathComponent, try String(contentsOf: $0, encoding: .utf8)) }
    }

    func testEverySheetPresentationUsesTheCloseButton() throws {
        var sheets = 0
        for (name, text) in try sourceFiles() {
            for line in text.components(separatedBy: "\n") where line.contains(".sheet(") {
                sheets += 1
                XCTAssertTrue(line.contains(".dismissibleSheet()"), "\(name): sheet without a Close button: \(line.trimmingCharacters(in: .whitespaces))")
            }
        }
        XCTAssertGreaterThanOrEqual(sheets, 8, "Setup, Add output, Pair phone, Planning Center, Editors, Song, AirPlay and Shortcuts")
    }

    func testCloseButtonDismissesAndEscapeTriggersIt() throws {
        let files = try sourceFiles()
        let chrome = try XCTUnwrap(files.first { $0.0 == "SheetChrome.swift" }?.1)
        XCTAssertTrue(chrome.contains("@Environment(\\.dismiss)"))
        XCTAssertTrue(chrome.contains("Button(\"Close\") { dismiss() }"))
        XCTAssertTrue(chrome.contains(".keyboardShortcut(.cancelAction)"))
    }

    func testNoSheetBodyClaimsEscapeAgainstTheCloseButton() throws {
        for (name, text) in try sourceFiles() where name != "SheetChrome.swift" {
            XCTAssertFalse(text.contains(".keyboardShortcut(.cancelAction)"), "\(name) also binds Esc, which would clash with the sheet's Close button")
        }
    }

    func testAirPlayRouteButtonOpensPickerOrSaysNoScreens() throws {
        let air = try XCTUnwrap(try sourceFiles().first { $0.0 == "AirPlaySheet.swift" }?.1)
        XCTAssertTrue(air.contains("AVRoutePickerView"))
        XCTAssertTrue(air.contains("AVRouteDetector"))
        XCTAssertTrue(air.contains("No AirPlay screens were found"))
        XCTAssertFalse(air.contains("airplay-screen"), "the button must not invent a receiver")
    }
}
