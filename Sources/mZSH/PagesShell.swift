// Alias, chemins et variables, options, sauvegardes, réglages, feuilles.
import AppKit
import SwiftUI
import mZSHCore

@MainActor
struct AliasPage: View {
    @ObservedObject var model: AppModel
    @State private var selected: UUID?

    var body: some View {
        Columns {
            Card(title: T("Mes alias"), note: "\(model.draft.aliases.count)") {
                ForEach($model.draft.aliases) { $a in
                    Row(label: a.name.isEmpty ? "…" : a.name, mono: true, selected: a.id == selected) {
                        Text(a.value).tx(12, mono: true).foregroundStyle(Socle.C.textMuted).lineLimit(1)
                        Switch(on: $a.on, label: a.name)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { selected = a.id }
                }
                Btn(T("Nouvel alias")) {
                    let e = Entry("", "")
                    model.draft.aliases.append(e)
                    selected = e.id
                }
                .padding(.top, 8)
            }
            if let i = model.draft.aliases.firstIndex(where: { $0.id == selected }) ?? model.draft.aliases.indices.first {
                let a = model.draft.aliases[i]
                Card(title: String(format: T("Alias « %@ »"), a.name)) {
                    Row(label: T("Raccourci", or: ["Shortcut", "Atajo", "Scorciatoia"])) { Field(prompt: "gs", text: $model.draft.aliases[i].name, mono: true).frame(width: 220) }
                    Row(label: T("Commande")) { Field(prompt: "git status", text: $model.draft.aliases[i].value, mono: true).frame(width: 220) }
                    Row(label: T("Actif")) { Switch(on: $model.draft.aliases[i].on, label: T("Actif")) }
                    if a.name.contains(" ") { Text(T("Un raccourci ne contient pas d'espace : il sera ignoré.")).tx(12).foregroundStyle(Socle.C.warning).padding(.top, 6) }
                    Btn(T("Supprimer")) {
                        model.draft.aliases.removeAll { $0.id == a.id }
                        selected = nil
                    }
                    .frame(maxWidth: .infinity).padding(.top, 10)
                }
            }
        }
    }
}

@MainActor
struct PathsPage: View {
    @ObservedObject var model: AppModel

    private func exists(_ p: String) -> Bool {
        let full = p.replacingOccurrences(of: "$HOME", with: model.paths.home.path)
        return FileManager.default.fileExists(atPath: (full as NSString).expandingTildeInPath)
    }

    var body: some View {
        Columns {
            Card(title: "PATH", note: T("Le premier a la priorité")) {
                ForEach($model.draft.paths) { $e in
                    HStack(spacing: 6) {
                        Field(prompt: "/opt/bin", text: $e.value, mono: true)
                        Image(systemName: exists(e.value) ? "checkmark.circle" : "exclamationmark.triangle").font(.system(size: 15))
                            .foregroundStyle(exists(e.value) ? Socle.C.success : Socle.C.warning)
                        Grip().draggable(e.id.uuidString)
                        IconButton(symbol: "xmark", label: T("Supprimer")) { model.draft.paths.removeAll { $0.id == e.id } }
                        Switch(on: $e.on, label: e.value)
                    }
                    .padding(.vertical, 3)
                    .dropDestination(for: String.self) { items, _ in
                        reorder(&model.draft.paths, moving: items.first, to: e.id.uuidString) { $0.id.uuidString }
                    }
                }
                Btn(T("Ajouter un dossier…")) {
                    let panel = NSOpenPanel()
                    panel.canChooseDirectories = true
                    panel.canChooseFiles = false
                    panel.showsHiddenFiles = true
                    guard let w = model.window else { return }
                    panel.beginSheetModal(for: w) { if $0 == .OK, let u = panel.url { model.draft.paths.insert(Entry("", u.path), at: 0) } }
                }
                .padding(.top, 8)
            }
            VStack(spacing: 12) {
                Card(title: T("Variables"), stretch: false) {
                    ForEach($model.draft.variables) { $v in
                        HStack(spacing: 6) {
                            Field(prompt: "NOM", text: $v.name, mono: true).frame(width: 140)
                            Field(prompt: T("valeur"), text: $v.value, mono: true)
                            IconButton(symbol: "xmark", label: T("Supprimer")) { model.draft.variables.removeAll { $0.id == v.id } }
                            Switch(on: $v.on, label: v.name)
                        }
                        .padding(.vertical, 3)
                    }
                    Btn(T("Ajouter une variable")) { model.draft.variables.append(Entry("", "")) }.padding(.top, 8)
                }
                Card(title: T("Clés secrètes"), note: T("Rangées dans le Trousseau")) {
                    ForEach(model.draft.secrets, id: \.self) { name in
                        Row(label: name, mono: true) {
                            Muted("••••••••")
                            Btn(T("Modifier")) { model.sheet = .secret(name) }.disabled(!model.installed)
                            IconButton(symbol: "xmark", label: T("Supprimer")) { model.draft.secrets.removeAll { $0 == name } }
                        }
                    }
                    Btn(T("Ajouter une clé…")) {
                        model.sheet = .name(T("Nom de la variable (ex. API_KEY)")) { name in
                            DispatchQueue.main.async { model.sheet = .secret(name) }
                        }
                    }
                    .padding(.top, 8)
                }
            }
        }
    }
}

@MainActor
struct OptionsPage: View {
    @ObservedObject var model: AppModel

    private func text(_ o: ShellOption) -> (String, String) {
        switch o {
        case .caseSensitive: (T("Respecter la casse"), T("La complétion distingue majuscules et minuscules"))
        case .hyphenInsensitive: (T("Confondre - et _"), T("Dans la complétion"))
        case .correction: (T("Corriger les commandes"), T("zsh propose la bonne orthographe"))
        case .waitingDots: (T("Points d'attente"), T("Pendant une complétion longue"))
        case .noAutoTitle: (T("Ne pas renommer l'onglet"), T("Le titre reste celui du terminal"))
        case .noLsColors: (T("ls sans couleurs"), "")
        case .noMagic: (T("Coller sans transformation"), T("Les liens collés restent tels quels"))
        case .fastUntracked: (T("Dépôts git rapides"), T("Ignore les fichiers non suivis dans l'invite"))
        }
    }

    var body: some View {
        Columns {
            Card(title: T("Comportement")) {
                ForEach(ShellOption.allCases, id: \.self) { o in
                    let (label, help) = text(o)
                    Row(label: label, help: help) { Switch(on: membership($model.draft.options, o.rawValue), label: label) }
                }
            }
            Card(title: T("Historique")) {
                Row(label: T("Date des commandes"), help: T("Affichée par la commande history")) {
                    Segmented(value: $model.draft.histStamps, options: [("", T("Défaut")), ("dd.mm.yyyy", "31.12.2026"), ("yyyy-mm-dd", "2026-12-31")])
                }
            }
        }
    }
}

@MainActor
struct BackupsPage: View {
    @ObservedObject var model: AppModel

    private func name(_ label: String) -> String {
        switch label {
        case "origin": T("Avant le passage à mZSH")
        case "apply": T("Avant une application")
        case "restore": T("Avant une restauration")
        case "reset": T("Avant le retour au Terminal d'origine")
        default: T("Sauvegarde manuelle")
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            Columns {
                if model.installed {
                    action(T("Lignes ajoutées par d'autres programmes"),
                           model.foreign == 0 ? T("Aucune nouvelle ligne dans .zshrc") : String(format: T("Réglages à reprendre dans .zshrc : %d"), model.foreign),
                           T("Quand un installateur en ajoute, mZSH propose de la reprendre.")) {
                        Btn(T("Reprendre"), primary: true) { model.adopt() }.disabled(model.foreign == 0)
                    }
                } else {
                    action("mZSH", T("mZSH n'est pas encore installé"), T("Rien n'est modifié avant votre accord.")) {
                        Btn(T("Installer mZSH…"), primary: true) { model.openInstall() }
                    }
                }
                action(T("Tout désinstaller"), T("Repartir d'un Terminal d'origine"), T("Retire mZSH, son profil iTerm et, au choix, Oh My Zsh. Tout reste récupérable.")) {
                    Btn(T("Désinstaller…")) { model.sheet = .reset }
                }
            }
            .environment(\.cardStretch, true)
            .fixedSize(horizontal: false, vertical: true)
            Card(title: T("Historique"), note: "\(model.backups.count)", scroll: true) {
                ForEach(model.backups) { b in
                    Row(label: name(b.label), help: b.date.formatted(.dateTime.day().month(.wide).hour().minute().locale(L.locale)) + (b.detail.isEmpty ? "" : " · \(b.detail)")) {
                        Btn(T("Voir")) { NSWorkspace.shared.open(model.paths.backups.appendingPathComponent(b.id)) }
                        Btn(T("Restaurer")) { model.restore(b) }
                    }
                }
                if model.backups.isEmpty { Muted(T("Aucune sauvegarde pour l'instant."), size: 13).padding(.vertical, 8) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func action<B: View>(_ title: String, _ lead: String, _ help: String, @ViewBuilder button: @escaping () -> B) -> some View {
        Card(title: title) {
            Text(branded: lead).tx(13).foregroundStyle(Socle.C.textStrong).padding(.top, 4)
            Muted(help).fixedSize(horizontal: false, vertical: true).padding(.top, 2)
            Spacer(minLength: 12)
            button().frame(maxWidth: .infinity)
        }
    }
}

@MainActor
struct SettingsPage: View {
    @ObservedObject var model: AppModel
    @AppStorage("readable") private var readable = false
    @AppStorage("textScale") private var textScale = 1.0
    @AppStorage("updCheck") private var updCheck = true
    @AppStorage("updAuto") private var updAuto = false

    var body: some View {
        // La dernière carte prend la place restante ; la page défile si le texte est agrandi.
        GeometryReader { area in
            ScrollView {
                VStack(spacing: 12) {
                    columns
                    about
                }
                .frame(minHeight: area.size.height, alignment: .top)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private var about: some View {
        VStack(spacing: 8) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 96, height: 96)
            Text(branded: "mZSH").tx(20, .bold).foregroundStyle(Socle.C.textStrong)
            Muted(T("Réglez zsh et iTerm sans toucher à un fichier."), size: 13)
            Muted("DESKTOP MAC TOOLKIT")
            HStack(spacing: 8) {
                Btn(T("À propos de mZSH")) { About.show() }
                Btn("♥ " + T("Soutenir le projet")) { NSWorkspace.shared.open(URL(string: "https://github.com/sponsors/starbudweiser")!) }
            }
            .padding(.top, 8)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Socle.C.surface, in: RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Socle.C.border))
    }

    private var columns: some View {
        Columns {
            Card(title: T("Apparence et langue")) {
                Row(label: T("Thème de l'appli")) {
                    Segmented(value: $model.appearance, options: [("dark", T("Sombre")), ("light", T("Sable")), ("auto", "Auto")])
                }
                Row(label: T("Langue")) {
                    Menu(L.names[model.language] ?? T("Système")) {
                        Button(T("Système")) { model.language = "" }
                        ForEach(["fr", "en", "es", "it"], id: \.self) { code in Button(L.names[code]!) { model.language = code } }
                    }
                    .fixedSize()
                }
                Row(label: T("Taille de l'interface"), help: "⌥ + / ⌥ − / ⌥ 0") {
                    Segmented(value: Binding(get: { model.zoom }, set: { (NSApp.delegate as? AppDelegate)?.setZoom($0) }),
                              options: InterfaceZoom.levels.map { ($0, "\(Int($0 * 100))") })
                }
                Row(label: T("Police très lisible")) { Switch(on: $readable, label: T("Police très lisible")) }
                Row(label: T("Taille du texte")) { Segmented(value: $textScale, options: [1.0, 1.15, 1.3, 1.5].map { ($0, "\(Int($0 * 100))") }) }
            }
            VStack(spacing: 12) {
                Card(title: T("Mises à jour"), stretch: false) {
                    Row(label: T("Rechercher chaque jour")) { Switch(on: $updCheck, label: T("Rechercher chaque jour")) }
                    Row(label: T("Installer automatiquement")) { Switch(on: $updAuto, label: T("Installer automatiquement")) }
                    Row(label: "Version \(UpdateEngine.shared.currentVersion)") { Btn(T("Rechercher")) { UpdateEngine.shared.checkNow() } }
                }
                Card(title: T("Catalogue")) {
                    Row(label: String(format: T("%d thèmes, %d extensions"), model.themes.count, model.plugins.count), help: T("Oh My Zsh, licence MIT")) {
                        Btn(T("Mettre à jour")) { model.updateCatalog() }
                    }
                    Row(label: T("Vos ajouts"), help: "~/.config/mzsh/perso") {
                        Btn(T("Ouvrir")) { NSWorkspace.shared.open(model.paths.perso) }.disabled(!model.paths.perso.exists)
                    }
                }
            }
        }
        .environment(\.cardStretch, true)
        .fixedSize(horizontal: false, vertical: true)
    }
}

@MainActor
struct SheetView: View {
    @ObservedObject var model: AppModel
    let sheet: Sheet
    @State private var text = ""
    @State private var moveSecrets = true
    @State private var keepPaths = true
    @State private var removeOMZ = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) { content }
            .padding(24)
            .frame(width: width)
            .background(Socle.C.surface, in: RoundedRectangle(cornerRadius: 8))
            .onAppear { if case .edit(let url) = sheet { text = url.text ?? "" } }
    }

    private var width: CGFloat { if case .edit = sheet { 760 } else { 640 } }

    private func title(_ t: String) -> some View { Text(branded: t).tx(20, .bold).foregroundStyle(Socle.C.textStrong) }

    private func buttons(_ ok: String, enabled: Bool = true, _ action: @escaping () -> Void) -> some View {
        HStack(spacing: 8) {
            Btn(sheet.id == "install" ? T("Plus tard") : T("Annuler", or: ["Cancel", "Cancelar", "Annulla"])) { model.sheet = nil }.keyboardShortcut(.cancelAction)
            Btn(ok, primary: true, action: action).disabled(!enabled)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder private var content: some View {
        switch sheet {
        case .install:
            let f = model.found
            title(T("Passer à mZSH"))
            Muted(T("Voici ce qui a été trouvé sur ce Mac. Rien n'est modifié avant votre accord."), size: 13)
            Card(title: T("Votre configuration")) {
                Row(label: T("Thème et extensions"), help: "\(model.applied.theme) · \(f.config.plugins.joined(separator: ", "))") { ok }
                Row(label: T("Alias et chemins"), help: [count(f.config.aliases.count, "1 alias", "%d alias"), count(f.config.paths.count, "1 chemin", "%d chemins"), count(f.config.variables.count, "1 variable", "%d variables")].joined(separator: ", ")) { ok }
                if !f.secrets.isEmpty {
                    Row(label: T("Clés d'API en clair"), help: f.secrets.keys.sorted().joined(separator: ", ")) {
                        Muted(T("Placer dans le Trousseau"))
                        Switch(on: $moveSecrets, label: T("Placer dans le Trousseau"))
                    }
                }
                if f.otherLines > 0 {
                    Row(label: T("Autres lignes"), help: count(f.otherLines, "1 ligne gardée telle quelle dans .zshrc", "%d lignes gardées telles quelles dans .zshrc")) { ok }
                }
            }
            Muted(T("Vos fichiers .zshrc et .p10k.zsh sont copiés dans les sauvegardes. Le dossier Oh My Zsh reste en place. Sans lui, le catalogue est téléchargé depuis GitHub."), size: 13)
                .fixedSize(horizontal: false, vertical: true)
            buttons(T("Sauvegarder et passer à mZSH")) { model.install(moveSecrets: moveSecrets) }
        case .reset:
            title(T("Repartir d'un Terminal d'origine"))
            Muted(T("Une sauvegarde est faite d'abord. Les dossiers retirés vont à la Corbeille."), size: 13)
            Card(title: T("Au choix")) {
                Row(label: T("Garder mes chemins, variables et alias"), help: T("Sinon .zshrc est vidé")) { Switch(on: $keepPaths, label: T("Garder mes chemins, variables et alias")) }
                Row(label: T("Retirer aussi Oh My Zsh"), help: "~/.oh-my-zsh, ~/.p10k.zsh") { Switch(on: $removeOMZ, label: T("Retirer aussi Oh My Zsh")) }
            }
            buttons(T("Désinstaller")) { model.reset(keepPaths: keepPaths, removeOMZ: removeOMZ) }
        case .name(let label, let use):
            title(label)
            Field(prompt: label, text: $text, mono: true)
            buttons(T("Valider"), enabled: !text.isEmpty) { model.sheet = nil; use(text.trimmingCharacters(in: .whitespaces)) }
        case .secret(let name):
            title(name)
            SecureField(T("valeur"), text: $text).textFieldStyle(.plain).padding(.horizontal, 12).frame(minHeight: 32).background(Socle.C.bgSunken)
            Muted(T("La valeur va dans le Trousseau, jamais dans un fichier."), size: 13)
            buttons(T("Enregistrer"), enabled: !text.isEmpty) {
                model.sheet = nil
                guard name.range(of: "^[A-Za-z_][A-Za-z0-9_]*$", options: .regularExpression) != nil else { return }
                model.attempt { try model.store.setSecret(name, text) }
                if !model.draft.secrets.contains(name) { model.draft.secrets.append(name) }
                model.previewToken += 1
            }
        case .edit(let url):
            title(url.lastPathComponent)
            TextEditor(text: $text).font(.system(size: 12, design: .monospaced)).scrollContentBackground(.hidden)
                .padding(8).background(Socle.C.bgSunken).frame(height: 420).autocorrectionDisabled()
            buttons(T("Enregistrer")) {
                model.attempt { try url.write(text) }
                model.sheet = nil
                model.previewToken += 1
            }
        }
    }

    private var ok: some View { Text(T("repris")).tx(12).foregroundStyle(Socle.C.success) }
}

/// Déplace l'élément glissé à la place de la cible.
func reorder<E>(_ list: inout [E], moving: String?, to target: String, id: (E) -> String) -> Bool {
    guard let moving, let from = list.firstIndex(where: { id($0) == moving }),
          let to = list.firstIndex(where: { id($0) == target }), from != to else { return false }
    list.insert(list.remove(at: from), at: to)
    return true
}
