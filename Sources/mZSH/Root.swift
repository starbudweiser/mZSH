import SwiftUI
import mZSHCore

/// Applique la taille de l'interface et la langue.
@MainActor
struct Shell: View {
    @ObservedObject var model: AppModel
    var body: some View {
        ZoomedContent(zoom: model.zoom) { RootView(model: model).id(model.language + model.appearance) }
    }
}

@MainActor
struct RootView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            TitleBand(name: "mZSH")
            HStack(spacing: 0) {
                Sidebar(model: model)
                Rectangle().fill(Socle.C.border).frame(width: 1)
                VStack(alignment: .leading, spacing: 12) {
                    header
                    if let f = model.failure {
                        HStack {
                            Text(f).tx(12).foregroundStyle(Socle.C.danger).lineLimit(3).textSelection(.enabled)
                            Spacer()
                            Btn(T("Fermer")) { model.failure = nil }
                        }
                    }
                    if model.page.hasPreview { PreviewPane(model: model, fills: compact) }
                    if compact {
                        page.environment(\.cardStretch, true).fixedSize(horizontal: false, vertical: true)
                    } else if shortPage {
                        ScrollView { page.environment(\.cardStretch, true) }
                    } else {
                        page.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    }
                }
                .padding(16)
            }
        }
        .background(Socle.C.bg)
        .foregroundStyle(Socle.C.text)
        .ignoresSafeArea(.container, edges: .top)
        .overlay {
            if let sheet = model.sheet {
                ZStack {
                    Socle.C.scrim
                    SheetView(model: model, sheet: sheet)
                }
                .ignoresSafeArea()
            }
        }
    }

    @AppStorage("textScale") private var textScale = 1.0
    /// Pages de cartes courtes : l'aperçu prend la place restante.
    private var shortPage: Bool { [.prompt, .look, .alias, .paths, .options].contains(model.page) }
    /// Contenu qui tient à coup sûr ; au-delà, l'aperçu reste à sa taille et la page défile.
    private var compact: Bool {
        let d = model.draft
        let fits = switch model.page {
        case .prompt: d.theme != "powerlevel10k" || d.p10k.left.count + d.p10k.right.count <= 9
        case .alias: d.aliases.count <= 7
        case .paths: d.paths.count <= 7 && d.variables.count + d.secrets.count <= 6
        default: true
        }
        return shortPage && fits && textScale <= 1
    }

    private var header: some View {
        let (title, subtitle) = titles
        return HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title).tx(20, .bold).foregroundStyle(Socle.C.textStrong)
                Muted(model.busy ?? subtitle)
            }
            Spacer()
            if model.busy != nil { ProgressView().controlSize(.small) }
            actions
        }
        .frame(minHeight: 40)
    }

    private var titles: (String, String) {
        switch model.page {
        case .themes: (T("Thèmes"), T("Cliquez sur un thème : l'aperçu change aussitôt."))
        case .prompt: (T("Invite"), T("Composez la ligne affichée avant vos commandes."))
        case .look: (T("Apparence iTerm"), T("mZSH écrit son propre profil iTerm, sans toucher aux vôtres."))
        case .plugins: (T("Extensions"), T("Chaque extension s'essaie dans l'aperçu avant d'être appliquée."))
        case .alias: (T("Alias"), T("Vos raccourcis de commandes."))
        case .paths: (T("Chemins et variables"), T("L'ordre du PATH décide quel programme répond en premier."))
        case .options: (T("Options du shell"), T("Les réglages de comportement de zsh."))
        case .backups: (T("Sauvegardes"), T("Une copie est faite avant chaque application."))
        case .settings: (T("Réglages"), T("Apparence de mZSH, langue et mises à jour."))
        }
    }

    @ViewBuilder private var actions: some View {
        switch model.page {
        case .themes:
            Btn(T("Importer un thème…")) {
                model.chooseFile([".zsh-theme"]) { url in
                    model.attempt { model.draft.theme = try model.catalog.importTheme(url) }
                }
            }
        case .plugins:
            Btn(T("Nouvelle extension…")) {
                model.sheet = .name(T("Nom de votre extension")) { name in
                    model.attempt {
                        let file = try model.catalog.newPlugin(name)
                        if !model.draft.plugins.contains(name) { model.draft.plugins.append(name) }
                        DispatchQueue.main.async { model.sheet = .edit(file) }
                    }
                }
            }
        case .backups:
            Btn(T("Sauvegarder maintenant")) { model.attempt { try model.store.backup("manual") } }
        default: EmptyView()
        }
        if model.page.hasPreview {
            Btn(T("Annuler")) { model.cancel() }.disabled(model.draft == model.applied)
            Btn(T("Appliquer au Terminal"), primary: true) { model.apply() }.disabled(!model.dirty || model.busy != nil)
        }
    }

    @ViewBuilder private var page: some View {
        switch model.page {
        case .themes: ThemesPage(model: model)
        case .prompt: PromptPage(model: model)
        case .look: LookPage(model: model)
        case .plugins: PluginsPage(model: model)
        case .alias: AliasPage(model: model)
        case .paths: PathsPage(model: model)
        case .options: OptionsPage(model: model)
        case .backups: BackupsPage(model: model)
        case .settings: SettingsPage(model: model)
        }
    }
}

@MainActor
struct Sidebar: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            section(T("Apparence"))
            item(.themes, "paintpalette", T("Thèmes"), model.themes.count)
            item(.prompt, "chevron.right.square", T("Invite"))
            item(.look, "textformat.size", T("Apparence iTerm"))
            section(T("Shell"))
            item(.plugins, "puzzlepiece.extension", T("Extensions"), model.draft.plugins.count)
            item(.alias, "arrow.right.square", T("Alias"), model.draft.aliases.count)
            item(.paths, "folder", T("Chemins et variables"), model.draft.paths.count + model.draft.variables.count + model.draft.secrets.count)
            item(.options, "slider.horizontal.3", T("Options du shell"))
            section(T("Application"))
            item(.backups, "clock.arrow.circlepath", T("Sauvegardes"), model.backups.count)
            item(.settings, "gearshape", T("Réglages"))
            Spacer()
            Muted(model.installed ? T("Moteur mZSH actif") : T("mZSH n'est pas encore installé")).padding(.horizontal, 10)
            if let s = model.startup { Muted(String(format: T("Ouverture d'un onglet : %.2f s"), s)).padding(.horizontal, 10) }
            Color.clear.frame(height: 6)
        }
        .padding(8)
        .frame(width: 232)
        .background(Socle.C.surfaceRaised)
    }

    private func section(_ t: String) -> some View {
        Text(t).tx(11, .semibold).foregroundStyle(Socle.C.textMuted).padding(.horizontal, 8).padding(.top, 12).padding(.bottom, 4)
    }

    private func item(_ page: Page, _ glyph: String, _ title: String, _ count: Int = 0) -> some View {
        SidebarItem(glyph: glyph, title: title, count: count, selected: model.page == page) { model.page = page }
    }
}

@MainActor
private struct SidebarItem: View {
    let glyph: String
    let title: String
    let count: Int
    let selected: Bool
    let action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: glyph).font(.system(size: 17)).foregroundStyle(selected ? Socle.C.textStrong : Socle.C.textMuted).frame(width: 24)
                Text(title).tx(13, selected ? .semibold : .regular).lineLimit(2).foregroundStyle(selected ? Socle.C.textStrong : Socle.C.text)
                Spacer(minLength: 4)
                if count > 0 { Muted("\(count)", size: 11) }
            }
            .padding(.horizontal, 8).frame(minHeight: 36)
            .background(selected ? Socle.C.surfaceSelected : hover ? Socle.C.surfaceHover : .clear, in: RoundedRectangle(cornerRadius: 4))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
}

@MainActor
struct PreviewPane: View {
    @ObservedObject var model: AppModel
    var fills = false
    @State private var tall = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text(T("Aperçu en direct")).tx(12, .bold).foregroundStyle(Socle.C.textStrong)
                Muted("\(model.draft.theme) · \(model.draft.look.scheme.name) · \(T("vous pouvez taper dedans"))").lineLimit(1)
                Spacer(minLength: 4)
                Menu(label(model.scene)) {
                    ForEach(ShellPreview.Scene.allCases, id: \.self) { s in Button(label(s)) { model.scene = s } }
                }
                .menuStyle(.borderlessButton).fixedSize()
                Btn(tall ? T("Réduire") : T("Agrandir", or: ["Enlarge", "Ampliar", "Ingrandisci"])) { tall.toggle() }
                Btn(T("Détacher")) { model.detach() }
                Btn(T("Essayer dans iTerm")) { model.tryInITerm() }
            }
            .padding(.leading, 10).padding(.trailing, 4).padding(.vertical, 3)
            .background(Socle.C.surfaceRaised)
            TerminalPreview(model: model).frame(minHeight: tall ? 340 : 176, maxHeight: fills ? .infinity : tall ? 340 : 176)
        }
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Socle.C.border))
    }

    private func label(_ s: ShellPreview.Scene) -> String {
        switch s {
        case .git: T("Dossier avec git")
        case .plain: T("Dossier simple")
        case .error: T("Après une erreur")
        }
    }
}
