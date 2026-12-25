// Réglages de mZSH : `config.json` est la seule source, tout le reste est généré.
import Foundation

public struct Block: Codable, Equatable, Identifiable {
    public enum Kind: String, Codable, CaseIterable { case dir, git, time, python, duration, error, host }
    public var kind: Kind
    public var on: Bool
    /// Couleur ANSI 1…6 : elle suit le jeu de couleurs du terminal.
    public var color: Int
    public var bold = false
    public var right = false
    public var id: String { kind.rawValue }
    public init(_ kind: Kind, _ on: Bool, _ color: Int) { self.kind = kind; self.on = on; self.color = color }
}

public struct PromptConfig: Codable, Equatable {
    public enum Style: String, Codable, CaseIterable { case pills, power, plain }
    public enum PathMode: String, Codable, CaseIterable { case full, short, last }
    public var style = Style.pills
    public var twoLines = true
    public var path = PathMode.short
    public var icons = false
    public var blocks: [Block] = [
        Block(.dir, true, 4), Block(.git, true, 2), Block(.time, true, 6), Block(.python, true, 3),
        Block(.duration, false, 5), Block(.error, false, 1), Block(.host, false, 5),
    ]
}

public struct Entry: Codable, Equatable, Identifiable {
    public var id = UUID()
    public var name: String
    public var value: String
    public var on = true
    public init(_ name: String, _ value: String, on: Bool = true) { self.name = name; self.value = value; self.on = on }
}

/// Apparence du terminal, indépendante du terminal visé (iTerm aujourd'hui, mTERM demain).
public struct TerminalLook: Codable, Equatable {
    public enum Cursor: String, Codable, CaseIterable { case block, bar, underline }
    public var writeITerm = true
    public var iTermDefault = false
    public var scheme = ColorScheme.builtIn[0]
    public var font = "MesloLGS NF"
    public var size = 13
    public var cursor = Cursor.block
    public var opacity = 100
}

public struct Config: Codable, Equatable {
    public var theme = "mzsh"
    public var prompt = PromptConfig()
    public var plugins: [String] = ["git"]
    public var aliases: [Entry] = []
    public var paths: [Entry] = []
    public var variables: [Entry] = []
    /// Noms des clés ; les valeurs sont dans le Trousseau.
    public var secrets: [String] = []
    /// Clés que l'utilisateur a choisi de laisser en clair dans .zshrc.
    public var plainSecrets: [String] = []
    /// Options du shell activées (voir `ShellOption`).
    public var options: [String] = []
    public var histStamps = ""
    public var look = TerminalLook()
    public var favorites: [String] = []
    public var p10k = P10kConfig()
    public init() {}

    /// Lecture tolérante : une clé absente (ancienne version) prend sa valeur par défaut.
    public static func decode(_ data: Data) throws -> Config {
        func merge(_ base: Any, _ over: Any) -> Any {
            guard var b = base as? [String: Any], let o = over as? [String: Any] else { return over }
            for (k, v) in o { b[k] = b[k].map { merge($0, v) } ?? v }
            return b
        }
        let base = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Config()))
        let over = try JSONSerialization.jsonObject(with: data)
        return try JSONDecoder().decode(Config.self, from: JSONSerialization.data(withJSONObject: merge(base, over)))
    }
}

public enum ShellOption: String, CaseIterable {
    case caseSensitive = "CASE_SENSITIVE"
    case hyphenInsensitive = "HYPHEN_INSENSITIVE"
    case correction = "ENABLE_CORRECTION"
    case waitingDots = "COMPLETION_WAITING_DOTS"
    case noAutoTitle = "DISABLE_AUTO_TITLE"
    case noLsColors = "DISABLE_LS_COLORS"
    case noMagic = "DISABLE_MAGIC_FUNCTIONS"
    case fastUntracked = "DISABLE_UNTRACKED_FILES_DIRTY"
}
