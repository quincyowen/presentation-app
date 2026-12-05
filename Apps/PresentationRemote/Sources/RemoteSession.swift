import Foundation

@MainActor
final class RemoteSession: ObservableObject {
    @Published var mode: ClientMode = .remote
    @Published var paired = false
    @Published var presenting = false
    @Published var slides: [RemoteSlide] = []
    @Published var items: [RemoteItem] = []
    @Published var liveIndex = 0
    @Published var summary = RemoteLiveSummary(title: "", section: "", position: "", previewTitle: "", clearedLayers: 0)
    @Published var macros: [RemoteMacroRow] = [
        RemoteMacroRow(id: "clear-all", title: "Clear all", detail: "Hide every layer."),
        RemoteMacroRow(id: "clear-lyrics", title: "Clear words", detail: "Clear the slide and the lower third."),
        RemoteMacroRow(id: "blackout", title: "Blackout", detail: "Hold a black screen."),
    ]
    @Published var timers: [RemoteTimerRow] = []
    @Published var looks = ["Audience", "Lower third", "Full mix", "Lobby"]
    @Published var motionLooks = ["drift", "bokeh", "rays", "particles", "aurora", "waves", "linen", "embers"]
    @Published var motion = "drift"
    @Published var handoff = HandoffState.online
    @Published var connection = RemoteConnectionState.disconnected
    @Published var status = "Not paired"
    @Published var host = "127.0.0.1"
    @Published var portText = "8742"
    @Published var code = ""
    @Published var link = ""
    @Published var stageDraft = ""
    @Published var selectedItem = 0
    @Published var phoneTab = 0
    @Published var discovered: [BonjourService] = []
    @Published var showScanner = false

    private var client: RemoteClient?
    private let transport: RemoteTransport

    init(transport: RemoteTransport = URLSessionTransport()) {
        self.transport = transport
        if CommandLine.arguments.contains("-present") {
            loadDemo(presenting: true)
        } else if CommandLine.arguments.contains("-preview") {
            loadDemo(presenting: false)
        }
        if CommandLine.arguments.contains("-slides") {
            phoneTab = 1
            selectedItem = 1
        }
        if CommandLine.arguments.contains("-more") { phoneTab = 2 }
    }

    func loadDemo(presenting: Bool) {
        mode = presenting ? .standalone : .remote
        paired = true
        self.presenting = presenting
        slides = DemoService.slides()
        items = DemoService.items()
        liveIndex = 0
        selectedItem = 0
        refreshSummary()
        status = presenting ? "On this device" : "Preview"
        connection = .connected
        handoff = .online
    }

    func openStandalone() {
        loadDemo(presenting: true)
    }

    func noteDiscovery(_ service: BonjourService) {
        discovered = BonjourDirectory.merge(discovered, adding: service)
        guard let endpoint = BonjourEndpoint.make(from: service, token: nil) else { return }
        if !paired {
            host = endpoint.host
            portText = String(endpoint.port)
            status = "Found \(BonjourNames.display(service.name))"
        }
    }

    @discardableResult
    func acceptQR(_ text: String) -> Bool {
        guard let endpoint = RemotePairingLink.parse(text) else {
            status = "That code is not a pairing link."
            return false
        }
        link = text
        host = endpoint.host
        portText = String(endpoint.port)
        connect(endpoint)
        return true
    }

    func pair() {
        if let endpoint = RemotePairingLink.parse(link) {
            connect(endpoint)
            return
        }
        let port = Int(portText) ?? 8742
        let digits = code.filter(\.isNumber)
        guard digits.count == 6 || link.isEmpty else {
            status = "Enter a 6-digit code or a pairing link."
            return
        }
        connect(RemoteEndpoint(host: host.trimmingCharacters(in: .whitespaces), port: port, token: nil))
    }

    func connect(_ endpoint: RemoteEndpoint) {
        client = RemoteClient(endpoint: endpoint) { [transport] url, method, body, authorization in
            transport.send(url: url, method: method, body: body, authorization: authorization)
        }
        mode = .remote
        paired = true
        presenting = false
        connection = client?.state ?? .connecting
        status = "Paired with \(endpoint.host)"
        Task { await refresh() }
    }

    func next() { step(1) }
    func back() { step(-1) }

    func go(to index: Int) {
        let target = SlideIndex.clamp(index, count: slides.count)
        guard slides.indices.contains(target) else { return }
        if mode == .standalone || client == nil {
            liveIndex = target
            selectedItem = slides[liveIndex].item
            refreshSummary()
            return
        }
        Task { await send(RemoteCommands.go(slide: target)) }
    }

    func clearWords() { Task { await send(RemoteCommands.clearWords()) } }
    func clearBackground() { Task { await send(RemoteCommands.clearBackground()) } }
    func showLogo() { Task { await send(RemoteCommands.logo()) } }
    func clearAll() { Task { await send(APIRequest(method: "POST", path: "/v1/clear")) } }
    func pickLook(_ name: String) { Task { await send(RemoteCommands.look(name)) } }
    func fireMacro(_ id: String) {
        guard let request = RemoteMacroRequest.fire(id: id) else { return }
        Task { await send(request) }
    }
    func startTimer() {
        guard let request = RemoteTimerRequests.quickStart(name: "Sermon", minutes: 20) else { return }
        Task { await send(request) }
    }
    func sendStage() { Task { await send(RemoteCommands.stage(stageDraft)) } }
    func pickMotion(_ look: String) {
        motion = look
        Task { await send(RemoteCommands.motion(look)) }
    }

    var liveSlide: RemoteSlide? { slides.indices.contains(liveIndex) ? slides[liveIndex] : nil }
    var nextSlide: RemoteSlide? {
        let next = liveIndex + 1
        return slides.indices.contains(next) ? slides[next] : nil
    }

    private func step(_ delta: Int) {
        if mode == .standalone || client == nil {
            liveIndex = SlideIndex.clamp(liveIndex + delta, count: slides.count)
            if let slide = liveSlide { selectedItem = slide.item }
            refreshSummary()
            return
        }
        let request = delta > 0 ? APIRequest(method: "POST", path: "/v1/next") : APIRequest(method: "POST", path: "/v1/previous")
        Task { await send(request) }
    }

    private func send(_ request: APIRequest) async {
        await send([request])
    }

    private func send(_ requests: [APIRequest]) async {
        guard var client else { return }
        var failed = false
        for request in requests {
            if case .failure = client.call(request) { failed = true; break }
        }
        self.client = client
        connection = client.state
        if failed {
            handoff = HandoffStates.next(handoff, .deviceLost)
            let policy = HandoffPolicyText.parse("ask")
            status = policy == .ask ? "Connection lost. Ask before handing off." : "Connection lost."
        } else if connection == .connected {
            handoff = HandoffStates.next(.lost, .deviceBack)
        }
        await refresh()
    }

    func refresh() async {
        guard var client else { return }
        if case .success(let live) = client.live() {
            summary = RemoteLiveSummary.make(from: live)
            if let index = live["liveIndex"]?.int { liveIndex = index }
        }
        if case .success(let plan) = client.call(APIRequest(method: "GET", path: "/v1/plan")) {
            applyPlan(plan)
        }
        if case .success(let cues) = client.call(APIRequest(method: "GET", path: "/v1/cues")) {
            let rows = RemoteMacroRows.rows(from: cues)
            if !rows.isEmpty { macros = rows }
        }
        if case .success(let timersJSON) = client.call(APIRequest(method: "GET", path: "/v1/timers")) {
            timers = RemoteTimerRows.rows(from: timersJSON)
        }
        if case .success(let motionJSON) = client.call(APIRequest(method: "GET", path: "/v1/motion")) {
            let names = motionJSON["looks"]?.array?.compactMap { $0["id"]?.string } ?? []
            if !names.isEmpty { motionLooks = names }
            if let look = motionJSON["current"]?["look"]?.string { motion = look }
        }
        self.client = client
        connection = client.state
        if let slide = liveSlide { selectedItem = slide.item }
    }

    private func applyPlan(_ json: JSONValue) {
        let parsedItems = json["items"]?.array?.compactMap { row -> RemoteItem? in
            guard let index = row["index"]?.int else { return nil }
            return RemoteItem(index: index, title: row["title"]?.string ?? "Item", kind: row["kind"]?.string ?? "other")
        } ?? []
        let parsedSlides = json["slides"]?.array?.compactMap { row -> RemoteSlide? in
            guard let index = row["index"]?.int else { return nil }
            let lines = row["lines"]?.array?.compactMap(\.string) ?? []
            return RemoteSlide(index: index, item: row["item"]?.int ?? 0, title: row["title"]?.string ?? "", section: row["section"]?.string ?? "", lines: lines)
        } ?? []
        if !parsedItems.isEmpty { items = parsedItems }
        if !parsedSlides.isEmpty { slides = parsedSlides }
        refreshSummary()
    }

    private func refreshSummary() {
        let slide = liveSlide
        let next = nextSlide
        summary = RemoteLiveSummary(
            title: slide?.title ?? "",
            section: slide?.section ?? "",
            position: SlideCounter.text(index: liveIndex, count: slides.count),
            previewTitle: next?.lines.first ?? "End of service",
            clearedLayers: 0
        )
    }
}

protocol RemoteTransport: Sendable {
    func send(url: URL, method: String, body: Data?, authorization: String?) -> RemoteExchange
}

struct URLSessionTransport: RemoteTransport {
    func send(url: URL, method: String, body: Data?, authorization: String?) -> RemoteExchange {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.httpBody = body
        if body != nil { request.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        if let authorization { request.setValue(authorization, forHTTPHeaderField: "Authorization") }
        let semaphore = DispatchSemaphore(value: 0)
        var status = 0
        var data = Data()
        URLSession.shared.dataTask(with: request) { payload, response, _ in
            status = (response as? HTTPURLResponse)?.statusCode ?? 0
            data = payload ?? Data()
            semaphore.signal()
        }.resume()
        _ = semaphore.wait(timeout: .now() + 4)
        return RemoteExchange(status: status, data: data)
    }
}
