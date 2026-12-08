import SwiftUI

/// Every sheet gets the same Close button. Esc triggers it, so no sheet can trap the operator.
struct DismissibleSheet: ViewModifier {
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button("Close") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .accessibilityLabel("Close")
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 4)
            content
        }
    }
}

extension View {
    /// Adds a Close button (Esc too) to a sheet. Use on every `.sheet` presentation.
    func dismissibleSheet() -> some View {
        modifier(DismissibleSheet())
    }
}
