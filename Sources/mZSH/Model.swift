import AppKit
import SwiftUI
import mZSHCore

enum Page: String, CaseIterable { case themes, prompt, look, plugins, alias, paths, options, backups, settings
    var hasPreview: Bool { self != .backups && self != .settings }
}

enum Sheet: Identifiable { case install, reset, name(String, (String) -> Void), edit(URL), secret(String)
    var id: String {
        switch self {
        case .install: "install"
        case .reset: "reset"
        case .name(let t, _): "name-\(t)"
        case .edit(let u): u.path
        case .secret(let n): "secret-\(n)"
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    let paths = Paths()
    lazy var store = Store(paths: paths)
    lazy var catalog = Catalog(paths: paths)
    weak var window: NSWindow?
    let thumbnails = Thumbnails()
    var detached: NSWindow?

    @Published var page = Page.themes
    @Published var sheet: Sheet?
    @Published var draft = Config() { didSet { if draft != oldValue { schedulePreview() } } }
    @Published var applied = Config()
    @Published var installed = false
    @Published var themes: [Module] = []
    @Published var plugins: [Module] = []
    @Published var backups: [Backup] = []
    @Published var found = ImportResult()
    @Published var busy: String?
    @Published var failure: String?
    @Published var scene = ShellPreview.Scene.git { didSet { previewToken += 1 } }
    @Published var previewToken = 0
    @Published var appearance = UserDefaults.standard.string(forKey: "appearance") ?? "dark" {
        didSet { UserDefaults.standard.set(appearance, forKey: "appearance"); applyAppearance() }
    }
    @Published var zoom = UserDefaults.standard.object(forKey: "zoom") as? Double ?? 1 {
        didSet { UserDefaults.standard.set(zoom, forKey: "zoom") }
    }
    @Published var language = UserDefaults.standard.string(forKey: "language") ?? "" {
        didSet { UserDefaults.standard.set(language, forKey: "language") }
    }

    /// Chemin réel (/private/var…) : sinon l'invite affiche le chemin entier au lieu de ~.
    lazy var previewDir: URL = {
        let temp = FileManager.default.temporaryDirectory.path
        let real = realpath(temp, nil).map { p in defer { free(p) }; return String(cString: p) } ?? temp
        return URL(fileURLWithPath: real).appendingPathComponent("mzsh-apercu-\(ProcessInfo.processInfo.processIdentifier)")
    }()
    private var pending: DispatchWorkItem?
    var dirty: Bool { draft != applied || !installed }

    func applyAppearance() { Socle.apply(appearance == "light" ? .light : appearance == "auto" ? .system : .dark) }
    func cleanUp() { try? FileManager.default.removeItem(at: previewDir) }

    func load() {
        installed = store.installed
        if installed, let c = store.load() {
            applied = c
        } else {
            found = store.scan()
            applied = found.config
            if applied.theme.hasSuffix("powerlevel10k") { applied.theme = "powerlevel10k" }
            if applied.theme.isEmpty { applied.theme = "mzsh" }
        }
        draft = applied
        refresh()
        previewToken += 1
        if !installed { sheet = .install }
        measure()
    }

    func refresh() {
        themes = catalog.themes()
        plugins = catalog.plugins()
        backups = store.backups()
    }

    private func schedulePreview() {
        pending?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.previewToken += 1 }
        pending = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: item)
    }

    /// Travail long (téléchargement, copie) hors du fil principal.
    func work(_ label: String, _ job: @escaping @Sendable () throws -> Void, then: @escaping @MainActor () -> Void = {}) {
        guard busy == nil else { return }
        busy = label
        Task.detached {
            let error: String?
            do { try job(); error = nil } catch let e { error = e.localizedDescription }
            await MainActor.run {
                self.busy = nil
                self.failure = error.map(T)
                self.refresh()
                if error == nil { then() }
                self.previewToken += 1
            }
        }
    }

    func attempt(_ job: () throws -> Void) {
        do { try job(); failure = nil } catch { failure = T(error.localizedDescription) }
        refresh()
    }

    func apply() {
        guard installed else { openInstall(); return }
        attempt {
            try store.apply(draft, detail: draft.theme)
            applied = draft
        }
        measure()
    }

    func cancel() { draft = applied }

    var foreign: Int {
        let f = store.added()
        return f.config.aliases.count + f.config.paths.count + f.config.variables.count + f.secrets.count
    }

    func adopt() {
        attempt { applied = try store.adopt(applied); draft = applied }
    }

    /// Temps d'ouverture d'un onglet avec la configuration appliquée.
    @Published var startup: Double?
    func measure() {
        guard installed else { startup = nil; return }
        let file = paths.initFile.path
        Task.detached {
            let start = Date()
            guard (try? run("/bin/zsh", ["-f", "-i", "-c", "source \(Generator.quote(file))"])) != nil else { return }
            let seconds = Date().timeIntervalSince(start)
            await MainActor.run { self.startup = seconds }
        }
    }

    func detach() {
        if detached == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 460),
                             styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
            w.title = T("Aperçu en direct")
            w.isReleasedWhenClosed = false
            w.contentView = NSHostingView(rootView: TerminalPreview(model: self))
            w.center()
            detached = w
        }
        detached?.makeKeyAndOrderFront(nil)
        previewToken += 1
    }

    func openInstall() {
        found = store.scan()
        sheet = .install
    }

    func install(moveSecrets: Bool) {
        var f = found
        f.config = draft
        if !f.secrets.isEmpty { f.config.secrets = found.config.secrets }
        let store = store, catalog = catalog
        let wanted = draft.plugins + [draft.theme]
        sheet = nil
        work(T("Installation…"), {
            try store.install(f, moveSecrets: moveSecrets)
            if !catalog.present { try catalog.installCatalog() }
            for name in wanted where Catalog.addons.contains(where: { $0.name == name }) { try catalog.install(name) }
        }, then: { self.load() })
    }

    func reset(keepPaths: Bool, removeOMZ: Bool) {
        sheet = nil
        attempt { try store.reset(keepPaths: keepPaths, removeOhMyZsh: removeOMZ) }
        installed = false
        found = store.scan()
        applied = found.config
        applied.theme = "mzsh"
        draft = applied
        refresh()
    }

    func restore(_ b: Backup) {
        attempt { try store.restore(b) }
        installed = store.installed
        applied = store.load() ?? store.scan().config
        if applied.theme.hasSuffix("powerlevel10k") { applied.theme = "powerlevel10k" }
        if applied.theme.isEmpty { applied.theme = "mzsh" }
        draft = applied
    }

    func select(theme: Module) {
        if theme.installed { draft.theme = theme.name; return }
        let catalog = catalog, name = theme.name
        work(T("Téléchargement…"), { try catalog.install(name) }, then: { self.draft.theme = name })
    }

    func toggle(plugin: Module) {
        if draft.plugins.contains(plugin.name) { draft.plugins.removeAll { $0 == plugin.name }; return }
        if plugin.installed { draft.plugins.append(plugin.name); return }
        let catalog = catalog, name = plugin.name
        work(T("Téléchargement…"), { try catalog.install(name) }, then: { self.draft.plugins.append(name) })
    }

    func updateCatalog() {
        let catalog = catalog
        work(T("Mise à jour du catalogue…"), { try catalog.updateAll() })
    }

    func chooseFile(_ types: [String], _ use: @escaping (URL) -> Void) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.message = types.joined(separator: " ")
        if let window { panel.beginSheetModal(for: window) { if $0 == .OK, let u = panel.url { use(u) } } }
    }

    func tryInITerm() {
        attempt {
            let p = try ShellPreview.prepare(draft, paths: paths, dir: previewDir.appendingPathComponent("iterm"), scene: scene)
            try ITerm.apply(draft.look, paths: paths)
            let script = previewDir.appendingPathComponent("essai.command")
            let env = p.env.map { Generator.quote($0) }.joined(separator: " ")
            try script.write("#!/bin/zsh\ncd \(Generator.quote(p.cwd.path))\nclear\nexec /usr/bin/env -i \(env) /bin/zsh -i\n")
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: script.path)
            let iterm = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.googlecode.iterm2")
            let terminal = URL(fileURLWithPath: "/System/Applications/Utilities/Terminal.app")
            NSWorkspace.shared.open([script], withApplicationAt: iterm ?? terminal, configuration: NSWorkspace.OpenConfiguration())
        }
    }
}
