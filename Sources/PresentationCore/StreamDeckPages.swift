import Foundation

// Written by the Mac worker (pa17b-swift-streamdeck-pages).
public enum StreamDeckPages {
    public static func pageCount(buttons: [String], keys: Int) -> Int {
        let perPage = max(keys, 1)
        let usable = buttons.count <= perPage ? perPage : max(perPage - 1, 1)
        let pages = max((buttons.count + usable - 1) / usable, 1)
        return pages
    }

    public static func page(buttons: [String], keys: Int, index: Int) -> [String] {
        let perPage = max(keys, 1)
        let usable = buttons.count <= perPage ? perPage : max(perPage - 1, 1)
        let pages = max((buttons.count + usable - 1) / usable, 1)
        
        let clampedIndex = max(0, min(index, pages - 1))
        let start = clampedIndex * usable
        return Array(buttons[start..<min(start + usable, buttons.count)])
    }
}
