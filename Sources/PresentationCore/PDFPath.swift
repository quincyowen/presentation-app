import Foundation

// Written by the PC worker (pa8-swift-pdf-path).
public enum PDFPath {
    public static func isAllowed(_ path: String) -> Bool {
        guard path.hasPrefix("/") else { return false }
        guard path.lowercased().hasSuffix(".pdf") else { return false }
        guard !path.split(separator: "/").contains("..") else { return false }
        return true
    }
}
