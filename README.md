# Presentation

A native macOS presentation app for live services. It composites every frame on the GPU and sends outputs over NDI without letting one sender stall the operator window or the other outputs.

The first deployment is Sound Church in Owatonna. Nothing in the app is hardcoded to that church. Organization name, styles, output names, and the service plan all come from configuration or a loaded plan. There are no CCLI fields.

This repository is a clean-room implementation. FreeShow and other GPL projects were used only as behavior references. No GPL source is included.

## What this milestone runs

- A GPU compositor with this layer stack, bottom to top: screen color, background, live input, slide, announcements, overlay, lower third, messages, and mask. Audio is a separate non-visual layer.
- Per-layer clear, plus Clear all. Each visual layer has a transition hook (cut, dissolve, or wipe).
- Named output presets (the plain-language version of Looks). Built-ins are Audience, Lower third, Full mix, and Lobby. Each output chooses a preset, and the preset chooses which layers that output shows.
- Outputs you can keep adding: NDI full bandwidth, a virtual output, a physical display, or a window. NDI HX3 is listed and refused with `requires NDI Advanced licence` until an Advanced SDK encode entry point is present. DeckLink and AJA are plugin slots: if the vendor driver is missing they show as unavailable, because those cards are not macOS displays.
- NDI alpha is optional per output and can be straight or premultiplied. Opaque outputs send UYVY. Keyed outputs send UYVA. The BGRA to YUV conversion runs on the GPU.
- Each NDI sender and the NDI live-input receiver run in their own process. A watchdog restarts a sender whose heartbeat stalls. Shared memory is the only handoff, so a stuck NDI call cannot freeze the UI.
- Live input discovers NDI sources and receives the latest frame into a Metal texture. On this Mac the path reported zero-copy (`MTLBuffer` over the shared mapping).
- A sample service: Amazing Grace (public domain) parsed from Planning-Center-style inline chords, plus John 1:1-5 from the bundled King James Version. Preview and Live, next and previous, and a lower third whose style follows song versus scripture.
- Bundled public-domain Bibles: King James Version, World English Bible, and American Standard Version. Type a reference on the Show screen (or call the scripture routes) and the verses become slides. Sources and licenses are in `docs/bible-sources.md`.
- A local HTTP and WebSocket control API, and a stdio MCP server that calls it.
- The app holds power assertions so idle display sleep and App Nap do not stop the outputs.

## Requirements

- Apple Silicon Mac, macOS 14 or later. Developed on macOS 26.6 with Xcode 27.2.
- The NDI SDK for Apple, default location `/Library/NDI SDK for Apple`. Override with `PRESENTATION_NDI_LIBRARY` if `libndi.dylib` lives somewhere else.
- No extra packages. The build uses Swift Package Manager.

## Build

```sh
swift build
```

Debug binaries land in `.build/out/Products/Debug/` (or `.build/debug` on older toolchains):

- `PresentationApp`
- `ndi-sender`
- `ndi-receiver`
- `ndi-receive-test`
- `presentation-mcp`

A release `.app` bundle, with the local-network usage string NDI needs:

```sh
Scripts/build-app.sh
open build/PresentationApp.app
```

The script only writes inside the repo.

## Run

```sh
PRESENTATION_HOME="$PWD" PRESENTATION_PORT=8742 swift run PresentationApp
```

On launch the app loads `config/runtime.json` if it exists. Otherwise it creates three outputs:

| Output | Kind | Preset | Format |
|---|---|---|---|
| Main | NDI source name `Main` | Audience | 1920×1080, 60 fps, UYVY |
| Lower third | NDI source name `Lower third` | Lower third | 1920×1080, 60 fps, UYVA, straight alpha |
| Virtual | Offscreen, shown in the window | Full mix | 1920×1080, 60 fps |

It then discovers NDI and, until you pick something else, loops the `Main` source back into the live-input layer.

Logs go to `$PRESENTATION_HOME/logs/frame-timing.log`. The control port is written to `$PRESENTATION_HOME/run/port`.

Keyboard: Right arrow, Space, or Page Down advances. Left arrow or Page Up goes back. Escape clears all.

## Control API

Bound to `127.0.0.1` only. Default port 8742.

| Method | Path | Action |
|---|---|---|
| GET | `/v1/status` | fps, GPU time, CPU, per-output timing, live-input latency |
| GET | `/v1/live` | Preview, Live, cleared layers |
| POST | `/v1/next` | Advance |
| POST | `/v1/previous` | Go back |
| POST | `/v1/go` | `{"slide": 0}` |
| POST | `/v1/clear` | Clear all |
| POST | `/v1/layers/{layer}/clear` | Clear one layer |
| POST | `/v1/layers/{layer}/transition` | `{"kind":"dissolve","duration":0.4}` |
| GET | `/v1/outputs` | List outputs |
| POST | `/v1/outputs` | Add an output |
| DELETE | `/v1/outputs/{id}` | Remove an output |
| POST | `/v1/outputs/{id}/preset` | `{"name":"Lower third"}` |
| GET | `/v1/presets` | Named presets |
| GET | `/v1/inputs/sources` | Discovered NDI sources |
| POST | `/v1/inputs/live` | `{"kind":"ndi","name":"...","url":"..."}` |
| POST | `/v1/audio/play` | `{"fadeIn":0.4,"bed":false}` |
| POST | `/v1/audio/stop` | `{"fadeOut":0.4}` |
| GET | `/v1/cues` | Clear all, clear lyrics, clear lower third, blackout |
| POST | `/v1/cues/{id}/fire` | Run a cue |
| GET | `/v1/plugins` | NDI, HX3, DeckLink, AJA, displays |
| GET | `/v1/events` | WebSocket. Server pushes live state as text frames. Timer ticks are not on this stream. |
| POST | `/v1/logo` | `{}` toggles the logo. `{"enabled": false}` hides it. |
| GET | `/v1/media` | Media bin (`id`, `name`, `kind`) |
| POST | `/v1/media/{id}/background` | `{"scope":"item"}` or `{"scope":"slide"}` |
| GET | `/v1/bibles` | Bundled KJV, WEB, and ASV |
| POST | `/v1/scripture/lookup` | `{"reference":"Jn 3:16-18","translation":"KJV","maxLines":2,"maxCharacters":0}` Look up a passage. Does not change the service. |
| POST | `/v1/scripture/search` | `{"query":"still waters","translation":"KJV"}` Full-text search in one translation. |
| POST | `/v1/scripture` | Add that passage to the service and take it live. Same body as lookup. |

`docs/openapi.yaml` describes the same surface. The router in `Sources/PresentationCore/ControlServer.swift` is the full route list. Day-one Companion and Stream Deck modules live in `integrations/` and call this API.

MCP server:

```sh
PRESENTATION_PORT=8742 .build/out/Products/Debug/presentation-mcp
```

It speaks newline-delimited JSON-RPC on stdin/stdout (`initialize`, `tools/list`, `tools/call`).

## Tests

Unit tests cover chord stripping, section parsing, reflow, the layer stack, presets, and the HTTP router:

```sh
swift test
```

NDI receive test, with the app already running:

```sh
Scripts/run-receive-test.sh 600
```

That discovers `Main` and `Lower third`, receives both for the requested number of seconds, and writes `logs/receive-600s.json`. It passes when both sources average at least 55 fps and deliver at least 45 frames per requested second.

## Architecture

```
Operator window (SwiftUI, main thread)
        │
        ▼
Engine ── snapshots ──► Compositor thread
        │                    │  Metal: composite layers, convert BGRA → UYVY/UYVA
        │                    ▼
        │               shared memory slots (triple buffered)
        │                    │
        ├── ndi-sender process × N  (one per NDI output, watchdog)
        └── ndi-receiver process    (NDI live input, watchdog)
```

The compositor never waits on NDI. If every slot for an output is still in flight, that output drops a frame and the other outputs continue. The sender process calls `NDIlib_send_send_video_async_v2` with video clocking off, so the SDK does not pace the send on the network. The parent writes a heartbeat. If the sender stops updating its own heartbeat for a second, the parent kills and restarts that process only.

Color conversion is a compute shader. Full-range BT.709. Straight alpha un-premultiplies before the YUV math and writes a full-resolution alpha plane after the UYVY plane. Premultiplied leaves the coverage in the RGB and still writes the alpha plane.

Layer text is rasterized with Core Graphics into IOSurface-backed textures when the slide changes, not every frame. The GPU composites those textures. Live input is uploaded with a compute shader from the receiver's shared mapping.

Physical displays are fullscreen borderless windows above the screensaver level, on the display UUID you picked. `CGDisplayRegisterReconfigurationCallback` refreshes the list when a display is added or removed. Window outputs are ordinary titled windows. Virtual outputs stay offscreen and are previewed in the operator window.

Audio uses `AVAudioEngine`. A generated cue and a generated bed can fade in and out and can be routed to a chosen output device. File playback and embedded NDI audio are later.

DeckLink and AJA implement the same output and input plugin shape as NDI, but `start` throws until the vendor SDK is linked. The probe checks known driver paths and IORegistry. A missing driver is reported as unavailable instead of being mistaken for a display.

HX3 encode is a capability check: the installed public SDK exports no HX encoder symbol (`NDIlib_encoder_create` / `NDIlib_send_send_video_scatter`). The output kind exists so the UI and API can explain why it will not start.

## Milestone 3

Build mode is separate from Run. It edits the song chart and how many lines go on a slide, adds, moves, and deletes plan items, and saves styles for the current workspace. Slide breaks are stored next to the song and ignored if the chart text changes.

Workspaces are Sunday Services, Youth, VBS, and Life Recovery. Each has its own folder. A cloud folder can be watched. A change to the item currently on Program waits until the operator applies it.

Plan sources are the Planning App (re-download into the offline cache), Planning Center Services (official OAuth, client id and secret you provide), and a Subsplash slot that stays closed until that API is confirmed. PowerPoint can keep pictures or come in as text only. Keynote exports through Keynote when it is installed, otherwise use a PDF or PowerPoint export. Google sign-in is later; a downloaded PowerPoint or PDF imports now. A service can be written back out as a PDF.

`companion-module/` is a Bitfocus Companion module for the HTTP API. `streamdeck-plugin/` is a Stream Deck skeleton that calls the same API. The TypeScript surfaces in `integrations/` are the day-one Companion module and Stream Deck plugin; each folder has install notes.

## Milestone 2

An operator can run a service from a Planning App bundle without a network. The bundle is saved as one file per song and one file per plan under `Library/workspaces/sunday-services/`. Bibles live in `Library/bibles/` and are shared by every workspace. That layout is ready for a bring-your-own cloud folder and for more workspaces later. Those sync features are not built yet.

Drop a `.json` bundle, a Zefania or OSIS `.xml` Bible, or a `.pdf` on the window. PDF pages become slides. `jn 3 16-18` looks up an imported Bible. Help → Resources opens a local page with download links and the control API. No Bible text is included.

Sunday lock freezes setup changes and still allows next, clear, presets, and scripture. If the app is killed, the next launch restores the last live slide.

## What was measured

MacBook Pro, Apple M1 Max, macOS 26.6.2, NDI SDK 6.4.0.2. Two NDI outputs (Main 1080p60 UYVY, Lower third 1080p60 UYVA straight alpha) plus a virtual output. Live input was a loopback of Main.

A separate NDI receiver, using the SDK the way Wirecast would, watched both sources for 600 seconds:

| Source | Format | Frames | Average fps | Frame-number gaps | NDI dropped | Average latency | Peak latency |
|---|---|---|---|---|---|---|---|
| Main | 1920×1080 UYVY | 35987 | 59.98 | 12 | 0 | 3.2 ms | 61 ms |
| Lower third | 1920×1080 UYVA | 35987 | 59.98 | 12 | 0 | 4.3 ms | 61 ms |

The app's own counters at the end of that run: compositor about 60 fps, GPU frame time about 4.5 ms, process CPU about 10%. `ps` showed the app near 10% CPU, the receiver near 3%, and the two sender processes near 17% and 25%. Live input had received about 38,600 frames with 191 drops, zero-copy reported true, and latency around 9 ms average (that figure includes the handoff into the compositor, so it is higher than the raw NDI receive time).

After milestone 2, a 60 second receive of the same two outputs still passed: Main 59.85 fps UYVY and Lower third 59.85 fps UYVA, 3,591 frames each, 0 NDI-reported drops, 10 frame-number gaps. That is a few more gaps than the 10 minute run (12 gaps across 600 seconds). The rate itself held.

Killing the Main sender process restarted only that process. Lower third kept sending. `pmset` showed `PreventUserIdleDisplaySleep` and `PreventUserIdleSystemSleep` held by PresentationApp. The session was not locked, and no display cable was unplugged. Both attached displays were enumerated: the built-in panel and an HP VH240a.

## Not in this milestone

The feature checklist in `docs/feature-checklist.md` is the backlog. Still ahead: Planning App sync, a real media engine, stage display, scripture search, macros beyond the four cues, MIDI/OSC/Companion, and linking the DeckLink and AJA SDKs. AVFoundation cameras are a planned input plugin and are not wired up yet.

Screen lock was not engaged on this machine. The app does hold `PreventUserIdleDisplaySleep` and `PreventUserIdleSystemSleep`, and it disables App Nap with a latency-critical activity. NDI send does not depend on a window, so a lock would not stop those outputs. A fullscreen display window can still be covered by the lock screen. That was not verified by locking the session.

Display hot-plug was not done by unplugging a cable. Both attached displays (the built-in panel and an HP VH240a) were enumerated, and the reconfiguration callback is registered.
