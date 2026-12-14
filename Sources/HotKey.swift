import AppKit
import Carbon.HIToolbox

struct HotKey: Equatable {
    let code: Int
    let modifiers: Int
    private let key: String

    static let standard = HotKey(kVK_Space, optionKey, " ")
    static let commandSpace = HotKey(kVK_Space, cmdKey, " ")
    static let backup = HotKey(kVK_ANSI_J, controlKey | optionKey, "J")

    private init(_ code: Int, _ modifiers: Int, _ key: String) {
        self.code = code
        self.modifiers = modifiers
        self.key = key
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.code == rhs.code && lhs.modifiers == rhs.modifiers
    }

    var title: String {
        var symbols = ""
        if modifiers & controlKey != 0 { symbols += "⌃" }
        if modifiers & optionKey != 0 { symbols += "⌥" }
        if modifiers & shiftKey != 0 { symbols += "⇧" }
        if modifiers & cmdKey != 0 { symbols += "⌘" }
        return symbols + (code == kVK_Space ? " " + L("space") : key)
    }

    init?(event: NSEvent) {
        var flags = 0
        if event.modifierFlags.contains(.command) { flags |= cmdKey }
        if event.modifierFlags.contains(.control) { flags |= controlKey }
        if event.modifierFlags.contains(.option) { flags |= optionKey }
        guard flags != 0 else { return nil }
        if event.modifierFlags.contains(.shift) { flags |= shiftKey }
        let code = Int(event.keyCode)
        if code == kVK_Space {
            self.init(code, flags, " ")
        } else {
            guard let text = event.characters(byApplyingModifiers: []), text.count == 1,
                  text.rangeOfCharacter(from: .controlCharacters) == nil,
                  text.unicodeScalars.first?.properties.generalCategory != .privateUse else { return nil }
            self.init(code, flags, text.uppercased())
        }
    }

    static var preferred: HotKey {
        guard let values = UserDefaults.standard.dictionary(forKey: "activationHotKey"),
              let code = values["code"] as? Int, (0...127).contains(code),
              let flags = values["modifiers"] as? Int, flags & (cmdKey | controlKey | optionKey) != 0,
              flags & ~(cmdKey | controlKey | optionKey | shiftKey) == 0,
              let key = values["key"] as? String, !key.isEmpty else { return .standard }
        return HotKey(code, flags, key)
    }

    func save() {
        UserDefaults.standard.set(["code": code, "modifiers": modifiers, "key": key], forKey: "activationHotKey")
    }

    enum Issue: String {
        case spotlight = "shortcut.spotlight"
        case system = "shortcut.system"
        case editing = "shortcut.editing"
        case invalid = "shortcut.invalid"
        case taken = "shortcut.taken"
    }

    var conflict: Issue? {
        // Never take the user's clipboard picker or standard text-editing keys globally.
        if modifiers == (cmdKey | shiftKey), [kVK_ANSI_C, kVK_ANSI_Z].contains(code) { return .editing }
        let editing = [kVK_ANSI_A, kVK_ANSI_C, kVK_ANSI_V, kVK_ANSI_X, kVK_ANSI_Z, kVK_ANSI_Q,
                       kVK_ANSI_E, kVK_ANSI_W, kVK_ANSI_N, kVK_ANSI_S, kVK_ANSI_Comma]
        if modifiers == cmdKey, editing.contains(code) { return .editing }
        var result: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&result) == noErr,
              let shortcuts = result?.takeRetainedValue() as? [[String: Any]] else { return nil }
        let reserved = shortcuts.contains {
            $0[kHISymbolicHotKeyEnabled as String] as? Bool == true &&
            $0[kHISymbolicHotKeyCode as String] as? Int == code &&
            $0[kHISymbolicHotKeyModifiers as String] as? Int == modifiers
        }
        guard reserved else { return nil }
        return self == .commandSpace ? .spotlight : .system
    }
}

@MainActor
final class ShortcutDraft: ObservableObject {
    @Published private(set) var choice: HotKey
    @Published private(set) var issue: HotKey.Issue?
    @Published private var monitor: Any?
    var recording: Bool { monitor != nil }

    init(_ choice: HotKey) {
        self.choice = choice
        issue = choice.conflict
    }

    func select(_ key: HotKey) {
        stopRecording()
        choice = key
        issue = key.conflict
    }

    func record() {
        guard !recording else { return }
        issue = nil
        // Only receive key presses sent to QuickJump while the recorder is visible.
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            if event.keyCode == kVK_Escape {
                self.select(self.choice)
            } else if let key = HotKey(event: event) {
                self.select(key)
            } else {
                self.issue = .invalid
            }
            return nil
        }
    }

    func stopRecording() {
        if let monitor { NSEvent.removeMonitor(monitor); self.monitor = nil }
    }

    func apply(to model: Launcher) {
        issue = choice.conflict
        guard issue == nil else { return }
        guard model.applyHotKey(choice) else { issue = .taken; return }
        choice.save()
        model.message = nil
        model.settings = nil
    }
}
