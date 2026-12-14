import SwiftUI

// Let the field editor handle text composition and standard macOS editing commands first.
struct CommandField: NSViewRepresentable {
    @ObservedObject var launcher: Launcher
    let placeholder: String

    final class Field: NSTextField {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            window.initialFirstResponder = self
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.window?.makeFirstResponder(self)
            }
        }
    }

    func makeNSView(context: Context) -> NSTextField {
        let field = Field()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 19, weight: .regular)
        field.usesSingleLineMode = true
        field.lineBreakMode = .byClipping
        field.cell?.isScrollable = true
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.delegate = context.coordinator
        field.setAccessibilityLabel(L("command.label"))
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        field.placeholderString = placeholder
        if field.stringValue != launcher.input {
            field.stringValue = launcher.input
            field.currentEditor()?.selectedRange = NSRange(location: launcher.input.utf16.count, length: 0)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(launcher) }

    @MainActor
    final class Coordinator: NSObject, NSTextFieldDelegate {
        let launcher: Launcher
        init(_ launcher: Launcher) { self.launcher = launcher }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            launcher.input = field.stringValue
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            if textView.hasMarkedText() { return false }
            switch selector {
            case #selector(NSResponder.moveUp(_:)): launcher.move(-1)
            case #selector(NSResponder.moveDown(_:)): launcher.move(1)
            case #selector(NSResponder.insertTab(_:)):
                if launcher.command.argument.isEmpty { launcher.submitSelection() }
            case #selector(NSResponder.insertNewline(_:)): launcher.submitSelection()
            case #selector(NSResponder.cancelOperation(_:)): launcher.dismiss()
            default: return false
            }
            return true
        }
    }
}
