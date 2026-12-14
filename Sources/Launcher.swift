import AppKit

@MainActor
final class Launcher: ObservableObject {
    struct Editor {
        let original: QuickLink?
        let suggestedName: String
    }

    @Published private(set) var links: [QuickLink]
    @Published var editor: Editor? { didSet { resize() } }
    @Published var input = "" {
        didSet {
            selected = 0
            message = nil
            resize()
        }
    }
    @Published var selected = 0
    @Published var message: String?
    @Published var hotKey: HotKey?
    @Published var settings: ShortcutDraft? {
        didSet {
            oldValue?.stopRecording()
            resize()
        }
    }
    var applyHotKey: (HotKey) -> Bool = { _ in false }
    var resize: () -> Void = {}
    var dismiss: () -> Void = {}

    private static let storageKey = "quickLinks"
    private let defaults = UserDefaults.standard

    init() {
        let first = QuickLink.example
        let saved = defaults.dictionary(forKey: Self.storageKey) as? [String: String]
        links = (saved ?? [first.name: first.template]).map { QuickLink(name: $0.key, template: $0.value) }
            .sorted { $0.id < $1.id }
    }

    var command: Command { Command(input, links: links) }
    var matches: [QuickLink] { command.matches }
    var selection: QuickLink? {
        let rows = matches
        return rows.indices.contains(selected) ? rows[selected] : nil
    }

    func move(_ direction: Int) {
        let count = matches.count
        if count > 0 { selected = (selected + count + direction) % count }
    }

    func submit(_ link: QuickLink) {
        let argument = command.argument
        if argument.isEmpty {
            input = link.name + " "
            return
        }
        guard let url = link.destination(for: argument), NSWorkspace.shared.open(url) else {
            message = L("open.error")
            return
        }
        dismiss()
    }

    func submitSelection() {
        if let selection { submit(selection) }
    }

    func showSettings() {
        if editor == nil && settings == nil { settings = ShortcutDraft(hotKey ?? .standard) }
    }

    func edit(_ link: QuickLink? = nil) {
        editor = Editor(original: link, suggestedName: link?.name ?? (matches.isEmpty ? command.key : ""))
    }

    func save(name: String, template: String) throws {
        let link = try QuickLink.parse(name: name, template: template)
        if links.contains(where: { $0.id == link.id && $0.id != editor?.original?.id }) {
            throw QuickLink.InputError.duplicate
        }
        replaceOriginal(with: link)
    }

    func replaceOriginal(with newLink: QuickLink?) {
        var updated = links.filter { $0.id != editor?.original?.id }
        if let newLink { updated.append(newLink) }
        links = updated.sorted { $0.id < $1.id }
        defaults.set(Dictionary(uniqueKeysWithValues: links.map { ($0.name, $0.template) }), forKey: Self.storageKey)
        input = ""
        if let newLink, let index = links.firstIndex(of: newLink) { selected = index }
        editor = nil
    }
}
