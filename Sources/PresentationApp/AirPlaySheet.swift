import AVKit
import PresentationCore
import SwiftUI

/// Looks for AirPlay screens without contacting any of them. The system route picker does the connecting.
@MainActor
final class AirPlayScan: ObservableObject {
    enum State: Equatable { case looking, found, none }
    @Published private(set) var state: State = .looking
    private let detector = AVRouteDetector()
    private var observer: NSObjectProtocol?
    private var timeout: Task<Void, Never>?

    func start() {
        detector.isRouteDetectionEnabled = true
        observer = NotificationCenter.default.addObserver(
            forName: .AVRouteDetectorMultipleRoutesDetectedDidChange, object: detector, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.refresh(final: false) }
        }
        refresh(final: false)
        timeout = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            await MainActor.run { self?.refresh(final: true) }
        }
    }

    func stop() {
        detector.isRouteDetectionEnabled = false
        timeout?.cancel()
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
    }

    private func refresh(final: Bool) {
        if detector.multipleRoutesDetected {
            state = .found
        } else if final || state == .none {
            state = .none
        }
    }

    var message: String {
        switch state {
        case .looking: return "Looking for AirPlay screens on this network…"
        case .found: return "AirPlay screens found. Click Choose AirPlay screen."
        case .none: return "No AirPlay screens were found on this network. Check the screen is on and on the same Wi-Fi, then try again."
        }
    }
}

struct AirPlaySheet: View {
    @ObservedObject var engine: Engine
    @StateObject private var scan = AirPlayScan()
    @StateObject private var picker = AirPlayPickerHandle()
    @State private var note = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("AirPlay").font(.title2.weight(.semibold))
            Text(scan.message)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                Button("Choose AirPlay screen…") {
                    if scan.state == .none {
                        note = "No AirPlay screens were found, so there is nothing to choose."
                    } else if picker.present() {
                        note = "Pick a screen in the menu. Nothing is contacted until you choose it."
                    } else {
                        note = "The system AirPlay menu would not open. Use the AirPlay button beside this one."
                    }
                }
                .keyboardShortcut(.defaultAction)
                .accessibilityLabel("Choose AirPlay screen")
                AirPlayRouteButton(handle: picker)
                    .frame(width: 32, height: 32)
                    .accessibilityLabel("AirPlay screen")
            }
            if !note.isEmpty {
                Text(note).font(.callout).foregroundStyle(.orange)
            }
            Text("Nothing is contacted until you choose a screen. Use Close or Esc to leave.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(minWidth: 380)
        .onAppear { scan.start() }
        .onDisappear { scan.stop() }
    }
}

@MainActor
final class AirPlayPickerHandle: ObservableObject {
    fileprivate weak var view: AVRoutePickerView?

    /// Opens the system AirPlay menu the same way a click on the picker button does.
    func present() -> Bool {
        guard let view else { return false }
        func button(in root: NSView) -> NSButton? {
            for sub in root.subviews {
                if let b = sub as? NSButton { return b }
                if let b = button(in: sub) { return b }
            }
            return nil
        }
        guard let target = button(in: view) else { return false }
        target.performClick(nil)
        return true
    }
}

private struct AirPlayRouteButton: NSViewRepresentable {
    let handle: AirPlayPickerHandle

    func makeNSView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.isRoutePickerButtonBordered = false
        handle.view = picker
        return picker
    }

    func updateNSView(_ view: AVRoutePickerView, context: Context) {
        handle.view = view
    }
}
