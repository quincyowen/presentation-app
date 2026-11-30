import Foundation

// Stub for the PC worker: replace the body of init?(hex:). The API is final.
extension RGBAColor {
    public init?(hex: String) {
        var text = hex.trimmingCharacters(in: .whitespaces)
        if text.hasPrefix("#") {
            text.removeFirst()
        }
        
        if text.count != 6 && text.count != 8 {
            return nil
        }
        
        if !text.allSatisfy({ $0.isHexDigit }) {
            return nil
        }
        
        guard let value = UInt64(text, radix: 16) else {
            return nil
        }
        
        let rgba: UInt64 = text.count == 6 ? (value << 8) | 0xFF : value
        
        self.init(r: Double((rgba >> 24) & 0xFF) / 255, g: Double((rgba >> 16) & 0xFF) / 255, b: Double((rgba >> 8) & 0xFF) / 255, a: Double(rgba & 0xFF) / 255)
    }
}
