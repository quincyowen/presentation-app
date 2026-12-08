import AppKit
import PresentationCore
import SwiftUI

enum SnapshotLaunch {
    static func directory(arguments: [String] = CommandLine.arguments) -> String? {
        guard let index = arguments.firstIndex(of: "--snapshot"), arguments.indices.contains(index + 1) else { return nil }
        let path = arguments[index + 1]
        return path.isEmpty ? nil : path
    }
}

@MainActor
enum BoothSnapshots {
    static func write(to directory: String) throws {
        let folder = URL(fileURLWithPath: directory, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let catalog = DemoContent.catalog()
        let plan = CatalogPlan.make(from: catalog)
        var session = OperatorSession(plan: plan)
        if let index = plan.slides.firstIndex(where: { $0.itemTitle == "It Is Well with My Soul" }) {
            session.go(to: index)
        }
        let screen = BoothScreen(
            organization: catalog.organizationName,
            serviceTitle: catalog.serviceTitle,
            status: "Ready",
            items: BoothBuilder.items(catalog: catalog, currentItem: session.liveSlide?.itemIndex ?? 0),
            itemTitle: session.liveSlide?.itemTitle ?? "",
            thumbs: BoothBuilder.thumbs(plan: plan, item: session.liveSlide?.itemIndex ?? 0, liveIndex: session.liveIndex),
            live: BoothBuilder.liveModel(catalog: catalog, session: session),
            upcoming: BoothBuilder.nextModel(catalog: catalog, session: session),
            slidePosition: "Slide \(session.liveIndex + 1) of \(plan.slides.count)",
            audienceChoices: [BoothChoice(id: "", title: "Window")],
            audienceSelection: "",
            backgroundName: catalog.activeBackgroundID,
            backgrounds: catalog.backgrounds.map { BoothChoice(id: $0.id, title: $0.name) },
            onSelectItem: { _ in },
            onSelectSlide: { _ in },
            onBack: {},
            onNext: {},
            onClearWords: {},
            onClearBackground: {},
            onLogo: {},
            onClearAll: {},
            onAudience: { _ in },
            onBackground: { _ in },
            scriptureText: .constant("John 3:16-18"),
            translation: "KJV",
            logoTitle: "Hide logo",
            logoChoices: [BoothChoice(id: "fullScreen", title: "Full screen"), BoothChoice(id: "cornerBug", title: "Corner")]
        )
        try render(screen.frame(width: 1440, height: 900), to: folder.appendingPathComponent("show.png"), size: CGSize(width: 1440, height: 900))
        try render(ScriptureSnapshot().frame(width: 720, height: 220), to: folder.appendingPathComponent("scripture.png"), size: CGSize(width: 720, height: 220))
        try render(MediaSnapshot().frame(width: 1100, height: 640), to: folder.appendingPathComponent("media.png"), size: CGSize(width: 1100, height: 640))
        try render(MotionLookGrid(selected: "aurora", choose: { _ in }).padding().background(Color.black).frame(width: 720, height: 240), to: folder.appendingPathComponent("motion.png"), size: CGSize(width: 720, height: 240))
        try render(songSnapshot.frame(width: 640, height: 560), to: folder.appendingPathComponent("song-editor.png"), size: CGSize(width: 640, height: 560))
        try render(looksSnapshot.frame(width: 640, height: 280), to: folder.appendingPathComponent("looks.png"), size: CGSize(width: 640, height: 280))
        try render(propsSnapshot.frame(width: 480, height: 220), to: folder.appendingPathComponent("props.png"), size: CGSize(width: 480, height: 220))
        try render(timersSnapshot.frame(width: 520, height: 260), to: folder.appendingPathComponent("timers.png"), size: CGSize(width: 520, height: 260))
        let board = StageBoardBuilder.make(slides: plan.slides, liveIndex: session.liveIndex, previewIndex: session.previewIndex, clock: "4:55 PM", timer: "19:30", overrun: false, message: "Walk on")
        try render(StageScreen(board: board).frame(width: 960, height: 540), to: folder.appendingPathComponent("stage.png"), size: CGSize(width: 960, height: 540))
        try render(pairingSnapshot.frame(width: 420, height: 520), to: folder.appendingPathComponent("pairing.png"), size: CGSize(width: 420, height: 520))
        try render(airplaySnapshot.frame(width: 420, height: 280), to: folder.appendingPathComponent("airplay.png"), size: CGSize(width: 420, height: 280))
        try render(ShortcutsSheet().frame(width: 480, height: 280), to: folder.appendingPathComponent("shortcuts.png"), size: CGSize(width: 480, height: 280))
        try render(planningSnapshot.frame(width: 460, height: 320), to: folder.appendingPathComponent("planning-center.png"), size: CGSize(width: 460, height: 320))
        var audienceModel = BoothBuilder.liveModel(catalog: catalog, session: session)
        audienceModel.usesLiveMotion = false
        audienceModel.top = catalog.backgrounds[0].bottom
        audienceModel.bottom = catalog.backgrounds[1].top
        audienceModel.logo = true
        audienceModel.logoText = "Sample"
        audienceModel.logoScale = 0.14
        audienceModel.logoX = 0.82
        audienceModel.logoY = 0.04
        audienceModel.logoOpacity = 0.92
        try render(AudienceFrame(model: audienceModel).frame(width: 1280, height: 720), to: folder.appendingPathComponent("audience.png"), size: CGSize(width: 1280, height: 720))
    }

    private static var songSnapshot: some View {
        let sections = SongArrangement.sections(from: DemoContent.amazingGrace.lyrics)
        return VStack(alignment: .leading, spacing: 10) {
            Text("Song").font(.title2.weight(.semibold))
            Text(DemoContent.amazingGrace.title).font(.headline)
            Text("CCLI 22025").font(.caption).foregroundStyle(.secondary)
            Text("Drag a section, or use Up and Down.").font(.caption).foregroundStyle(.secondary)
            ForEach(sections) { section in
                ArrangementRow(section: section, up: {}, down: {})
            }
            Text("Slide breaks").font(.headline)
            let slides = SongArrangement.preview(lyrics: DemoContent.amazingGrace.lyrics)
            ForEach(Array(slides.prefix(4).enumerated()), id: \.offset) { _, slide in
                Text("\(slide.section): \(slide.lines.joined(separator: " / "))").font(.caption)
            }
        }
        .padding(20)
        .background(BoothPalette.canvas)
        .foregroundStyle(.white)
    }

    private static var looksSnapshot: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Looks").font(.headline)
            Text(LookEdit.sentence(output: "Main", layers: [.background, .slide, .lowerThird])).font(.body)
            Text(LookEdit.sentence(output: "Stage", layers: [.slide])).font(.body)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(BoothPalette.canvas)
        .foregroundStyle(.white)
    }

    private static var propsSnapshot: some View {
        let props = PropBoard.toggle(PropDraft.samples(), id: "lower")
        return VStack(alignment: .leading, spacing: 8) {
            Text("Props").font(.headline)
            Text("Turn an image or a line of text on or off.").font(.caption).foregroundStyle(.white.opacity(0.75))
            ForEach(props) { prop in
                Text(prop.enabled ? "Hide \(prop.name)" : "Show \(prop.name)")
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(prop.enabled ? BoothPalette.amber : Color.white.opacity(0.12))
                    .foregroundStyle(prop.enabled ? Color.black : Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(BoothPalette.canvas)
    }

    private static var timersSnapshot: some View {
        let down = TimerDraft(name: "Sermon", mode: "countdown", seconds: 1200)
        let up = TimerDraft(name: "Elapsed", mode: "count up", seconds: 0)
        var until = TimerDraft(name: "End", mode: "until", seconds: 0, until: "18:00")
        until.overrun = true
        return VStack(alignment: .leading, spacing: 8) {
            Text("Timers").font(.headline)
            Text(down.sentence)
            Text(up.sentence)
            Text(until.sentence)
            Text("Overrun is \(until.overrunColor).")
                .foregroundStyle(.red)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(BoothPalette.canvas)
        .foregroundStyle(.white)
    }

    private static var pairingSnapshot: some View {
        let token = PairingToken.make(from: Array(repeating: 6, count: 32)) ?? ""
        let link = RemotePairingLink.link(host: "192.168.1.20", port: 8742, token: token) ?? ""
        let code = RemotePairingLink.code(from: token)
        let image = PairingQR.png(for: link).flatMap { NSImage(data: $0) }
        return VStack(alignment: .leading, spacing: 12) {
            Text("Pair a phone").font(.title2.weight(.semibold))
            Text(PairingCode.display(code)).font(.system(size: 32, weight: .bold, design: .monospaced))
            if let image {
                Image(nsImage: image).interpolation(.none).resizable().frame(width: 180, height: 180)
            }
            Text(link).font(.caption2).foregroundStyle(.white.opacity(0.75)).lineLimit(2)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(BoothPalette.canvas)
        .foregroundStyle(.white)
    }

    private static var airplaySnapshot: some View {
        let receivers = [AirPlayReceiver(id: "lobby", name: "Lobby")]
        return VStack(alignment: .leading, spacing: 10) {
            Text("AirPlay").font(.title2.weight(.semibold))
            Text(AirPlayDestination.label(preferred: nil, receivers: receivers, routePickerAvailable: true))
                .font(.headline)
            Text("Pick a screen when one is on this network.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.75))
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(BoothPalette.canvas)
        .foregroundStyle(.white)
    }

    private static var planningSnapshot: some View {
        let plans = PlanningCenterSignIn.samplePlans()
        return VStack(alignment: .leading, spacing: 10) {
            Text("Planning Center").font(.title2.weight(.semibold))
            Text("Signed in").font(.headline).foregroundStyle(BoothPalette.amber)
            Text("Sign-in finishes from a local fixture. Planning Center is not contacted.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.75))
            ForEach(plans) { plan in
                Text(plan.title)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            Text("Import plan")
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(BoothPalette.amber)
                .foregroundStyle(.black)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(BoothPalette.canvas)
        .foregroundStyle(.white)
    }

    private static func render<V: View>(_ view: V, to url: URL, size: CGSize) throws {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        renderer.proposedSize = ProposedViewSize(width: size.width, height: size.height)
        renderer.scale = 1
        renderer.isOpaque = true
        guard let image = renderer.nsImage,
              let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else {
            throw SnapshotError.unreadable
        }
        try png.write(to: url)
    }
}

private struct MediaSnapshot: View {
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Library").font(.headline)
                Text("All media").padding(8).frame(maxWidth: .infinity, alignment: .leading).background(BoothPalette.amber).foregroundStyle(.black).clipShape(RoundedRectangle(cornerRadius: 8))
                Text("Folders").font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.7))
                Text("Service").padding(8).frame(maxWidth: .infinity, alignment: .leading).background(Color.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 8))
                Text("Drop files or a folder here. Video and audio stay muted.")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
            }
            .padding(12)
            .frame(width: 220, alignment: .top)
            .background(BoothPalette.panel)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 8) {
                Text("Media Bin").font(.headline)
                row("Window", "96×64 · image")
                row("Loop", "0.5 s · video · muted")
                Spacer()
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(BoothPalette.panel)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 8) {
                Text("Loop").font(.headline)
                Text("0.5 s · video · muted").font(.caption).foregroundStyle(.white.opacity(0.75))
                Text("Start 0.1   End 0.4").font(.caption)
                Text("Fit").font(.caption.weight(.semibold))
                Text("Playback stays muted.").font(.caption2).foregroundStyle(.white.opacity(0.7))
                Text("Logo").font(.headline)
                Text("Corner bug").font(.caption)
                Spacer()
            }
            .padding(12)
            .frame(width: 240, alignment: .top)
            .background(BoothPalette.panel)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .padding(12)
        .background(BoothPalette.canvas)
        .foregroundStyle(.white)
    }

    private func row(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.subheadline.weight(.semibold))
            Text(detail).font(.caption2).foregroundStyle(.white.opacity(0.7))
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

private struct ScriptureSnapshot: View {
    var body: some View {
        HStack(spacing: 10) {
            Text("KJV")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.12))
                .clipShape(Capsule())
            Text("John 3:16-18")
                .padding(8)
                .frame(maxWidth: 220, alignment: .leading)
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            Text("Scripture")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(BoothPalette.amber)
                .foregroundStyle(.black)
                .clipShape(Capsule())
            Spacer()
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .background(BoothPalette.canvas)
        .foregroundStyle(.white)
        .accessibilityLabel("Scripture lookup")
    }
}

private enum SnapshotError: LocalizedError {
    case unreadable
    var errorDescription: String? { "Could not render the snapshot." }
}
