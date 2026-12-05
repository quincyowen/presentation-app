#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif
import Foundation

public protocol ShowControl: AnyObject {
    func apiStatus() -> [String: Any]
    func apiLive() -> [String: Any]
    func apiNext()
    func apiPrevious()
    func apiGo(slide: Int)
    func apiClearLayer(_ name: String)
    func apiClearAll()
    func apiOutputs() -> [[String: Any]]
    func apiAddOutput(_ body: [String: Any]) throws -> [String: Any]
    func apiRemoveOutput(_ id: UUID)
    func apiApplyPreset(output: UUID, name: String) throws
    func apiPresets() -> [[String: Any]]
    func apiSetTransition(layer: String, kind: String, duration: Double)
    func apiSources() -> [[String: Any]]
    func apiSetLiveInput(_ body: [String: Any]) throws
    func apiAudioPlay(fadeIn: Double, bed: Bool)
    func apiAudioStop(fadeOut: Double)
    func apiAudioDevices() -> [[String: Any]]
    func apiSetAudioDevice(_ id: UInt32)
    func apiSetText(layer: String, text: String)
    func apiSetMask(enabled: Bool, inset: Double)
    func apiSetColor(layer: String, color: RGBAColor)
    func apiFireCue(_ id: String) throws
    func apiPlugins() -> [[String: Any]]
    func apiShutdown()
    func apiGoToItem(_ index: Int)
    func apiStepItem(_ step: Int) -> Bool
    func apiGoToSection(_ name: String) -> Bool
    func apiBibles() -> [[String: Any]]
    func apiLookupScripture(reference: String, translation: String?, maxLines: Int?, maxCharacters: Int?) throws -> [String: Any]
    func apiSearchScripture(query: String, translation: String?, limit: Int?) throws -> [String: Any]
    func apiShowScripture(reference: String, translation: String?, maxLines: Int?, maxCharacters: Int?) throws
    func apiPickLook(_ name: String) throws
    func apiSetSundayLock(_ enabled: Bool)
    func apiChecklist() -> [[String: Any]]
    func apiImportFile(_ path: String) throws
    func apiBuildSongs() -> [[String: Any]]
    func apiSaveSong(_ body: [String: Any]) throws
    func apiAddItem(title: String, type: String)
    func apiDeleteItem(id: String)
    func apiMoveItem(id: String, direction: Int)
    func apiSwitchWorkspace(_ slug: String)
    func apiSyncPlanningApp(_ url: String)
    func apiAcceptPending()
    func apiExportPDF(_ path: String) throws
    func apiCameras() -> [[String: Any]]
    func apiDisplays() -> [[String: Any]]
    func apiSimulateDisplays(offline: [String])
    func apiSetAlphaMode(output: UUID, mode: String)
    func apiNoteScreenLock(_ locked: Bool)
    func apiStartTimer(_ body: [String: Any])
    func apiClearTimer(_ name: String)
    func apiShowFilledMessage(template: String, fields: [String: String])
    func apiShowProp(_ name: String)
    func apiSetStageMessage(_ text: String)
    func apiSetAutoAdvance(_ seconds: Double)
    func apiTransport() -> [String: Any]
    func apiTransportPlay()
    func apiTransportStop()
    func apiTransportJump(section: String, immediate: Bool)
    func apiTransportLoop(_ enabled: Bool)
    func apiTransportVamp(_ enabled: Bool)
    func apiTransportFade(seconds: Double?)
    func apiTransportDemo()
    func apiTransportImmediate(_ enabled: Bool)
    func apiLoadDemoService() throws
    func apiClearToLogo()
    func apiApplyLyricRules(_ body: [String: Any]) throws -> [String: Any]
    func apiImportPlanningCenter(_ body: [String: Any]) throws -> [String: Any]
    func apiRouteOutput(_ id: UUID, _ body: [String: Any]) throws -> [String: Any]
    func apiSetOutputLayers(_ id: UUID, _ layers: [String]) throws -> [String: Any]
    /// `enabled == nil` toggles. True shows the logo. False hides it.
    func apiSetLogo(enabled: Bool?)
    func apiMedia() -> [[String: Any]]
    func apiSetBackground(id: String, scope: String) throws -> [String: Any]
    func apiMotion() -> [String: Any]
    func apiSetMotion(_ body: [String: Any]) throws -> [String: Any]
    func apiPlan() -> [String: Any]
    func apiPairing() -> [String: Any]
    func apiPairingToken() -> String
    func apiRotatePairing() -> [String: Any]
}

extension ShowControl {
    func apiGoToItem(_ index: Int) {}
    func apiStepItem(_ step: Int) -> Bool { false }
    func apiGoToSection(_ name: String) -> Bool { false }
    func apiBibles() -> [[String: Any]] { [] }
    func apiLookupScripture(reference: String, translation: String?, maxLines: Int?, maxCharacters: Int?) throws -> [String: Any] {
        throw PluginError.unavailable("Scripture lookup is not available")
    }
    func apiSearchScripture(query: String, translation: String?, limit: Int?) throws -> [String: Any] {
        throw PluginError.unavailable("Scripture search is not available")
    }
    func apiShowScripture(reference: String, translation: String?, maxLines: Int?, maxCharacters: Int?) throws {
        throw PluginError.unavailable("Scripture is not available")
    }
    func apiPickLook(_ name: String) throws {}
    func apiSetSundayLock(_ enabled: Bool) {}
    func apiChecklist() -> [[String: Any]] { [] }
    func apiImportFile(_ path: String) throws {}
    func apiBuildSongs() -> [[String: Any]] { [] }
    func apiSaveSong(_ body: [String: Any]) throws {}
    func apiAddItem(title: String, type: String) {}
    func apiDeleteItem(id: String) {}
    func apiMoveItem(id: String, direction: Int) {}
    func apiSwitchWorkspace(_ slug: String) {}
    func apiSyncPlanningApp(_ url: String) {}
    func apiAcceptPending() {}
    func apiExportPDF(_ path: String) throws {}
    func apiCameras() -> [[String: Any]] { [] }
    func apiDisplays() -> [[String: Any]] { [] }
    func apiSimulateDisplays(offline: [String]) {}
    func apiSetAlphaMode(output: UUID, mode: String) {}
    func apiNoteScreenLock(_ locked: Bool) {}
    func apiStartTimer(_ body: [String: Any]) {}
    func apiClearTimer(_ name: String) {}
    func apiShowFilledMessage(template: String, fields: [String: String]) {}
    func apiShowProp(_ name: String) {}
    func apiSetStageMessage(_ text: String) {}
    func apiSetAutoAdvance(_ seconds: Double) {}
    func apiTransport() -> [String: Any] { [:] }
    func apiTransportPlay() {}
    func apiTransportStop() {}
    func apiTransportJump(section: String, immediate: Bool) {}
    func apiTransportLoop(_ enabled: Bool) {}
    func apiTransportVamp(_ enabled: Bool) {}
    func apiTransportFade(seconds: Double?) {}
    func apiTransportDemo() {}
    func apiTransportImmediate(_ enabled: Bool) {}
    func apiLoadDemoService() throws {}
    func apiClearToLogo() {}
    func apiApplyLyricRules(_ body: [String: Any]) throws -> [String: Any] {
        throw PluginError.unavailable("not available in this build yet")
    }
    func apiImportPlanningCenter(_ body: [String: Any]) throws -> [String: Any] {
        throw PluginError.unavailable("not available in this build yet")
    }
    func apiRouteOutput(_ id: UUID, _ body: [String: Any]) throws -> [String: Any] {
        throw PluginError.unavailable("not available in this build yet")
    }
    func apiSetOutputLayers(_ id: UUID, _ layers: [String]) throws -> [String: Any] {
        throw PluginError.unavailable("not available in this build yet")
    }
    func apiSetLogo(enabled: Bool?) {}
    func apiMedia() -> [[String: Any]] { [] }
    func apiSetBackground(id: String, scope: String) throws -> [String: Any] {
        throw PluginError.unavailable("not available in this build yet")
    }
    func apiMotion() -> [String: Any] { ["looks": MotionLibrary.listJSON(), "current": ["look": MotionLibrary.defaultLook]] }
    func apiSetMotion(_ body: [String: Any]) throws -> [String: Any] {
        throw PluginError.unavailable("not available in this build yet")
    }
    func apiPlan() -> [String: Any] { ["service": "", "organization": "", "items": [], "slides": []] }
    func apiPairing() -> [String: Any] { ["code": "", "display": "", "token": ""] }
    func apiPairingToken() -> String { "" }
    func apiRotatePairing() -> [String: Any] { apiPairing() }
}

public struct ControlResponse {
    var status: Int
    var json: Any
    var extraHeaders: [String: String] = [:]

    static func ok(_ json: Any) -> ControlResponse { ControlResponse(status: 200, json: json) }
    static func error(_ status: Int, _ message: String) -> ControlResponse {
        ControlResponse(status: status, json: ["error": message])
    }
}

public final class ControlRouter {
    public weak var control: ShowControl?
    /// Media bin and logo layer. Nil until the app attaches the library on disk.
    public var mediaLibrary: MediaLibraryService?
    var socketCount: () -> Int = { 0 }

    public init() {}

    func handle(method: String, path: String, body: Data, clientHost: String = "127.0.0.1", authorization: String? = nil) -> ControlResponse {
        guard let control else {
            return .error(503, "Show control is not attached")
        }
        if let message = RemoteGate.denial(host: clientHost, authorization: authorization, token: control.apiPairingToken()) {
            return ControlResponse(status: 401, json: ["error": message], extraHeaders: ["WWW-Authenticate": "Bearer"])
        }
        let parts = path.split(separator: "?").first.map(String.init) ?? path
        let segments = parts.split(separator: "/").map(String.init)
        let json = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any] ?? [:]
        do {
            if method == "GET" && segments == ["v1", "status"] {
                var status = control.apiStatus()
                status["websocketClients"] = socketCount()
                return .ok(status)
            }
            if method == "GET" && segments == ["v1", "live"] { return .ok(control.apiLive()) }
            if method == "POST" && segments == ["v1", "next"] { control.apiNext(); return .ok(control.apiLive()) }
            if method == "POST" && segments == ["v1", "previous"] { control.apiPrevious(); return .ok(control.apiLive()) }
            if method == "POST" && segments == ["v1", "go"] {
                control.apiGo(slide: intValue(json["slide"]) ?? intValue(json["index"]) ?? 0)
                return .ok(control.apiLive())
            }
            if method == "POST" && segments == ["v1", "clear"] { control.apiClearAll(); return .ok(control.apiLive()) }
            if method == "POST" && segments == ["v1", "clear-to-logo"] { control.apiClearToLogo(); return .ok(control.apiLive()) }
            if method == "POST" && segments == ["v1", "service", "demo"] {
                try control.apiLoadDemoService()
                return .ok(control.apiLive())
            }
            if method == "GET" && segments == ["v1", "plan"] { return .ok(control.apiPlan()) }
            if method == "GET" && segments == ["v1", "pairing"] { return .ok(control.apiPairing()) }
            if method == "POST" && segments == ["v1", "pairing", "rotate"] { return .ok(control.apiRotatePairing()) }
            if method == "GET" && segments == ["v1", "motion"] { return .ok(control.apiMotion()) }
            if method == "POST" && segments == ["v1", "motion"] { return .ok(try control.apiSetMotion(json)) }
            if method == "POST" && segments == ["v1", "build", "lyric-rules"] {
                return .ok(try control.apiApplyLyricRules(json))
            }
            if method == "POST" && segments == ["v1", "sources", "planning-center", "import"] {
                return .ok(try control.apiImportPlanningCenter(json))
            }
            if method == "POST" && segments.count == 4 && segments[0] == "v1" && segments[1] == "layers" && segments[3] == "clear" {
                control.apiClearLayer(segments[2]); return .ok(control.apiLive())
            }
            if method == "POST" && segments.count == 4 && segments[0] == "v1" && segments[1] == "layers" && segments[3] == "transition" {
                let kind = json["kind"] as? String ?? "cut"
                let duration = TransitionSeconds.clean(doubleValue(json["duration"]))
                control.apiSetTransition(layer: segments[2], kind: kind, duration: duration)
                return .ok(["layer": segments[2], "kind": kind, "duration": duration])
            }
            if method == "POST" && segments.count == 4 && segments[0] == "v1" && segments[1] == "layers" && segments[3] == "text" {
                control.apiSetText(layer: segments[2], text: json["text"] as? String ?? "")
                return .ok(control.apiLive())
            }
            if method == "POST" && segments.count == 4 && segments[0] == "v1" && segments[1] == "layers" && segments[3] == "color" {
                let color = (json["hex"] as? String).flatMap { RGBAColor(hex: $0) }
                    ?? RGBAColor(r: ColorComponent.clean(doubleValue(json["r"]), fallback: 0), g: ColorComponent.clean(doubleValue(json["g"]), fallback: 0), b: ColorComponent.clean(doubleValue(json["b"]), fallback: 0), a: ColorComponent.clean(doubleValue(json["a"]), fallback: 1))
                control.apiSetColor(layer: segments[2], color: color)
                return .ok(control.apiLive())
            }
            if method == "POST" && segments == ["v1", "mask"] {
                control.apiSetMask(enabled: APIFlag.value(json["enabled"], fallback: true), inset: MaskInset.clean(doubleValue(json["inset"])))
                return .ok(control.apiLive())
            }
            if method == "GET" && segments == ["v1", "outputs"] { return .ok(["outputs": control.apiOutputs()]) }
            if method == "POST" && segments == ["v1", "outputs"] {
                var output = json
                output["width"] = OutputSize.clean(intValue(json["width"]), fallback: 1920)
                output["height"] = OutputSize.clean(intValue(json["height"]), fallback: 1080)
                output["name"] = OutputName.clean(json["name"] as? String)
                output["kind"] = OutputKind(apiValue: json["kind"] as? String).rawValue
                output["ndiGroups"] = NDIGroups.clean(json["ndiGroups"] as? String)
                let numerator = intValue(json["numerator"]) ?? 60
                let denominator = intValue(json["denominator"]) ?? 1
                guard FrameRateParts.isValid(numerator: numerator, denominator: denominator) else { return .error(400, "Bad frame rate \(numerator)/\(denominator)") }
                output["numerator"] = numerator
                output["denominator"] = denominator
                return .ok(try control.apiAddOutput(output))
            }
            if method == "DELETE" && segments.count == 3 && segments[0] == "v1" && segments[1] == "outputs" {
                guard let uuid = UUID(uuidString: segments[2]) else { return .error(400, "Bad output id") }
                control.apiRemoveOutput(uuid)
                return .ok(["removed": segments[2]])
            }
            if method == "POST" && segments.count == 4 && segments[0] == "v1" && segments[1] == "outputs" && segments[3] == "route" {
                guard let uuid = UUID(uuidString: segments[2]) else { return .error(400, "Bad output id") }
                return .ok(try control.apiRouteOutput(uuid, json))
            }
            if method == "POST" && segments.count == 4 && segments[0] == "v1" && segments[1] == "outputs" && segments[3] == "layers" {
                guard let uuid = UUID(uuidString: segments[2]) else { return .error(400, "Bad output id") }
                let names = json["layers"] as? [String] ?? []
                return .ok(try control.apiSetOutputLayers(uuid, names))
            }
            if method == "POST" && segments.count == 4 && segments[0] == "v1" && segments[1] == "outputs" && segments[3] == "preset" {
                guard let uuid = UUID(uuidString: segments[2]) else { return .error(400, "Bad output id") }
                try control.apiApplyPreset(output: uuid, name: json["name"] as? String ?? "")
                return .ok(control.apiOutputs())
            }
            if method == "GET" && segments == ["v1", "presets"] { return .ok(["presets": control.apiPresets()]) }
            if method == "GET" && segments == ["v1", "inputs", "sources"] { return .ok(["sources": control.apiSources()]) }
            if method == "GET" && segments == ["v1", "inputs", "cameras"] { return .ok(["cameras": control.apiCameras()]) }
            if method == "GET" && segments == ["v1", "displays"] { return .ok(["displays": control.apiDisplays()]) }
            if method == "POST" && segments == ["v1", "displays", "simulate"] {
                let offline = json["offline"] as? [String] ?? []
                control.apiSimulateDisplays(offline: offline)
                return .ok(["displays": control.apiDisplays()])
            }
            if method == "POST" && segments.count == 4 && segments[0] == "v1" && segments[1] == "outputs" && segments[3] == "alpha" {
                guard let uuid = UUID(uuidString: segments[2]) else { return .error(400, "Bad output id") }
                control.apiSetAlphaMode(output: uuid, mode: AlphaMode(apiValue: json["mode"] as? String).rawValue)
                return .ok(control.apiOutputs())
            }
            if method == "POST" && segments == ["v1", "session", "lock"] {
                control.apiNoteScreenLock(APIFlag.value(json["locked"], fallback: true))
                return .ok(control.apiStatus())
            }
            if method == "GET" && segments == ["v1", "timers"] { return .ok(["timers": control.apiStatus()["timers"] ?? []]) }
            if method == "POST" && segments == ["v1", "timers"] {
                var timer = json
                timer["name"] = TimerName.clean(json["name"] as? String)
                timer["mode"] = TimerMode.clean(json["mode"] as? String)
                timer["seconds"] = TimerSeconds.clean(json["seconds"])
                if json["until"] != nil || timer["mode"] as? String == "until" {
                    guard let until = UntilDate.parse(json["until"] as? String) else { return .error(400, "Bad until date") }
                    timer["until"] = ISO8601DateFormatter().string(from: until)
                }
                control.apiStartTimer(timer)
                return .ok(["timers": control.apiStatus()["timers"] ?? []])
            }
            if method == "DELETE" && segments.count == 3 && segments[0] == "v1" && segments[1] == "timers" {
                control.apiClearTimer(TimerName.clean(segments[2].removingPercentEncoding ?? segments[2]))
                return .ok(["timers": control.apiStatus()["timers"] ?? []])
            }
            if method == "POST" && segments == ["v1", "messages"] {
                let fields = MessageFields.clean(json["fields"])
                control.apiShowFilledMessage(template: json["template"] as? String ?? json["text"] as? String ?? "", fields: fields)
                return .ok(control.apiLive())
            }
            if method == "POST" && segments == ["v1", "props"] {
                control.apiShowProp(APIText.clean(json["name"]))
                return .ok(control.apiLive())
            }
            if method == "POST" && segments == ["v1", "stage", "message"] {
                control.apiSetStageMessage(StageText.clean(json["text"] as? String ?? ""))
                return .ok(["text": json["text"] as? String ?? ""])
            }
            if method == "GET" && segments == ["v1", "transport"] { return .ok(control.apiTransport()) }
            if method == "POST" && segments == ["v1", "transport", "play"] { control.apiTransportPlay(); return .ok(control.apiTransport()) }
            if method == "POST" && segments == ["v1", "transport", "stop"] { control.apiTransportStop(); return .ok(control.apiTransport()) }
            if method == "POST" && segments == ["v1", "transport", "jump"] {
                control.apiTransportJump(section: APIText.clean(json["section"]), immediate: APIFlag.value(json["immediate"], fallback: false))
                return .ok(control.apiTransport())
            }
            if method == "POST" && segments == ["v1", "transport", "loop"] {
                control.apiTransportLoop(APIFlag.value(json["enabled"], fallback: true))
                return .ok(control.apiTransport())
            }
            if method == "POST" && segments == ["v1", "transport", "vamp"] {
                control.apiTransportVamp(APIFlag.value(json["enabled"], fallback: true))
                return .ok(control.apiTransport())
            }
            if method == "POST" && segments == ["v1", "transport", "fade"] {
                control.apiTransportFade(seconds: doubleValue(json["seconds"]))
                return .ok(control.apiTransport())
            }
            if method == "POST" && segments == ["v1", "transport", "demo"] { control.apiTransportDemo(); return .ok(control.apiTransport()) }
            if method == "POST" && segments == ["v1", "transport", "immediate"] {
                control.apiTransportImmediate(APIFlag.value(json["enabled"], fallback: true))
                return .ok(control.apiTransport())
            }
            if method == "POST" && segments == ["v1", "auto-advance"] {
                control.apiSetAutoAdvance(doubleValue(json["seconds"]) ?? 0)
                return .ok(["seconds": doubleValue(json["seconds"]) ?? 0])
            }
            if method == "POST" && segments == ["v1", "inputs", "live"] {
                try control.apiSetLiveInput(json)
                return .ok(control.apiLive())
            }
            if method == "POST" && segments == ["v1", "audio", "play"] {
                control.apiAudioPlay(fadeIn: FadeSeconds.clean(doubleValue(json["fadeIn"])), bed: APIFlag.value(json["bed"], fallback: false))
                return .ok(control.apiStatus())
            }
            if method == "POST" && segments == ["v1", "audio", "stop"] {
                control.apiAudioStop(fadeOut: FadeSeconds.clean(doubleValue(json["fadeOut"])))
                return .ok(control.apiStatus())
            }
            if method == "GET" && segments == ["v1", "audio", "devices"] { return .ok(["devices": control.apiAudioDevices()]) }
            if method == "POST" && segments == ["v1", "audio", "device"] {
                control.apiSetAudioDevice(AudioDeviceNumber.clean(intValue(json["id"])))
                return .ok(["devices": control.apiAudioDevices()])
            }
            if method == "GET" && segments == ["v1", "cues"] {
                return .ok(["cues": CueLibrary.all.map { ["id": $0.id, "name": $0.name, "detail": $0.detail] }])
            }
            if method == "POST" && segments.count == 4 && segments[0] == "v1" && segments[1] == "cues" && segments[3] == "fire" {
                try control.apiFireCue(segments[2])
                return .ok(control.apiLive())
            }
            if method == "POST" && segments.count == 4 && segments[0] == "v1" && segments[1] == "items" && segments[3] == "go" {
                guard let item = ItemNumber.parse(segments[2]) else { return .error(400, "Bad item number") }
                control.apiGoToItem(item)
                return .ok(control.apiLive())
            }
            if method == "POST" && (segments == ["v1", "items", "next"] || segments == ["v1", "items", "previous"]) {
                let step = segments[2] == "next" ? 1 : -1
                guard control.apiStepItem(step) else { return .error(409, "No \(segments[2]) plan item") }
                return .ok(control.apiLive())
            }
            if method == "POST" && segments == ["v1", "go", "section"] {
                let name = APIText.clean(json["section"] ?? json["name"])
                guard !name.isEmpty else { return .error(400, "Section name is required") }
                guard control.apiGoToSection(name) else { return .error(404, "No section named \(name) in the live item") }
                return .ok(control.apiLive())
            }
            if method == "GET" && segments == ["v1", "bibles"] {
                return .ok(["translations": control.apiBibles()])
            }
            if method == "POST" && segments == ["v1", "scripture", "lookup"] {
                let reference = APIText.clean(json["reference"])
                guard !reference.isEmpty else { return .error(400, "A reference is required") }
                return .ok(try control.apiLookupScripture(
                    reference: reference,
                    translation: scriptureTranslation(json),
                    maxLines: optionalInt(json["maxLines"] ?? json["lines"]),
                    maxCharacters: optionalInt(json["maxCharacters"] ?? json["characters"])
                ))
            }
            if method == "POST" && segments == ["v1", "scripture", "search"] {
                let query = APIText.clean(json["query"] ?? json["q"])
                guard !query.isEmpty else { return .error(400, "A search query is required") }
                return .ok(try control.apiSearchScripture(
                    query: query,
                    translation: scriptureTranslation(json),
                    limit: optionalInt(json["limit"])
                ))
            }
            if method == "POST" && segments == ["v1", "scripture"] {
                let reference = APIText.clean(json["reference"])
                guard !reference.isEmpty else { return .error(400, "A reference is required") }
                try control.apiShowScripture(
                    reference: reference,
                    translation: scriptureTranslation(json),
                    maxLines: optionalInt(json["maxLines"] ?? json["lines"]),
                    maxCharacters: optionalInt(json["maxCharacters"] ?? json["characters"])
                )
                return .ok(control.apiLive())
            }
            if method == "POST" && segments == ["v1", "look"] {
                try control.apiPickLook(APIText.clean(json["name"]))
                return .ok(control.apiOutputs())
            }
            if method == "POST" && segments == ["v1", "sunday-lock"] {
                control.apiSetSundayLock(APIFlag.value(json["enabled"], fallback: true))
                return .ok(["enabled": APIFlag.value(json["enabled"], fallback: true)])
            }
            if method == "GET" && segments == ["v1", "checklist"] {
                return .ok(["checks": control.apiChecklist()])
            }
            if method == "GET" && segments == ["v1", "build", "songs"] { return .ok(["songs": control.apiBuildSongs(), "items": []]) }
            if method == "POST" && segments == ["v1", "build", "songs"] {
                try control.apiSaveSong(json)
                return .ok(["songs": control.apiBuildSongs()])
            }
            if method == "POST" && segments == ["v1", "build", "items"] {
                control.apiAddItem(title: ItemTitle.clean(json["title"] as? String), type: ItemType(apiValue: json["type"] as? String).rawValue)
                return .ok(control.apiLive())
            }
            if method == "DELETE" && segments.count == 4 && segments[0] == "v1" && segments[1] == "build" && segments[2] == "items" {
                control.apiDeleteItem(id: segments[3])
                return .ok(control.apiLive())
            }
            if method == "POST" && segments == ["v1", "build", "items", "move"] {
                control.apiMoveItem(id: json["id"] as? String ?? "", direction: MoveDirection.clean(intValue(json["direction"])))
                return .ok(control.apiLive())
            }
            if method == "GET" && segments == ["v1", "workspaces"] {
                return .ok(["workspaces": WorkspaceCatalog.examples.map { ["slug": $0.slug, "name": $0.name] }])
            }
            if method == "POST" && segments.count == 3 && segments[0] == "v1" && segments[1] == "workspaces" {
                guard WorkspaceSlug.isValid(segments[2]) else { return .error(400, "Bad workspace id") }
                control.apiSwitchWorkspace(segments[2])
                return .ok(["slug": segments[2]])
            }
            if method == "POST" && segments == ["v1", "sources", "planning-app", "sync"] {
                let url = APIText.clean(json["url"])
                guard PlanningURL.isValid(url) else { return .error(400, "Bad planning link") }
                control.apiSyncPlanningApp(url)
                return .ok(["started": true])
            }
            if method == "POST" && segments == ["v1", "pending", "accept"] {
                control.apiAcceptPending()
                return .ok(control.apiLive())
            }
            if method == "POST" && segments == ["v1", "export", "pdf"] {
                let path = APIText.clean(json["path"])
                guard PDFPath.isAllowed(path) else { return .error(400, "Bad PDF path") }
                try control.apiExportPDF(path)
                return .ok(["path": path])
            }
            if method == "POST" && segments == ["v1", "import"] {
                try control.apiImportFile(APIText.clean(json["path"]))
                return .ok(control.apiLive())
            }
            if method == "GET" && segments == ["v1", "plugins"] { return .ok(["plugins": control.apiPlugins()]) }
            if method == "POST" && segments == ["v1", "shutdown"] {
                control.apiShutdown()
                return .ok(["shuttingDown": true])
            }
            if method == "POST" && segments == ["v1", "logo"] {
                let enabled: Bool? = json.keys.contains("enabled") ? APIFlag.value(json["enabled"], fallback: true) : nil
                if let mediaLibrary {
                    if let enabled {
                        _ = mediaLibrary.setLogoVisible(enabled)
                    } else {
                        _ = mediaLibrary.toggleLogo()
                    }
                } else {
                    control.apiSetLogo(enabled: enabled)
                }
                return .ok(control.apiLive())
            }
            if method == "GET" && segments == ["v1", "media"] {
                if let mediaLibrary {
                    let response = try mediaLibrary.handle(method: method, segments: segments, query: queryMap(path), body: json)
                    var payload = response.json as? [String: Any] ?? [:]
                    let items = payload["items"] as? [[String: Any]] ?? []
                    payload["media"] = items.map { item in
                        ["id": item["id"] ?? "", "name": item["name"] ?? "", "kind": item["kind"] ?? ""]
                    }
                    return .ok(payload)
                }
                return .ok(["media": control.apiMedia()])
            }
            if method == "POST" && segments.count == 4 && segments[0] == "v1" && segments[1] == "media" && segments[3] == "background" {
                let rawScope = APIText.clean(json["scope"] ?? json["target"])
                let scope: String
                if rawScope.isEmpty || rawScope == "item" {
                    scope = "item"
                } else if rawScope == "slide" {
                    scope = "slide"
                } else {
                    return .error(400, "scope must be slide or item")
                }
                let mediaID = (segments[2].removingPercentEncoding ?? segments[2]).trimmingCharacters(in: .whitespacesAndNewlines)
                guard !mediaID.isEmpty else { return .error(400, "Bad media id") }
                if let mediaLibrary {
                    let live = control.apiLive()
                    let itemIndex = live["itemIndex"] as? Int
                    let slideID = (live["live"] as? [String: Any])?["id"] as? String
                    if scope == "slide" {
                        _ = try mediaLibrary.setBackground(itemID: mediaID, orderIndex: nil, slideID: slideID)
                    } else {
                        guard let itemIndex, itemIndex >= 0 else { return .error(409, "Nothing is live") }
                        _ = try mediaLibrary.setBackground(itemID: mediaID, orderIndex: itemIndex, slideID: nil)
                    }
                    return .ok(control.apiLive())
                }
                return .ok(try control.apiSetBackground(id: mediaID, scope: scope))
            }
            if segments.count >= 2, segments[0] == "v1", (segments[1] == "media" || segments[1] == "logo") {
                guard let mediaLibrary else { return .error(400, "not available in this build yet") }
                return try mediaLibrary.handle(method: method, segments: segments, query: queryMap(path), body: json)
            }
            return .error(404, "No route for \(method) \(parts)")
        } catch {
            return .error(400, error.localizedDescription)
        }
    }

    private func queryMap(_ path: String) -> [String: String] {
        guard let question = path.firstIndex(of: "?") else { return [:] }
        let raw = path[path.index(after: question)...]
        var map: [String: String] = [:]
        for pair in raw.split(separator: "&") where !pair.isEmpty {
            let bits = pair.split(separator: "=", maxSplits: 1).map(String.init)
            guard let key = bits.first, !key.isEmpty else { continue }
            let encoded = bits.count > 1 ? bits[1] : ""
            let decoded = encoded.removingPercentEncoding ?? encoded
            map[key] = decoded.replacingOccurrences(of: "+", with: " ")
        }
        return map
    }

    private func scriptureTranslation(_ json: [String: Any]) -> String? {
        let text = APIText.clean(json["translation"])
        return text.isEmpty ? nil : text
    }

    private func optionalInt(_ value: Any?) -> Int? {
        guard value != nil else { return nil }
        return intValue(value)
    }

    private func intValue(_ value: Any?) -> Int? {
        if let int = value as? Int { return int }
        if let double = value as? Double { return Int(double) }
        if let string = value as? String { return Int(string) }
        return nil
    }

    private func doubleValue(_ value: Any?) -> Double? {
        if let double = value as? Double { return double }
        if let int = value as? Int { return Double(int) }
        if let string = value as? String { return Double(string) }
        return nil
    }
}

public final class ControlServer {
    public let router: ControlRouter
    private var listenFD: Int32 = -1
    private let clients = ClientList()
    private let inflight = Inflight()
    private var acceptThread: Thread?
    var onListening: ((UInt16) -> Void)?

    public init(router: ControlRouter) {
        self.router = router
        router.socketCount = { [clients] in clients.count }
    }

    public func start(preferredPort: UInt16) throws -> UInt16 {
        #if os(Linux)
        let fd = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0)
        #else
        let fd = socket(AF_INET, SOCK_STREAM, 0)
        #endif
        if fd < 0 { throw POSIXError(.ECONNREFUSED) }
        var yes: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &yes, socklen_t(MemoryLayout<Int32>.size))
        var bound: UInt16 = 0
        var lastError: Error = POSIXError(.EADDRINUSE)
        for port in preferredPort..<(preferredPort + 20) {
            var address = sockaddr_in()
            address.sin_family = sa_family_t(AF_INET)
            address.sin_port = port.bigEndian
            address.sin_addr.s_addr = inet_addr("0.0.0.0")
            let result = withUnsafePointer(to: &address) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
                }
            }
            if result == 0 {
                bound = port
                break
            }
            lastError = POSIXError(POSIXErrorCode(rawValue: errno) ?? .EADDRINUSE)
        }
        if bound == 0 {
            close(fd)
            throw lastError
        }
        if listen(fd, 32) != 0 {
            close(fd)
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .ECONNREFUSED)
        }
        listenFD = fd
        let thread = Thread { [weak self] in self?.acceptLoop() }
        thread.name = "presentation.control"
        thread.start()
        acceptThread = thread
        onListening?(bound)
        return bound
    }

    public func stop() {
        if listenFD >= 0 {
            close(listenFD)
            listenFD = -1
        }
        clients.closeAll()
    }

    public func broadcast(_ object: [String: Any]) {
        guard JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(withJSONObject: object) else { return }
        let frame = WebSocketCodec.serverText(data)
        clients.writeAll(frame)
    }

    private func acceptLoop() {
        while listenFD >= 0 {
            var address = sockaddr_in()
            var length = socklen_t(MemoryLayout<sockaddr_in>.size)
            let client = withUnsafeMutablePointer(to: &address) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    accept(listenFD, $0, &length)
                }
            }
            if client < 0 {
                if listenFD < 0 || errno == EBADF { break }
                continue
            }
            if !inflight.enter(limit: 32) {
                close(client)
                continue
            }
            let host = peerHost(address)
            Thread { [weak self] in
                defer { self?.inflight.leave() }
                self?.handle(client: client, host: host)
            }.start()
        }
    }

    private func peerHost(_ address: sockaddr_in) -> String {
        var addr = address.sin_addr
        var buffer = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
        guard inet_ntop(AF_INET, &addr, &buffer, socklen_t(INET_ADDRSTRLEN)) != nil else { return "" }
        return String(cString: buffer)
    }

    private func handle(client: Int32, host: String) {
        defer { close(client) }
        var buffer = Data()
        var tmp = [UInt8](repeating: 0, count: 8192)
        while true {
            let count = read(client, &tmp, tmp.count)
            if count <= 0 { return }
            buffer.append(tmp, count: count)
            if buffer.count > 8 * 1024 * 1024 + 64 * 1024 { return }
            guard let headerEnd = buffer.range(of: Data("\r\n\r\n".utf8)) else {
                if buffer.count > 64 * 1024 { return }
                continue
            }
            let headerData = buffer.subdata(in: buffer.startIndex..<headerEnd.lowerBound)
            guard let headerText = String(data: headerData, encoding: .utf8) else { return }
            let contentLength = headerValue("Content-Length", headerText).flatMap(Int.init) ?? 0
            if contentLength < 0 || contentLength > 8 * 1024 * 1024 { return }
            let bodyStart = headerEnd.upperBound
            if buffer.count < bodyStart + contentLength {
                continue
            }
            let body = buffer.subdata(in: bodyStart..<(bodyStart + contentLength))
            let lines = headerText.split(separator: "\r\n", omittingEmptySubsequences: false)
            let request = lines.first?.split(separator: " ") ?? []
            guard request.count >= 2 else { return }
            let method = String(request[0])
            let path = String(request[1])
            let authorization = headerValue("Authorization", headerText)
            if path == "/v1/events", headerValue("Upgrade", headerText)?.lowercased() == "websocket" {
                if let message = RemoteGate.denial(host: host, authorization: authorization, token: router.control?.apiPairingToken() ?? "") {
                    let denied = Data("{\"error\":\"\(message)\"}".utf8)
                    let head = "HTTP/1.1 401 Unauthorized\r\nContent-Type: application/json\r\nContent-Length: \(denied.count)\r\nWWW-Authenticate: Bearer\r\nConnection: close\r\n\r\n"
                    _ = head.data(using: .utf8)?.withUnsafeBytes { write(client, $0.baseAddress, $0.count) }
                    _ = denied.withUnsafeBytes { write(client, $0.baseAddress, $0.count) }
                    return
                }
                guard let key = headerValue("Sec-WebSocket-Key", headerText) else { return }
                let handshake = WebSocketCodec.handshake(key: key)
                _ = handshake.withUnsafeBytes { write(client, $0.baseAddress, $0.count) }
                clients.add(client)
                readWebSocket(client: client)
                clients.remove(client)
                return
            }
            let response = router.handle(method: method, path: path, body: body, clientHost: host, authorization: authorization)
            let payload = (try? JSONSerialization.data(withJSONObject: response.json)) ?? Data("{}".utf8)
            var head = "HTTP/1.1 \(response.status) \(statusText(response.status))\r\nContent-Type: application/json\r\nContent-Length: \(payload.count)\r\nConnection: close\r\n"
            for (key, value) in response.extraHeaders {
                head += "\(key): \(value)\r\n"
            }
            head += "\r\n"
            _ = head.data(using: .utf8)?.withUnsafeBytes { write(client, $0.baseAddress, $0.count) }
            _ = payload.withUnsafeBytes { write(client, $0.baseAddress, $0.count) }
            return
        }
    }

    private func readWebSocket(client: Int32) {
        var tmp = [UInt8](repeating: 0, count: 4096)
        while true {
            let count = read(client, &tmp, tmp.count)
            if count <= 0 { return }
            if count >= 2 {
                let opcode = tmp[0] & 0x0F
                if opcode == 0x8 { return }
                if opcode == 0x9 {
                    var pong = tmp
                    pong[0] = 0x8A
                    _ = write(client, pong, count)
                }
            }
        }
    }

    private func headerValue(_ name: String, _ header: String) -> String? {
        for line in header.split(separator: "\r\n") {
            let parts = line.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count == 2, parts[0].caseInsensitiveCompare(name) == .orderedSame {
                return parts[1]
            }
        }
        return nil
    }

    private func statusText(_ status: Int) -> String {
        switch status {
        case 200: return "OK"
        case 400: return "Bad Request"
        case 401: return "Unauthorized"
        case 404: return "Not Found"
        case 503: return "Unavailable"
        default: return "OK"
        }
    }
}

private final class Inflight {
    private let lock = NSLock()
    private var count = 0
    func enter(limit: Int) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard count < limit else { return false }
        count += 1
        return true
    }
    func leave() {
        lock.lock()
        count = max(0, count - 1)
        lock.unlock()
    }
}

private final class ClientList {
    private let lock = NSLock()
    private var fds: [Int32] = []
    var count: Int { lock.lock(); defer { lock.unlock() }; return fds.count }
    func add(_ fd: Int32) { lock.lock(); fds.append(fd); lock.unlock() }
    func remove(_ fd: Int32) { lock.lock(); fds.removeAll { $0 == fd }; lock.unlock() }
    func writeAll(_ data: Data) {
        lock.lock()
        let snapshot = fds
        lock.unlock()
        data.withUnsafeBytes { raw in
            guard let base = raw.baseAddress else { return }
            for fd in snapshot {
                _ = write(fd, base, data.count)
            }
        }
    }
    func closeAll() {
        lock.lock()
        let snapshot = fds
        fds.removeAll()
        lock.unlock()
        snapshot.forEach { close($0) }
    }
}

public enum WebSocketCodec {
    public static func handshake(key: String) -> Data {
        let magic = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"
        let digest = Insecure.SHA1.hash(data: Data((key + magic).utf8))
        let accept = Data(digest).base64EncodedString()
        let text = "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: \(accept)\r\n\r\n"
        return Data(text.utf8)
    }

    public static func serverText(_ payload: Data) -> Data {
        var frame = Data([0x81])
        let count = payload.count
        if count < 126 {
            frame.append(UInt8(count))
        } else if count < 65536 {
            frame.append(126)
            frame.append(UInt8((count >> 8) & 0xFF))
            frame.append(UInt8(count & 0xFF))
        } else {
            frame.append(127)
            var length = UInt64(count).bigEndian
            withUnsafeBytes(of: &length) { frame.append(contentsOf: $0) }
        }
        frame.append(payload)
        return frame
    }
}
