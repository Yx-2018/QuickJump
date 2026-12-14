import Foundation

func L(_ key: String, _ arguments: CVarArg...) -> String {
    #if SWIFT_PACKAGE
    let bundle = Bundle.module
    #else
    let bundle = Bundle.main
    #endif
    let text = bundle.localizedString(forKey: key, value: nil, table: nil)
    return arguments.isEmpty ? text : String(format: text, arguments: arguments)
}

struct QuickLink: Identifiable, Equatable {
    static let placeholder = "{Query}"
    static let example = QuickLink(
        name: "demo",
        template: "https://example.invalid/?q={Query}"
    )
    private static let unreserved = CharacterSet(charactersIn:
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")

    let name: String
    let template: String
    var id: String { name.lowercased() }

    enum InputError: String, LocalizedError {
        case name = "invalid.name"
        case duplicate = "invalid.duplicate"
        case placeholder = "invalid.placeholder"
        case url = "invalid.url"
        var errorDescription: String? { L(rawValue) }
    }

    static func parse(name: String, template: String) throws -> QuickLink {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !name.contains(where: \.isWhitespace) else { throw InputError.name }
        let template = template.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "%7BQuery%7D", with: placeholder, options: .caseInsensitive)
        guard let marker = template.range(of: placeholder) else { throw InputError.placeholder }
        // The variable must be data, not part of the scheme, host, credentials or port.
        let prefix = template[..<marker.lowerBound]
        guard let scheme = prefix.range(of: "://"),
              prefix[scheme.upperBound...].contains(where: { "/?#".contains($0) }),
              !template.contains(where: \.isWhitespace),
              !template.contains("\\"),
              let parts = URLComponents(string: template.replacingOccurrences(of: placeholder, with: "value")),
              ["http", "https"].contains(parts.scheme?.lowercased()),
              let host = parts.host, !host.isEmpty, parts.user == nil, parts.password == nil,
              parts.url != nil else { throw InputError.url }
        return QuickLink(name: name, template: template)
    }

    func destination(for argument: String) -> URL? {
        guard let encoded = argument.addingPercentEncoding(withAllowedCharacters: Self.unreserved) else { return nil }
        return URL(string: template.replacingOccurrences(of: Self.placeholder, with: encoded))
    }
}

struct Command {
    let key: String
    let argument: String
    let matches: [QuickLink]

    init(_ input: String, links: [QuickLink]) {
        let parts = input.split(maxSplits: 1, whereSeparator: \.isWhitespace)
        key = parts.first.map(String.init) ?? ""
        let name = key.lowercased()
        let value = parts.count == 2 ? parts[1].trimmingCharacters(in: .whitespacesAndNewlines) : ""
        if !value.isEmpty {
            argument = value
            matches = links.filter { $0.id == name }
            return
        }

        // A named shortcut takes priority over interpreting its trailing digits as an ID.
        let suggestions = name.isEmpty ? links : links.filter { $0.id.hasPrefix(name) }
        if suggestions.isEmpty, let link = links.last(where: {
            name.hasPrefix($0.id) && name.dropFirst($0.id.count).allSatisfy(\.isNumber)
        }) {
            argument = String(name.dropFirst(link.id.count))
            matches = [link]
        } else {
            argument = ""
            matches = suggestions
        }
    }
}
