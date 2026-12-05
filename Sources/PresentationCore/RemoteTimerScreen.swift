import Foundation

// Written by the Mac worker (pa13-swift-remote-timer-screen).
public struct RemoteTimerScreen: Equatable {
    public var rows: [RemoteTimerRow]
    public var title: String
    public var emptyText: String?

    public init(rows: [RemoteTimerRow], title: String, emptyText: String?) {
        self.rows = rows
        self.title = title
        self.emptyText = emptyText
    }

    public static func make(from json: JSONValue?) -> RemoteTimerScreen {
        let all = RemoteTimerRows.rows(from: json)
        let rows = all.filter { $0.isOverrun } + all.filter { !$0.isOverrun }
        let title = all.isEmpty ? "Timers" : "Timers (\(all.count))"
        let emptyText = all.isEmpty ? "No timers running" : nil
        return RemoteTimerScreen(rows: rows, title: title, emptyText: emptyText)
    }

    public static func clearRequest(for row: RemoteTimerRow) -> APIRequest? {
        return RemoteTimerRequests.clear(name: row.name)
    }

    public static func quickStartRequests(name: String) -> [APIRequest] {
        return [5, 10, 15, 30].compactMap { RemoteTimerRequests.quickStart(name: name, minutes: $0) }
    }
}
