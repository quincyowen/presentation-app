import PresentationCore
import SwiftUI

struct ShortcutsSheet: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Keyboard shortcuts")
                .font(.title2.weight(.semibold))
            ForEach(ShowHelp.shortcuts) { shortcut in
                HStack {
                    Text(shortcut.keys).font(.body.weight(.semibold))
                    Spacer()
                    Text(shortcut.action).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(shortcut.keys), \(shortcut.action)")
            }
        }
        .padding(24)
        .frame(minWidth: 420, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(red: 0.07, green: 0.08, blue: 0.10))
        .foregroundStyle(.white)
    }
}
