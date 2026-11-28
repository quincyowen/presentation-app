import PresentationCore
import SwiftUI

struct MultitrackView: View {
    @ObservedObject var engine: Engine

    var body: some View {
        let shot = engine.transport
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button(shot.playing ? "Playing" : "Play") { try? engine.multitrack.play(); engine.transport = engine.multitrack.snapshot }
                Button("Stop") { engine.multitrack.stop(); engine.transport = engine.multitrack.snapshot }
                Button(shot.loop ? "Loop on" : "Loop section") { engine.multitrack.setLoop(!shot.loop); engine.transport = engine.multitrack.snapshot }
                Button(shot.vamp ? "Vamp holding" : "Vamp") { engine.multitrack.setVamp(!shot.vamp); engine.transport = engine.multitrack.snapshot }
                Button("Fade \(Int(shot.fadeSeconds))s") { engine.multitrack.startFade(); engine.transport = engine.multitrack.snapshot }
                Button(shot.immediate ? "Jump now" : "Jump on bar") { engine.multitrack.setImmediate(!shot.immediate); engine.transport = engine.multitrack.snapshot }
                Button("Load demo") { engine.multitrack.loadDemo(); engine.transport = engine.multitrack.snapshot }
                Text(shot.queued.isEmpty ? shot.section : "Queued \(shot.queued)").font(.headline)
            }
            timeline(shot)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], spacing: 8) {
                ForEach(shot.sections) { section in
                    Button(section.name) {
                        engine.multitrack.queue(section: section.id, immediate: shot.immediate)
                        engine.transport = engine.multitrack.snapshot
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(section.name == shot.section ? .green : (section.name == shot.queued ? .orange : .gray))
                }
            }
            ForEach(shot.tracks) { track in
                HStack {
                    Text(track.name).frame(width: 80, alignment: .leading)
                    Text(track.role).font(.caption).frame(width: 50, alignment: .leading)
                    Slider(value: Binding(get: { Double(track.volume) }, set: { engine.multitrack.updateTrack(id: track.id, volume: Float($0)); engine.transport = engine.multitrack.snapshot }), in: 0...1)
                    Button(track.muted ? "Muted" : "Mute") { engine.multitrack.updateTrack(id: track.id, muted: !track.muted); engine.transport = engine.multitrack.snapshot }
                    Button(track.solo ? "Solo" : "Solo") { engine.multitrack.updateTrack(id: track.id, solo: !track.solo); engine.transport = engine.multitrack.snapshot }
                    Stepper("Pair \(track.outputPair + 1)", value: Binding(get: { track.outputPair }, set: { engine.multitrack.updateTrack(id: track.id, outputPair: $0); engine.transport = engine.multitrack.snapshot }), in: 0...15)
                    Text(track.role == "stem" ? "Front of house" : "In-ear").font(.caption)
                }
            }
            if !shot.sections.isEmpty {
                Text("Markers").font(.headline)
                ForEach(shot.sections) { section in
                    HStack {
                        Text(section.name).frame(width: 120, alignment: .leading)
                        let seconds = shot.sampleRate > 0 ? Double(section.startSample) / shot.sampleRate : 0
                        Text(String(format: "%.2f s", seconds))
                        Button("Earlier") { engine.multitrack.moveSection(id: section.id, startSample: max(0, section.startSample - Int64(shot.sampleRate))); engine.transport = engine.multitrack.snapshot }
                        Button("Later") { engine.multitrack.moveSection(id: section.id, startSample: section.startSample + Int64(shot.sampleRate)); engine.transport = engine.multitrack.snapshot }
                    }
                }
            }
            Text(shot.status).font(.caption)
            Text("This device has \(shot.channelCount) channels. Pair 1 is the first two, pair 2 is the next two, which is where Dante stems go.").font(.caption2)
        }
        .padding(16)
    }

    private func timeline(_ shot: TransportSnapshot) -> some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let length = max(shot.length, 1)
            ZStack(alignment: .leading) {
                ForEach(Array(shot.sections.enumerated()), id: \.element.id) { index, section in
                    let start = CGFloat(section.startSample) / CGFloat(length) * width
                    let endSample = index + 1 < shot.sections.count ? shot.sections[index + 1].startSample : length
                    let barWidth = max(2, CGFloat(endSample - section.startSample) / CGFloat(length) * width)
                    Rectangle()
                        .fill(color(index))
                        .frame(width: barWidth, height: 36)
                        .offset(x: start)
                }
                Rectangle()
                    .fill(Color.white)
                    .frame(width: 2, height: 44)
                    .offset(x: CGFloat(shot.sample) / CGFloat(length) * width)
            }
        }
        .frame(height: 44)
        .background(Color.black.opacity(0.35))
    }

    private func color(_ index: Int) -> Color {
        let palette: [Color] = [.blue, .green, .orange, .purple, .teal, .pink]
        return palette[index % palette.count].opacity(0.85)
    }
}
