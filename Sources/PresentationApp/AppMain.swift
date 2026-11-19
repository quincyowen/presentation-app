import SwiftUI

@main
struct PresentationAppMain: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup("Presentation") {
            if let engine = model.engine {
                OperatorView(engine: engine)
                    .frame(minWidth: 1100, minHeight: 760)
            } else {
                Text(model.error ?? "Presentation could not start")
                    .padding()
            }
        }
    }
}

final class AppModel: ObservableObject {
    let engine: Engine?
    let error: String?
    init() {
        do {
            engine = try Engine()
            error = nil
        } catch {
            engine = nil
            self.error = error.localizedDescription
            let url = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("logs/startup-error.txt")
            try? error.localizedDescription.write(to: url, atomically: true, encoding: .utf8)
        }
    }
}
