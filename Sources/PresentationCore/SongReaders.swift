import Foundation
#if canImport(AppKit)
import AppKit
#endif

/// A song read from a file: named groups of slides, in the order to sing them.
public struct SongDocument: Equatable {
    public struct Group: Equatable {
        public var name: String
        public var slides: [[String]]
        public init(name: String, slides: [[String]]) {
            self.name = name
            self.slides = slides
        }
    }

    public var title: String
    public var author = ""
    public var ccli = ""
    public var groups: [Group] = []

    public init(title: String, author: String = "", ccli: String = "", groups: [Group] = []) {
        self.title = title
        self.author = author
        self.ccli = ccli
        self.groups = groups
    }
}

/// Group names from section words ("Verse 2", "[Chorus]", "Pre-Chorus:").
enum SongSections {
    static let words = ["verse", "chorus", "pre-chorus", "prechorus", "pre chorus", "bridge", "tag", "intro", "outro",
                        "ending", "interlude", "instrumental", "vamp", "refrain", "turnaround", "hook"]

    static func name(_ line: String) -> String? {
        var t = line.trimmingCharacters(in: .whitespaces)
        if t.hasPrefix("[") && t.hasSuffix("]") && t.count > 2 { return String(t.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces) }
        if t.hasSuffix(":") { t.removeLast() }
        let lower = t.lowercased()
        for word in words where lower == word || lower.hasPrefix(word + " ") {
            let rest = lower.dropFirst(word.count).trimmingCharacters(in: .whitespaces)
            if rest.isEmpty || rest.allSatisfy({ $0.isNumber || $0 == "x" || $0 == " " || $0 == "(" || $0 == ")" }) {
                return t.capitalized
            }
        }
        return nil
    }

    /// Names for slides whose file gave no group name. A slide's own section
    /// label ("Verse 2") starts a group; without labels, slides that repeat
    /// are the Chorus and each run of other slides is the next Verse.
    static func infer(_ slides: [(label: String?, lines: [String])]) -> [SongDocument.Group] {
        let counts = Dictionary(slides.map { ($0.lines, 1) }, uniquingKeysWith: +)
        let labelled = slides.contains { $0.label != nil }
        var groups: [SongDocument.Group] = []
        var verse = 0
        for slide in slides {
            let name: String
            if labelled {
                name = slide.label ?? groups.last?.name ?? "Verse 1"
            } else if counts[slide.lines, default: 0] > 1 {
                name = "Chorus"
            } else if let last = groups.last, last.name.hasPrefix("Verse") {
                name = last.name
            } else {
                verse += 1
                name = "Verse \(verse)"
            }
            if let last = groups.last, last.name == name {
                groups[groups.count - 1].slides.append(slide.lines)
            } else {
                groups.append(.init(name: name, slides: [slide.lines]))
            }
        }
        return groups
    }

    /// Lines to groups: a section word starts a group, a blank line starts a new slide in it.
    static func groups(from lines: [String]) -> [SongDocument.Group] {
        var groups: [SongDocument.Group] = []
        var name: String?
        var slides: [[String]] = []
        var slide: [String] = []
        func endSlide() { if !slide.isEmpty { slides.append(slide) }; slide = [] }
        func endGroup() {
            endSlide()
            if !slides.isEmpty { groups.append(.init(name: name ?? "Verse 1", slides: slides)) }
            slides = []
        }
        for raw in lines {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if let section = self.name(line) {
                endGroup()
                name = section
            } else if line.isEmpty || ChartParser.isSlideBreak(line) {
                endSlide()
            } else {
                slide.append(line)
            }
        }
        endGroup()
        return groups
    }
}

// MARK: Plain text and SongSelect

enum PlainSongReader {
    static func read(_ text: String, title: String) -> SongDocument {
        var lines = text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n").components(separatedBy: "\n")
        var doc = SongDocument(title: title)
        // SongSelect text: the footer starts at "CCLI Song # 1234".
        if let footer = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces).lowercased().hasPrefix("ccli song") }) {
            doc.ccli = lines[footer].filter(\.isNumber)
            let after = lines[(footer + 1)...].map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            if let author = after.first(where: { !$0.hasPrefix("©") && !$0.lowercased().hasPrefix("ccli") && !$0.lowercased().hasPrefix("for use") }) {
                doc.author = author
            }
            lines = Array(lines[..<footer])
            // SongSelect puts the title alone on the first line.
            if let first = lines.firstIndex(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }),
               SongSections.name(lines[first]) == nil, first + 1 < lines.count,
               lines[first + 1].trimmingCharacters(in: .whitespaces).isEmpty {
                doc.title = lines[first].trimmingCharacters(in: .whitespaces)
                lines.removeSubrange(0...first)
            }
        }
        doc.groups = SongSections.groups(from: lines)
        return doc
    }
}

// MARK: ChordPro

enum ChordProReader {
    static func looksLikeChordPro(_ text: String) -> Bool {
        let t = text.lowercased()
        return t.contains("{title:") || t.contains("{t:") || t.contains("{soc") || t.contains("{start_of_")
    }

    static func read(_ text: String, title: String) -> SongDocument {
        var doc = SongDocument(title: title)
        var out: [String] = []
        var verses = 0
        for raw in text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("{") && line.hasSuffix("}") {
                let body = String(line.dropFirst().dropLast())
                let parts = body.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
                let key = parts[0].lowercased()
                let value = parts.count > 1 ? parts[1] : ""
                switch key {
                case "title", "t": doc.title = value
                case "artist", "author", "composer", "subtitle", "st": if doc.author.isEmpty { doc.author = value }
                case "ccli": doc.ccli = value.filter(\.isNumber)
                case "start_of_chorus", "soc": out.append(""); out.append("[\(value.isEmpty ? "Chorus" : value)]")
                case "start_of_verse", "sov":
                    verses += 1
                    out.append(""); out.append("[\(value.isEmpty ? "Verse \(verses)" : value)]")
                case "start_of_bridge", "sob": out.append(""); out.append("[\(value.isEmpty ? "Bridge" : value)]")
                case "comment", "c", "comment_italic", "ci":
                    if SongSections.name(value) != nil { out.append(""); out.append("[\(SongSections.name(value)!)]") }
                default: break
                }
                continue
            }
            if line.hasPrefix("#") { continue }
            out.append(stripChords(line))
        }
        doc.groups = SongSections.groups(from: out)
        return doc
    }

    static func stripChords(_ line: String) -> String {
        line.replacingOccurrences(of: #"\[[^\]]*\]"#, with: "", options: .regularExpression)
            .split(separator: " ", omittingEmptySubsequences: true).joined(separator: " ")
    }
}

// MARK: OpenLyrics

final class OpenLyricsReader: NSObject, XMLParserDelegate {
    private var doc: SongDocument
    private var path: [String] = []
    private var text = ""
    private var verseName = ""
    private var verses: [(code: String, slides: [[String]])] = []
    private var lines: String?
    private var order = ""

    init(title: String) { doc = SongDocument(title: title) }

    static func read(_ data: Data, title: String) -> SongDocument? {
        let reader = OpenLyricsReader(title: title)
        let parser = XMLParser(data: data)
        parser.delegate = reader
        guard parser.parse() || !reader.verses.isEmpty else { return nil }
        return reader.finish()
    }

    static func groupName(_ code: String) -> String {
        let letter = code.prefix(1).lowercased()
        let number = code.dropFirst().filter(\.isNumber)
        let base: String
        switch letter {
        case "v": base = "Verse"
        case "c": base = "Chorus"
        case "b": base = "Bridge"
        case "p": base = "Pre-Chorus"
        case "e": base = "Ending"
        case "i": base = "Intro"
        case "o": base = "Outro"
        default: base = code.capitalized
        }
        return number.isEmpty ? base : "\(base) \(number)"
    }

    private func finish() -> SongDocument {
        let codes = order.split(separator: " ").map(String.init)
        let ordered = codes.isEmpty ? verses : codes.compactMap { code in verses.first { $0.code == code } }
        doc.groups = (ordered.isEmpty ? verses : ordered).map { SongDocument.Group(name: Self.groupName($0.code), slides: $0.slides) }
        return doc
    }

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String] = [:]) {
        path.append(name)
        text = ""
        switch name {
        case "verse":
            verses.append((attributes["name"] ?? "v\(verses.count + 1)", []))
        case "lines":
            lines = ""
        case "br":
            lines? += "\n"
        default: break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if lines != nil {
            if !path.contains("comment") { lines? += string.replacingOccurrences(of: "\n", with: " ") }
        } else {
            text += string
        }
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        defer { path.removeLast() }
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch name {
        case "title":
            if !value.isEmpty && !sawTitle { doc.title = value; sawTitle = true }
        case "author": if doc.author.isEmpty { doc.author = value }
        case "ccliNo": doc.ccli = value
        case "verseOrder": order = value
        case "line": lines? += "\n"
        case "lines":
            if let raw = lines {
                let slide = raw.components(separatedBy: "\n").map { $0.split(separator: " ").joined(separator: " ") }.filter { !$0.isEmpty }
                if !slide.isEmpty, !verses.isEmpty { verses[verses.count - 1].slides.append(slide) }
            }
            lines = nil
        default: break
        }
        text = ""
    }

    private var sawTitle = false
}

#if canImport(AppKit)
// MARK: ProPresenter

/// RTF from ProPresenter to plain lines.
enum RTFText {
    static func plain(_ data: Data) -> String {
        if let attributed = try? NSAttributedString(data: data, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil) {
            return clean(attributed.string)
        }
        return clean(String(decoding: data, as: UTF8.self))
    }

    static func clean(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{2028}", with: "\n").replacingOccurrences(of: "\r", with: "\n")
            .components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
            .joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// A protobuf message read straight from the wire format, without a schema.
struct ProtoMessage {
    enum Value { case varint(UInt64), bytes(Data), fixed(UInt64) }
    private(set) var fields: [Int: [Value]] = [:]

    init(_ data: Data) {
        let bytes = [UInt8](data)
        var i = 0
        func varint() -> UInt64? {
            var result: UInt64 = 0
            var shift: UInt64 = 0
            while i < bytes.count {
                let b = bytes[i]
                i += 1
                result |= UInt64(b & 0x7f) << shift
                if b & 0x80 == 0 { return result }
                shift += 7
                if shift > 63 { return nil }
            }
            return nil
        }
        while i < bytes.count {
            guard let key = varint() else { return }
            let field = Int(key >> 3)
            switch key & 7 {
            case 0:
                guard let v = varint() else { return }
                fields[field, default: []].append(.varint(v))
            case 1:
                guard i + 8 <= bytes.count else { return }
                var v: UInt64 = 0
                for k in 0..<8 { v |= UInt64(bytes[i + k]) << (8 * UInt64(k)) }
                i += 8
                fields[field, default: []].append(.fixed(v))
            case 2:
                guard let length = varint(), i + Int(length) <= bytes.count else { return }
                fields[field, default: []].append(.bytes(Data(bytes[i..<(i + Int(length))])))
                i += Int(length)
            case 5:
                guard i + 4 <= bytes.count else { return }
                var v: UInt64 = 0
                for k in 0..<4 { v |= UInt64(bytes[i + k]) << (8 * UInt64(k)) }
                i += 4
                fields[field, default: []].append(.fixed(v))
            default:
                return
            }
        }
    }

    func data(_ n: Int) -> Data? {
        for value in fields[n] ?? [] { if case .bytes(let d) = value { return d } }
        return nil
    }

    func message(_ n: Int) -> ProtoMessage? { data(n).map(ProtoMessage.init) }

    func messages(_ n: Int) -> [ProtoMessage] {
        (fields[n] ?? []).compactMap { if case .bytes(let d) = $0 { return ProtoMessage(d) } else { return nil } }
    }

    func string(_ n: Int) -> String? { data(n).flatMap { String(data: $0, encoding: .utf8) } }

    func int(_ n: Int) -> UInt64? {
        for value in fields[n] ?? [] { if case .varint(let v) = value { return v } }
        return nil
    }

    var isEmpty: Bool { fields.isEmpty }
}

/// ProPresenter 7 `.pro`. Field numbers (learned from Churchfront Screens' notes on the format): presentation
/// 3 name, 10 selected arrangement {1 uuid}, 11 arrangements {1 uuid {1}, 2 name, 3 group ids {1}}, 12 groups
/// {1 group {1 uuid {1}, 2 name}, 2 cue ids {1}}, 13 cues {1 uuid {1}, 10 actions}, 14 CCLI {1 author, 6 number}.
/// A slide action is 23 {2 {1 base slide {1 elements {1 graphics {13 text {5 rtf}}}}}}.
enum ProPresenter7Reader {
    static func read(_ data: Data, title: String) -> SongDocument? {
        let m = ProtoMessage(data)
        guard m.fields[13] != nil || m.fields[12] != nil else { return nil }
        var doc = SongDocument(title: title)
        if let ccli = m.message(14) {
            doc.author = ccli.string(1) ?? ccli.string(2) ?? ""
            if let n = ccli.int(6), n > 0 { doc.ccli = String(n) }
        }
        var cueSlides: [String: [String]] = [:]
        var cueLabels: [String: String] = [:]
        for (i, cue) in m.messages(13).enumerated() {
            let id = cue.message(1)?.string(1) ?? "cue-\(i)"
            var text: [String] = []
            for action in cue.messages(10) {
                if cueLabels[id] == nil, let label = action.message(3)?.string(2), let section = SongSections.name(label) { cueLabels[id] = section }
                guard let base = action.message(23)?.message(2)?.message(1) else { continue }
                for element in base.messages(1) {
                    guard let rtf = element.message(1)?.message(13)?.data(5) else { continue }
                    let words = RTFText.plain(rtf)
                    if !words.isEmpty && words != "Double-click to edit" { text.append(contentsOf: words.components(separatedBy: "\n")) }
                }
            }
            if cueLabels[id] == nil, let name = cue.string(2), let section = SongSections.name(name) { cueLabels[id] = section }
            cueSlides[id] = text.filter { !$0.isEmpty }
        }
        // Group name is CueGroup.group(1).name(2). Unnamed groups (common in
        // real libraries) are split by slide labels or inferred from repeats.
        var groupsByID: [String: [SongDocument.Group]] = [:]
        var groupOrder: [String] = []
        for (gi, g) in m.messages(12).enumerated() {
            let info = g.message(1)
            let id = info?.message(1)?.string(1) ?? "group-\(gi)"
            let cues = g.messages(2).compactMap { $0.string(1) }.filter { !(cueSlides[$0] ?? []).isEmpty }
            if let name = (info?.string(2))?.trimmingCharacters(in: .whitespaces), !name.isEmpty {
                groupsByID[id] = [SongDocument.Group(name: name, slides: cues.compactMap { cueSlides[$0] })]
            } else {
                groupsByID[id] = SongSections.infer(cues.map { (cueLabels[$0], cueSlides[$0]!) })
            }
            groupOrder.append(id)
        }
        // Sing the chosen arrangement, else the first one with groups, else the groups as written.
        let arrangements = m.messages(11).map { a in (id: a.message(1)?.string(1) ?? "", groups: a.messages(3).compactMap { $0.string(1) }) }
        let selected = m.message(10)?.string(1)
        let chosen = arrangements.first { $0.id == selected && !$0.groups.isEmpty } ?? arrangements.first { !$0.groups.isEmpty }
        let order = chosen?.groups ?? groupOrder
        doc.groups = order.flatMap { groupsByID[$0] ?? [] }.filter { !$0.slides.isEmpty }
        if doc.groups.isEmpty, !cueSlides.isEmpty {
            doc.groups = [.init(name: "Slides", slides: m.messages(13).enumerated().compactMap { i, c in cueSlides[c.message(1)?.string(1) ?? "cue-\(i)"] }.filter { !$0.isEmpty })]
        }
        return doc.groups.isEmpty ? nil : doc
    }
}

/// ProPresenter 6 `.pro6` (XML): RVSlideGrouping name, RVDisplaySlide, NSString rvXMLIvarName="RTFData" (base64).
final class ProPresenter6Reader: NSObject, XMLParserDelegate {
    private var doc: SongDocument
    private var ivar: String?
    private var buffer = ""
    private var slideText: [String]?

    init(title: String) { doc = SongDocument(title: title) }

    static func read(_ data: Data, title: String) -> SongDocument? {
        let reader = ProPresenter6Reader(title: title)
        let parser = XMLParser(data: data)
        parser.delegate = reader
        _ = parser.parse()
        reader.doc.groups = reader.doc.groups.filter { !$0.slides.isEmpty }
        return reader.doc.groups.isEmpty ? nil : reader.doc
    }

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String] = [:]) {
        switch name {
        case "RVPresentationDocument":
            doc.author = attributes["CCLIAuthor"] ?? ""
            doc.ccli = attributes["CCLISongNumber"] ?? ""
        case "RVSlideGrouping":
            doc.groups.append(.init(name: (attributes["name"] ?? "").isEmpty ? "Group \(doc.groups.count + 1)" : attributes["name"]!, slides: []))
        case "RVDisplaySlide":
            slideText = []
        case "NSString":
            let kind = attributes["rvXMLIvarName"]
            if kind == "RTFData" || kind == "PlainText" { ivar = kind; buffer = "" }
        default: break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if ivar != nil { buffer += string }
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        switch name {
        case "NSString":
            if let kind = ivar, let data = Data(base64Encoded: buffer.trimmingCharacters(in: .whitespacesAndNewlines)) {
                if kind == "RTFData" {
                    slideText?.append(RTFText.plain(data))
                } else if slideText?.isEmpty == true, let s = String(data: data, encoding: .utf8) {
                    slideText?.append(RTFText.clean(s))
                }
            }
            ivar = nil
        case "RVDisplaySlide":
            let lines = (slideText ?? []).flatMap { $0.components(separatedBy: "\n") }
                .filter { !$0.isEmpty && $0 != "Double-click to edit" }
            if !lines.isEmpty {
                if doc.groups.isEmpty { doc.groups.append(.init(name: "Slides", slides: [])) }
                doc.groups[doc.groups.count - 1].slides.append(lines)
            }
            slideText = nil
        default: break
        }
    }
}
#endif

/// Picks the reader by extension, then by a look at the contents.
enum SongReaders {
    static func read(_ data: Data, fileName: String) -> SongDocument? {
        let ext = (fileName as NSString).pathExtension.lowercased()
        let title = (fileName as NSString).deletingPathExtension
        #if canImport(AppKit)
        if ext == "pro" { return ProPresenter7Reader.read(data, title: title) }
        if ext == "pro6" { return ProPresenter6Reader.read(data, title: title) }
        #endif
        guard let text = decode(data) else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if ext == "xml" || ext == "openlyrics" || (trimmed.hasPrefix("<") && trimmed.contains("<song")) {
            return OpenLyricsReader.read(Data(text.utf8), title: title)
        }
        if ["cho", "chordpro", "chopro", "crd", "pro7chordpro"].contains(ext) || ChordProReader.looksLikeChordPro(text) {
            return ChordProReader.read(text, title: title)
        }
        return PlainSongReader.read(text, title: title)
    }

    static func decode(_ data: Data) -> String? {
        if data.contains(0) && !(data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF])) { return nil }
        for encoding in [String.Encoding.utf8, .utf16, .windowsCP1252, .isoLatin1] {
            if let s = String(data: data, encoding: encoding) { return s.hasPrefix("\u{FEFF}") ? String(s.dropFirst()) : s }
        }
        return nil
    }
}
