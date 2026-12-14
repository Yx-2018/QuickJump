import SwiftUI

enum Layout {
    static let width: CGFloat = 666
    static let row: CGFloat = 66
    static let search: CGFloat = 68
    static let label: CGFloat = 35
    static let footer: CGFloat = 46
    static let editor: CGFloat = 329
    static let settings: CGFloat = 256

    static func listHeight(_ count: Int) -> CGFloat { row * CGFloat(min(max(count, 1), 5)) }
    @MainActor static func height(for model: Launcher) -> CGFloat {
        if model.editor != nil { return editor }
        if model.settings != nil { return settings }
        return search + label + listHeight(model.matches.count) + 12 + footer + 2
    }
}

struct LauncherView: View {
    @ObservedObject var model: Launcher
    @Environment(\.colorScheme) private var scheme
    private var tint: Color {
        scheme == .dark ? Color(red: 0.62, green: 0.65, blue: 1) : Color(red: 0.28, green: 0.32, blue: 0.85)
    }

    var body: some View {
        Group {
            if let editor = model.editor {
                LinkEditor(model: model, editor: editor)
            } else if let draft = model.settings {
                ShortcutSettings(model: model, draft: draft)
            } else {
                VStack(spacing: 0) {
                    searchBar
                    Rule()
                    results
                    Rule()
                    footer
                }
            }
        }
        .frame(width: Layout.width, height: Layout.height(for: model))
        .background(scheme == .dark ? Color(white: 0.135) : Color(white: 0.995))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.primary.opacity(0.13)))
        .accentColor(tint)
    }

    private var searchBar: some View {
        HStack(spacing: 13) {
            Image(systemName: "magnifyingglass").font(.system(size: 21, weight: .medium)).foregroundStyle(.secondary)
            let example = model.links.first?.name ?? QuickLink.example.name
            CommandField(launcher: model, placeholder: L("command.hint", example))
                .frame(maxWidth: .infinity).frame(height: 25)
            Button { model.edit() } label: {
                HStack(spacing: 5) {
                    Image(systemName: "plus").font(.system(size: 12, weight: .semibold))
                    Text(L("new")).font(.system(size: 13, weight: .medium))
                    Keycap("⌘N").padding(.leading, 3)
                }
                .padding(.horizontal, 5).padding(.vertical, 4).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityLabel(L("new.link"))
        }
        .padding(.leading, 22).padding(.trailing, 15).frame(height: Layout.search)
    }

    private var results: some View {
        let command = model.command
        let links = command.matches
        let argument = command.argument
        return VStack(spacing: 0) {
            HStack(spacing: 6) {
                if let message = model.message {
                    Text(message).foregroundStyle(.red)
                } else {
                    Text(L(argument.isEmpty || links.isEmpty ? "links" : "destination"))
                    if links.count > 1 {
                        Text("\(links.count)").monospacedDigit()
                    }
                }
                Spacer()
                if links.count > 1 { Text(L("select.hint")).fontWeight(.regular) }
            }
            .font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
            .padding(.horizontal, 22).padding(.top, 3).frame(height: Layout.label)

            if links.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: model.links.isEmpty ? "link.badge.plus" : "magnifyingglass")
                        .font(.system(size: 18))
                    Text(L(model.links.isEmpty ? "list.empty" : "no.match")).font(.system(size: 14))
                }
                .foregroundStyle(.secondary).frame(maxWidth: .infinity).frame(height: Layout.row)
            } else {
                ScrollViewReader { scroll in
                    ScrollView(.vertical, showsIndicators: links.count > 5) {
                        VStack(spacing: 0) {
                            ForEach(Array(links.enumerated()), id: \.element.id) { index, link in
                                LinkRow(link: link, argument: argument, selected: model.selected == index,
                                        open: { model.submit(link) }, edit: { model.edit(link) })
                                    .id(link.id)
                            }
                        }
                    }
                    .frame(height: Layout.listHeight(links.count))
                    .onChange(of: model.selection?.id) { id in if let id { scroll.scrollTo(id) } }
                    .onAppear { if let link = model.selection { scroll.scrollTo(link.id) } }
                }
            }
        }
        .padding(.bottom, 12)
    }

    private var footer: some View {
        HStack(spacing: 7) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 23, height: 23)
            Text("QuickJump").font(.system(size: 13, weight: .semibold))
            if let key = model.hotKey { Keycap(key.title).padding(.leading, 2) }
            Spacer()
            if let link = model.selection {
                if model.input == link.name + " " {
                    Text(L("enter.argument")).foregroundStyle(.secondary)
                } else {
                    Button { model.submit(link) } label: {
                        HStack(spacing: 7) {
                            Text(L(model.command.argument.isEmpty ? "fill.name" : "open"))
                                .fontWeight(.medium)
                            Keycap("↩")
                        }.contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
            } else {
                Button(L("new.link")) { model.edit() }.buttonStyle(.plain).foregroundStyle(Color.accentColor)
            }
            Rectangle().fill(.primary.opacity(0.11)).frame(width: 1, height: 17).padding(.leading, 6)
            Button(action: model.showSettings) {
                Image(systemName: "gearshape").font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary).frame(width: 30, height: 30).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityLabel(L("settings"))
        }
        .font(.system(size: 13)).padding(.leading, 17).padding(.trailing, 12)
        .frame(height: Layout.footer).background(.primary.opacity(0.025))
    }
}

private struct LinkRow: View {
    let link: QuickLink
    let argument: String
    let selected: Bool
    let open: () -> Void
    let edit: () -> Void
    @State private var hovered = false

    private var preview: Text {
        let parts = link.template.components(separatedBy: QuickLink.placeholder)
        let token = argument.isEmpty ? QuickLink.placeholder : argument
        return parts.dropFirst().reduce(Text(verbatim: parts[0])) { text, part in
            text + Text(verbatim: token).foregroundColor(.accentColor).fontWeight(.medium) + Text(verbatim: part)
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Button(action: open) {
                HStack(spacing: 13) {
                    Image(systemName: argument.isEmpty ? "link" : "arrow.up.right")
                        .font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(LinearGradient(colors: [Color(red: 0.46, green: 0.48, blue: 1),
                                                            Color(red: 0.29, green: 0.29, blue: 0.84)],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: link.name).font(.system(size: 15, weight: .semibold)).lineLimit(1)
                        preview.font(.system(size: 12.5)).foregroundColor(.secondary)
                            .lineLimit(1).truncationMode(.middle)
                    }
                    Spacer(minLength: 0)
                }
                .frame(height: Layout.row - 4).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Button(action: edit) {
                Image(systemName: "pencil").font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary).frame(width: 32, height: 32).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityLabel(L("edit.link")).accessibilityHint(L("edit.help"))
        }
        .padding(.leading, 12).padding(.trailing, 9)
        .background(selected ? Color.accentColor.opacity(0.105) : Color.primary.opacity(hovered ? 0.045 : 0),
                    in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .padding(.vertical, 2).padding(.horizontal, 10)
        .onHover { hovered = $0 }
    }
}

struct Keycap: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(verbatim: text).font(.system(size: 11.5, weight: .medium)).foregroundStyle(.secondary)
            .padding(.horizontal, 6).frame(minWidth: 22, minHeight: 20)
            .background(.primary.opacity(0.053), in: RoundedRectangle(cornerRadius: 5))
            .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(.primary.opacity(0.065)))
    }
}

struct Rule: View {
    var body: some View { Rectangle().fill(.primary.opacity(0.09)).frame(height: 1) }
}
