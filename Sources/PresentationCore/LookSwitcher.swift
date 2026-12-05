import Foundation

// Written by the Mac worker (pa14-swift-look-switcher).
public enum LookSwitcher {
    public static func match(_ name: String, looks: [String]) -> String? {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !n.isEmpty else { return nil }
        
        for look in looks {
            if look.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == n {
                return look
            }
        }
        return nil
    }

    public static func step(from current: String?, looks: [String], by offset: Int) -> String? {
        guard !looks.isEmpty else { return nil }
        
        let currentIndex = match(current ?? "", looks: looks)
        let index = currentIndex.flatMap { looks.firstIndex(of: $0) }
        
        if let index = index {
            return looks[((index + offset) % looks.count + looks.count) % looks.count]
        } else {
            return offset < 0 ? looks.last : looks.first
        }
    }
}
