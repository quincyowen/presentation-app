import Foundation

// Written by the PC worker (pa10-swift-until-date).
public enum UntilDate {
	public static func parse(_ text: String?) -> Date? {
		guard let trimmedText = text?.trimmingCharacters(in: .whitespaces), !trimmedText.isEmpty else {
			return nil
		}
		
		let formatter = ISO8601DateFormatter()
		formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
		if let date = formatter.date(from: trimmedText) {
			return date
		}
		
		formatter.formatOptions = [.withInternetDateTime]
		return formatter.date(from: trimmedText)
	}
}
