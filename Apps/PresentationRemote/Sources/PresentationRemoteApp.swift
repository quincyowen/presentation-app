import SwiftUI

@main
struct PresentationRemoteApp: App {
    @StateObject private var session = RemoteSession()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(session)
                .preferredColorScheme(.dark)
        }
    }
}

enum Booth {
    static let canvas = Color(red: 0.07, green: 0.08, blue: 0.10)
    static let panel = Color(red: 0.12, green: 0.13, blue: 0.16)
    static let amber = Color(red: 0.91, green: 0.66, blue: 0.29)
    static let ink = Color(red: 0.93, green: 0.93, blue: 0.91)

    static func section(_ name: String) -> Color {
        switch SectionColorName.tone(name) {
        case "verse": return Color(red: 0.29, green: 0.52, blue: 0.75)
        case "chorus": return Color(red: 0.86, green: 0.55, blue: 0.22)
        case "bridge": return Color(red: 0.30, green: 0.62, blue: 0.48)
        default: return Color(red: 0.48, green: 0.42, blue: 0.62)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var session: RemoteSession
    @Environment(\.horizontalSizeClass) private var size

    var body: some View {
        Group {
            if session.presenting {
                PresentView()
            } else if !session.paired {
                PairView()
            } else if size == .regular {
                PadView()
            } else {
                PhoneTabs()
            }
        }
        .background(Booth.canvas)
    }
}

struct PhoneTabs: View {
    @EnvironmentObject private var session: RemoteSession

    var body: some View {
        TabView(selection: $session.phoneTab) {
            ShowPane()
                .tag(0)
                .tabItem { Label("Show", systemImage: "play.rectangle") }
            SlidesPane(compact: true)
                .tag(1)
                .tabItem { Label("Slides", systemImage: "square.grid.2x2") }
            MorePane()
                .tag(2)
                .tabItem { Label("More", systemImage: "slider.horizontal.3") }
        }
        .tint(Booth.amber)
    }
}

struct PadView: View {
    var body: some View {
        HStack(spacing: 0) {
            ServiceList()
                .frame(width: 280)
            Rectangle().fill(Color.white.opacity(0.08)).frame(width: 1)
            SlidesPane(compact: false)
                .frame(maxWidth: .infinity)
            Rectangle().fill(Color.white.opacity(0.08)).frame(width: 1)
            ScrollView {
                ShowPane()
                MorePane()
            }
            .frame(width: 460)
        }
    }
}

struct PairView: View {
    @EnvironmentObject private var session: RemoteSession
    @State private var finder = RemoteFinder()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Presentation")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Booth.ink)
                Text("Pair with the Mac booth, or open a demo service on this device.")
                    .foregroundStyle(.secondary)
                if !session.discovered.isEmpty {
                    ForEach(session.discovered, id: \.name) { service in
                        Button(BonjourNames.display(service.name)) { session.noteDiscovery(service) }
                            .buttonStyle(QuietButton())
                    }
                }
                field("Mac address", text: $session.host)
                field("Port", text: $session.portText)
                field("Pairing code", text: $session.code)
                field("Pairing link or QR text", text: $session.link)
                Button("Pair") { session.pair() }
                    .buttonStyle(AmberButton())
                Button("Scan QR code") { session.showScanner = true }
                    .buttonStyle(QuietButton())
                Button("Open demo service on this device") { session.openStandalone() }
                    .buttonStyle(QuietButton())
                Text(session.status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text("The booth appears here when it is on this network. AirPlay to a screen comes later.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
        }
        .background(Booth.canvas)
        .onAppear { finder.start(session) }
        .onDisappear { finder.stop() }
        .sheet(isPresented: $session.showScanner) { QRScannerView() }
    }

    private func field(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            TextField(title, text: text)
                .textFieldStyle(.plain)
                .padding(12)
                .background(Booth.panel, in: RoundedRectangle(cornerRadius: 10))
                .foregroundStyle(Booth.ink)
        }
    }
}

struct ShowPane: View {
    @EnvironmentObject private var session: RemoteSession

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading) {
                    Text(session.mode == .standalone ? "This device" : "Remote")
                        .font(.caption).foregroundStyle(Booth.amber)
                    Text(session.summary.title.isEmpty ? "No slide" : session.summary.title)
                        .font(.title3.bold()).foregroundStyle(Booth.ink)
                }
                Spacer()
                Text(session.summary.position).foregroundStyle(.secondary)
            }
            HStack(spacing: 10) {
                PreviewCard(label: "Live", title: session.liveSlide?.lines.joined(separator: "\n") ?? "", section: session.liveSlide?.section ?? "")
                PreviewCard(label: "Next", title: session.nextSlide?.lines.joined(separator: "\n") ?? session.summary.previewTitle, section: session.nextSlide?.section ?? "")
            }
            HStack(spacing: 10) {
                Button("Back") { session.back() }.buttonStyle(QuietButton())
                Button("Next") { session.next() }.buttonStyle(AmberButton())
            }
            HStack(spacing: 8) {
                clear("Words") { session.clearWords() }
                clear("Background") { session.clearBackground() }
                clear("Logo") { session.showLogo() }
                clear("All") { session.clearAll() }
            }
        }
        .padding(16)
        .background(Booth.canvas)
    }

    private func clear(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.caption.weight(.semibold))
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(Booth.panel, in: Capsule())
            .foregroundStyle(Booth.ink)
    }
}

struct SlidesPane: View {
    var compact: Bool
    @EnvironmentObject private var session: RemoteSession

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(session.items) { item in
                            Button(item.title) { session.selectedItem = item.index }
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(item.index == session.selectedItem ? Booth.amber : Booth.panel, in: Capsule())
                                .foregroundStyle(item.index == session.selectedItem ? Color.black : Booth.ink)
                        }
                    }
                }
                Text(session.items.first { $0.index == session.selectedItem }?.title ?? "Slides")
                    .font(.headline).foregroundStyle(Booth.ink)
                let visible = session.slides.filter { $0.item == session.selectedItem }
                let rows = SlideStrip.rows(count: visible.count, compact: compact)
                VStack(spacing: 8) {
                    ForEach(rows, id: \.self) { row in
                        HStack(spacing: 8) {
                            ForEach(row, id: \.self) { offset in
                                let slide = visible[offset]
                                Button { session.go(to: slide.index) } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(slide.section.isEmpty ? "Slide" : slide.section)
                                            .font(.caption2.weight(.bold))
                                            .foregroundStyle(Booth.section(slide.section))
                                        Text(slide.lines.joined(separator: "\n"))
                                            .font(.caption)
                                            .foregroundStyle(Booth.ink)
                                            .lineLimit(4)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .padding(10)
                                    .frame(maxWidth: .infinity, minHeight: 88, alignment: .topLeading)
                                    .background(slide.index == session.liveIndex ? Booth.section(slide.section).opacity(0.35) : Booth.panel, in: RoundedRectangle(cornerRadius: 10))
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(slide.index == session.liveIndex ? Booth.amber : .clear, lineWidth: 2))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Booth.canvas)
    }
}

struct ServiceList: View {
    @EnvironmentObject private var session: RemoteSession

    var body: some View {
        List(session.items) { item in
            Button {
                session.selectedItem = item.index
            } label: {
                HStack {
                    Text(item.title).foregroundStyle(Booth.ink)
                    Spacer()
                    if item.index == session.selectedItem {
                        Image(systemName: "checkmark").foregroundStyle(Booth.amber)
                    }
                }
            }
            .listRowBackground(Booth.panel)
        }
        .scrollContentBackground(.hidden)
        .background(Booth.canvas)
        .navigationTitle("Service")
    }
}

struct MorePane: View {
    @EnvironmentObject private var session: RemoteSession

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                section("Looks") {
                    chipRow(session.looks) { session.pickLook($0) }
                }
                section("Motion backgrounds") {
                    chipRow(session.motionLooks) { session.pickMotion($0) }
                    Text("Showing \(session.motion)")
                        .font(.caption).foregroundStyle(.secondary)
                }
                section("Macros") {
                    ForEach(session.macros, id: \.id) { row in
                        Button { session.fireMacro(row.id) } label: {
                            VStack(alignment: .leading) {
                                Text(row.title).foregroundStyle(Booth.ink)
                                if !row.detail.isEmpty {
                                    Text(row.detail).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                            .background(Booth.panel, in: RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                    }
                }
                section("Timers") {
                    if session.timers.isEmpty {
                        Text("No timers running.").font(.caption).foregroundStyle(.secondary)
                    }
                    ForEach(session.timers, id: \.name) { timer in
                        Text("\(timer.name)  \(timer.text)")
                            .foregroundStyle(timer.isOverrun ? .red : Booth.ink)
                    }
                    Button("Start 20:00 sermon timer") { session.startTimer() }
                        .buttonStyle(QuietButton())
                }
                section("Stage message") {
                    TextField("Message for the stage", text: $session.stageDraft)
                        .textFieldStyle(.plain)
                        .padding(12)
                        .background(Booth.panel, in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(Booth.ink)
                    Button("Send to stage") { session.sendStage() }
                        .buttonStyle(AmberButton())
                }
                Text("Handoff is \(String(describing: session.handoff)). \(session.status)")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .padding(16)
        }
        .background(Booth.canvas)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline).foregroundStyle(Booth.ink)
            content()
        }
    }

    private func chipRow(_ names: [String], action: @escaping (String) -> Void) -> some View {
        FlexibleChips(names: names, action: action)
    }
}

struct FlexibleChips: View {
    var names: [String]
    var action: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(stride(from: 0, to: names.count, by: 2).map { $0 }, id: \.self) { start in
                HStack {
                    chip(names[start])
                    if start + 1 < names.count { chip(names[start + 1]) }
                }
            }
        }
    }

    private func chip(_ name: String) -> some View {
        Button(name) { action(name) }
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(Booth.panel, in: Capsule())
            .foregroundStyle(Booth.ink)
    }
}

struct PreviewCard: View {
    var label: String
    var title: String
    var section: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.caption2.weight(.bold)).foregroundStyle(Booth.amber)
            Text(section).font(.caption2).foregroundStyle(Booth.section(section))
            Text(title.isEmpty ? "—" : title)
                .font(.caption)
                .foregroundStyle(Booth.ink)
                .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 120, maxHeight: 180, alignment: .topLeading)
        .background(Color.black, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct PresentView: View {
    @EnvironmentObject private var session: RemoteSession

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 18) {
                Text((session.liveSlide?.lines ?? ["Ready"]).joined(separator: "\n"))
                    .font(.system(size: 34, weight: .semibold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 28)
                Text("Showing on this device. AirPlay out comes later.")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.55))
            }
            VStack {
                HStack {
                    Button("Done") { session.presenting = false }
                        .foregroundStyle(.white)
                        .padding()
                    Spacer()
                    Button("Next") { session.next() }
                        .foregroundStyle(Booth.amber)
                        .padding()
                }
                Spacer()
            }
        }
    }
}

struct AmberButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Booth.amber.opacity(configuration.isPressed ? 0.7 : 1), in: RoundedRectangle(cornerRadius: 12))
            .foregroundStyle(.black)
    }
}

struct QuietButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Booth.panel, in: RoundedRectangle(cornerRadius: 12))
            .foregroundStyle(Booth.ink)
    }
}
