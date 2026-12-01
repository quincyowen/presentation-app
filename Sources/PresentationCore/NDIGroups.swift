import Foundation

// Written by the PC worker (pa10-swift-ndi-groups).
public enum NDIGroups {
	public static func clean(_ text: String?) -> String {
		let parts = (text ?? "").split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
		var uniqueParts: [String] = []
		
		for part in parts {
			if !uniqueParts.contains(part) && !part.isEmpty {
				uniqueParts.append(part)
			}
		}
		
		return uniqueParts.joined(separator: ",")
	}
}
