import Foundation

public struct RemotePlanItem: Equatable {
    public var index: Int
    public var title: String
    public var kind: String

    public init(index: Int, title: String, kind: String) {
        self.index = index
        self.title = title
        self.kind = kind
    }
}

public struct RemotePlanSlide: Equatable {
    public var index: Int
    public var item: Int
    public var title: String
    public var section: String
    public var lines: [String]

    public init(index: Int, item: Int, title: String, section: String, lines: [String]) {
        self.index = index
        self.item = item
        self.title = title
        self.section = section
        self.lines = lines
    }
}

/// The service order and slide strip the phone and iPad show.
public enum RemotePlanPayload {
    public static func items(from slides: [PlanSlide]) -> [RemotePlanItem] {
        var seen = Set<Int>()
        var items: [RemotePlanItem] = []
        for slide in slides where seen.insert(slide.itemIndex).inserted {
            items.append(RemotePlanItem(index: slide.itemIndex, title: slide.itemTitle, kind: slide.itemType.rawValue))
        }
        return items
    }

    public static func slides(from slides: [PlanSlide]) -> [RemotePlanSlide] {
        slides.enumerated().map { index, slide in
            RemotePlanSlide(index: index, item: slide.itemIndex, title: slide.itemTitle, section: slide.sectionLabel, lines: slide.lines)
        }
    }

    public static func json(service: String, organization: String, slides: [PlanSlide]) -> [String: Any] {
        [
            "service": service,
            "organization": organization,
            "items": items(from: slides).map { ["index": $0.index, "title": $0.title, "kind": $0.kind] },
            "slides": slides.enumerated().map { index, slide in
                [
                    "index": index,
                    "item": slide.itemIndex,
                    "title": slide.itemTitle,
                    "section": slide.sectionLabel,
                    "lines": slide.lines,
                ] as [String: Any]
            },
        ]
    }
}

/// `presentation://host:port?token=` links and six-digit pairing codes.
public enum RemotePairingLink {
    public static func link(host: String, port: Int, token: String) -> String? {
        guard RemoteURLs.url(endpoint: RemoteEndpoint(host: host, port: port, token: token), path: "/v1/live") != nil else { return nil }
        guard PairingToken.isWellFormed(token) else { return nil }
        return "presentation://\(host):\(port)?token=\(token)"
    }

    public static func parse(_ text: String) -> RemoteEndpoint? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed), url.scheme == "presentation", let host = url.host, let port = url.port else { return nil }
        let token = URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?
            .first { $0.name == "token" }?
            .value
        guard PairingToken.isWellFormed(token) else { return nil }
        return RemoteEndpoint(host: host, port: port, token: token)
    }

    public static func code(from token: String) -> String {
        guard PairingToken.isWellFormed(token) else { return "" }
        var bytes: [UInt8] = []
        var index = token.startIndex
        while index < token.endIndex {
            let next = token.index(index, offsetBy: 2)
            if let byte = UInt8(token[index..<next], radix: 16) { bytes.append(byte) }
            index = next
        }
        return PairingCode.make(from: bytes)
    }
}
