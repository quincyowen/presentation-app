import BibleText
import Foundation

/// Turns a reference into plan slides, using the bundled KJV, WEB, and ASV.
public enum ScripturePassages {
    public static func names() -> [String] {
        BibleCorpus.bundled.info.map { "\($0.abbreviation) — \($0.name)" }
    }

    public static func bibles() -> [[String: Any]] {
        BibleCorpus.bundled.info.map {
            ["id": $0.id, "name": $0.name, "abbreviation": $0.abbreviation, "verses": $0.verseCount]
        }
    }

    public static func slides(reference: String, translation: String, maxLines: Int, maxCharacters: Int, itemID: UUID = UUID(), itemIndex: Int = 0) throws -> [PlanSlide] {
        let reading = try BibleCorpus.bundled.lookup(reference, translation: translation, maxLines: maxLines, maxCharacters: maxCharacters)
        return reading.slides.map { slide in
            PlanSlide(
                id: UUID(),
                itemID: itemID,
                itemTitle: reading.reference,
                itemType: .scripture,
                sectionLabel: "Scripture",
                lines: slide.lines,
                reference: slide.footer,
                itemIndex: itemIndex
            )
        }
    }

    public static func lookup(reference: String, translation: String, maxLines: Int, maxCharacters: Int) throws -> [String: Any] {
        let reading = try BibleCorpus.bundled.lookup(reference, translation: translation, maxLines: maxLines, maxCharacters: maxCharacters)
        return object(reading)
    }

    public static func search(query: String, translation: String, limit: Int) throws -> [String: Any] {
        let hits = try BibleCorpus.bundled.search(query, translation: translation, limit: limit)
        let chosen = BibleCorpus.bundled.translation(id: translation)?.abbreviation ?? translation
        return [
            "translation": chosen,
            "query": query,
            "hits": hits.map { hit in
                [
                    "book": hit.book,
                    "chapter": hit.chapter,
                    "verse": hit.verse,
                    "text": hit.text,
                    "reference": hit.reference,
                ]
            },
        ]
    }

    private static func object(_ reading: ScriptureReading) -> [String: Any] {
        [
            "translation": reading.translation,
            "reference": reading.reference,
            "verses": reading.verses.map { verse in
                [
                    "book": verse.book,
                    "chapter": verse.chapter,
                    "verse": verse.verse,
                    "text": verse.text,
                    "reference": verse.reference,
                ]
            },
            "slides": reading.slides.map { ["lines": $0.lines, "reference": $0.footer] },
        ]
    }
}
