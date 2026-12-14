import SwiftUI

struct LinkEditor: View {
    @ObservedObject var model: Launcher
    let editor: Launcher.Editor
    @State private var name: String
    @State private var template: String
    @State private var error: String?
    @State private var confirming = false
    @FocusState private var focus: Field?
    private enum Field { case name, template }

    init(model: Launcher, editor: Launcher.Editor) {
        self.model = model
        self.editor = editor
        _name = State(initialValue: editor.suggestedName)
        _template = State(initialValue: editor.original?.template ?? "")
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 11) {
                Button { model.editor = nil } label: {
                    Image(systemName: "chevron.left").font(.system(size: 14, weight: .semibold))
                        .frame(width: 26, height: 26).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel(L("cancel"))
                Text(L(editor.original == nil ? "new.link" : "edit.link")).font(.system(size: 16, weight: .semibold))
                Spacer()
            }.padding(.horizontal, 17).frame(height: 56)
            Rule()
            VStack(alignment: .leading, spacing: 0) {
                Text(L("name")).fontWeight(.medium).frame(height: 22)
                field(.name, text: $name, hint: L("name.hint", QuickLink.example.name)).padding(.top, 5)
                HStack {
                    Text(L("template")).fontWeight(.medium)
                    Spacer()
                    if !template.contains(QuickLink.placeholder) {
                        Button {
                            template += QuickLink.placeholder
                            focus = .template
                        } label: {
                            Label(L("insert"), systemImage: "plus").font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Color.accentColor).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }
                }.frame(height: 22).padding(.top, 15)
                field(.template, text: $template, hint: QuickLink.example.template).padding(.top, 5)
                HStack(spacing: 6) {
                    Image(systemName: error == nil ? "info.circle" : "exclamationmark.circle")
                    Text(error ?? L("template.hint", name.isEmpty ? QuickLink.example.name : name)).lineLimit(1).truncationMode(.middle)
                }
                .font(.system(size: 12.5)).foregroundColor(error == nil ? .secondary : .red).padding(.top, 11)
            }
            .font(.system(size: 13)).padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            Rule()
            HStack(spacing: 16) {
                if confirming {
                    Text(L("delete.confirm", editor.original?.name ?? "")).lineLimit(1)
                    Spacer()
                    cancelButton
                    Button(L("delete.now"), role: .destructive) { model.replaceOriginal(with: nil) }
                        .buttonStyle(.borderedProminent).tint(.red).controlSize(.large)
                } else {
                    if editor.original != nil {
                        Button { confirming = true } label: {
                            Label(L("delete"), systemImage: "trash").foregroundStyle(.red)
                        }.buttonStyle(.plain)
                    }
                    Spacer()
                    cancelButton
                    Button { save() } label: {
                        HStack(spacing: 9) {
                            Text(L("save")).fontWeight(.medium)
                            Image(systemName: "return").font(.system(size: 11, weight: .semibold))
                        }.padding(.horizontal, 5)
                    }
                    .buttonStyle(.borderedProminent).tint(Color(red: 0.31, green: 0.34, blue: 0.88))
                    .controlSize(.large).keyboardShortcut("s", modifiers: .command)
                }
            }
            .font(.system(size: 13)).padding(.horizontal, 24).frame(height: 61)
            .background(.primary.opacity(0.025))
        }
        .onAppear {
            // Wait for the command field to leave the window before moving focus.
            DispatchQueue.main.async { focus = name.isEmpty ? .name : .template }
        }
        .onChange(of: name) { _ in error = nil; confirming = false }
        .onChange(of: template) { _ in error = nil; confirming = false }
    }

    private var cancelButton: some View {
        Button(action: cancel) {
            HStack(spacing: 7) { Text(L("cancel")); Keycap("esc") }.contentShape(Rectangle())
        }.buttonStyle(.plain).keyboardShortcut(.cancelAction)
    }

    private func field(_ key: Field, text: Binding<String>, hint: String) -> some View {
        TextField(hint, text: text)
            .textFieldStyle(.plain).font(.system(size: 14)).focused($focus, equals: key)
            .padding(.horizontal, 11).frame(height: 37)
            .background(.primary.opacity(0.025), in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(
                focus == key ? Color.accentColor : Color.primary.opacity(0.16), lineWidth: focus == key ? 1.5 : 1))
            .accessibilityLabel(L(key == .name ? "name" : "template"))
            .onSubmit {
                if key == .name && template.isEmpty { focus = .template } else { save() }
            }
    }

    private func cancel() {
        if confirming { confirming = false } else { model.editor = nil }
    }

    private func save() {
        guard !confirming else { return }
        do { try model.save(name: name, template: template) }
        catch { self.error = error.localizedDescription }
    }
}
