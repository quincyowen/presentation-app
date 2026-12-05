import AppKit
import PresentationCore
import SwiftUI

struct PairingSheet: View {
    @ObservedObject var engine: Engine
    @State private var code = ""
    @State private var link = ""
    @State private var image: NSImage?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Pair a phone")
                .font(.title2.weight(.semibold))
            Text(code.isEmpty ? "------" : code)
                .font(.system(size: 36, weight: .bold, design: .monospaced))
            if let image {
                Image(nsImage: image)
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 220, height: 220)
                    .accessibilityLabel("Pairing QR code")
            }
            Text(link)
                .font(.caption)
                .textSelection(.enabled)
                .foregroundStyle(.secondary)
            HStack {
                Button("New code") { reload(rotate: true) }
                Spacer()
            }
        }
        .padding(24)
        .frame(minWidth: 380)
        .onAppear { reload(rotate: false) }
    }

    private func reload(rotate: Bool) {
        let json = rotate ? engine.apiRotatePairing() : engine.apiPairing()
        code = json["display"] as? String ?? ""
        let token = json["token"] as? String ?? ""
        let port = Int(engine.controlPort)
        let host = LanAddress.current()
        link = RemotePairingLink.link(host: host, port: port, token: token) ?? ""
        if let png = PairingQR.png(for: link) {
            image = NSImage(data: png)
        }
    }
}
