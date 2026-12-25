// Application des réglages, sauvegardes, premier passage et retour à un Terminal d'origine.
import Foundation

public struct Backup: Identifiable, Codable {
    public var id: String
    /// Clé de libellé : origin, apply, manual, restore, reset.
    public var label: String
    public var date: Date
    public var detail: String
}

public struct Store {
    public let paths: Paths
    public let keychain: String
    private let fm = FileManager.default

    public init(paths: Paths, keychain: String? = nil) {
        self.paths = paths
        self.keychain = keychain ?? (paths.sandbox ? "mZSH Dev" : "mZSH")
    }

    public var installed: Bool { paths.config.exists && (paths.zshrc.text ?? "").contains(Importer.begin) }

    public func load() -> Config? {
        guard let data = try? Data(contentsOf: paths.config) else { return nil }
        return try? Config.decode(data)
    }

    private func save(_ c: Config) throws {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        try paths.config.write(String(decoding: e.encode(c), as: UTF8.self))
    }

    /// Fichiers générés, contrôlés par `zsh -n` avant de remplacer les anciens.
    private func write(_ c: Config) throws {
        let files: [(URL, String)] = [
            (paths.engine, Generator.engine),
            (paths.mzshTheme, Generator.theme(c.prompt)),
            (paths.initFile, Generator.initScript(c, paths: paths, themeFile: paths.mzshTheme, keychain: keychain)),
        ]
        for (url, text) in files {
            do { try run("/bin/zsh", ["-f", "-n"], input: text) }
            catch { throw RunError("\(url.lastPathComponent) : \(error.localizedDescription)") }
        }
        for d in [paths.perso.appendingPathComponent("themes"), paths.perso.appendingPathComponent("plugins"), paths.addons, paths.cache] {
            try fm.createDirectory(at: d, withIntermediateDirectories: true)
        }
        for (url, text) in files { try url.write(text) }
        try save(c)
    }

    /// Contenu de .zshrc avant de le réécrire. Un fichier présent mais illisible (autre encodage) n'est jamais remplacé.
    private func zshrcText() throws -> String {
        guard paths.zshrc.exists else { return "" }
        guard let text = paths.zshrc.text else { throw RunError(".zshrc illisible (encodage autre qu'UTF-8) : mZSH ne le modifie pas.") }
        return text
    }

    public func apply(_ c: Config, detail: String = "") throws {
        let zshrc = try zshrcText()
        _ = try backup("apply", detail: detail)
        try write(c)
        try paths.zshrc.write(Importer.ensureBlock(zshrc))
        try ITerm.apply(c.look, paths: paths)
    }

    // MARK: Lignes ajoutées ensuite

    /// Reprend dans la configuration les alias, chemins et variables écrits dans .zshrc hors du bloc mZSH.
    public func adopt(_ current: Config) throws -> Config {
        _ = try zshrcText()
        let found = added()
        _ = try backup("apply")
        var c = current
        for a in found.config.aliases { c.aliases.removeAll { $0.name == a.name }; c.aliases.append(a) }
        for v in found.config.variables { c.variables.removeAll { $0.name == v.name }; c.variables.append(v) }
        c.paths = found.config.paths.filter { p in !c.paths.contains { $0.value == p.value } } + c.paths
        for (name, value) in found.secrets {
            try setSecret(name, value)
            if !c.secrets.contains(name) { c.secrets.append(name) }
        }
        try write(c)
        try paths.zshrc.write(Importer.zshrc(found))
        return c
    }

    /// Réglages ajoutés à .zshrc depuis l'installation.
    public func added() -> ImportResult { Importer.parse(paths.zshrc.text ?? "", leaving: Set(load()?.plainSecrets ?? [])) }

    // MARK: Premier passage

    public func scan() -> ImportResult { Importer.parse(paths.zshrc.text ?? "") }

    public func install(_ found: ImportResult, moveSecrets: Bool) throws {
        _ = try zshrcText()
        _ = try backup("origin")
        var c = found.config
        var layout = found
        if moveSecrets {
            for (name, value) in found.secrets { try setSecret(name, value) }
        } else {
            // Les clés restent sur leurs lignes et ne comptent plus comme des lignes ajoutées.
            c.plainSecrets = found.secrets.keys.sorted()
            c.secrets.removeAll { found.secrets[$0] != nil }
            layout = Importer.parse(try zshrcText(), leaving: Set(c.plainSecrets))
        }
        if c.theme.hasSuffix("powerlevel10k") { c.theme = "powerlevel10k" }
        if c.theme.isEmpty { c.theme = "mzsh" }
        try fm.createDirectory(at: paths.dir, withIntermediateDirectories: true)
        try adoptOhMyZsh()
        try write(c)
        try paths.zshrc.write(Importer.zshrc(layout))
        try ITerm.apply(c.look, paths: paths)
    }

    /// Reprend le catalogue et les ajouts d'une installation Oh My Zsh existante, sans y toucher.
    private func adoptOhMyZsh() throws {
        let old = paths.ohMyZsh
        guard old.exists else { return }
        if !paths.catalog.exists { try fm.copyItem(at: old, to: paths.catalog) ; try? fm.removeItem(at: paths.catalog.appendingPathComponent("custom")) }
        // Vos scripts : custom/*.zsh et custom/lib, que le moteur charge depuis perso.
        let custom = old.appendingPathComponent("custom")
        let scripts = ((try? fm.contentsOfDirectory(atPath: custom.path)) ?? []).filter { $0.hasSuffix(".zsh") }
            + ((try? fm.contentsOfDirectory(atPath: custom.appendingPathComponent("lib").path)) ?? []).filter { $0.hasSuffix(".zsh") }.map { "lib/\($0)" }
        for name in scripts where !name.hasPrefix("example") {
            let to = paths.perso.appendingPathComponent(name)
            guard !to.exists else { continue }
            try fm.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
            try fm.copyItem(at: custom.appendingPathComponent(name), to: to)
        }
        for kind in ["themes", "plugins"] {
            let from = old.appendingPathComponent("custom/\(kind)")
            for name in (try? fm.contentsOfDirectory(atPath: from.path)) ?? [] where !name.hasPrefix("example") && !name.hasPrefix(".") {
                let isP10k = name == "powerlevel10k"
                let to = isP10k ? paths.addons.appendingPathComponent(name) : paths.perso.appendingPathComponent("\(kind)/\(name)")
                guard !to.exists else { continue }
                try fm.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
                try fm.copyItem(at: from.appendingPathComponent(name), to: to)
            }
        }
    }

    // MARK: Clés secrètes

    /// Par l'entrée standard : la valeur n'apparaît pas dans la liste des processus.
    public func setSecret(_ name: String, _ value: String) throws {
        let v = value.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
        try run("/usr/bin/security", ["-i"], input: "add-generic-password -U -s \"\(keychain)\" -a \"\(name)\" -w \"\(v)\"\n")
    }

    public func removeSecret(_ name: String) {
        _ = try? run("/usr/bin/security", ["delete-generic-password", "-s", keychain, "-a", name])
    }

    // MARK: Sauvegardes

    private var saved: [(String, URL)] { [("zshrc", paths.zshrc), ("p10k.zsh", paths.p10k), ("config.json", paths.config)] }

    @discardableResult
    public func backup(_ label: String, detail: String = "") throws -> Backup {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd-HHmmss-SSS"
        let stamp = f.string(from: Date())
        var id = stamp, n = 1
        while paths.backups.appendingPathComponent(id).exists { n += 1; id = "\(stamp)-\(n)" }
        let b = Backup(id: id, label: label, date: Date(), detail: detail)
        let dir = paths.backups.appendingPathComponent(b.id)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        for (name, url) in saved where url.exists {
            try fm.copyItem(at: url.resolvingSymlinksInPath(), to: dir.appendingPathComponent(name))
        }
        try JSONEncoder().encode(b).write(to: dir.appendingPathComponent("meta.json"))
        prune()
        return b
    }

    /// Les 30 dernières ; la sauvegarde d'origine reste toujours.
    private func prune() {
        for old in backups().filter({ $0.label != "origin" }).dropFirst(30) {
            try? fm.removeItem(at: paths.backups.appendingPathComponent(old.id))
        }
    }

    public func backups() -> [Backup] {
        ((try? fm.contentsOfDirectory(atPath: paths.backups.path)) ?? [])
            .compactMap { try? JSONDecoder().decode(Backup.self, from: Data(contentsOf: paths.backups.appendingPathComponent("\($0)/meta.json"))) }
            .sorted { $0.id > $1.id }
    }

    public func restore(_ b: Backup) throws {
        // Lu avant la nouvelle sauvegarde : son ménage peut retirer la plus ancienne, celle qu'on restaure.
        let dir = paths.backups.appendingPathComponent(b.id)
        guard dir.exists else { throw RunError("Sauvegarde introuvable.") }
        let contents = try saved.map { name, url -> (String, URL, Data?) in
            let from = dir.appendingPathComponent(name)
            return (name, url, from.exists ? try Data(contentsOf: from) : nil)
        }
        _ = try backup("restore")
        for (name, url, data) in contents {
            if let data {
                try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                try data.write(to: url.resolvingSymlinksInPath(), options: .atomic)
            } else if name != "p10k.zsh" {
                try? fm.removeItem(at: url)
            }
        }
        if let c = load() { try write(c); try ITerm.apply(c.look, paths: paths) }
    }

    // MARK: Terminal d'origine

    /// Retire tout : bloc mZSH, profil iTerm, dossier mZSH (à la Corbeille), et au choix Oh My Zsh.
    /// `keepPaths` : seul le bloc est remplacé, par vos chemins, variables et alias ; sinon .zshrc est vidé.
    public func reset(keepPaths: Bool, removeOhMyZsh: Bool) throws {
        let current = keepPaths ? try zshrcText() : ""
        _ = try backup("reset")
        var lines = ["# Terminal d'origine, remis par mZSH."]
        if keepPaths, let c = load() {
            // Une entrée vide dans le PATH désignerait le dossier courant : elle est écartée.
            let dirs = c.paths.filter { $0.on && !$0.value.isEmpty }.map(\.value)
            let variables = c.variables.filter { $0.on && Generator.identifier($0.name) }
            func exports(_ list: [Entry]) -> [String] { list.map { "export \($0.name)=\(Generator.expandable($0.value))" } }
            lines += exports(variables.filter { !Generator.readsPath($0.value) })
            if !dirs.isEmpty { lines.append("export PATH=\"\(dirs.joined(separator: ":")):$PATH\"") }
            lines += exports(variables.filter { Generator.readsPath($0.value) })
            lines += c.secrets.filter(Generator.identifier).map { "export \($0)=\"$(/usr/bin/security find-generic-password -s \(Generator.quote(keychain)) -a \($0) -w 2>/dev/null)\"" }
            lines += c.aliases.filter { $0.on && Generator.aliasName($0.name) }.map { "alias \($0.name)=\(Generator.quote($0.value))" }
        }
        try paths.zshrc.write(keepPaths ? Importer.replaceBlock(current, with: lines) : lines.joined(separator: "\n") + "\n")
        try? fm.removeItem(at: paths.iTermProfile)
        try discard(paths.dir)
        if removeOhMyZsh {
            try discard(paths.ohMyZsh)
            try discard(paths.p10k)
        }
    }

    public func discard(_ url: URL) throws {
        guard url.exists else { return }
        if paths.sandbox {
            try fm.createDirectory(at: paths.trash, withIntermediateDirectories: true)
            try fm.moveItem(at: url, to: paths.trash.appendingPathComponent("\(url.lastPathComponent) \(UUID().uuidString.prefix(6))"))
        } else {
            try fm.trashItem(at: url, resultingItemURL: nil)
        }
    }
}
