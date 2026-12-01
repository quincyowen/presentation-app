import Foundation

// Written by the PC worker (pa10-swift-frame-rate-parts).
public enum FrameRateParts {
	public static func isValid(numerator: Int, denominator: Int) -> Bool {
		guard denominator == 1 || denominator == 1001 else { return false }
		guard numerator > 0 else { return false }
		let fps = Double(numerator) / Double(denominator)
		return fps >= 1 && fps <= 240
	}
}
