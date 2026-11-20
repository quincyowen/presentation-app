import Foundation

/// Checks a PowerPoint archive before `/usr/bin/unzip` writes it to disk.
public enum ZipSafety {
    public static let maxUncompressedBytes = 256 * 1024 * 1024

    public static func isSafeEntry(_ name: String) -> Bool {
        if name.isEmpty || name.hasPrefix("/") || name.hasPrefix("\\") || name.contains("\\") || name.contains(":") {
            return false
        }
        let parts = name.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        return !parts.contains("..") && !parts.contains { $0.isEmpty }
    }

    /// Rows from `unzip -l`. The total line has no date, so it is ignored.
    public static func entries(fromListing listing: String) -> [(bytes: Int, name: String)] {
        var rows: [(bytes: Int, name: String)] = []
        for line in listing.split(separator: "\n") {
            let text = String(line)
            guard let regex = try? NSRegularExpression(pattern: #"^\s*(\d+)\s+\d{2}-\d{2}-\d{4}\s+\d{2}:\d{2}\s+(.+?)\s*$"#) else { continue }
            let range = NSRange(text.startIndex..<text.endIndex, in: text)
            guard let match = regex.firstMatch(in: text, range: range),
                  let byteRange = Range(match.range(at: 1), in: text),
                  let nameRange = Range(match.range(at: 2), in: text),
                  let bytes = Int(text[byteRange]) else { continue }
            rows.append((bytes, String(text[nameRange])))
        }
        return rows
    }
}
