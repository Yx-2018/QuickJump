import SwiftUI

struct ShortcutSettings: View {
    @ObservedObject var model: Launcher
    @ObservedObject var draft: ShortcutDraft

    private var custom: Bool { draft.choice != .standard && draft.choice != .commandSpace }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 11) {
                Button { model.settings = nil } label: {
                    Image(systemName: "chevron.left").font(.system(size: 14, weight: .semibold))
                        .frame(width: 26, height: 26).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel(L("cancel"))
                Text(L("settings")).font(.system(size: 16, weight: .semibold))
                Spacer()
            }.padding(.horizontal, 17).frame(height: 56)
            Rule()
            VStack(alignment: .leading, spacing: 11) {
                Text(L("shortcut.label")).fontWeight(.medium)
                HStack(spacing: 10) {
                    preset(.standard)
                    preset(.commandSpace)
                    let recordTitle = custom ? draft.choice.title : L("shortcut.record")
                    option(draft.recording ? L("shortcut.waiting") : recordTitle,
                           icon: "keyboard", selected: draft.recording || custom) {
                        if draft.recording { draft.select(draft.choice) } else { draft.record() }
                    }
                }
                helpText.frame(height: 32, alignment: .topLeading)
            }
            .padding(.horizontal, 24).padding(.top, 5)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            Rule()
            footer
        }
        .font(.system(size: 13))
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
            if draft.recording { draft.select(draft.choice) }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            if !draft.recording { draft.select(draft.choice) }
        }
    }

    private func preset(_ key: HotKey) -> some View {
        let selected = !draft.recording && draft.choice == key
        return option(key.title, icon: selected ? "checkmark.circle.fill" : "circle", selected: selected) {
            draft.select(key)
        }
    }

    private func option(_ title: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon).foregroundStyle(selected ? Color.accentColor : .secondary)
                Text(verbatim: title).font(.system(size: 14, weight: .medium))
            }
            .foregroundStyle(selected ? Color.accentColor : .primary)
            .frame(maxWidth: .infinity).frame(height: 38)
            .background(selected ? Color.accentColor.opacity(0.08) : Color.primary.opacity(0.025),
                        in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(
                selected ? Color.accentColor.opacity(0.8) : Color.primary.opacity(0.13), lineWidth: selected ? 1.5 : 1))
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    private var helpText: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: draft.issue == nil ? "info.circle" : "exclamationmark.circle")
                .foregroundStyle(draft.issue == nil ? Color.secondary : .orange)
            let hint = draft.recording ? "shortcut.recordHint" : "shortcut.hint"
            Text(L(draft.issue?.rawValue ?? hint)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if draft.issue == .spotlight || draft.issue == .system {
                Spacer(minLength: 4)
                Button {
                    let url = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension?Shortcuts")!
                    if NSWorkspace.shared.open(url) { model.dismiss() }
                } label: {
                    HStack(spacing: 3) {
                        Text(L("shortcut.keyboard"))
                        Image(systemName: "arrow.up.right").font(.system(size: 10, weight: .semibold))
                    }.foregroundStyle(Color.accentColor).fixedSize()
                }.buttonStyle(.plain)
            }
        }.font(.system(size: 12.5))
    }

    private var footer: some View {
        HStack(spacing: 16) {
            HStack(spacing: 7) {
                Text(L("shortcut.current")).foregroundStyle(.secondary)
                Keycap(model.hotKey?.title ?? L("shortcut.unset"))
            }
            Spacer()
            Button { model.settings = nil } label: {
                HStack(spacing: 7) { Text(L("cancel")); Keycap("esc") }.contentShape(Rectangle())
            }.buttonStyle(.plain).keyboardShortcut(.cancelAction)
            Button { draft.apply(to: model) } label: {
                HStack(spacing: 9) {
                    Text(L("save")).fontWeight(.medium)
                    Image(systemName: "return").font(.system(size: 11, weight: .semibold))
                }.padding(.horizontal, 5)
            }
            .buttonStyle(.borderedProminent).tint(Color(red: 0.31, green: 0.34, blue: 0.88))
            .controlSize(.large).keyboardShortcut(.defaultAction)
            .disabled(draft.recording || draft.issue != nil)
        }
        .padding(.horizontal, 24).frame(height: 61).background(.primary.opacity(0.025))
    }
}
