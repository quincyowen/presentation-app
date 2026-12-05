import Foundation

/// A few public-domain King James verses so a reference can become slides without a download.
public enum KJVSample {
    public static let id = "kjv-sample"

    public static func translation() -> BibleTranslation {
        BibleTranslation(
            id: id,
            name: "King James Version",
            abbreviation: "KJV",
            sourceFormat: "public-domain",
            verses: verses
        )
    }

    public static func slides(reference: String, linesPerSlide: Int = 2) -> [PlanSlide]? {
        guard let passage = ScriptureReferenceParser.parse(reference) else { return nil }
        return BibleLibrary.slides(passage: passage, bible: translation(), linesPerSlide: linesPerSlide)
    }

    private static let verses: [BibleVerse] = [
        BibleVerse(book: "John", chapter: 1, verse: 1, text: "In the beginning was the Word, and the Word was with God, and the Word was God."),
        BibleVerse(book: "John", chapter: 1, verse: 2, text: "The same was in the beginning with God."),
        BibleVerse(book: "John", chapter: 1, verse: 3, text: "All things were made by him; and without him was not any thing made that was made."),
        BibleVerse(book: "John", chapter: 1, verse: 4, text: "In him was life; and the life was the light of men."),
        BibleVerse(book: "John", chapter: 1, verse: 5, text: "And the light shineth in darkness; and the darkness comprehended it not."),
        BibleVerse(book: "John", chapter: 3, verse: 16, text: "For God so loved the world, that he gave his only begotten Son, that whosoever believeth in him should not perish, but have everlasting life."),
        BibleVerse(book: "John", chapter: 3, verse: 17, text: "For God sent not his Son into the world to condemn the world; but that the world through him might be saved."),
        BibleVerse(book: "John", chapter: 3, verse: 18, text: "He that believeth on him is not condemned: but he that believeth not is condemned already, because he hath not believed in the name of the only begotten Son of God."),
        BibleVerse(book: "Psalms", chapter: 23, verse: 1, text: "The LORD is my shepherd; I shall not want."),
        BibleVerse(book: "Psalms", chapter: 23, verse: 2, text: "He maketh me to lie down in green pastures: he leadeth me beside the still waters."),
        BibleVerse(book: "Psalms", chapter: 23, verse: 3, text: "He restoreth my soul: he leadeth me in the paths of righteousness for his name's sake."),
        BibleVerse(book: "Psalms", chapter: 23, verse: 4, text: "Yea, though I walk through the valley of the shadow of death, I will fear no evil: for thou art with me; thy rod and thy staff they comfort me."),
        BibleVerse(book: "Matthew", chapter: 5, verse: 3, text: "Blessed are the poor in spirit: for theirs is the kingdom of heaven."),
        BibleVerse(book: "Matthew", chapter: 5, verse: 4, text: "Blessed are they that mourn: for they shall be comforted."),
    ]
}
