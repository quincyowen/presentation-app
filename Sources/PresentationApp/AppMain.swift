import AppKit
import SwiftUI

@main
struct PresentationAppMain: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup("Presentation") {
            if let engine = model.engine {
                OperatorView(engine: engine)
                    .frame(minWidth: 1180, minHeight: 760)
                    .onAppear { OperatorKeyboard.shared.install(engine: engine) }
            } else {
                Text(model.error ?? "Presentation could not start")
                    .padding()
            }
        }
        .commands {
            OperatorCommands(keyboard: OperatorKeyboard.shared)
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    let engine: Engine?
    let error: String?

    init() {
        if CommandLine.arguments.contains("--motion-bench") {
            engine = nil
            error = nil
            NSApplication.shared.setActivationPolicy(.prohibited)
            let report = MotionBench.report()
            FileHandle.standardOutput.write(Data((report + "\n").utf8))
            exit(0)
        }
        if let directory = NDISelfTest.directory() {
            engine = nil
            error = nil
            NSApplication.shared.setActivationPolicy(.prohibited)
            NDISelfTest.start(directory: directory)
            return
        }
        if let directory = BackgroundSelfTest.directory() {
            engine = nil
            error = nil
            NSApplication.shared.setActivationPolicy(.prohibited)
            BackgroundSelfTest.start(directory: directory)
            return
        }
        if let directory = SnapshotLaunch.directory() {
            engine = nil
            error = nil
            NSApplication.shared.setActivationPolicy(.prohibited)
            do {
                try BoothSnapshots.write(to: directory)
                exit(0)
            } catch let failure {
                fputs("snapshot: \(failure.localizedDescription)\n", stderr)
                exit(1)
            }
        }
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
