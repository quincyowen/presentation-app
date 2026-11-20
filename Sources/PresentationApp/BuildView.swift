import PresentationCore
import SwiftUI

struct BuildView: View {
    @ObservedObject var engine: Engine
    @State private var songID = ""
    @State private var title = ""
    @State private var chart = ""
    @State private var linesPerSlide = 2
    @State private var newItem = "Welcome"
    @State private var planningURL = ""
    @State private var clientID = ""
    @State private var clientSecret = ""

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Workspace").font(.headline)
                Picker("Workspace", selection: Binding(get: { engine.workspaceSlug }, set: { engine.switchWorkspace(to: $0) })) {
                    ForEach(WorkspaceCatalog.examples, id: \.slug) { workspace in
                        Text(workspace.name).tag(workspace.slug)
                    }
                }
                TextField("Cloud folder to watch", text: Binding(get: { engine.cloudFolder }, set: { engine.chooseCloudFolder($0) }))
                Text("Changes to the live item wait until you apply them.").font(.caption).foregroundStyle(.secondary)
                if !engine.pendingChanges.isEmpty {
                    Text("Waiting").font(.headline)
                    ForEach(engine.pendingChanges) { change in
                        Text(change.summary).font(.caption)
                    }
                    HStack {
                        Button("Apply") { engine.acceptPendingChanges() }
                        Button("Keep live item") { engine.dismissPendingChanges() }
                    }
                }
                Text("Plan").font(.headline)
                ForEach(engine.editableItems) { item in
                    HStack {
                        Text(item.title).lineLimit(1)
                        Spacer()
                        Button("Up") { engine.movePlanItem(id: item.id, direction: -1) }
                        Button("Down") { engine.movePlanItem(id: item.id, direction: 1) }
                        Button("Delete") { engine.deletePlanItem(id: item.id) }
                    }
                }
                HStack {
                    TextField("New item", text: $newItem)
                    Button("Add") { engine.addPlanItem(title: newItem, type: "announcement") }
                }
            }
            .frame(minWidth: 320)
            VStack(alignment: .leading, spacing: 8) {
                Text("Song").font(.headline)
                Picker("Song", selection: $songID) {
                    Text("Choose").tag("")
                    ForEach(engine.editableSongs, id: \.id) { song in
                        Text(song.title).tag(song.id)
                    }
                }
                .onChange(of: songID) { _, id in
                    guard let song = engine.editableSongs.first(where: { $0.id == id }) else { return }
                    title = song.title
                    chart = song.chartText
                    linesPerSlide = song.linesPerSlide
                }
                TextField("Title", text: $title)
                Text("Lines per slide").font(.caption)
                Picker("Lines", selection: $linesPerSlide) {
                    Text("1").tag(1)
                    Text("2").tag(2)
                    Text("4").tag(4)
                }
                .pickerStyle(.segmented)
                Text("A blank line or --- starts a new slide. Both are saved in the song file.").font(.caption2).foregroundStyle(.secondary)
                TextEditor(text: $chart).font(.body.monospaced()).frame(minHeight: 180)
                    .scrollContentBackground(.hidden)
                    .background(Color.black.opacity(0.35))
                Button("Save song and slide breaks") {
                    guard let song = engine.editableSongs.first(where: { $0.id == songID }) else { return }
                    engine.saveSongDraft(EditableSong(id: song.id, title: title, arrangementID: song.arrangementID, chartText: chart, linesPerSlide: linesPerSlide))
                }
                Text("Styles").font(.headline)
                Stepper("Song text \(Int(engine.styles.songSlide.fontSize)) pt", value: Binding(
                    get: { engine.styles.songSlide.fontSize },
                    set: { engine.styles.songSlide.fontSize = $0; engine.publishSnapshot() }
                ), in: 36...120)
                Stepper("Scripture lower third \(Int(engine.styles.scriptureLowerThird.fontSize)) pt", value: Binding(
                    get: { engine.styles.scriptureLowerThird.fontSize },
                    set: { engine.styles.scriptureLowerThird.fontSize = $0; engine.publishSnapshot() }
                ), in: 24...80)
                Button("Save styles for this workspace") { engine.saveStyles() }
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("Plan sources").font(.headline)
                ForEach(engine.sourceNotes, id: \.self) { note in
                    Text(note).font(.caption)
                }
                TextField("Planning App address", text: $planningURL)
                Button("Re-sync Planning App") { engine.planningAppURL = planningURL; engine.syncPlanningApp() }
                TextField("Planning Center client id", text: $clientID)
                SecureField("Planning Center secret", text: $clientSecret)
                Button("Save Planning Center app") { engine.savePlanningCenter(clientID: clientID, secret: clientSecret) }
                Button("Connect Planning Center") { engine.connectPlanningCenter() }
                Button("Check Planning Center") { engine.syncPlanningCenter() }
                Text("Subsplash stays unavailable until its public plan API is confirmed.").font(.caption).foregroundStyle(.secondary)
                Text("Google Slides sign-in comes later. Drop a downloaded PowerPoint or PDF.").font(.caption).foregroundStyle(.secondary)
                Toggle("PowerPoint without pictures (lower third)", isOn: Binding(get: { !engine.powerpointKeepsPictures }, set: { engine.powerpointKeepsPictures = !$0 }))
                Text(engine.powerpointKeepsPictures ? "The next PowerPoint drop keeps pictures." : "The next PowerPoint drop keeps text only.").font(.caption2)
            }
            .frame(minWidth: 280)
        }
        .padding(16)
        .onAppear { engine.refreshBuildLists(); planningURL = engine.planningAppURL }
    }
}
