import PresentationCore
import SwiftUI

struct EditorsSheet: View {
    @ObservedObject var engine: Engine
    @State private var props = PropDraft.samples()
    @State private var timerName = "Sermon"
    @State private var timerMode = "countdown"
    @State private var minutes = 20
    @State private var untilText = "18:00"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Editors")
                    .font(.title2.weight(.semibold))
                looks
                propsSection
                timers
            }
            .padding(24)
        }
        .frame(minWidth: 520, minHeight: 480)
    }

    private var looks: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Looks").font(.headline)
            Text("Choose what each output shows.").font(.caption).foregroundStyle(.secondary)
            ForEach(engine.outputs) { output in
                VStack(alignment: .leading, spacing: 4) {
                    Text(LookEdit.sentence(output: output.name, layers: output.layers.filter(\.isVisual)))
                        .font(.subheadline)
                    HStack {
                        ForEach(LayerKind.stackOrder.filter(\.isVisual)) { layer in
                            Button(layer.title) {
                                var shown = output.layers.filter(\.isVisual).map(\.rawValue)
                                if shown.contains(layer.rawValue) {
                                    shown.removeAll { $0 == layer.rawValue }
                                } else {
                                    shown.append(layer.rawValue)
                                }
                                if shown.isEmpty { shown = [LayerKind.slide.rawValue] }
                                _ = try? engine.apiSetOutputLayers(output.id, shown)
                            }
                            .font(.caption)
                        }
                    }
                }
            }
        }
    }

    private var propsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Props").font(.headline)
            Text("Turn an image or a line of text on or off.").font(.caption).foregroundStyle(.secondary)
            ForEach(props) { prop in
                Button(prop.enabled ? "Hide \(prop.name)" : "Show \(prop.name)") {
                    props = PropBoard.toggle(props, id: prop.id)
                    let now = props.first { $0.id == prop.id }
                    if now?.enabled == true {
                        engine.apiShowProp(now?.kind == "text" ? (now?.text ?? now?.name ?? "") : (now?.name ?? ""))
                    } else {
                        engine.apiShowProp("clear")
                    }
                }
            }
        }
    }

    private var timers: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Timers").font(.headline)
            TextField("Name", text: $timerName)
            Picker("Kind", selection: $timerMode) {
                Text("Count down").tag("countdown")
                Text("Count up").tag("elapsed")
                Text("To a time of day").tag("until")
            }
            .pickerStyle(.segmented)
            if timerMode == "until" {
                TextField("Time, such as 18:00", text: $untilText)
            } else if timerMode == "countdown" {
                Stepper("\(minutes) minutes", value: $minutes, in: 1...180)
            }
            Button("Start") {
                let draft = TimerDraft(name: timerName, mode: timerMode, seconds: minutes * 60, until: untilText)
                engine.startTimer(name: draft.name, mode: draft.mode, seconds: TimeInterval(draft.seconds), until: nil)
                engine.statusLine = draft.sentence
            }
            Text("Overrun turns the stage timer red.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
