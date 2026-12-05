import Foundation

// Written by the PC worker (pa10-swift-output-kind-api); AirPlay and the shared name table by the Mac worker (pa12-swift-airplay-output-kind).
extension OutputKind {
	public init(apiValue: String?) {
		if let name = OutputKindNames.canonical(apiValue), let kind = OutputKind(rawValue: name) {
			self = kind
		} else {
			self = .ndiFull
		}
	}
}
