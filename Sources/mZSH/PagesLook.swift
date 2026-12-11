// Thèmes, invite, apparence du terminal, extensions.
import AppKit
import SwiftUI
import mZSHCore

private func originName(_ o: Origin) -> String {
    switch o {
    case .mzsh: "mZSH"
    case .perso: T("Perso")
    case .addon: T("Complément")
    case .omz: "Oh My Zsh"
    }
}

@MainActor
struct ThemesPage: View {
    @ObservedObject var model: AppModel
    @State private var search = ""
    @State private var filter = "all"

    private var list: [Module] {
        model.themes.filter { m in
            (search.isEmpty || m.name.localizedCaseInsensitiveContains(search))
                && (filter == "all" || filter == m.origin.rawValue || (filter == "fav" && model.draft.favorites.contains(m.name)))
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Field(prompt: T("Rechercher un thème"), text: $search).frame(width: 220)
                Segmented(value: $filter, options: [("all", T("Tous")), ("omz", "Oh My Zsh"), ("perso", T("Perso")), ("addon", T("Compléments")), ("fav", "★")])
                Spacer()
                Btn(T("Mettre à jour le catalogue")) { model.updateCatalog() }
            }
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach(list) { ThemeCard(model: model, thumbnails: model.thumbnails, module: $0) }
                }
                if !model.themes.contains(where: { $0.origin == .omz }) {
                    VStack(spacing: 10) {
                        Muted(T("Le catalogue Oh My Zsh n'est pas encore téléchargé."), size: 13)
                        Btn(T("Télécharger le catalogue"), primary: true) { model.updateCatalog() }
                    }
                    .padding(24)
                }
            }
        }
    }
}

@MainActor
private struct ThemeCard: View {
    @ObservedObject var model: AppModel
    @ObservedObject var thumbnails: Thumbnails
    let module: Module
    @State private var hover = false

    var body: some View {
        let selected = model.draft.theme == module.name
        let favorite = model.draft.favorites.contains(module.name)
        VStack(spacing: 0) {
        ThumbnailView(raw: thumbnails.raw[module.name] ?? "", scheme: model.draft.look.scheme)
            .overlay { if module.name == "powerlevel10k" { Text("Powerlevel10k").tx(12, mono: true).foregroundStyle(.gray) } }
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(module.name == "mzsh" ? "mZSH" : module.name).tx(13, .semibold).foregroundStyle(Socle.C.textStrong).lineLimit(1)
                Muted(module.installed ? originName(module.origin) : T("À télécharger"), size: 11)
            }
            Spacer(minLength: 4)
            Button { membership($model.draft.favorites, module.name).wrappedValue.toggle() } label: {
                Text(favorite ? "★" : "☆").tx(14).foregroundStyle(favorite ? Socle.C.warning : Socle.C.textMuted).frame(width: 24, height: 28)
            }
            .buttonStyle(.plain).accessibilityLabel(T("Favori"))
        }
        .padding(.leading, 10).padding(.trailing, 4).frame(minHeight: 46)
        }
        .background(selected ? Socle.C.surfaceSelected : hover ? Socle.C.surfaceHover : Socle.C.surface)
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .onAppear { if module.installed { thumbnails.request(module.name, config: model.applied, paths: model.paths, dir: model.previewDir) } }
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(selected ? Socle.C.accentText : Socle.C.border))
        .contentShape(Rectangle())
        .onTapGesture { model.select(theme: module) }
        .onHover { hover = $0 }
        .accessibilityAddTraits(.isButton)
        .contextMenu {
            if let file = module.file {
                Button(T("Dupliquer pour le modifier…")) {
                    model.sheet = .name(T("Nom de votre thème")) { name in
                        model.attempt {
                            let copy = try model.catalog.duplicateTheme(module, as: name)
                            model.draft.theme = name
                            DispatchQueue.main.async { model.sheet = .edit(copy) }
                        }
                    }
                }
                if module.origin == .perso { Button(T("Modifier…")) { model.sheet = .edit(file) } }
                Button(T("Afficher dans le Finder")) { NSWorkspace.shared.activateFileViewerSelecting([file]) }
            }
        }
    }
}

@MainActor private func ansiColor(_ model: AppModel, _ i: Int) -> Color {
    let c = mZSHCore.ColorScheme.rgb(model.draft.look.scheme.ansi[i])
    return Color(red: c.0, green: c.1, blue: c.2)
}

private func blockName(_ k: Block.Kind) -> String {
    switch k {
    case .dir: T("Dossier")
    case .git: "Git"
    case .time: T("Heure")
    case .python: "Python"
    case .duration: T("Durée")
    case .error: T("Erreur")
    case .host: T("Machine")
    }
}

@MainActor
struct PromptPage: View {
    @ObservedObject var model: AppModel
    @State private var selected = Block.Kind.dir

    var body: some View {
        if model.draft.theme != "mzsh" {
            VStack(spacing: 12) {
                Text(String(format: T("Le thème « %@ » dessine sa propre invite."), model.draft.theme)).tx(14, .semibold)
                Muted(T("Ses couleurs viennent du jeu de couleurs du terminal. Pour composer bloc par bloc, passez au thème mZSH."), size: 13)
                    .multilineTextAlignment(.center)
                Btn(T("Passer au thème mZSH"), primary: true) { model.draft.theme = "mzsh" }
            }
            .padding(24).frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Socle.C.surface, in: RoundedRectangle(cornerRadius: 4))
        } else {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Muted(T("Style"))
                    Segmented(value: $model.draft.prompt.style, options: [(.pills, T("Pastilles")), (.power, "Powerline"), (.plain, T("Sobre"))])
                    Spacer()
                    Muted(T("Sur deux lignes"))
                    Switch(on: $model.draft.prompt.twoLines, label: T("Sur deux lignes"))
                }
                HStack(alignment: .top, spacing: 12) {
                    Card(title: T("Blocs"), note: T("Glissez pour changer l'ordre"), scroll: true) {
                        ForEach($model.draft.prompt.blocks) { $b in
                            Row(label: blockName(b.kind), selected: b.kind == selected) {
                                Text("⋮⋮").tx(12).foregroundStyle(Socle.C.textMuted).accessibilityHidden(true)
                                Switch(on: $b.on, label: blockName(b.kind))
                            }
                            .contentShape(Rectangle())
                            .onTapGesture { selected = b.kind }
                            .draggable(b.kind.rawValue)
                            .dropDestination(for: String.self) { items, _ in
                                reorder(&model.draft.prompt.blocks, moving: items.first, to: b.id) { $0.id }
                            }
                        }
                    }
                    if let i = model.draft.prompt.blocks.firstIndex(where: { $0.kind == selected }) { inspector(i) }
                }
            }
        }
    }

    private func inspector(_ i: Int) -> some View {
        Card(title: String(format: T("Bloc « %@ »"), blockName(selected))) {
            Row(label: T("Couleur")) {
                HStack(spacing: 6) {
                    ForEach(1..<7, id: \.self) { c in
                        Button { model.draft.prompt.blocks[i].color = c } label: {
                            RoundedRectangle(cornerRadius: 4).fill(ansiColor(model, c)).frame(width: 20, height: 20)
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(model.draft.prompt.blocks[i].color == c ? Socle.C.accentText : .clear, lineWidth: 2).padding(-3))
                        }
                        .buttonStyle(.plain).accessibilityLabel("\(T("Couleur")) \(c)")
                    }
                }
            }
            if selected == .dir {
                Row(label: T("Chemin")) {
                    Segmented(value: $model.draft.prompt.path, options: [(.full, T("Complet")), (.short, T("Raccourci")), (.last, T("Dossier seul"))])
                }
            }
            Row(label: T("Pictogrammes"), help: T("Sur tous les blocs")) { Switch(on: $model.draft.prompt.icons, label: T("Pictogrammes")) }
            Row(label: T("Texte en gras")) { Switch(on: $model.draft.prompt.blocks[i].bold, label: T("Texte en gras")) }
            Row(label: T("Position")) {
                Segmented(value: $model.draft.prompt.blocks[i].right, options: [(false, T("À gauche")), (true, T("À droite"))])
            }
        }
    }
}

@MainActor
struct LookPage: View {
    @ObservedObject var model: AppModel

    private var fonts: [String] {
        let manager = NSFontManager.shared
        return manager.availableFontFamilies.filter { f in
            f.hasPrefix("MesloLGS") || NSFont(name: f, size: 12)?.isFixedPitch == true
        }
    }

    var body: some View {
        let schemes = mZSHCore.ColorScheme.builtIn + (mZSHCore.ColorScheme.builtIn.contains(model.draft.look.scheme) ? [] : [model.draft.look.scheme])
        HStack(alignment: .top, spacing: 12) {
            Card(title: T("Jeu de couleurs"), scroll: true) {
                ForEach(schemes, id: \.name) { s in
                    Button { model.draft.look.scheme = s } label: {
                        Row(label: s.name, selected: model.draft.look.scheme == s) {
                            HStack(spacing: 2) {
                                ForEach(Array(([s.background] + s.ansi[1..<7]).enumerated()), id: \.offset) { _, hex in
                                    let c = mZSHCore.ColorScheme.rgb(hex)
                                    Rectangle().fill(Color(red: c.0, green: c.1, blue: c.2)).frame(width: 12, height: 18)
                                }
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                Btn(T("Importer un .itermcolors…")) {
                    model.chooseFile([".itermcolors"]) { url in model.attempt { model.draft.look.scheme = try mZSHCore.ColorScheme.importFile(url) } }
                }
                .padding(.top, 8)
            }
            Card(title: T("Texte et fenêtre"), scroll: true) {
                Row(label: T("Police")) {
                    Menu(model.draft.look.font) {
                        ForEach(fonts, id: \.self) { f in Button(f) { model.draft.look.font = f } }
                    }
                    .fixedSize()
                }
                Row(label: T("Taille")) { Segmented(value: $model.draft.look.size, options: [11, 12, 13, 14, 16].map { ($0, "\($0)") }) }
                Row(label: T("Curseur")) {
                    Segmented(value: $model.draft.look.cursor, options: [(.block, T("Bloc")), (.bar, T("Barre")), (.underline, T("Souligné"))])
                }
                Row(label: T("Opacité"), help: T("La transparence se juge dans iTerm")) {
                    Segmented(value: $model.draft.look.opacity, options: [(100, "100 %"), (92, "92 %"), (85, "85 %")])
                }
                Row(label: T("Écrire le profil iTerm")) { Switch(on: $model.draft.look.writeITerm, label: T("Écrire le profil iTerm")) }
                Row(label: T("Profil par défaut d'iTerm"), help: T("Pris en compte au prochain lancement d'iTerm")) {
                    Switch(on: $model.draft.look.iTermDefault, label: T("Profil par défaut d'iTerm"))
                }
            }
        }
    }
}

@MainActor
struct PluginsPage: View {
    @ObservedObject var model: AppModel
    @State private var search = ""
    @State private var filter = "all"

    private var list: [Module] {
        model.plugins.filter { m in
            (search.isEmpty || m.name.localizedCaseInsensitiveContains(search) || m.summary.localizedCaseInsensitiveContains(search))
                && (filter == "all" || filter == m.origin.rawValue || (filter == "on" && model.draft.plugins.contains(m.name)))
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Field(prompt: T("Rechercher une extension"), text: $search).frame(width: 220)
                Segmented(value: $filter, options: [("all", T("Toutes")), ("on", T("Actives")), ("addon", T("Compléments")), ("perso", T("Perso")), ("omz", "Oh My Zsh")])
                Spacer()
                Btn(T("Mettre à jour le catalogue")) { model.updateCatalog() }
            }
            Card(title: T("Extensions"), note: String(format: T("Actives : %d sur %d"), model.draft.plugins.count, model.plugins.count), scroll: true) {
                ForEach(list) { m in
                    Row(label: m.name, help: m.installed ? m.summary : T("Téléchargée à l'activation")) {
                        if m.origin == .perso, let dir = m.file {
                            Btn(T("Modifier…")) { model.sheet = .edit(dir.appendingPathComponent("\(m.name).plugin.zsh")) }
                        }
                        Muted(originName(m.origin), size: 11)
                        Switch(on: Binding(get: { model.draft.plugins.contains(m.name) }, set: { _ in model.toggle(plugin: m) }), label: m.name)
                    }
                    .help(m.summary)
                }
            }
        }
    }
}
