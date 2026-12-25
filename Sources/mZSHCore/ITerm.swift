// Jeux de couleurs et profil dynamique iTerm.
import Foundation

public struct ColorScheme: Codable, Equatable {
    public var name: String
    /// Couleurs « #rrggbb ».
    public var background: String
    public var foreground: String
    /// Les 16 couleurs ANSI.
    public var ansi: [String]

    init(_ name: String, _ bg: String, _ fg: String, _ colors: String) {
        self.name = name; background = bg; foreground = fg
        let eight = colors.split(separator: " ").map { "#" + $0 }
        ansi = eight.count == 16 ? eight : eight + eight
    }

    public static let builtIn = [
        ColorScheme("Nuit mZSH", "#0c0c0e", "#e4dccb", "2c2c31 ff8b83 8fe0a3 ffd08a 84c2ff dfacf8 98d8e3 e4dccb"),
        ColorScheme("Dracula", "#282a36", "#f8f8f2", "21222c ff5555 50fa7b f1fa8c bd93f9 ff79c6 8be9fd f8f8f2"),
        ColorScheme("Solarized sombre", "#002b36", "#93a1a1", "073642 dc322f 859900 b58900 268bd2 d33682 2aa198 eee8d5"),
        ColorScheme("Nord", "#2e3440", "#d8dee9", "3b4252 bf616a a3be8c ebcb8b 81a1c1 b48ead 88c0d0 e5e9f0"),
        ColorScheme("Gruvbox", "#282828", "#ebdbb2", "282828 cc241d 98971a d79921 458588 b16286 689d6a a89984"),
        ColorScheme("Sable", "#f7f1e3", "#2b2619", "2b2619 9e2c1b 276038 764b06 035a87 7b3f8c 0f6b62 e1d6bd"),
    ]

    public static func rgb(_ hex: String) -> (Double, Double, Double) {
        let v = UInt32(hex.dropFirst(), radix: 16) ?? 0
        return (Double((v >> 16) & 255) / 255, Double((v >> 8) & 255) / 255, Double(v & 255) / 255)
    }

    /// Fichier .itermcolors.
    public static func importFile(_ url: URL) throws -> ColorScheme {
        guard let root = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: Any] else {
            throw RunError("Fichier de couleurs illisible.")
        }
        func hex(_ key: String) throws -> String {
            guard let d = root[key] as? [String: Any] else { throw RunError("Fichier de couleurs illisible.") }
            let c = ["Red", "Green", "Blue"].map { Int((((d["\($0) Component"] as? Double) ?? 0) * 255).rounded()) }
            return String(format: "#%02x%02x%02x", c[0], c[1], c[2])
        }
        var s = ColorScheme(url.deletingPathExtension().lastPathComponent, try hex("Background Color"), try hex("Foreground Color"), "000000")
        s.ansi = try (0..<16).map { try hex("Ansi \($0) Color") }
        return s
    }
}

public enum ITerm {
    public static let guid = "mZSH-profile"

    public static func profile(_ look: TerminalLook, fontName: String) -> Data {
        func color(_ hex: String) -> [String: Any] {
            let c = ColorScheme.rgb(hex)
            return ["Red Component": c.0, "Green Component": c.1, "Blue Component": c.2, "Color Space": "sRGB"]
        }
        var p: [String: Any] = [
            "Name": "mZSH", "Guid": guid,
            "Normal Font": "\(fontName) \(look.size)",
            "Background Color": color(look.scheme.background),
            "Foreground Color": color(look.scheme.foreground),
            "Bold Color": color(look.scheme.foreground),
            "Cursor Color": color(look.scheme.foreground),
            "Cursor Text Color": color(look.scheme.background),
            "Cursor Type": look.cursor == .underline ? 0 : look.cursor == .bar ? 1 : 2,
            "Transparency": Double(100 - look.opacity) / 100,
        ]
        for (i, hex) in look.scheme.ansi.enumerated() { p["Ansi \(i) Color"] = color(hex) }
        return (try? JSONSerialization.data(withJSONObject: ["Profiles": [p]], options: [.prettyPrinted, .sortedKeys])) ?? Data()
    }

    /// Nom PostScript de la police, fourni par l'appli (AppKit).
    nonisolated(unsafe) public static var postScriptName: (String) -> String = { $0 }

    public static func apply(_ look: TerminalLook, paths: Paths) throws {
        let url = paths.iTermProfile
        guard look.writeITerm else { try? FileManager.default.removeItem(at: url); return }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try profile(look, fontName: postScriptName(look.font)).write(to: url, options: .atomic)
        if look.iTermDefault && !paths.sandbox {
            try run("/usr/bin/defaults", ["write", "com.googlecode.iterm2", "Default Bookmark Guid", guid])
        }
    }
}
