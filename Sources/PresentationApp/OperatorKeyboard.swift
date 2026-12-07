import AppKit
import SwiftUI
import PresentationCore

/// Keyboard shortcuts for the operator (Next, Previous, Clear All, Logo).
///
/// Installed once from the App, not from a view's onAppear, so the shortcuts do not
/// depend on which view happens to appear. Also keeps text fields from holding
/// keyboard focus unless the operator clicked into one.
@MainActor
final class OperatorKeyboard: ObservableObject {
    static let shared = OperatorKeyboard()

    /// True while a text field or text view has keyboard focus. Menu items are disabled then,
    /// so their key equivalents do not fire before the field editor sees the key.
    @Published private(set) var textEditing = false
    @Published private(set) var sheetAttached = false

    private weak var engine: Engine?
    private var keyMonitor: Any?
    private var mouseMonitor: Any?
    private var installed = false
    private var clearedLaunchFocus = false

    func install(engine: Engine) {
        self.engine = engine
        guard !installed else { return }
        installed = true
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            return self.handleKeyDown(event)
        }
        mouseMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            self?.handleMouseDown(event)
            return event
        }
        NotificationCenter.default.addObserver(forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main) { [weak self] note in
            MainActor.assumeIsolated { self?.windowBecameKey(note.object as? NSWindow) }
        }
        for name in [NSText.didBeginEditingNotification, NSText.didEndEditingNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.refreshFocusState() }
            }
        }
        clearLaunchFocusIfNeeded(NSApp.keyWindow ?? NSApp.mainWindow)
    }

    // MARK: Keys

    private func handleKeyDown(_ event: NSEvent) -> NSEvent? {
        let window = event.window ?? NSApp.keyWindow
        var context = context(for: window, event: event)
        if context.textEditing, !userClicked, Date() < launchGraceUntil, let window {
            // Launch put focus in the scripture box on its own. Take it back and use the key.
            window.makeFirstResponder(nil)
            context.textEditing = Self.isEditingText(window.firstResponder)
        }
        updatePublished(textEditing: context.textEditing, sheetAttached: context.sheetAttached)
        guard let action = OperatorKeyRouter.action(
            keyCode: event.keyCode,
            charactersIgnoringModifiers: event.charactersIgnoringModifiers,
            context: context
        ) else { return event }
        perform(action)
        return nil
    }

    func perform(_ action: OperatorKeyAction) {
        guard let engine else { return }
        switch action {
        case .next: engine.next()
        case .previous: engine.previous()
        case .clearAll: engine.clearAll()
        case .toggleLogo: engine.toggleLogo()
        }
    }

    /// Menu commands use the same rule as the key monitor.
    var menuShortcutsEnabled: Bool {
        !(textEditing || sheetAttached)
    }

    private func context(for window: NSWindow?, event: NSEvent) -> OperatorKeyContext {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let commandish = !flags.intersection([.command, .option, .control]).isEmpty
        return OperatorKeyContext(
            textEditing: Self.isEditingText(window?.firstResponder),
            sheetAttached: Self.hasSheet(window),
            hasCommandModifiers: commandish
        )
    }

    // MARK: Focus

    private func handleMouseDown(_ event: NSEvent) {
        userClicked = true
        guard let window = event.window else { return }
        let point = event.locationInWindow
        let hit = window.contentView?.hitTest(point)
        if !Self.isTextInputView(hit) {
            // Clicking outside a field ends editing so the shortcuts work again.
            if Self.isEditingText(window.firstResponder) {
                window.makeFirstResponder(nil)
            }
        }
        DispatchQueue.main.async { [weak self] in self?.refreshFocusState() }
    }

    private func windowBecameKey(_ window: NSWindow?) {
        clearLaunchFocusIfNeeded(window)
        refreshFocusState()
    }

    private var userClicked = false
    private var launchGraceUntil = Date.distantPast

    /// At launch AppKit gives keyboard focus to the first text field (the scripture box), which
    /// swallows the arrow keys and space. Drop that focus while the app is starting, unless the
    /// operator clicked somewhere.
    private func clearLaunchFocusIfNeeded(_ window: NSWindow?) {
        guard !clearedLaunchFocus else { return }
        guard var window else { return }
        if window.title != "Presentation" {
            guard let main = NSApp.windows.first(where: { $0.title == "Presentation" && $0.isVisible }) else { return }
            window = main
        }
        clearedLaunchFocus = true
        // Key presses before the first click: the operator is not typing in the field.
        launchGraceUntil = Date().addingTimeInterval(1.5)
        for delay in [0.0, 0.3, 1.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self, weak window] in
                guard let self, let window, !self.userClicked else { return }
                if Self.isEditingText(window.firstResponder) {
                    window.makeFirstResponder(nil)
                }
                self.refreshFocusState()
            }
        }
    }

    private func refreshFocusState() {
        let window = NSApp.keyWindow
        updatePublished(textEditing: Self.isEditingText(window?.firstResponder), sheetAttached: Self.hasSheet(window))
    }

    private func updatePublished(textEditing: Bool, sheetAttached: Bool) {
        if self.textEditing != textEditing { self.textEditing = textEditing }
        if self.sheetAttached != sheetAttached { self.sheetAttached = sheetAttached }
    }

    static func isEditingText(_ responder: NSResponder?) -> Bool {
        guard let responder else { return false }
        if let text = responder as? NSTextView {
            // A field editor is shared by the window; it only edits while it has a delegate field.
            if text.isFieldEditor { return text.delegate is NSTextField }
            return text.isEditable
        }
        if let field = responder as? NSTextField {
            return field.currentEditor() != nil
        }
        // SwiftUI-backed editors can be private NSView subclasses.
        if responder is NSView {
            let name = String(describing: type(of: responder))
            return name.contains("TextField") || name.contains("TextEditor") || name.contains("TextInput")
        }
        return false
    }

    static func isTextInputView(_ view: NSView?) -> Bool {
        var current = view
        while let v = current {
            if v is NSTextField || v is NSTextView { return true }
            current = v.superview
        }
        return false
    }

    static func hasSheet(_ window: NSWindow?) -> Bool {
        guard let window else { return false }
        return window.attachedSheet != nil || window.isSheet
    }
}

/// Menu bar commands with the same shortcuts as the keys.
struct OperatorCommands: Commands {
    @ObservedObject var keyboard: OperatorKeyboard

    var body: some Commands {
        CommandMenu("Show") {
            Button("Next Slide") { keyboard.perform(.next) }
                .keyboardShortcut(.rightArrow, modifiers: [])
                .disabled(!keyboard.menuShortcutsEnabled)
            Button("Previous Slide") { keyboard.perform(.previous) }
                .keyboardShortcut(.leftArrow, modifiers: [])
                .disabled(!keyboard.menuShortcutsEnabled)
            Divider()
            Button("Clear All") { keyboard.perform(.clearAll) }
                .keyboardShortcut(.escape, modifiers: [])
                .disabled(!keyboard.menuShortcutsEnabled)
            Button("Show or Hide Logo") { keyboard.perform(.toggleLogo) }
                .keyboardShortcut("l", modifiers: [])
                .disabled(!keyboard.menuShortcutsEnabled)
        }
    }
}
