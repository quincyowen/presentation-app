import Foundation

enum ClientMode: String {
    case remote
    case standalone
}

struct RemoteSlide: Identifiable, Equatable {
    var index: Int
    var item: Int
    var title: String
    var section: String
    var lines: [String]
    var id: Int { index }
}

struct RemoteItem: Identifiable, Equatable {
    var index: Int
    var title: String
    var kind: String
    var id: Int { index }
}

enum SectionColorName {
    static func tone(_ section: String) -> String {
        let folded = section.lowercased()
        if folded.contains("chorus") || folded.contains("refrain") { return "chorus" }
        if folded.contains("bridge") { return "bridge" }
        if folded.contains("verse") { return "verse" }
        return "other"
    }
}

enum RemoteCommands {
    static func clearWords() -> [APIRequest] {
        [
            APIRequest(method: "POST", path: "/v1/layers/slide/clear"),
            APIRequest(method: "POST", path: "/v1/layers/lowerThird/clear"),
        ]
    }

    static func clearBackground() -> APIRequest {
        APIRequest(method: "POST", path: "/v1/layers/background/clear")
    }

    static func logo() -> APIRequest {
        APIRequest(method: "POST", path: "/v1/clear-to-logo")
    }

    static func look(_ name: String) -> APIRequest {
        APIRequest(method: "POST", path: "/v1/look", body: ["name": .string(name)])
    }

    static func stage(_ text: String) -> APIRequest {
        APIRequest(method: "POST", path: "/v1/stage/message", body: ["text": .string(text)])
    }

    static func motion(_ look: String) -> APIRequest {
        APIRequest(method: "POST", path: "/v1/motion", body: ["scope": .string("service"), "look": .string(look), "speed": .number(1)])
    }

    static func go(slide: Int) -> APIRequest {
        APIRequest(method: "POST", path: "/v1/go", body: ["slide": .number(Double(slide))])
    }
}

enum DemoService {
    static func items() -> [RemoteItem] {
        [
            RemoteItem(index: 0, title: "Welcome", kind: "header"),
            RemoteItem(index: 1, title: "Amazing Grace", kind: "song"),
            RemoteItem(index: 2, title: "Holy, Holy, Holy", kind: "song"),
        ]
    }

    static func slides() -> [RemoteSlide] {
        [
            RemoteSlide(index: 0, item: 0, title: "Welcome", section: "Welcome", lines: ["Welcome", "We're glad you are here."]),
            RemoteSlide(index: 1, item: 1, title: "Amazing Grace", section: "Verse 1", lines: ["Amazing grace, how sweet the sound", "That saved a wretch like me"]),
            RemoteSlide(index: 2, item: 1, title: "Amazing Grace", section: "Verse 1", lines: ["I once was lost, but now am found", "Was blind, but now I see"]),
            RemoteSlide(index: 3, item: 1, title: "Amazing Grace", section: "Chorus", lines: ["Amazing grace", "How sweet the sound"]),
            RemoteSlide(index: 4, item: 2, title: "Holy, Holy, Holy", section: "Verse", lines: ["Holy, holy, holy! Lord God Almighty", "Early in the morning our song shall rise to thee"]),
            RemoteSlide(index: 5, item: 2, title: "Holy, Holy, Holy", section: "Bridge", lines: ["God in three persons", "Blessed Trinity"]),
        ]
    }
}

enum SlideStrip {
    static func rows(count: Int, compact: Bool) -> [[Int]] {
        RemoteGrid.layout(count: count, columns: compact ? 2 : 3)
    }
}
