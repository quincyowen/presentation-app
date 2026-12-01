import Foundation

// Written by the PC worker (pa10-swift-output-name).
public enum OutputName {
	public static func clean(_ name: String?) -> String {
		let text = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
		if text.isEmpty {
			return "Output"
		} else {
			return String(text.prefix(60))
		}
	}
}
