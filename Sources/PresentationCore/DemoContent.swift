import Foundation

/// Public-domain hymns and a sample Sunday order. No copyrighted lyrics.
public enum DemoContent {
    public static func catalog() -> SongCatalog {
        let songs = [
            amazingGrace,
            holyHolyHoly,
            itIsWell,
            beThouMyVision,
            comeThouFount,
        ]
        let backgrounds = [
            GradientBackground(
                id: "midnight",
                name: "Midnight",
                top: RGBAColor(r: 0.10, g: 0.16, b: 0.32, a: 1),
                bottom: RGBAColor(r: 0.02, g: 0.03, b: 0.06, a: 1)
            ),
            GradientBackground(
                id: "ember",
                name: "Ember",
                top: RGBAColor(r: 0.42, g: 0.18, b: 0.12, a: 1),
                bottom: RGBAColor(r: 0.10, g: 0.04, b: 0.06, a: 1)
            ),
        ]
        let order = [
            ServiceOrderItem(id: "welcome", title: "Welcome", kind: "welcome", songID: nil, lines: ["Welcome", "We're glad you are here."]),
            ServiceOrderItem(id: "order-holy", title: "Holy, Holy, Holy", kind: "song", songID: holyHolyHoly.id, lines: []),
            ServiceOrderItem(id: "order-fount", title: "Come, Thou Fount", kind: "song", songID: comeThouFount.id, lines: []),
            ServiceOrderItem(id: "announcements", title: "Announcements", kind: "announcement", songID: nil, lines: ["Announcements", "Coffee and conversation follow the service."]),
            ServiceOrderItem(id: "order-vision", title: "Be Thou My Vision", kind: "song", songID: beThouMyVision.id, lines: []),
            ServiceOrderItem(id: "order-well", title: "It Is Well with My Soul", kind: "song", songID: itIsWell.id, lines: []),
            ServiceOrderItem(id: "order-grace", title: "Amazing Grace", kind: "song", songID: amazingGrace.id, lines: []),
        ]
        return SongCatalog(
            organizationName: "Sample Congregation",
            serviceTitle: "Sunday Morning",
            songs: songs,
            backgrounds: backgrounds,
            order: order,
            activeBackgroundID: "midnight",
            seeded: true
        )
    }

    public static let amazingGrace = CatalogSong(
        id: "amazing-grace",
        title: "Amazing Grace",
        author: "John Newton, 1779",
        lyrics: """
        Verse 1
        Amazing grace, how sweet the sound
        That saved a wretch like me
        I once was lost, but now am found
        Was blind, but now I see

        Verse 2
        'Twas grace that taught my heart to fear
        And grace my fears relieved
        How precious did that grace appear
        The hour I first believed

        Verse 3
        When we've been there ten thousand years
        Bright shining as the sun
        We've no less days to sing God's praise
        Than when we'd first begun
        """
    )

    public static let holyHolyHoly = CatalogSong(
        id: "holy-holy-holy",
        title: "Holy, Holy, Holy",
        author: "Reginald Heber, 1826",
        lyrics: """
        Verse 1
        Holy, holy, holy! Lord God Almighty
        Early in the morning our song shall rise to thee
        Holy, holy, holy, merciful and mighty
        God in three persons, blessed Trinity

        Verse 2
        Holy, holy, holy! All the saints adore thee
        Casting down their golden crowns around the glassy sea
        Cherubim and seraphim falling down before thee
        Which wert, and art, and evermore shalt be

        Verse 3
        Holy, holy, holy! Though the darkness hide thee
        Though the eye of sinful man thy glory may not see
        Only thou art holy; there is none beside thee
        Perfect in power, in love, and purity

        Verse 4
        Holy, holy, holy! Lord God Almighty
        All thy works shall praise thy name in earth and sky and sea
        Holy, holy, holy, merciful and mighty
        God in three persons, blessed Trinity
        """
    )

    public static let itIsWell = CatalogSong(
        id: "it-is-well",
        title: "It Is Well with My Soul",
        author: "Horatio G. Spafford, 1873",
        lyrics: """
        Verse 1
        When peace like a river attendeth my way
        When sorrows like sea billows roll
        Whatever my lot, thou hast taught me to say
        It is well, it is well with my soul

        Refrain
        It is well with my soul
        It is well, it is well with my soul

        Verse 2
        Though Satan should buffet, though trials should come
        Let this blest assurance control
        That Christ hath regarded my helpless estate
        And hath shed his own blood for my soul

        Verse 3
        My sin, oh the bliss of this glorious thought
        My sin, not in part, but the whole
        Is nailed to the cross, and I bear it no more
        Praise the Lord, praise the Lord, O my soul

        Verse 4
        And Lord, haste the day when my faith shall be sight
        The clouds be rolled back as a scroll
        The trump shall resound, and the Lord shall descend
        Even so, it is well with my soul
        """
    )

    public static let beThouMyVision = CatalogSong(
        id: "be-thou-my-vision",
        title: "Be Thou My Vision",
        author: "Irish hymn, translated Eleanor H. Hull, 1912",
        lyrics: """
        Verse 1
        Be thou my vision, O Lord of my heart
        Naught be all else to me, save that thou art
        Thou my best thought, by day or by night
        Waking or sleeping, thy presence my light

        Verse 2
        Be thou my wisdom, and thou my true word
        I ever with thee and thou with me, Lord
        Thou my great Father, and I thy true son
        Thou in me dwelling and I with thee one

        Verse 3
        Riches I heed not, nor vain, empty praise
        Thou mine inheritance, now and always
        Thou and thou only first in my heart
        High King of heaven, my treasure thou art

        Verse 4
        High King of heaven, my victory won
        May I reach heaven's joys, O bright heaven's Sun
        Heart of my own heart, whatever befall
        Still be my vision, O Ruler of all
        """
    )

    public static let comeThouFount = CatalogSong(
        id: "come-thou-fount",
        title: "Come, Thou Fount",
        author: "Robert Robinson, 1758",
        lyrics: """
        Verse 1
        Come, thou Fount of every blessing
        Tune my heart to sing thy grace
        Streams of mercy, never ceasing
        Call for songs of loudest praise
        Teach me some melodious sonnet
        Sung by flaming tongues above
        Praise the mount; I'm fixed upon it
        Mount of thy redeeming love

        Verse 2
        Here I raise my Ebenezer
        Hither by thy help I'm come
        And I hope, by thy good pleasure
        Safely to arrive at home
        Jesus sought me when a stranger
        Wandering from the fold of God
        He, to rescue me from danger
        Interposed his precious blood

        Verse 3
        O to grace how great a debtor
        Daily I'm constrained to be
        Let thy goodness, like a fetter
        Bind my wandering heart to thee
        Prone to wander, Lord, I feel it
        Prone to leave the God I love
        Here's my heart, O take and seal it
        Seal it for thy courts above
        """
    )
}
