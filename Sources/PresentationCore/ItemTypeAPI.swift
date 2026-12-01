import Foundation

// Written by the PC worker (pa10-swift-item-type-api).
extension ItemType {
	public init(apiValue: String?) {
		let text = (apiValue ?? "").trimmingCharacters(in: .whitespaces).lowercased()
		if let itemType = ItemType(rawValue: text) {
			self = itemType
		} else {
			self = .announcement
		}
	}
}
