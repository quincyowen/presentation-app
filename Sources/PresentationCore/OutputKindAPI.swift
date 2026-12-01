import Foundation

// Written by the PC worker (pa10-swift-output-kind-api).
extension OutputKind {
	public init(apiValue: String?) {
		let text = (apiValue ?? "").trimmingCharacters(in: .whitespaces).lowercased()
		
		if text == "ndi" {
			self = .ndiFull
		} else if text == "hx" || text == "hx3" {
			self = .ndiHX3
		} else if let caseValue = OutputKind.allCases.first(where: { $0.rawValue.lowercased() == text }) {
			self = caseValue
		} else {
			self = .ndiFull
		}
	}
}
