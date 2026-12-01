import Foundation

// Written by the PC worker (pa8-swift-workspace-slug).
public enum WorkspaceSlug {
    public static func isValid(_ text: String) -> Bool {
        guard text.count >= 1 && text.count <= 40 else {
            return false
        }
        
        for c in text {
            guard c.isASCII && (c.isLowercase || c.isNumber || c == "-") else {
                return false
            }
        }
        
        return true
    }
}
