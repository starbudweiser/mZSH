// Catalogue : thèmes et extensions d'Oh My Zsh, compléments tiers et vos propres ajouts.
import Foundation

public enum Origin: String { case mzsh, perso, addon, omz }

public struct Module: Identifiable, Equatable {
    public var name: String
    public var origin: Origin
    public var summary: String
    public var file: URL?
    public var installed = true
    public var id: String { name }
}

public struct Addon {
    public let name: String
    public let url: String
    public let isTheme: Bool
}

public struct Catalog {
    public static let repository = "https://github.com/ohmyzsh/ohmyzsh.git"
    public static let addons = [
        Addon(name: "zsh-autosuggestions", url: "https://github.com/zsh-users/zsh-autosuggestions.git", isTheme: false),
        Addon(name: "zsh-syntax-highlighting", url: "https://github.com/zsh-users/zsh-syntax-highlighting.git", isTheme: false),
        Addon(name: "zsh-completions", url: "https://github.com/zsh-users/zsh-completions.git", isTheme: false),
        Addon(name: "powerlevel10k", url: "https://github.com/romkatv/powerlevel10k.git", isTheme: true),
    ]
    let paths: Paths
    private var fm: FileManager { .default }
    public init(paths: Paths) { self.paths = paths }

    public var present: Bool { paths.catalog.appendingPathComponent("lib").exists }

    private func list(_ url: URL) -> [String] {
        ((try? fm.contentsOfDirectory(atPath: url.path)) ?? []).filter { !$0.hasPrefix(".") && !$0.hasPrefix("example") }
    }

    /// Avant le premier passage, le catalogue d'une installation Oh My Zsh existante sert déjà.
    private var root: URL { present ? paths.catalog : paths.ohMyZsh }
    private var custom: [URL] { [paths.perso, paths.ohMyZsh.appendingPathComponent("custom")] }

    public func themes() -> [Module] {
        var out = [Module(name: "mzsh", origin: .mzsh, summary: "", file: nil)]
        for a in Self.addons where a.isTheme {
            let file = [paths.addons.appendingPathComponent("\(a.name)/\(a.name).zsh-theme"),
                        paths.ohMyZsh.appendingPathComponent("custom/themes/\(a.name)/\(a.name).zsh-theme")].first(where: \.exists)
            out.append(Module(name: a.name, origin: .addon, summary: "", file: file, installed: file != nil))
        }
        for c in custom {
            let dir = c.appendingPathComponent("themes")
            out += list(dir).filter { $0.hasSuffix(".zsh-theme") }.map { Module(name: String($0.dropLast(10)), origin: .perso, summary: "", file: dir.appendingPathComponent($0)) }
        }
        let dir = root.appendingPathComponent("themes")
        out += list(dir).filter { $0.hasSuffix(".zsh-theme") }.map { Module(name: String($0.dropLast(10)), origin: .omz, summary: "", file: dir.appendingPathComponent($0)) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        var seen = Set<String>()
        return out.filter { seen.insert($0.name).inserted }
    }

    public func plugins() -> [Module] {
        var out: [Module] = []
        for a in Self.addons where !a.isTheme {
            let dir = paths.addons.appendingPathComponent(a.name)
            out.append(Module(name: a.name, origin: .addon, summary: summary(dir), file: dir, installed: dir.exists))
        }
        for (base, origin) in custom.map({ ($0.appendingPathComponent("plugins"), Origin.perso) }) + [(root.appendingPathComponent("plugins"), .omz)] {
            out += list(base).sorted().map { Module(name: $0, origin: origin, summary: summary(base.appendingPathComponent($0)), file: base.appendingPathComponent($0)) }
        }
        var seen = Set<String>()
        return out.filter { seen.insert($0.name).inserted }
    }

    /// Première phrase utile du README.
    private func summary(_ dir: URL) -> String {
        guard let readme = ["README.md", "readme.md"].lazy.compactMap({ dir.appendingPathComponent($0).text }).first else { return "" }
        for line in readme.components(separatedBy: "\n") {
            var t = line.trimmingCharacters(in: .whitespaces)
            if t.isEmpty || "#<![`|->=".contains(t.first!) { continue }
            t = t.replacingOccurrences(of: #"\[([^\]]*)\](\([^)]*\)|\[[^\]]*\])"#, with: "$1", options: .regularExpression)
            return t.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "`", with: "")
        }
        return ""
    }

    // MARK: Téléchargements et mises à jour

    private func clone(_ url: String, to: URL) throws {
        try fm.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
        let tmp = to.deletingLastPathComponent().appendingPathComponent(".\(to.lastPathComponent)-\(UUID().uuidString.prefix(6))")
        defer { try? fm.removeItem(at: tmp) }
        try run("/usr/bin/git", ["clone", "--depth", "1", "--", url, tmp.path])
        try fm.moveItem(at: tmp, to: to)
    }

    private func pull(_ dir: URL) throws {
        if dir.appendingPathComponent(".git").exists { try run("/usr/bin/git", ["-C", dir.path, "pull", "--ff-only"]) }
    }

    public func installCatalog() throws { if !present { try clone(Self.repository, to: paths.catalog) } else { try pull(paths.catalog) } }

    public func install(_ name: String) throws {
        guard let a = Self.addons.first(where: { $0.name == name }) else { return }
        let to = paths.addons.appendingPathComponent(a.name)
        if to.exists { try pull(to) } else { try clone(a.url, to: to) }
    }

    public func updateAll() throws {
        try installCatalog()
        for name in list(paths.addons) { try pull(paths.addons.appendingPathComponent(name)) }
    }

    // MARK: Vos propres ajouts

    private func checked(_ name: String) throws -> String {
        guard Generator.moduleName(name), !name.hasPrefix(".") else { throw RunError("Nom invalide : lettres, chiffres, - et _ seulement.") }
        return name
    }

    public func newPlugin(_ name: String) throws -> URL {
        let n = try checked(name)
        let file = paths.perso.appendingPathComponent("plugins/\(n)/\(n).plugin.zsh")
        if !file.exists { try file.write("# \(n) : vos alias et fonctions.\n\n") }
        return file
    }

    /// Copie modifiable d'un thème, sous un nouveau nom.
    public func duplicateTheme(_ module: Module, as name: String) throws -> URL {
        let n = try checked(name)
        guard let from = module.file, let text = from.text else { throw RunError("Ce thème ne peut pas être copié.") }
        let to = paths.perso.appendingPathComponent("themes/\(n).zsh-theme")
        guard !to.exists else { throw RunError("Un thème porte déjà ce nom.") }
        try to.write(text)
        return to
    }

    public func importTheme(_ from: URL) throws -> String {
        let name = try checked(from.deletingPathExtension().lastPathComponent)
        guard let text = from.text else { throw RunError("Fichier illisible.") }
        try paths.perso.appendingPathComponent("themes/\(name).zsh-theme").write(text)
        return name
    }
}
