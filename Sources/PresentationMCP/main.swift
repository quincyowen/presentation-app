import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import PresentationCore

struct RPC: Decodable {
    var jsonrpc: String?
    var id: RPCID?
    var method: String?
    var params: Params?
}

enum RPCID: Decodable {
    case int(Int)
    case string(String)
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let int = try? container.decode(Int.self) { self = .int(int); return }
        self = .string(try container.decode(String.self))
    }
    var json: Any { switch self { case .int(let value): return value; case .string(let value): return value } }
}

struct Params: Decodable {
    var name: String?
    var arguments: [String: JSONValue]?
}

enum JSONValue: Decodable {
    case string(String), number(Double), bool(Bool), object([String: JSONValue]), array([JSONValue]), null
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() { self = .null; return }
        if let value = try? container.decode(Bool.self) { self = .bool(value); return }
        if let value = try? container.decode(Double.self) { self = .number(value); return }
        if let value = try? container.decode(String.self) { self = .string(value); return }
        if let value = try? container.decode([String: JSONValue].self) { self = .object(value); return }
        if let value = try? container.decode([JSONValue].self) { self = .array(value); return }
        self = .null
    }
    var any: Any {
        switch self {
        case .string(let value): return value
        case .number(let value): return value
        case .bool(let value): return value
        case .object(let value): return value.mapValues(\.any)
        case .array(let value): return value.map(\.any)
        case .null: return NSNull()
        }
    }
}

let tools: [[String: Any]] = [
    tool("status", "Compositor, output, and input status"),
    tool("live_state", "What is on Preview and Live"),
    tool("next", "Advance to the next slide"),
    tool("previous", "Go back one slide"),
    tool("go_to_slide", "Take a slide live", ["slide": intSchema("Zero-based slide index")]),
    tool("clear_layer", "Clear one layer", ["layer": stringSchema("screenColor, background, liveInput, slide, announcements, overlay, lowerThird, messages, mask, or audio")]),
    tool("clear_all", "Clear every layer"),
    tool("list_outputs", "List outputs"),
    tool("add_output", "Add an output", ["name": stringSchema("Output name"), "kind": stringSchema("ndiFull, virtualOutput, physicalDisplay, window, ndiHX3, decklink, or aja")]),
    tool("remove_output", "Remove an output", ["id": stringSchema("Output id")]),
    tool("list_presets", "Named output presets"),
    tool("go_to_item", "Take a plan item live", ["item": intSchema("Zero-based plan item index")]),
    tool("pick_look", "Switch the program output preset", ["name": stringSchema("Audience, Lower third, Full mix, or Lobby")]),
    tool("set_output_look", "Set the look (preset) of one output", ["output": stringSchema("Output id from list_outputs"), "look": stringSchema("Look name, such as Audience or Lower third (default Audience)")]),
    tool("set_looks", "Set the look of several outputs at once", ["looks": ["type": "array", "description": "Up to 16 entries", "items": ["type": "object", "properties": ["output": stringSchema("Output id"), "look": stringSchema("Look name")]]]]),
    tool("apply_lyric_rules", "Apply lyric rules to a song", ["song": stringSchema("Song id or title"), "rules": stringSchema("Rules text, such as lines_per_slide = 2")]),
    tool("import_planning_center", "Build a service from an offline Planning Center JSON file or fixture. No sign-in.", ["path": stringSchema("Optional .json path"), "plan": stringSchema("Optional plan title for the built-in offline fixture")]),
    tool("route_output", "Assign an AirPlay receiver to an output", ["output": stringSchema("Output id"), "receiver": stringSchema("Receiver id"), "name": stringSchema("Display name"), "resolution": stringSchema("720p, 1080p, or 4k")]),
    tool("set_output_layers", "Choose which layers an output shows", ["output": stringSchema("Output id"), "layers": ["type": "array", "items": stringSchema("Layer name"), "description": "Visual layers"]]),
    tool("list_motion", "List motion backgrounds and the one in use"),
    tool("set_motion", "Set the motion background for the service, a song, or an item", ["scope": stringSchema("service, song, or item"), "id": stringSchema("Song or item id when scope is not service"), "look": stringSchema("drift, bokeh, rays, particles, aurora, waves, linen, embers, or none"), "speed": ["type": "number", "description": "0.25 to 2"]]),
    tool("lookup_scripture", "Look up a passage in a bundled public-domain Bible without adding it to the service", [
        "reference": stringSchema("For example Jn 3:16-18, Ps 23, or Rom 8:28, 31"),
        "translation": stringSchema("KJV, WEB, or ASV. Defaults to the show's translation"),
        "maxLines": intSchema("Maximum lines on a slide"),
        "maxCharacters": intSchema("Maximum characters on a line. 0 keeps each verse on one line"),
    ]),
    tool("search_scripture", "Search one bundled public-domain Bible", [
        "query": stringSchema("Words to find, such as still waters"),
        "translation": stringSchema("KJV, WEB, or ASV. Defaults to the show's translation"),
        "limit": intSchema("Maximum hits, up to 50"),
    ]),
    tool("show_scripture", "Add a passage to the service and take it live", [
        "reference": stringSchema("For example Jn 3:16-18, Ps 23, or Rom 8:28, 31"),
        "translation": stringSchema("KJV, WEB, or ASV. Defaults to the show's translation"),
        "maxLines": intSchema("Maximum lines on a slide"),
        "maxCharacters": intSchema("Maximum characters on a line. 0 keeps each verse on one line"),
    ]),
    tool("sunday_lock", "Freeze or unfreeze setup changes", ["enabled": ["type": "boolean", "description": "True locks setup"]]),
    tool("checklist", "Pre-service checklist"),
    tool("transport", "Multitrack playhead, section, and queued jump"),
    tool("transport_play", "Start multitrack playback"),
    tool("transport_stop", "Stop multitrack playback and return to the start"),
    tool("transport_jump", "Queue or immediately jump to a section", ["section": stringSchema("Section name, such as Chorus"), "immediate": ["type": "boolean", "description": "Jump now instead of waiting for the bar"]]),
    tool("transport_loop", "Loop the current section", ["enabled": ["type": "boolean", "description": "True loops"]]),
    tool("transport_vamp", "Repeat the section until released", ["enabled": ["type": "boolean", "description": "True holds the vamp"]]),
    tool("transport_fade", "Fade out", ["seconds": intSchema("Fade length in seconds")]),
    tool("list_media", "List the media bin", ["query": stringSchema("Search text"), "kind": stringSchema("image, video, audio, or all")]),
    tool("import_media", "Import a file or folder into the media bin", ["path": stringSchema("File or folder path"), "role": stringSchema("media or logo")]),
    tool("set_background", "Set an image or muted video as a background", ["id": stringSchema("Media id from list_media"), "item": intSchema("Service item index"), "slide": stringSchema("Slide id")]),
    tool("toggle_logo", "Show or hide the logo"),
]

func tool(_ name: String, _ description: String, _ properties: [String: Any] = [:]) -> [String: Any] {
    ["name": name, "description": description, "inputSchema": ["type": "object", "properties": properties]]
}
func stringSchema(_ description: String) -> [String: Any] { ["type": "string", "description": description] }
func intSchema(_ description: String) -> [String: Any] { ["type": "integer", "description": description] }

func scriptureBody(_ arguments: [String: JSONValue]) -> [String: Any] {
    var body: [String: Any] = ["reference": arguments["reference"]?.any as? String ?? ""]
    if let translation = arguments["translation"]?.any as? String, !translation.isEmpty { body["translation"] = translation }
    if let lines = arguments["maxLines"]?.any as? Double { body["maxLines"] = Int(lines) }
    if let characters = arguments["maxCharacters"]?.any as? Double { body["maxCharacters"] = Int(characters) }
    return body
}

func port() -> Int {
    if let env = ProcessInfo.processInfo.environment["PRESENTATION_PORT"], let value = Int(env) { return value }
    let home = ProcessInfo.processInfo.environment["PRESENTATION_HOME"] ?? FileManager.default.currentDirectoryPath
    let url = URL(fileURLWithPath: home).appendingPathComponent("run/port")
    if let text = try? String(contentsOf: url), let value = Int(text.trimmingCharacters(in: .whitespacesAndNewlines)) { return value }
    return 8742
}

func callAPI(method: String, path: String, body: [String: Any]?) -> String {
    var request = URLRequest(url: URL(string: "http://127.0.0.1:\(port())\(path)")!)
    request.httpMethod = method
    if let body {
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    }
    let semaphore = DispatchSemaphore(value: 0)
    var result = "{\"error\":\"no response\"}"
    URLSession.shared.dataTask(with: request) { data, _, error in
        if let error { result = "{\"error\":\"\(error.localizedDescription)\"}" }
        else if let data, let text = String(data: data, encoding: .utf8) { result = text }
        semaphore.signal()
    }.resume()
    _ = semaphore.wait(timeout: .now() + 5)
    return result
}

func toolResult(_ name: String, _ arguments: [String: JSONValue]) -> String {
    switch name {
    case "status": return callAPI(method: "GET", path: "/v1/status", body: nil)
    case "live_state": return callAPI(method: "GET", path: "/v1/live", body: nil)
    case "next": return callAPI(method: "POST", path: "/v1/next", body: [:])
    case "previous": return callAPI(method: "POST", path: "/v1/previous", body: [:])
    case "go_to_slide":
        let slide = Int(arguments["slide"]?.any as? Double ?? 0)
        return callAPI(method: "POST", path: "/v1/go", body: ["slide": slide])
    case "clear_layer":
        let layer = arguments["layer"]?.any as? String ?? "slide"
        let allowed = ["screenColor", "background", "liveInput", "slide", "announcements", "overlay", "lowerThird", "messages", "mask", "audio"]
        guard allowed.contains(layer) else { return "{\"error\":\"unknown layer\"}" }
        return callAPI(method: "POST", path: "/v1/layers/\(layer)/clear", body: [:])
    case "clear_all": return callAPI(method: "POST", path: "/v1/clear", body: [:])
    case "list_outputs": return callAPI(method: "GET", path: "/v1/outputs", body: nil)
    case "add_output":
        var body: [String: Any] = ["name": arguments["name"]?.any as? String ?? "Output", "kind": arguments["kind"]?.any as? String ?? "virtualOutput"]
        return callAPI(method: "POST", path: "/v1/outputs", body: body)
    case "remove_output":
        return callAPI(method: "DELETE", path: "/v1/outputs/\(arguments["id"]?.any as? String ?? "")", body: nil)
    case "list_presets": return callAPI(method: "GET", path: "/v1/presets", body: nil)
    case "go_to_item":
        let item = Int(arguments["item"]?.any as? Double ?? 0)
        return callAPI(method: "POST", path: "/v1/items/\(item)/go", body: [:])
    case "pick_look":
        return callAPI(method: "POST", path: "/v1/look", body: ["name": arguments["name"]?.any as? String ?? "Audience"])
    case "lookup_scripture":
        return callAPI(method: "POST", path: "/v1/scripture/lookup", body: scriptureBody(arguments))
    case "search_scripture":
        var search: [String: Any] = ["query": arguments["query"]?.any as? String ?? ""]
        if let translation = arguments["translation"]?.any as? String, !translation.isEmpty { search["translation"] = translation }
        if let limit = arguments["limit"]?.any as? Double { search["limit"] = Int(limit) }
        return callAPI(method: "POST", path: "/v1/scripture/search", body: search)
    case "show_scripture":
        return callAPI(method: "POST", path: "/v1/scripture", body: scriptureBody(arguments))
    case "sunday_lock":
        let enabled = arguments["enabled"]?.any as? Bool ?? true
        return callAPI(method: "POST", path: "/v1/sunday-lock", body: ["enabled": enabled])
    case "checklist": return callAPI(method: "GET", path: "/v1/checklist", body: nil)
    case "transport": return callAPI(method: "GET", path: "/v1/transport", body: nil)
    case "transport_play": return callAPI(method: "POST", path: "/v1/transport/play", body: [:])
    case "transport_stop": return callAPI(method: "POST", path: "/v1/transport/stop", body: [:])
    case "transport_jump":
        return callAPI(method: "POST", path: "/v1/transport/jump", body: ["section": arguments["section"]?.any as? String ?? "", "immediate": arguments["immediate"]?.any as? Bool ?? false])
    case "transport_loop":
        return callAPI(method: "POST", path: "/v1/transport/loop", body: ["enabled": arguments["enabled"]?.any as? Bool ?? true])
    case "transport_vamp":
        return callAPI(method: "POST", path: "/v1/transport/vamp", body: ["enabled": arguments["enabled"]?.any as? Bool ?? true])
    case "transport_fade":
        return callAPI(method: "POST", path: "/v1/transport/fade", body: ["seconds": arguments["seconds"]?.any as? Double ?? 4])
    case "set_output_look": return runCoreTool(SetOutputLookTool.requests(coreArguments(arguments)))
    case "set_looks": return runCoreTool(SetLooksTool.requests(coreArguments(arguments)))
    case "apply_lyric_rules": return runCoreTool(BuildLyricRulesTool.requests(coreArguments(arguments)))
    case "import_planning_center": return runCoreTool(PlanningCenterImportTool.requests(coreArguments(arguments)))
    case "route_output": return runCoreTool(OutputRouteTool.requests(coreArguments(arguments)))
    case "set_output_layers": return runCoreTool(OutputLayersTool.requests(coreArguments(arguments)))
    case "list_media": return runCoreTool(ListMediaTool.requests(coreArguments(arguments)))
    case "import_media": return runCoreTool(ImportMediaTool.requests(coreArguments(arguments)))
    case "set_background": return runCoreTool(SetBackgroundTool.requests(coreArguments(arguments)))
    case "toggle_logo": return runCoreTool(ToggleLogoTool.requests(coreArguments(arguments)))
    case "list_motion": return callAPI(method: "GET", path: "/v1/motion", body: nil)
    case "set_motion":
        switch MotionTool.setRequest(coreArguments(arguments)) {
        case .failure(let error):
            let data = try? JSONSerialization.data(withJSONObject: ["error": error.message])
            return data.flatMap { String(data: $0, encoding: .utf8) } ?? "{\"error\":\"bad arguments\"}"
        case .success(let request):
            return callAPI(method: request.method, path: request.path, body: request.body?.foundationValue as? [String: Any])
        }
    default: return "{\"error\":\"unknown tool\"}"
    }
}

/// Arguments in the core's JSON type, for the high-level tools in PresentationCore.
func coreArguments(_ arguments: [String: JSONValue]) -> [String: PresentationCore.JSONValue] {
    arguments.mapValues { PresentationCore.JSONValue(any: $0.any) }
}

/// Runs the API calls a high-level tool returned, in order, and stops at the first one that reports an error.
func runCoreTool(_ result: Result<[APIRequest], MCPToolError>) -> String {
    switch result {
    case .failure(let error):
        let data = try? JSONSerialization.data(withJSONObject: ["error": error.message])
        return data.flatMap { String(data: $0, encoding: .utf8) } ?? "{\"error\":\"bad arguments\"}"
    case .success(let requests):
        var last = "{}"
        for request in requests {
            last = callAPI(method: request.method, path: request.path, body: request.body?.foundationValue as? [String: Any])
            if last.hasPrefix("{\"error\"") { break }
        }
        return last
    }
}

func respond(_ id: Any, _ result: Any) {
    let object: [String: Any] = ["jsonrpc": "2.0", "id": id, "result": result]
    if let data = try? JSONSerialization.data(withJSONObject: object), var text = String(data: data, encoding: .utf8) {
        text += "\n"
        FileHandle.standardOutput.write(Data(text.utf8))
    }
}

func handle(_ message: Data) {
    guard let rpc = try? JSONDecoder().decode(RPC.self, from: message), let method = rpc.method else { return }
    let id = rpc.id?.json ?? 0
    switch method {
    case "initialize":
        respond(id, ["protocolVersion": "2024-11-05", "capabilities": ["tools": [:]], "serverInfo": ["name": "presentation-app", "version": "0.1.0"]])
    case "notifications/initialized", "initialized":
        break
    case "tools/list":
        respond(id, ["tools": tools])
    case "tools/call":
        let name = rpc.params?.name ?? ""
        let text = toolResult(name, rpc.params?.arguments ?? [:])
        respond(id, ["content": [["type": "text", "text": text]], "isError": text.contains("\"error\"")])
    case "ping":
        respond(id, [:])
    default:
        respond(id, ["error": "unsupported method \(method)"])
    }
}

var buffer = Data()
let input = FileHandle.standardInput
while true {
    let chunk = input.availableData
    if chunk.isEmpty { break }
    buffer.append(chunk)
    while let newline = buffer.firstIndex(of: 10) {
        let line = buffer.subdata(in: buffer.startIndex..<newline)
        buffer.removeSubrange(buffer.startIndex...newline)
        if line.isEmpty { continue }
        if let text = String(data: line, encoding: .utf8), text.lowercased().hasPrefix("content-length") {
            continue
        }
        handle(line)
    }
}
