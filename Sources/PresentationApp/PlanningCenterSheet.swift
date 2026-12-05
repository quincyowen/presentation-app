import AppKit
import AuthenticationServices
import PresentationCore
import Security
import SwiftUI

struct PlanningCenterSheet: View {
    @ObservedObject var engine: Engine
    @State private var browser = PlanningCenterBrowser()
    @State private var plans = PlanningCenterSignIn.samplePlans()
    @State private var selected = "Offline Sunday"
    @State private var note = "Sign-in finishes from a local fixture. Planning Center is not contacted."

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Planning Center")
                .font(.title2.weight(.semibold))
            Text(engine.planningCenterAccount.isEmpty ? "Not signed in" : engine.planningCenterAccount)
                .font(.headline)
            Text(note)
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("Sign in") { signIn() }
                .keyboardShortcut(.defaultAction)
            if !engine.planningCenterAccount.isEmpty {
                Picker("Plan", selection: $selected) {
                    ForEach(plans) { plan in
                        Text(plan.title).tag(plan.title)
                    }
                }
                Button("Import plan") {
                    engine.importPlanningCenterPlan(selected)
                    note = engine.statusLine
                }
            }
        }
        .padding(24)
        .frame(minWidth: 420)
    }

    private func signIn() {
        let state = UUID().uuidString
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        let verifier = PlanningCenterPKCE.verifier(bytes: bytes)
        guard let url = PlanningCenterSignIn.begin(state: state, verifier: verifier) else { return }
        browser.start(url: url) { callback in
            guard let callback else { return }
            let fixture = Data(#"{"access_token":"fixture-access","refresh_token":"fixture-refresh","expires_in":3600}"#.utf8)
            do {
                _ = try engine.completePlanningCenterSignIn(callback: callback, expectedState: state, fixtureToken: fixture)
                note = "Signed in. Choose a plan to import."
            } catch {
                note = error.localizedDescription
            }
        }
    }
}

final class PlanningCenterBrowser: NSObject, ASWebAuthenticationPresentationContextProviding {
    private var session: ASWebAuthenticationSession?

    func start(url: URL, completion: @escaping (URL?) -> Void) {
        let session = ASWebAuthenticationSession(url: url, callbackURLScheme: PlanningCenterSignIn.callbackScheme) { callback, _ in
            DispatchQueue.main.async { completion(callback) }
        }
        session.presentationContextProvider = self
        session.prefersEphemeralWebBrowserSession = true
        self.session = session
        session.start()
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        NSApp.keyWindow ?? ASPresentationAnchor()
    }
}
