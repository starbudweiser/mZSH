// Powerlevel10k : segments, séparateurs, couleurs et invite transitoire, par-dessus votre .p10k.zsh.
import SwiftUI
import mZSHCore

@MainActor
struct P10kEditor: View {
    @ObservedObject var model: AppModel
    @State private var selected: String?
    @State private var file: P10kFile?

    private var cfg: Binding<P10kConfig> { $model.draft.p10k }

    private func label(_ name: String) -> String {
        switch name {
        case "newline": T("Retour à la ligne")
        case "prompt_char": T("Caractère d'invite")
        default: name
        }
    }

    private func help(_ name: String) -> String { name == "newline" ? "" : file?.available.first { $0.name == name }?.summary ?? "" }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Switch(on: managedBinding, label: T("Régler Powerlevel10k depuis mZSH"))
                Text(T("Régler Powerlevel10k depuis mZSH")).tx(13, .semibold).foregroundStyle(Socle.C.textStrong)
                Muted(model.draft.p10k.managed ? T("Vos réglages passent par-dessus .p10k.zsh, qui reste intact.") : T("Désactivé : votre .p10k.zsh s'applique tel quel."))
                Spacer()
            }
            if model.draft.p10k.managed {
                Columns(ratios: [1.2, 1]) {
                    segmentsCard
                    VStack(spacing: 12) {
                        styleCard
                        colorCard
                    }
                }
                .environment(\.cardStretch, true)
            } else {
                Card(title: T("Powerlevel10k")) {
                    Muted(T("Pour composer l'invite ici, activez le réglage ci-dessus. mZSH reprend d'abord les segments de votre .p10k.zsh."), size: 13)
                        .padding(.vertical, 8)
                }
            }
        }
        .onAppear { file = P10k.read(model.paths.p10k) }
    }

    private var managedBinding: Binding<Bool> {
        Binding(get: { model.draft.p10k.managed }, set: { on in
            if on, model.draft.p10k.left.isEmpty && model.draft.p10k.right.isEmpty, let f = file {
                model.draft.p10k.left = f.left
                model.draft.p10k.right = f.right
            }
            model.draft.p10k.managed = on
        })
    }

    // MARK: Segments

    private var segmentsCard: some View {
        Card(title: T("Segments"), note: T("Glissez pour changer l'ordre")) {
            section(T("À gauche"), cfg.left, other: cfg.right)
            section(T("À droite"), cfg.right, other: cfg.left)
            HStack {
                Menu(T("Ajouter un segment")) {
                    ForEach(unused, id: \.name) { s in Button(s.summary.isEmpty ? s.name : "\(s.name) · \(s.summary)") { cfg.left.wrappedValue.append(s.name) } }
                }
                .menuStyle(.borderlessButton).fixedSize().disabled(unused.isEmpty)
                Spacer()
            }
            .padding(.top, 6)
        }
    }

    private var unused: [(name: String, summary: String)] {
        let used = Set(model.draft.p10k.left + model.draft.p10k.right)
        return (file?.available ?? []).filter { !used.contains($0.name) && $0.name != "newline" }
    }

    private func section(_ title: String, _ list: Binding<[String]>, other: Binding<[String]>) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).tx(11, .semibold).foregroundStyle(Socle.C.textMuted).padding(.top, 6).padding(.bottom, 2)
            ForEach(list.wrappedValue, id: \.self) { name in
                Row(label: label(name), help: help(name), mono: false, selected: selected == name) {
                    if let c = model.draft.p10k.foreground[name] { Circle().fill(swatch(c)).frame(width: 14, height: 14) }
                    IconButton(symbol: "arrow.left.arrow.right", label: T("Changer de côté")) {
                        list.wrappedValue.removeAll { $0 == name }
                        other.wrappedValue.append(name)
                    }
                    IconButton(symbol: "xmark", label: T("Retirer")) { list.wrappedValue.removeAll { $0 == name } }
                }
                .overlay(alignment: .leading) { Grip().offset(x: -22) }
                .contentShape(Rectangle())
                .onTapGesture { selected = name }
                .draggable(name)
                .dropDestination(for: String.self) { items, _ in
                    guard let moved = items.first, moved != name else { return false }
                    other.wrappedValue.removeAll { $0 == moved }
                    list.wrappedValue.removeAll { $0 == moved }
                    list.wrappedValue.insert(moved, at: list.wrappedValue.firstIndex(of: name) ?? list.wrappedValue.count)
                    return true
                }
            }
            if list.wrappedValue.isEmpty { Muted(T("Aucun segment")).padding(.vertical, 6) }
        }
        .padding(.leading, 22)
    }

    // MARK: Style et couleurs

    private var styleCard: some View {
        Card(title: T("Style"), stretch: false) {
            Row(label: T("Séparateurs"), stacked: true) {
                Segmented(value: cfg.separator, options: [(.keep, T("Inchangé")), (.angle, T("Pointe")), (.round, T("Rond")), (.flat, T("Plat"))])
            }
            Row(label: T("Invite transitoire"), help: T("Réduit les lignes passées à un simple caractère"), stacked: true) {
                Segmented(value: cfg.transient, options: [(.keep, T("Inchangé")), (.off, T("Non")), (.always, T("Toujours")), (.sameDir, T("Même dossier"))])
            }
        }
    }

    private func swatch(_ n: Int) -> Color {
        let hex = model.draft.look.scheme.ansi[max(0, min(15, n))]
        let c = mZSHCore.ColorScheme.rgb(hex)
        return Color(red: c.0, green: c.1, blue: c.2)
    }

    private var colorCard: some View {
        Card(title: selected.map { String(format: T("Couleurs de « %@ »"), label($0)) } ?? T("Couleurs")) {
            if let seg = selected {
                colorRow(T("Texte"), seg, cfg.foreground)
                colorRow(T("Fond"), seg, cfg.background)
            } else {
                Muted(T("Choisissez un segment dans la liste."), size: 13).padding(.vertical, 8)
            }
        }
    }

    private func colorRow(_ title: String, _ seg: String, _ map: Binding<[String: Int]>) -> some View {
        Row(label: title) {
            HStack(spacing: 5) {
                Button { map.wrappedValue[seg] = nil } label: {
                    Text(T("Défaut")).tx(11).foregroundStyle(map.wrappedValue[seg] == nil ? Socle.C.accentText : Socle.C.textMuted).padding(.horizontal, 4)
                }
                .buttonStyle(.plain)
                ForEach(Array([0, 1, 2, 3, 4, 5, 6, 7].enumerated()), id: \.offset) { _, n in
                    Button { map.wrappedValue[seg] = n } label: {
                        RoundedRectangle(cornerRadius: 4).fill(swatch(n)).frame(width: 18, height: 18)
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(map.wrappedValue[seg] == n ? Socle.C.accentText : .clear, lineWidth: 2).padding(-3))
                    }
                    .buttonStyle(.plain).accessibilityLabel("\(title) \(n)")
                }
            }
        }
    }
}
