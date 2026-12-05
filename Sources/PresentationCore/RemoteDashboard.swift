import Foundation

// Written by the Mac worker (pa12-swift-remote-dashboard).
public struct RemoteDashboard: Equatable {
    public var live: RemoteLiveSummary
    public var timers: [RemoteTimerRow]
    public var macroGrid: [[RemoteMacroRow]]
    public var hasOverrun: Bool
    public var statusLine: String

    public init(live: RemoteLiveSummary, timers: [RemoteTimerRow], macroGrid: [[RemoteMacroRow]], hasOverrun: Bool, statusLine: String) {
        self.live = live
        self.timers = timers
        self.macroGrid = macroGrid
        self.hasOverrun = hasOverrun
        self.statusLine = statusLine
    }

    /// Builds the main Remote screen from the answers of GET /v1/live, GET /v1/timers and GET /v1/cues.
    public static func make(live: JSONValue?, timers: JSONValue?, cues: JSONValue?, columns: Int) -> RemoteDashboard {
        let summary = RemoteLiveSummary.make(from: live)
        let rows = RemoteTimerRows.rows(from: timers)
        let macros = RemoteMacroRows.rows(from: cues)
        let macroGrid = RemoteGrid.layout(count: macros.count, columns: columns).map { row in
            row.map { index in macros[index] }
        }
        let hasOverrun = rows.contains { $0.isOverrun }
        let statusLine = [summary.title, summary.section, summary.position]
            .filter { !$0.isEmpty }
            .joined(separator: " \u{00B7} ")
        let finalStatusLine = statusLine.isEmpty ? "Nothing live" : statusLine
        
        return RemoteDashboard(live: summary, timers: rows, macroGrid: macroGrid, hasOverrun: hasOverrun, statusLine: finalStatusLine)
    }

    /// The three calls that refresh the screen, in order.
    public static func refreshRequests() -> [APIRequest] {
        return [
            APIRequest(method: "GET", path: "/v1/live"),
            APIRequest(method: "GET", path: "/v1/timers"),
            APIRequest(method: "GET", path: "/v1/cues")
        ]
    }
}
