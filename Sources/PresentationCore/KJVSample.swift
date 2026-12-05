import BibleText
import Foundation

/// Public-domain King James text from the bundled Bible. Slides come from the full corpus.
public enum KJVSample {
    public static let id = "kjv"

    /// Name and abbreviation only. The 31,102 verses stay in the compressed corpus.
    public static func translation() -> BibleTranslation {
        let info = BibleCorpus.bundled.translation(id: id)
        return BibleTranslation(
            id: id,
            name: info?.name ?? "King James Version",
            abbreviation: "KJV",
            sourceFormat: "public-domain",
            verses: []
        )
    }

    public static func slides(reference: String, linesPerSlide: Int = 2) -> [PlanSlide]? {
        try? ScripturePassages.slides(reference: reference, translation: "KJV", maxLines: linesPerSlide, maxCharacters: 0)
    }
}
