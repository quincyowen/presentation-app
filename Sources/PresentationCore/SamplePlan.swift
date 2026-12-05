import Foundation

public enum SamplePlan {
    public static let id = "sample"
    /// Public-domain lyrics (Amazing Grace, John Newton). Chords are inline so the parser can strip them.
    /// Scripture in the sample service is John 1:1-5 from the bundled King James Version.
    /// Nothing here is specific to one congregation.
    public static let chart = """
    VERSE 1
    [G]Amazing grace how [C]sweet the [G]sound
    That [G]saved a [D]wretch like [G]me
    [G]I once was [G7]lost but [C]now I'm [G]found
    Was [Em]blind but [D]now I [G]see

    VERSE 2
    [G]'Twas grace that [C]taught my [G]heart to fear
    And [G]grace my [D]fears re[G]lieved
    How [G]precious [G7]did that [C]grace ap[G]pear
    The [Em]hour I [D]first be[G]lieved

    VERSE 3
    [G]When we've been [C]there ten [G]thousand years
    Bright [G]shining [D]as the [G]sun
    We've [G]no less [G7]days to [C]sing God's [G]praise
    Than [Em]when we [D]first be[G]gun
    """

    public static func make(linesPerSlide: Int = 2) -> ServicePlan {
        let songID = UUID(uuidString: "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1")!
        let scriptureID = UUID(uuidString: "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa2")!
        var slides = PlanBuilder.slides(
            chart: chart,
            itemID: songID,
            title: "Amazing Grace",
            type: .song,
            reference: nil,
            linesPerSlide: linesPerSlide,
            sequence: ["Verse 1", "Verse 2", "Verse 1", "Verse 3"]
        )
        if let scripture = try? ScripturePassages.slides(
            reference: "John 1:1-5",
            translation: "KJV",
            maxLines: linesPerSlide,
            maxCharacters: 0,
            itemID: scriptureID,
            itemIndex: 1
        ) {
            slides.append(contentsOf: scripture)
        }
        return ServicePlan(
            id: id,
            organizationName: "Sample Congregation",
            title: "Sample service",
            slides: slides
        )
    }
}

public enum ColorMath {
    /// Full-range BT.709, matching the GPU convert shader.
    public static func rgbToUyvy(r0: Double, g0: Double, b0: Double, r1: Double, g1: Double, b1: Double) -> (u: UInt8, y0: UInt8, v: UInt8, y1: UInt8) {
        let y0d = 0.2126 * r0 + 0.7152 * g0 + 0.0722 * b0
        let y1d = 0.2126 * r1 + 0.7152 * g1 + 0.0722 * b1
        let cb = -0.114572 * r0 - 0.385428 * g0 + 0.5 * b0
        let cr = 0.5 * r0 - 0.454153 * g0 - 0.045847 * b0
        return (byte(cb + 0.5), byte(y0d), byte(cr + 0.5), byte(y1d))
    }

    public static func unpremultiply(r: Double, g: Double, b: Double, a: Double) -> (Double, Double, Double) {
        guard a > 0.001 else { return (0, 0, 0) }
        return (r / a, g / a, b / a)
    }

    private static func byte(_ value: Double) -> UInt8 {
        UInt8(max(0, min(255, (value * 255).rounded())))
    }
}
