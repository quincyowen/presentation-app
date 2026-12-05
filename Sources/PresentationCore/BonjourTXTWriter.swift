import Foundation

// Written by the PC worker (pa11-swift-bonjour-txt-encode).
public enum BonjourTXTWriter {
    public static func encode(_ values: [String: String]) -> Data {
        var result = Data()
        
        // Sort keys in alphabetical order
        let sortedKeys = values.keys.sorted()
        
        for key in sortedKeys {
            // Skip empty keys
            if key.isEmpty {
                continue
            }
            
            let value = values[key]!
            let keyValueString = "\(key)=\(value)"
            let bytes = Array(keyValueString.utf8)
            
            // Skip if longer than 255 bytes
            if bytes.count > 255 {
                continue
            }
            
            // Append length byte followed by the bytes
            result.append(UInt8(bytes.count))
            result.append(contentsOf: bytes)
        }
        
        return result
    }
}
