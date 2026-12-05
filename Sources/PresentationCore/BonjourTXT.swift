import Foundation

// Written by the PC worker (pa11-swift-bonjour-txt-decode).
public enum BonjourTXT {
    public static func decode(_ data: Data) -> [String: String] {
        let bytes = [UInt8](data)
        var result: [String: String] = [:]
        var i = 0
        
        while i < bytes.count {
            let length = Int(bytes[i])
            i += 1
            
            if length == 0 {
                continue
            }
            
            if i + length > bytes.count {
                break
            }
            
            let chunk = Array(bytes[i..<(i + length)])
            i += length
            
            guard let entry = String(bytes: chunk, encoding: .utf8) else {
                continue
            }
            
            // Find the first "=" character
            let idx = entry.firstIndex(of: "=")
            let key: String
            let value: String
            
            if let foundIdx = idx {
                key = String(entry[..<foundIdx])
                value = String(entry[entry.index(after: foundIdx)...])
            } else {
                key = entry
                value = ""
            }
            
            // Skip entries with empty keys and only keep the first occurrence of each key
            guard !key.isEmpty else {
                continue
            }
            
            if result[key] == nil {
                result[key] = value
            }
        }
        
        return result
    }
}
