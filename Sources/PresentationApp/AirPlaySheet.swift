import AVKit
import PresentationCore
import SwiftUI

struct AirPlaySheet: View {
    @ObservedObject var engine: Engine
    @State private var preferred = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("AirPlay").font(.title2.weight(.semibold))
            Text(AirPlayDestination.label(preferred: preferred, receivers: [], routePickerAvailable: true))
            AirPlayRouteButton()
                .frame(width: 44, height: 44)
                .accessibilityLabel("AirPlay screen")
            Text("Pick a screen when one is on this network. Nothing is contacted until you choose it.")
                .font(.caption)
                .foregroundStyle(.secondary)
            if let output = engine.outputs.first {
                Button("Route \(output.name)") {
                    let config = AirPlayConfig(receiverID: "airplay-screen", name: "AirPlay screen", resolution: "1080p", frameRate: 30)
                    _ = try? engine.apiRouteOutput(output.id, [
                        "receiver": config.receiverID,
                        "name": config.name,
                        "resolution": config.resolution,
                        "frameRate": config.frameRate,
                    ])
                }
            }
        }
        .padding(24)
        .frame(minWidth: 380)
    }
}

private struct AirPlayRouteButton: NSViewRepresentable {
    func makeNSView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.isRoutePickerButtonBordered = false
        return picker
    }

    func updateNSView(_ view: AVRoutePickerView, context: Context) {}
}
