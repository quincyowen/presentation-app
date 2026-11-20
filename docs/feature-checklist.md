# PresentationApp feature-parity checklist

Working file for the build (not a Page). Created 2026-11-19 (America/Chicago). Owner: presentation-app bot. Read in place; other bots reference this folder.

**Goal:** never miss a feature the established apps have. Every row says which apps have it, what it is in plain words, our priority, and whether milestone 1 already has it.

- **Inputs:** `competitive-teardown.md`, `freeshow-review.md`, `churchfront-review.md`, `audio-video-transport-research.md`, `planning-schema-mapping.md` (this folder); FreeShow clone at `/workspace/freeshow` (feature set and UI read as reference only; no code copied, GPL clean-room); official docs, manuals and release notes linked per section and below.
- **Milestone 1 (M1) marks** were checked against the code and a run on this Mac on 2026-11-19. ✅ means the behavior is in the build. ◐ means part of it is in the build. Blank means not yet. The layer stack in this build is screen color, background, live input, slide, announcements, overlay, lower third, messages, mask, and audio.
- **Priorities:** **MVP** = needed to run a real Sound Church Sunday (3 services, NDI to Wirecast and BirdDog decoders, lyric vs scripture lower thirds, Companion). **v1** = first complete release that another church could adopt. **later** = useful, not soon. **skip** = leave out on purpose (reason given).
- **Decisions applied:** no CCLI features at Sound Church (17 U.S.C. §110(3), see `/home/box/sound-church-kb/copyright-ccli-position.md`); Planning App owns songs, plans, people and scheduling, so those appear only as integration points; keep ProPresenter's features (Layers, Looks, Props, Macros) but use plain names; build for a later Quincy Owen product.

## Counts

| Priority | Features |
|---|---|
| MVP | 107 |
| v1 | 73 |
| later | 58 |
| skip | 16 |
| **Total** | **254** |

Already fully in M1: 37. Partial in M1: 22. MVP features not fully in M1: 75.

Milestone 2 (checked against the code on 2026-11-20) adds the operator run screen, an offline Planning App cache (one file per song and plan), Zefania and OSIS import with no bundled Bible text, PDF pages as slides, Sunday lock, crash recovery, the Local Network check, and the pre-service checklist. Decisions from Nov 19 are at the bottom of this file.

## Top 15 MVP features not yet in M1 (build order suggestion)
1. **Service plan from Planning App, cached offline, with re-sync and ad-hoc edits** (#88–91). Nothing runs without the run list.
2. **Song slide engine:** chord stripping, sections, arrangement sequence, reflow by lines, saved slide-break overrides, never shrink (#103–108).
3. **Run mode UI:** Preview + Live, slide grid, next/prev, section colors, Run vs Build split (#1–4, #7).
4. **Themes and lower-third templates, with default theme per content type per output and per-output line cap** (#42–44, #136–137). This is the automatic lyric vs scripture switch.
5. **Named output presets (Looks) switchable live and by action** (#41).
6. **Bible:** bundled offline translations, smart reference entry, scripture on the fly, verse splitting, separate reference styling (#120–124).
7. **Media playback:** hardware decode, loop/stop/next, transport, scaling, preload, audio routing and fades (#162–168).
8. **Audio file library** (#175). The audio layer itself plays a generated cue and bed with fades. A file bin is still ahead.
9. **Per-layer transitions** (#34).
10. **Clear All / panic, clear to logo, lit clear buttons** (#30–32).
11. **Stage display:** layout editor, current/next text, clock/timers/video countdown, notes, stage messages, multiple stage layouts (#189–194).
12. **Timers:** countdown, countdown-to-time, elapsed, overrun, audience service countdown, auto-advance loops (#202–206).
13. **Messages and props content:** nursery/parent alerts with fill-in fields, logo bug (#182–185).
14. **Actions and macros on slides and plan items, with MIDI out for lighting** (#211–213, #221).
15. **Companion module + live-state push to Planning App** (#219–220).

Close runners-up: go-live-on-the-fly and quick search (#5–6), live quick edit (#110), PDF/image import for sermon slides (#153), Sunday lock and crash recovery (#247–248).

## Surprises worth knowing
- **Audio, Announcements, Mask, and Screen color are in the M1 compositor**, with the live input layer. Motion backgrounds, a real media engine, and SDI SDK output are not.
- **"Any output the Mac can see" will not include SDI cards.** Blackmagic DeckLink and AJA outputs aren't macOS displays; they need the vendor SDKs. A five-output SDI card shows up only if we add DeckLink/AJA output support (#57). The same is true for capture-card inputs (#78).
- **ProPresenter's NDI alpha type matters:** after PP 7.14 alpha broke for some users until they switched to Straight. Ship a straight/premultiplied switch per output (#50).
- **ProPresenter Art-Net is macOS-only and has no sACN.** Doing both is an easy win (#224).
- **EasyWorship 8.1 (Nov 9, 2026) already ships "default theme per content type per output"**, the exact lyric vs scripture fix, so it's table stakes now, not a differentiator.
- **ProPresenter 22 (Nov 2026) added Disable Screens, HLS stream playback, and PowerPoint import without backgrounds** (made for lower-third use); 21 added HDR and native PowerPoint import. AirCast (AirPlay in) and Windowed Output came in 21.4.
- **Proclaim's top complaints are features to avoid:** lyrics shrink instead of reflowing, partial verses can't be trimmed, and Planning Center import duplicates songs. Each is now an explicit row.
- **FreeShow has broad features nobody else lists:** drawing/laser pointer, phone-as-camera, live captions, OMT, variables and conditional actions, and about 25 importers. Mostly "later".
- **Churchfront Screens still has no public feature list;** churchfront.com blocks automated fetches (Vercel checkpoint). Only Churchfront Video (ATEM/PTZ/NDI previews/lyric lower thirds/MCP) is documented, from the local code review.

## Plain-language names (keep the feature, drop the jargon)
| ProPresenter term | Our label |
|---|---|
| Look | Output preset |
| Props | Overlays |
| Messages | Alerts |
| Announcements layer | Second show (lobby) |
| Macro | Button / cue list |
| Theme | Style |
| Stage Layout | Stage view |
| Clear group | Clear set |

## Planning App integration points (Planning App owns these)
- Export bundle and `?updated_since=` sync of songs, arrangements and plans, with tombstones for deletes (#88–89, #92).
- Plan item type drives the default style per output (#43).
- Scripture reference + translation on plan items (#125).
- Media reference on plan items for videos and images (`media_ref`).
- Live state PUT (current item, slide id, service time, revision) for Companion/MCP/volunteer views (#219).
- Plan templates, song usage history, web editing, review links, team management: Planning App only (#100, #102, #238–239).

## App sources (official pages read 2026-11-19 unless noted)
- **ProPresenter 21/22 (PP):** release notes https://www.renewedvision.com/propresenter/download · v22 blog https://www.renewedvision.com/blog/whats-new-in-propresenter-22 · layers https://support.renewedvision.com/hc/en-us/articles/13634000690323-ProPresenter-Output-Layers · UI https://support.renewedvision.com/hc/en-us/articles/360041345954 · automations https://renewedvision.com/propresenter/automations · stage https://renewedvision.com/propresenter/stage-display · media & slides https://renewedvision.com/propresenter/media-and-slides · Network Link https://support.renewedvision.com/hc/en-us/articles/4412193892627-Network-Link · Cloud https://www.renewedvision.com/propresenter/cloud · PP7 user guide https://files.renewedvision.com/propresenter/support/Pro7UserGuide.pdf (quoted in search; direct download returned 522)
- **EasyWorship 8 (EW):** https://easyworship.com/software/features · https://easyworship.com/software/release-notes
- **MediaShout 7 / 6 Mac (MS):** https://www.mediashout.com/features/ · https://mediashout.com/mac-worship-software/ · https://mediashout.com/ndi/
- **Proclaim (PR):** https://proclaim.logos.com/features · NDI https://support.proclaim.logos.com/hc/en-us/articles/19864216059533 · Signals https://support.proclaim.logos.com/hc/en-us/articles/19863614049293
- **FreeShow (FS):** https://freeshow.app/ · https://freeshow.app/docs · https://freeshow.app/api · local clone `/workspace/freeshow` (feature names from `src/frontend/components/actions/actionData.ts`, `src/types/Show.ts` item types, `src/frontend/converters/`, `src/server/`), plus `freeshow-review.md`
- **Churchfront (CF):** `churchfront-review.md` (Video v0.1.1 code review) · https://churchfront.com/churchfront-video/ · apps page https://churchfront.com/apps/ (blocked to automated fetch)
- **WorshipTools Presenter (WT):** https://www.worshiptools.com/en-us/presenter
- **Holyrics, OpenLP, Quelea, Reuna, Pewbeam, Paraclette, Cloud of Worship (CoW), TheOpenPresenter:** see `competitive-teardown.md` (links there, checked 2026-11-17)

App abbreviations: PP ProPresenter, EW EasyWorship, MS MediaShout, PR Proclaim, FS FreeShow, CF Churchfront, WT WorshipTools, OL OpenLP, CoW Cloud of Worship.

# Checklist

## A. Operator run mode and UI
Sources: PP UI: https://support.renewedvision.com/hc/en-us/articles/360041345954 · EW: https://easyworship.com/software/features · MS: https://www.mediashout.com/features/ · PR: https://proclaim.logos.com/features

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 1 | Preview and Live panes side by side | EW, MS, OL, PR, FS | See exactly what comes next before it airs, next to what is live now. | MVP | ✅ M1 | Operator window shows Preview and Live side by side. |
| 2 | Slide grid with thumbnails, click to take live | PP, FS, PR, EW | Every slide of the current item as a clickable tile. | MVP | ✅ M1 | Slide grid; click takes that slide live. |
| 3 | Next / previous slide and item | All | Arrow keys, space, Page Up/Down; jump to next plan item. | MVP | ✅ M1 | Next/previous in the UI, API, and MCP. Right arrow, Space, Page Down, Left arrow, Page Up. |
| 4 | Separate Run mode and Build mode | MS (Presenter vs Edit View), PR (On Air) | Volunteer run screen that can't accidentally edit content. | MVP | ◐ M2 partial | Sunday lock freezes setup during a service. There is not a separate Build mode yet. |
| 5 | Go live from anywhere (on the fly) | EW, MS (lyrics/scripture on the fly), PR (Quick Screens) | Put a song, verse or image live without adding it to the plan first. | MVP |  |  |
| 6 | Quick search (Cmd-F) across songs, media, Bible | PP, FS, EW, MS | Type a title or lyric line and take it live or add it to the plan. | MVP |  |  |
| 7 | Slide colors and labels by section | PP, EW, FS | Verse/chorus/bridge colored tiles so the operator sees where they are. | MVP | ✅ M2 | Verse, chorus, bridge, and scripture tiles use different colors. |
| 8 | Live output previews (multiview) in the operator window | PP, FS | Small live monitors of every output, including keyed lower third over checkerboard. | MVP | ◐ M1 partial | Each output has a live thumbnail in the operator window. |
| 9 | Adjustable slide view (grid / list / full) | PR, PP 21.3 (view menu + custom keys) | Switch layouts while presenting. | v1 |  |  |
| 10 | Full-service contiguous scroll | EW (Contiguous Schedule), WT | Whole plan as one scrolling list of slides. | v1 |  |  |
| 11 | Undo / redo everywhere | EW, PP, FS | Including plan edits made on Sunday. | v1 |  |  |
| 12 | Mark items played / progress through plan | FS, PR | Dim finished items; show elapsed vs planned time. | v1 |  |  |
| 13 | Custom keyboard shortcut mapping | PP, FS | Remap F-keys, per-slide hot keys, group hot keys. | v1 |  |  |
| 14 | Presenter clicker support | EW (SMK-Link), all via keys | Standard clickers send Page Up/Down or arrows. | MVP | ✅ M1 | Arrow keys, Space, Page Up/Down. |
| 15 | Dark/light interface theme | EW, FS | Dark booth UI. | later |  | Ship dark only at first. |
| 16 | Interface languages | PR (es, pt), FS (many) | Localized UI. | later |  | Product only. |
| 17 | User profiles / permissions | FS (Profiles), PR (teams), PP (accounts) | Limit what a volunteer can change. | later |  | Run/Build split covers Sound Church. |
| 18 | First-run guide and demo service | EW (Demo Data), FS (guide) | Sample content to learn on. | later | ✅ M1 | Sample service loads on launch. |

## B. Layers and compositing
Sources: PP layers: https://support.renewedvision.com/hc/en-us/articles/13634000690323-ProPresenter-Output-Layers · Clear groups: https://support.renewedvision.com/hc/en-us/articles/4408681880211 · FS: /workspace/freeshow (src/frontend/components/output/layers)

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 19 | Ordered layer stack, alpha preserved end to end | PP (8 fixed layers), FS, MS (Layers tab) | Each layer composites on the GPU; keyed outputs keep transparency. | MVP | ✅ M1 | GPU composite. Keyed NDI output received as UYVA. |
| 20 | Background / media layer | PP, FS, EW, MS | Full-screen images and motion loops behind text. | MVP | ◐ M1 partial | Solid color background. Still images and motion loops are not in this milestone. |
| 21 | Live video input layer | PP (Video Input layer), EW, FS | Camera/NDI feed as a layer under graphics. | MVP | ✅ M1 | NDI discover and receive into a Metal texture. Loopback of Main measured on this Mac. |
| 22 | Slide (text) layer | All | Lyrics, scripture, sermon text. | MVP | ✅ M1 |  |
| 23 | Lower-third layer | Ours (PP does this via Looks + themes) | Dedicated lower-third graphics layer. | MVP | ✅ M1 | Song and scripture styles. Lower-third output is UYVA. |
| 24 | Props / overlay layer | PP (Props), MS (Key Objects), FS (Overlays) | Persistent bugs, logos, sermon title overlays. | MVP | ✅ M1 | Overlay layer with show and clear. Not a prop editor. |
| 25 | Messages layer | PP, PR, EW | Alerts on top of everything. | MVP | ✅ M1 | Messages layer with show and clear. |
| 26 | Audio layer (non-visual) | PP (Audio layer + Audio bin), FS | Music and sound effects with their own clear, separate from video audio. | MVP | ✅ M1 | Generated cue and bed, fade in/out, route to a chosen audio device. |
| 27 | Announcements layer (second independent show) | PP | Run a separate looping presentation to some outputs (lobby) while Main runs the service. | v1 | ✅ M1 | Lobby is fed by Wirecast today. Announcements layer, separate from the slide layer. |
| 28 | Mask layer | PP (Masks), EW (shapes as masks) | Cut shapes or hide areas of an output (odd screens, projector spill). | v1 | ✅ M1 | Edge mask. Clear removes it. |
| 29 | Screen color base layer | PP | Per-output color under everything (black vs transparent). | v1 | ✅ M1 | Screen color under everything. Omitted from the Lower third preset so that output stays transparent. |
| 30 | Per-layer clear with 'has content' indicator | PP (red clear buttons), FS | One button per layer, lit when that layer is showing something. | MVP | ✅ M1 | M1 has per-layer clear; confirm indicator. One clear button per layer. It stays lit while the layer has content. |
| 31 | Clear All / Panic to black | PP (F1), EW (instant cut/clear) | One key clears everything; separate fade-to-black. | MVP | ◐ M1 partial | Clear all on Escape, plus a blackout cue. No timed fade-to-black. |
| 32 | Clear to logo | PP, EW ('brand your screen') | One button replaces everything with the church logo. | MVP |  |  |
| 33 | Custom clear groups | PP | Clear chosen layer sets in one action (e.g., slide+props but keep background). | v1 |  |  |
| 34 | Per-layer transitions (cut, dissolve, wipe) | PP, MS (Step Transitions), EW, FS | Set in/out transition and duration per layer and per item. | MVP | ◐ M1 partial | Per-layer cut, dissolve, and wipe. Not per item. |
| 35 | Per-slide transition override | PP, FS | A slide can use its own transition. | v1 |  |  |
| 36 | Layer opacity and blend modes | PP (fills/effects), FS | Fade a layer partially; multiply/screen blends. | later |  |  |
| 37 | Multiple media slots / scenes | FS (scenes, media layer slots) | More than one media layer at once. | later |  |  |
| 38 | Generative effects (particles, snow) | FS (effects) | Procedural background effects. | later |  |  |
| 39 | Draw / laser pointer / zoom on output | FS (Draw), PR (Remote annotate) | Annotate live output. | later |  |  |

## C. Looks (output presets) and per-output styling
Sources: PP Looks: https://www.renewedvision.com/blog/using-looks-with-multiple-screens-in-propresenter-7 · PP API Look sample: https://renewedvision.com/propresenter/automations · EW 8.1: https://easyworship.com/software/release-notes · FS outputs: https://freeshow.app/docs/outputs · PR NDI: https://support.proclaim.logos.com/hc/en-us/articles/19864216059533

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 40 | Per-output layer routing | PP (Looks), FS, PR (virtual screens) | Each output picks which layers it shows. | MVP | ✅ M1 |  |
| 41 | Named output presets (Looks) switchable live | PP (Looks) | Save 'Pre-service', 'Worship', 'Sermon' combinations; change from UI, action, API. | MVP | ✅ M1 | M1 has routing; presets not confirmed. Audience, Lower third, Full mix, and Lobby. Switchable in the UI and the API. |
| 42 | Per-output theme override | PP (Look presentation theme), FS (Styles), PR | Same slide formatted differently per output (full screen vs lower third). | MVP | ◐ M1 partial | Slide and lower-third styles differ. No per-output theme editor. |
| 43 | Default theme per content type per output | EW 8.1 | Song, scripture, announcement, sermon each get a default look on each output; switches automatically from plan item type. | MVP | ◐ M1 partial | Fixes the missed lyric/scripture lower-third switch. Song versus scripture picks the style. Not a saved theme per output. |
| 44 | Line cap per output | FS (Stream output 2-line cap) | Lower third shows max N lines even if Main shows 4. | MVP | ◐ M1 partial | Lower-third style caps at 2 lines. Extra lines are not spilled onto another lower-third slide. |
| 45 | Limit a slide or item to chosen outputs | FS | E.g., sermon notes only to stage, video only to Main. | v1 |  |  |

## D. Outputs and screens
Sources: PP screens: https://support.renewedvision.com/hc/en-us/articles/360041879173 · Edge blend: https://support.renewedvision.com/hc/en-us/articles/360041820053 · Alpha: https://support.renewedvision.com/hc/en-us/articles/18435523006739 · Capture/RTMP: https://support.renewedvision.com/hc/en-us/articles/360049229013 · Transport research: ./audio-video-transport-research.md

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 46 | Physical displays (HDMI, DP, USB-C, DVI) | All | Every display macOS sees appears as an output. | MVP | ✅ M1 | CGGetOnlineDisplayList. Built-in panel and HP VH240a both appeared. |
| 47 | Hot-plug detection and stable mapping | PP, FS | Outputs re-attach to the right display by serial after unplug/reboot. | MVP | ✅ M4 | Display UUID is stored. A simulated unplug of the HP display kept the output and marked it detached, then the same output reattached when the display came back. A physical cable pull was not done. |
| 48 | Add Output UI (unlimited outputs) | PP, FS, WT, PR (8) | Create outputs of any type and name them. | MVP | ✅ M1 |  |
| 49 | NDI output, full bandwidth | PP, EW, FS, PR, HL, WT | Clean NDI per output. | MVP | ✅ M1 | Full-bandwidth NDI. Main received as 1920x1080 UYVY. |
| 50 | NDI alpha, straight vs premultiplied option | PP, EW, FS (UYVA), PR | Keyable lower third; choose alpha type for receivers. | MVP | ✅ M4 | Same red at half alpha, received as UYVA. Straight sample Y 54 A 128. Premultiplied sample Y 27 A 128. |
| 51 | NDI HX3 output | EW (HX3), research | Compressed NDI via Advanced SDK + VideoToolbox. | v1 | ◐ M1 partial | Stub; needs NDI Advanced SDK license. Kind exists. Capability check reports requires NDI Advanced licence. No HX encode symbol in the installed SDK. |
| 52 | Per-output resolution and frame rate | PP, FS | Stage/multiview at lower rates than Main. | MVP | ✅ M1 | Resolution and frame rate are per output. The test run was 1080p60. |
| 53 | Embedded audio on NDI output | PP, FS | Video/audio-layer sound carried in the NDI stream. | v1 |  |  |
| 54 | NDI source naming and groups | PP, FS | Stable names for receivers (Wirecast, BirdDog Play); NDI groups. | MVP | ◐ M1 partial | Source names verified (Main, Lower third). Groups are passed to NDI; a non-default group was not tested. |
| 55 | Virtual output (offscreen) | PP, FS | Rendered output not tied to hardware, for NDI/recording/preview. | MVP | ✅ M1 |  |
| 56 | Windowed output | PP 21.4 | Output in a floating window (share in a video call). | v1 | ◐ M1 partial | Virtual output may cover this. Window output kind opens a floating window. Not left on screen during the test. |
| 57 | SDI / capture-card outputs (DeckLink, AJA) | PP, EW, FS (Blackmagic), PR (SDI) | Cards that are not macOS displays need vendor SDKs to appear. | v1 | ◐ M1 partial | A 5-output SDI card won't show up as a display; needs DeckLink/AJA SDK. Output and input plugin protocol. DeckLink and AJA drivers were absent, so both listed as unavailable. |
| 58 | Key and fill output pairs | PP (external key), EW (ATEM key/fill) | Separate fill and key signals over SDI/HDMI. | v1 |  |  |
| 59 | Syphon output | PP | Same-machine, near-zero-overhead feed with alpha. | v1 |  |  |
| 60 | Mirrored outputs | PP | One screen sent to several outputs at different resolutions. | v1 |  |  |
| 61 | Disable an output without deleting it | PP 22, FS (toggle output) | Keep config, stop rendering. | v1 | ◐ M1 partial | enabled is on the output model. The UI removes an output rather than toggling it off. |
| 62 | Output health HUD | Ours (none publish this) | Per-output fps, dropped frames, NDI connections, GPU time. | MVP | ✅ M1 | M1 has test measurements. Stats panel and GET /v1/status. |
| 63 | Per-output process isolation + watchdog | Ours (lesson from 10/25 freeze) | One stuck output can't freeze the app. | MVP | ✅ M1 | One process per NDI sender and one for NDI receive. Killing Main restarted only that sender. |
| 64 | Keep rendering through screen lock / no sleep | Ours | Outputs survive lock and display sleep. | MVP | ◐ M4 partial | pmset shows idle display and system sleep held while outputs are live, and App Nap is opted out with a latency-critical activity. A simulated lock left NDI running. The Mac was not actually locked, because that needs a password to unlock. |
| 65 | Grouped screens (video wall rows x columns) | PP | One canvas split across many displays. | later |  |  |
| 66 | Edge blending | PP (horizontal only) | Blend overlapping projectors. | later |  |  |
| 67 | Corner pin / keystone | PP | Warp corners to fit a screen. | later |  |  |
| 68 | Per-output color correction | PP | Match projectors or compensate wall color. | later |  |  |
| 69 | Output target sub-region (matrix splitters) | PP (TripleHead2Go etc.) | Render into part of a larger display. | later |  |  |
| 70 | HDR output | PP 21 | HDR SDI/display output, higher bit depth. | later |  |  |
| 71 | OMT output | FS | Open Media Transport alternative to NDI. | later |  |  |
| 72 | Browser (WebRTC) output stream | FS (output stream web app) | View an output in any browser. | later |  |  |
| 73 | Record output to disk | PP (Capture), FS | ProRes/H.264 recording of an output. | later |  |  |
| 74 | RTMP / Resi streaming | PP, FS | Stream an output directly. | skip |  | Wirecast does streaming; a second encoder adds CPU load on the presentation Mac. |

## E. Live inputs (video and audio)
Sources: PP video input: https://support.renewedvision.com/hc/en-us/articles/360053482973 · PP audio input: https://support.renewedvision.com/hc/en-us/articles/360053484013 · PP 22 streams: https://support.renewedvision.com/hc/en-us/articles/55789101197587 · EW: https://easyworship.com/software/features · FS: /workspace/freeshow (drawer/live)

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 75 | NDI input discovery and receive | PP, EW, MS 7.4, FS | Pick any NDI source on the network. | MVP | ✅ M1 |  |
| 76 | NDI HX/HX3 input | EW | Receive compressed NDI from PTZ cams/decoders. | MVP | ◐ M1 partial | NDI 6 receive decodes HX; verify with BirdDog sources. Receive uses the SDK decoder, which can decode HX. No HX camera was on the network to verify. |
| 77 | Input latency / dropped-frame meter | Ours | Measured live. | MVP | ✅ M1 | Latency and dropped frames for the live input are in the status API. |
| 78 | Capture card inputs (DeckLink, AJA, Magewell) | PP, EW, FS | SDI/HDMI capture devices as sources. | v1 | ◐ M1 partial | Capture input uses the same vendor probe as SDI output. SDK not linked. |
| 79 | USB / UVC cameras and HDMI-to-USB dongles | PP, FS | AVFoundation devices. | v1 | ◐ M4 partial | The live input lists the FaceTime camera plus Airtime, OBS, and NDI virtual cameras. Opening FaceTime asked for camera permission and did not deliver frames before that prompt was answered. |
| 80 | Input audio with delay compensation | PP (Delay ms) | Use embedded or separate audio; offset to sync. | v1 |  |  |
| 81 | Video input as a slide object or shape fill | PP | Camera in a box on a slide. | later |  |  |
| 82 | Syphon input | PP | Same-machine sources. | later |  |  |
| 83 | AirPlay receiver | PP (AirCast) | Show an iPad/iPhone screen. | later |  |  |
| 84 | Screen / window capture input | FS (Screens, Windows) | Show another app on this Mac. | later |  |  |
| 85 | Phone as a camera (browser) | FS (cam web app) | Phone camera into the app over Wi-Fi. | later |  |  |
| 86 | HLS / URL video and audio streams | PP 22 | Play a live or on-demand .m3u8. | later |  |  |
| 87 | Audio inputs routed to outputs | PP | Pass a hardware input through. | later |  |  |

## F. Library, plans and playlists
Sources: PP playlists: https://renewedvision.com/propresenter/media-and-slides · PR: https://proclaim.logos.com/features · Planning schema mapping: ./planning-schema-mapping.md

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 88 | Service plan from Planning App, cached offline | PP/FS/PR (PCO import) | Load upcoming plans; Sunday needs no network. Integration point. | MVP | ✅ M2 | A Planning App bundle is cached as one song file and one plan file. Sunday can load that folder with no network. |
| 89 | Re-sync plan changes without duplicate songs | PP, FS; PR bug | Updates by id + updated_at; tombstones for deletes. Integration point. | MVP | ◐ M2 partial | Re-import replaces files by id. There is no network updated_since sync yet. |
| 90 | Plan headers / sections | PP (headers), PR (order of service) | Section dividers in the run list. | MVP |  |  |
| 91 | Ad-hoc plan edits on Sunday | All | Add, move, remove items locally. | MVP | ◐ M2 partial | Scripture lookup and PDF pages can be added onto the running plan. Moving and deleting items is not built. |
| 92 | Local song library mirror | All (own libraries) | Read-only mirror of Planning App songs, searchable offline. | MVP |  | Master copy lives in Planning App. |
| 93 | Non-song presentations (announcements, sermon) | All | Local presentations with slides. | MVP |  |  |
| 94 | Media bin with folders | PP, FS, EW, MS | Images/videos organized for quick use. | MVP |  |  |
| 95 | Watched folders | FS (media folders), PP | Auto-show new files dropped in a folder. | v1 |  |  |
| 96 | Placeholders linked to plan items | PP (PCO placeholders) | Plan item waits for its media/presentation. | v1 |  |  |
| 97 | Audio bin and playlists | PP, FS | Pre/post-service music lists. | v1 |  |  |
| 98 | Recent media | PR | Quick access to last used. | later |  |  |
| 99 | Tags / categories / favorites | PP, FS | Organize library. | later |  |  |
| 100 | Playlist templates | PP | Recreate a typical service. | skip |  | Planning App owns plan templates. |
| 101 | Stock media stores (ProContent, Premium, Shift, Pixabay) | PP, EW, MS, WT, PR | Built-in paid media libraries. | later |  | Product could add free Pexels/Unsplash search. |
| 102 | Song usage log / reporting | PP, EW, MS, PR, FS (log song usage) | Track what was sung. | skip |  | No CCLI at Sound Church; Planning App holds plan history. |

## G. Songs and lyrics
Sources: PP reflow: https://support.renewedvision.com/hc/en-us/articles/34513457866899 · EW 8.1 Song Reflow: https://easyworship.com/software/release-notes · PR: https://proclaim.logos.com/features · Planning App decision (no CCLI): /home/box/sound-church-kb/copyright-ccli-position.md

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 103 | Chord chart parsing, chords stripped for lyric slides | PR, WT, FS (chords) | Read [G] inline chords; lyrics only on audience outputs. | MVP | ✅ M2 | Sample chart uses [inline] chords. They are stripped before the slide is drawn. Planning bundle charts are stripped before they reach the screen. |
| 104 | Sections / groups with labels | PP, FS, EW | Verse, Chorus, Bridge with short codes. | MVP | ✅ M2 | Sections follow the arrangement, matched case-insensitively. |
| 105 | Arrangement / sequence per plan item | PP (Arrangements), PR (custom order), FS | Sing order from the plan; repeats per the agreed rule. | MVP | ✅ M2 | Sample sequence sings Verse 1, Verse 2, Verse 1, Verse 3. sequence and sequence_override are the singing order. The sample sings Verse 1 twice. |
| 106 | Reflow: lines per slide (1/2/4/stanza) | EW 8.1, PP (Reflow Editor), WT | One-click re-split. | MVP | ✅ M2 | 1, 2, or 4 lines per slide. Extra lines become the next slide. 1, 2, or 4 lines. Extra lines become the next slide. |
| 107 | Manual slide break overrides saved per arrangement | PP, EW | Our overrides keyed by arrangement + chart revision. | MVP | ✅ M4 | A blank line or --- starts a new slide. The chart text and a slide_breaks list are saved on the arrangement and round-trip. |
| 108 | Flow to a new slide instead of shrinking text | PR complaint | Never shrink lyrics to fit; split instead. | MVP | ✅ M2 | Reflow splits. Font size is not reduced to fit. Text is split, then auto-fit only down to a readable floor. |
| 109 | Auto-paginate long text | MS (Auto-Paginated Text) | Long passages break at natural points. | MVP |  |  |
| 110 | Live quick edit of a typo | PP (Quick Edit), FS | Fix text while live without leaving Run mode. | MVP |  |  |
| 111 | Auto-section pasted lyrics | FS (auto labels) | Paste raw text and get sections. | v1 |  |  |
| 112 | Transpose / show chords on stage | PR, WT, FS (transpose) | Musician stage view with chords in the plan key. | v1 |  |  |
| 113 | Song import (ProPresenter, OpenLP, EW, MS, ChordPro, text) | FS (many converters), PP | Bring existing libraries in (one-time PP migration). | v1 |  | Songs land in Planning App; non-song decks land here. |
| 114 | Bilingual lyrics (two languages) | FS, MS (dual) | Second language line or output. | later |  | Pairs with the translator app. |
| 115 | Lyric scrolling | PR | Lyrics scroll with the song. | later |  |  |
| 116 | Text animations (by character/word/line) | PP 22 | Animated lyric reveals. | later |  |  |
| 117 | MultiTracks / Playback / Prime sync | PP, PR, WT | Import cues and follow MIDI from tracks apps. | later |  |  |
| 118 | SongSelect import | PP, EW, MS, PR, WT | CCLI song search/import. | later |  | Decision Nov 19: optional later module for other churches. Off by default. Sound Church does not use CCLI. |
| 119 | CCLI auto-reporting and copyright footer | PP, EW, MS, PR, WT | Report usage; copyright line on slides. | later |  | Decision Nov 19: same optional later module. Keep an extensible song-metadata field so this can be added without a schema break. |

## H. Scripture / Bible
Sources: PP Bibles: https://support.renewedvision.com/hc/en-us/articles/360041347594 · multi-version: https://support.renewedvision.com/hc/en-us/articles/360041814253 · EW: https://easyworship.com/software/features · MS: https://www.mediashout.com/features/

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 120 | Offline Bible translations bundled | PP (125), EW (99), MS (70), PR, FS | Text you are licensed to ship; works offline. | MVP |  | Decision Nov 19: do not bundle Bible text. The church imports a licensed Zefania or OSIS file. |
| 121 | Smart reference entry | All | 'jn 3 16-18' parses to a passage. | MVP | ✅ M2 | jn 3 16-18 and 1 cor 13:4-7 parse. |
| 122 | Scripture on the fly | MS, PR, PP, EW | Pastor goes off-script; operator puts any verse up fast. | MVP | ✅ M2 | Show scripture from the run screen and POST /v1/scripture. Requires an imported Bible. |
| 123 | Verse splitting and sizing | All | One verse per slide or fill to N lines; never shrink. | MVP | ✅ M2 | Verses are split onto slides at the line cap. |
| 124 | Scripture theme: verse and reference styled separately | PP | Reference as its own text field. | MVP | ✅ M2 | The scripture lower third draws the reference in its own style. |
| 125 | Scripture plan items from Planning App | PP, PR, FS (PCO) | Reference + translation from the plan item. Integration point. | MVP | ✅ M2 | Plan items supply scripture_reference, scripture_text, and scripture_translation. |
| 126 | Next verse button | PR | Extend past the planned range with one click. | v1 |  |  |
| 127 | Trim to partial verse | PR complaint | Show part of a verse. | v1 |  |  |
| 128 | Keyword search | EW, PP | Find 'rejoice' across a translation. | v1 |  |  |
| 129 | Bible import formats (OSIS, Zefania, USFM) | FS | Add translations from files. | MVP | ✅ M2 | Zefania XML and OSIS XML, including drag-and-drop. No Bible text is bundled. |
| 130 | Multiple translations side by side | PP, MS (Dual Bibles), FS | Two versions on one slide. | later |  |  |
| 131 | Continuous-scroll reader | EW | Read a book in one scroll. | later |  |  |
| 132 | Online translations (API.Bible) | FS | Fetch licensed text online. | later |  |  |
| 133 | AI sermon verse detection | Pewbeam, Paraclette, CoW | Listen to the pastor and cue the verse. | later |  | Reuse translator app speech pipeline. |

## I. Slide editor and design
Sources: PP media & slides: https://renewedvision.com/propresenter/media-and-slides · EW: https://easyworship.com/software/release-notes · PR Smart Media: https://proclaim.logos.com/features · FS: https://freeshow.app/

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 134 | Text styling (font, size, color, outline, shadow, spacing) | All | Core text formatting. | MVP | ◐ M2 partial | Styles set font, size, and color. Auto-fit respects a minimum size. No full style editor. |
| 135 | Auto-fit within limits | All | Fit to box with a minimum size. | MVP |  |  |
| 136 | Themes / templates | PP, EW, MS, FS, PR | Fonts, colors, backgrounds set once and applied everywhere. | MVP | ◐ M2 partial | A style library ships for song and scripture. It is not a template editor. |
| 137 | Lower-third templates (lyrics vs scripture) | Ours, FS, EW | Two LT looks Sound Church uses. | MVP | ✅ M2 | Song and scripture lower-third styles ship in the style library. No template editor. Song and scripture lower thirds are chosen from the plan item type. |
| 138 | Video/image background per slide or item | All | Motion loop behind lyrics. | MVP |  |  |
| 139 | Speaker / slide notes | PP, FS, PR | Notes shown on stage only. | MVP |  |  |
| 140 | Shapes, images, media objects | PP, EW, FS, PR | Basic slide building. | v1 |  |  |
| 141 | Rotation, alignment guides, snapping | EW, PP, FS | Layout helpers. | v1 |  |  |
| 142 | Dynamic text tokens (timers, clock, variables) | PP, FS (dynamic text) | Live values inside text. | v1 |  |  |
| 143 | Fill-in-the-blank templates (Smart Media) | PR | Announcement/sermon title slides from a form. | v1 |  |  |
| 144 | Spellcheck and find/replace | PP, FS | Editing hygiene. | v1 |  |  |
| 145 | Missing-font warning and replacement | PP 21 | Prompt when a font isn't installed. | v1 |  |  |
| 146 | Copy/paste style | PP, FS | Format painter. | v1 |  |  |
| 147 | Text effects and fills (gradients, video fill) | PP | Fancy text. | later |  |  |
| 148 | Builds / element animations | PP, PR | Animate objects in/out. | later |  |  |
| 149 | Scrolling ticker text | PP, PR (crawl) | Crawl across the screen. | later |  |  |
| 150 | QR code, web, chart, table elements | FS | Extra element types. | later |  |  |
| 151 | Weather / calendar-event elements | FS | Widgets on slides. | skip |  | Clutter; not needed for worship. |
| 152 | Stickers / online designer | PP 22, EW | Vendor content tools. | skip |  | Content subscriptions, not core. |

## J. Import and export
Sources: PP PowerPoint: https://support.renewedvision.com/hc/en-us/articles/45377042213011 · FS importing: https://freeshow.app/docs/importing

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 153 | PDF and image-sequence import | PP, FS (PDF) | Sermon slides from any app. | MVP | ✅ M2 | Each PDF page becomes a slide. |
| 154 | PowerPoint import, editable | PP 21/22, MS, FS, EW, PR | Native .pptx, no Office needed; option without backgrounds. | v1 |  | Decision Nov 19: PPTX import is v1, including an option without backgrounds. |
| 155 | PowerPoint as images | PP | Pixel-perfect sermon decks. | v1 |  |  |
| 156 | Keynote import | PR, PP (Mac) | Mac-native decks. | v1 | ◐ M4 partial | Import calls iWork Keynote by bundle id and retries the PDF export. A real .key import did not finish: Keynote stopped on a first-launch alert. |
| 157 | ProPresenter library / .proBundle import | FS | Migrate presentations, props, themes from PP. | v1 |  |  |
| 158 | Media relink for missing files | PP, FS | Find moved media before Sunday. | MVP |  |  |
| 159 | Export / backup bundle | PP, FS | Portable backup of library and settings. | v1 |  |  |
| 160 | Export to PDF | FS | Print or share slides. | later |  |  |
| 161 | EasyWorship / MediaShout / OpenLP / Canva imports | FS | Product onboarding from other apps. | later |  |  |

## K. Media playback
Sources: PP UI/transport: https://support.renewedvision.com/hc/en-us/articles/360041345954 · EW: https://easyworship.com/software/release-notes · FS: https://freeshow.app/docs

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 162 | Hardware-decoded video (ProRes, H.264, HEVC) | All | VideoToolbox decode, no stutter. | MVP |  |  |
| 163 | Loop / stop / go-to-next behavior per clip | PP, FS, MS | What happens at the end. | MVP |  |  |
| 164 | Transport: scrub, ±15 s, jump to end −10/−30 | PP | Control a playing video. | MVP |  |  |
| 165 | Scaling: fit, fill, stretch, crop | PP, FS | Fit any aspect. | MVP |  |  |
| 166 | Video audio to a chosen device/channels | PP, FS | Route clip audio to the Dante/console path. | MVP |  |  |
| 167 | Volume and fades per clip | PP, FS | Fade audio in/out. | MVP |  |  |
| 168 | Preload next media / thumbnails | PP | No black flash on take. | MVP |  |  |
| 169 | Timed image slideshow / announcement loop | MS (Timed Advance), PP, FS | Pre-service loop. | MVP |  |  |
| 170 | Alpha video (ProRes 4444, HEVC alpha, WebM) | EW, PP | Transparent overlay clips. | v1 |  |  |
| 171 | In/out trim points | PP | Start/stop at set times. | v1 |  |  |
| 172 | Playback markers that trigger actions | PP | Fire a macro at 1:23 in a video. | later |  |  |
| 173 | Media color/blur effects | PP | Adjust media looks. | later |  |  |
| 174 | YouTube / Vimeo / web video | EW (web display), FS | Play from a URL. | later |  |  |

## L. Audio
Sources: PP audio routing: https://support.renewedvision.com/hc/en-us/articles/360052696094 · FS: /workspace/freeshow (drawer/audio)

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 175 | Audio file playback (walk-in, SFX) | PP, FS, MS | Play music and effects on the audio layer. | v1 | ◐ M1 partial | Apple Music handles pre/post today. Generated cue and bed with fades. No audio-file bin. |
| 176 | Audio output routing (internal channels to device channels) | PP (16 channels) | Map program audio to Dante Via channels. | v1 | ◐ M1 partial | Output-device list and AudioUnit device selection. Not measured on Dante Via. |
| 177 | Global audio delay | PP | Offset program audio. | v1 |  |  |
| 178 | Music vs sound-effect clear separation | PP | Clear one without the other. | later |  |  |
| 179 | Audio meters and mixer | FS | Levels in the app. | later |  |  |
| 180 | Metronome | FS | Click track. | skip |  | Playback/tracks apps own this. |
| 181 | Spotify / Apple Music control | FS (Spotify) | Control a streaming app. | later |  |  |

## M. Messages, alerts and props
Sources: PP timers/messages: https://support.renewedvision.com/hc/en-us/articles/360050782494 · PP props release notes: https://www.renewedvision.com/propresenter/download · PR: https://proclaim.logos.com/features

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 182 | Messages with template and fill-in fields | PP (tokens), PR, EW (alerts) | Nursery/parent alerts: type a number, show it. | MVP | ✅ M4 | POST /v1/messages fills {tokens} into the messages layer. |
| 183 | Message shows on chosen outputs only | PP (via Looks) | Main yes, stream no. | MVP |  |  |
| 184 | Stage-only message | PP, PR, WT, MS | Talk to the band or pastor. | MVP |  |  |
| 185 | Props: logo bug, sermon title | PP, MS (Key Objects), FS | Trigger a persistent overlay. | MVP | ✅ M4 | Logo and sermon title show on the overlay layer. Not a prop editor. |
| 186 | Prop collections, single-prop mode, auto-clear | PP 21.x | Only one prop at a time; clear after N seconds. | v1 |  |  |
| 187 | Crawl / ticker message | PR | Scrolling message. | v1 |  |  |
| 188 | Countdown message (timer token) | PP, PR | Message with a live timer. | v1 |  |  |

## N. Stage / confidence displays
Sources: PP stage: https://renewedvision.com/propresenter/stage-display · https://support.renewedvision.com/hc/en-us/articles/360041407794 · PR: https://proclaim.logos.com/features · FS stage: https://freeshow.app/docs/stage

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 189 | Stage layout editor | PP, FS, PR, MS | Arrange objects for a stage screen. | MVP |  |  |
| 190 | Current and next slide text, auto-scaled high-contrast | PP, all | Readable confidence text. | MVP | ✅ M4 | The Stage window shows the current slide large and the next slide under it. It goes full screen on a second display and comes back to a window if that display goes away. |
| 191 | Clock, timers and video countdown on stage | PP, PR, FS | Time left in a video, sermon timer. | MVP | ◐ M4 partial | The Stage window shows the clock and the running timer. There is no video countdown. |
| 192 | Slide notes on stage | PP, FS, PR | Pastor's notes. | MVP |  |  |
| 193 | Stage message object | PP, PR, WT | Shows stage-only messages. | MVP | ✅ M4 | A stage note shows on the Stage window and not on the audience output. |
| 194 | Multiple stage outputs with different layouts | PP, PR (per person) | Pastor vs band. | MVP |  |  |
| 195 | Chords on stage in the plan key | PR, WT, FS, PP (chord chart) | Musician view. | v1 |  |  |
| 196 | Live output preview on stage | PP | What the room sees. | v1 |  |  |
| 197 | Current/next plan item, item notes and times | PP (PCO Live), FS | From the Planning App plan. | v1 |  |  |
| 198 | Switch stage layout by action | PP | Band layout during worship, pastor layout at sermon. | v1 |  |  |
| 199 | Stage on phones/tablets (web) | FS, WT, OL, Quelea | Any device as a confidence monitor. | v1 |  |  |
| 200 | Composite operator multiview output | PP (operator views) | All outputs + inputs tiled on one NDI/display. | v1 |  |  |
| 201 | Slide progress tracker | FS | Dots showing position. | later |  |  |

## O. Timers, clocks and scheduling
Sources: PP timers: https://support.renewedvision.com/hc/en-us/articles/360050782494 · PP calendar: https://support.renewedvision.com/hc/en-us/articles/55626795390867 · Timecode: https://support.renewedvision.com/hc/en-us/articles/7798653564563 · MS: https://www.mediashout.com/features/

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 202 | Countdown, countdown-to-time, elapsed timers | PP, PR, FS | Service countdown, sermon timer. | MVP | ✅ M4 | Countdown, elapsed, and countdown-to-a-time. A one-second countdown flipped to overrun. |
| 203 | Overrun behavior (negative, color change) | PP, FS | Show over-time. | MVP | ✅ M4 | Overrun time is negative and the Stage window draws it in red. |
| 204 | Audience service countdown | PP, PR, FS, EW | Countdown to 9:00/10:30/12:00 starts. | MVP |  |  |
| 205 | System clock with formats | PP, FS | Time of day. | MVP |  |  |
| 206 | Slide auto-advance timer | MS, FS, PP | Loop announcements. | MVP | ◐ M4 partial | POST /v1/auto-advance moves to the next slide on that interval. It was not left running through a service. |
| 207 | Timer end triggers an action | PP | Start the welcome video at zero. | v1 |  |  |
| 208 | Calendar / scheduled start | PP (Calendar), MS (Time Triggers, Scheduled Play) | Auto-start pre-service loop before each of 3 services. | v1 |  |  |
| 209 | Timeline: record and replay timings | PP, FS | Replay slides and actions on a timeline. | later |  |  |
| 210 | SMPTE / LTC timecode chase | PP | Follow tracks timecode. | later |  |  |

## P. Automation: actions and macros
Sources: PP automations: https://renewedvision.com/propresenter/automations · macros: https://support.renewedvision.com/hc/en-us/articles/4402663090323 · PR Signals: https://support.proclaim.logos.com/hc/en-us/articles/19863614049293 · FS actions: https://freeshow.app/docs/actions

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 211 | Actions attached to slides and plan items | PP, PR (Signals), FS | Change look, clear, prop, message, media, stage layout, send MIDI/OSC/HTTP. | MVP |  |  |
| 212 | Macros (named action bundles) | PP, FS | Buttons with icon/color, triggered from UI, API, Companion, slides. | MVP | ◐ M1 partial | Four cues: clear all, clear lyrics, clear lower third, blackout. Not a macro editor. |
| 213 | Lighting cues on plan items | PR (Signals), PP | Cue rides with the item, not a separate macro world. | MVP |  |  |
| 214 | Startup macro | PP, FS | Set outputs/looks on launch. | v1 |  |  |
| 215 | Wait / delay steps and variables | FS (wait, variables, conditions) | Simple sequencing. | v1 |  |  |
| 216 | State-change triggers (on item start, on clear) | Holyrics, FS | Fire actions on events. | v1 |  |  |

## Q. Control, API and communications
Sources: PP devices: https://support.renewedvision.com/hc/en-us/articles/360058141114 · DMX: https://support.renewedvision.com/hc/en-us/articles/360059980973 · Network Link: https://support.renewedvision.com/hc/en-us/articles/4412193892627 · FS API: https://freeshow.app/api · EW: https://easyworship.com/software/features

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 217 | HTTP + WebSocket control API | PP (OpenAPI), FS | Everything the UI can do. | MVP | ✅ M1 | HTTP verified. WebSocket endpoint /v1/events is implemented. |
| 218 | MCP server | CF Video (MCP), ours | Assistant control. | MVP | ✅ M1 | stdio MCP initialize, tools/list, and live_state verified against the running app. |
| 219 | Live state push to Planning App | FS (PCO Live), PP | PUT current item/slide/service time. Integration point. | MVP |  |  |
| 220 | Bitfocus Companion module | PP, EW, PR, FS, HL | Official module from day one. | MVP | ◐ M4 partial | Companion 5.1 scanned presentation@0.1.0 after a restart. A connection was not added: Companion's REST API is turned off, and the booth connections were left alone. |
| 221 | MIDI out | PP, EW, PR, FS | Send cues to lighting/console. | MVP |  |  |
| 222 | MIDI in | PP, EW, PR, FS | Advance from Playback/Ableton/console. | v1 |  |  |
| 223 | OSC in/out | FS, Holyrics | Network control and cues. | v1 |  |  |
| 224 | Art-Net / sACN DMX | PP (Art-Net, macOS) | Trigger and be triggered by lighting. | v1 |  | PP lacks sACN; add both. |
| 225 | Elgato Stream Deck plugin | PP, EW, PR | Native plugin (Companion also covers it). | v1 | ◐ M4 partial | The plugin is in Stream Deck's Plugins folder. A keyDown for Next moved the live slide from 0 to 1. Stream Deck was open; it starts the plugin when a key uses it. |
| 226 | Web remote control (phone) | All (PP Remote, EW, PR, FS, WT) | Advance and clear from a phone. | v1 |  |  |
| 227 | Published OpenAPI spec | PP | Documented API for integrators. | v1 | ◐ M1 partial | docs/openapi.yaml documents the milestone routes. |
| 228 | Webhooks / HTTP out | FS, Holyrics | Notify other systems. | v1 |  |  |
| 229 | Raw TCP control | PP | For legacy control systems. | later |  |  |
| 230 | Network Link (multi-computer sync / backup) | PP (Network Link), EW (MIDI Sync) | Second Mac follows the first for redundancy. | later |  |  |
| 231 | OBS / vMix / Wirecast control | FS (OBS), Holyrics | Switch scenes from cues. | later |  | Companion module handles Wirecast today. |
| 232 | RossTalk, AMP, CITP, GlobalCache, VDCP | PP | Broadcast/AV protocols. | later |  | Product only. |
| 233 | ATEM / PTZ camera control | CF Video, Holyrics | Switcher and camera control. | skip |  | Separate app (Churchfront Video / BirdDog work). |
| 234 | Philips Hue, Apple Watch app | PR, EW | Consumer extras. | skip |  | Not useful in this booth. |

## R. Collaboration and sync
Sources: PP Cloud: https://www.renewedvision.com/propresenter/cloud · PR: https://proclaim.logos.com/features · WT: https://www.worshiptools.com/en-us/presenter

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 235 | Offline-first local data | PP 22, PR, WT | Everything needed for Sunday on disk. | MVP |  |  |
| 236 | Library backup and restore | PP 22, FS | Replace a dead Mac quickly. | v1 |  |  |
| 237 | Multi-machine sync of presentation-only data | PP 22 Cloud, PR, WT, FS (Drive) | Themes, looks, macros, overrides synced. | later |  | Planning App syncs songs/plans already. |
| 238 | Web / mobile editing of slides | PR | Edit from a browser. | skip |  | Planning App is the web editor. |
| 239 | Shareable review links | PR, Reuna | Preacher previews slides. | skip |  | Planning App owns this. |

## S. Recording, captions and engagement
Sources: PR: https://proclaim.logos.com/features · FS: /workspace/freeshow (captions, recorder) · PP 22: https://www.renewedvision.com/blog/whats-new-in-propresenter-22

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 240 | Live captions (speech to text) | FS (captions), CoW | Captions on an output. | later |  | Pairs with translator app. |
| 241 | Sermon recording, markers, transcription, publish | PR | Record and publish sermon audio. | skip |  | Wirecast/Dante chain records; out of scope. |
| 242 | Digital signage feeds | PR, PP 22 (ProDisplay) | Announcements to lobby TVs. | later |  |  |
| 243 | Live surveys, Bible trivia, Logos Signals | PR | Audience engagement. | skip |  | Gimmicks; not requested. |
| 244 | Children's curriculum import (Amazing) | PP 22 | Kids ministry content. | skip |  | Vendor tie-in. |
| 245 | Interactive audience features | FS (interactions) | Engagement tools. | skip |  |  |

## T. Reliability and operations
Sources: Freeze incident: /home/box/sound-church-kb/projects/propresenter-ndi-dantevia-freeze-2026-10-25.md · Teardown lessons: ./competitive-teardown.md · FS issues: https://github.com/ChurchApps/FreeShow/issues/987

| # | Feature | Apps that have it | What it is | Priority | Milestone 1 | Skip reason / notes |
|---|---|---|---|---|---|---|
| 246 | Native arm64 + Metal rendering | Ours (FS slow under Rosetta) | GPU compositing and color conversion. | MVP | ✅ M1 | arm64. Composite and YUV conversion are Metal compute shaders. |
| 247 | Sunday lock (no updates, no settings changes) | Ours (PP/EW update regressions) | Freeze version and config for service days. | MVP | ✅ M2 | Sunday lock blocks setup changes and still allows next, clear, looks, and scripture. |
| 248 | Autosave and crash recovery to exact live state | FS (restore output) | Relaunch shows what was on screen. | MVP | ✅ M2 | Live state is written atomically. A restart after a crash restores the last slide. |
| 249 | NDI Local Network permission check after restart | Ours (Tahoe drops permission) | Detect and warn on launch. | MVP | ✅ M2 | If this Mac cannot see its own NDI sources, the checklist warns about Local Network permission. |
| 250 | Pre-service checklist | Ours | Missing media/fonts, outputs attached, NDI receivers connected. | MVP | ✅ M2 | The run screen and GET /v1/checklist show the pre-service list. |
| 251 | Logs and diagnostics export | PP, FS | One-click bundle. | MVP | ◐ M1 partial | logs/frame-timing.log records fps, drops, and per-output timing. No one-click bundle. |
| 252 | CPU/GPU/thermal HUD | Ours | Spot overload before it freezes. | v1 | ✅ M1 | Operator stats show fps, GPU frame time, and process/system CPU. |
| 253 | Settings export/import | PP, FS | Move setup between Macs. | v1 |  |  |
| 254 | Published benchmark (4 NDI outputs on M1 Ultra) | Ours | Marketing proof. | later |  |  |

## Decision (Nov 19, 2026, Judson): Bibles
- No paid per-install Bible add-ons (ProPresenter's ~$15 per translation per install is a cash grab).
- MVP: built-in downloader for free/open Bible repositories (FreeShow-style links): public-domain and openly licensed translations (KJV, WEB, BSB, ASV, etc.).
- MVP: user import of translations the church is licensed for (common open formats such as Zefania/OSIS/USFX), stored per install by the user.
- v1: optional online passage lookup via API.Bible or similar (user's own key), offline cache for Sunday.
- Product note: the app must not bundle copyrighted modern translations (NIV/ESV/NLT) itself; churches bring their own.
- Model to follow (Judson, Nov 19): FreeShow's Resource Portal (https://freeshow.app/resources). Don't bundle Bibles; link to free sources and import what the user downloads. Scripture sources listed there: a 'Bible List' database (1550+ XML Bibles), Zefania XML on SourceForge (250+), Zefania XML on ph4 (150+), and OSIS XML on GitHub (150+). MVP importers: Zefania XML and OSIS XML (plus drag-and-drop install). Users must respect each file's own license.
- Same portal idea for media (v1): links to free and paid background sources (Pexels, Pixabay, Unsplash, CreationSwap, MotionBolt, Church Media Drop, MotionWorship, StoryLoop, etc.).
- Decision (Judson, Nov 19): ship the Resources page INSIDE the app bundle as a local HTML page (Help > Resources opens it in the default browser or an in-app web view); no public website yet. Sections: Scriptures (Bible sources + how to import), Backgrounds/media, Tools (our control API docs, Companion module, Stream Deck, MCP). MVP.
- Decision (Judson, Nov 19): "bring your own cloud" sync, the equivalent of ProPresenter 22 Cloud. The library (media, themes/styles, presets, per-song presentation overrides, playlists cache) lives in a user-chosen folder that any sync client keeps locally: Google Drive for desktop (mirror mode), Synology Drive, Dropbox, OneDrive, iCloud Drive, Nextcloud. Requirements: always work from the local copy (offline-safe on Sunday); require "available offline / mirror" mode and warn when files are online-only placeholders; conflict-safe file format (one file per item, atomic writes, no single big database, per-machine lock and conflict copies detected and surfaced); never write while a service is live unless the operator saves; watch the folder for changes from other machines. Priority v1 (not MVP), but design the storage layout for it from day one.
- Decision (Judson, Nov 19): Workspaces (like ProPresenter Workspaces). Separate workspaces per ministry, e.g. Sunday Services, Youth, VBS, Life Recovery, each with its own library, styles, presets and output setup, and each able to sync through its own cloud folder. Collaborative editing from home: a pastor, tech director or worship pastor builds at home and it syncs to the main presentation machine. Needs per-item change tracking, live presence ("Sarah is editing Song X"), safe merging, and a Sunday-safe rule: incoming changes to a live item queue until the operator accepts them. Shared global resources (Bibles, fonts) across workspaces. Priority v1, designed into the storage layout from day one; it pairs with Planning App's service types (Life Recovery, Weekend Services, Special Events, Youth).
- Decision (Judson, Nov 19): integrations from the get-go (MVP where possible), built as a pluggable "plan source" layer that all map into the Planning App schema: our own Planning App (primary), Planning Center Services (official API, OAuth), Subsplash (media/church app; check its API), and other worship planners (WorshipTools Planning, Elvanto/Tithely, Church Community Builder, Rock RMS, ChurchTrac, Breeze, etc.; research which have public APIs). Fallback for any planner: import of exported files (CSV, ChordPro, OpenSong, OpenLyrics, ProPresenter/EasyWorship/MediaShout song files).
- Decision (Judson, Nov 19): CCLI integration goes on the roadmap as a LOW priority ("later"), as an optional module for other churches (song numbers, display footer, usage reporting, SongSelect import if partnership is available). Off by default; Sound Church itself doesn't use it (17 U.S.C. 110(3)). Keep an optional, extensible song-metadata field so it can be added without a schema break.
- Decision (Judson, Nov 19): import PowerPoint (.pptx; as images and, where possible, editable text, plus an option without backgrounds for lower thirds like ProPresenter 22), PDF import (each page becomes a slide) and PDF export (service handouts, slide decks, stage notes), and Apple Keynote import (.key, converted through Keynote on the Mac when installed, else from Keynote-exported PDF/PPTX). Priority: PDF import MVP (sermon slides); PPTX and Keynote import v1; PDF export v1.
- Decision (Judson, Nov 19): Google Slides import too (v1): sign in with Google and pick a deck (Slides API export to PPTX/PDF, then the same importer), or import a downloaded .pptx/.pdf. Optional re-sync when the deck changes.
