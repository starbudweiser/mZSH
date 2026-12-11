// Aperçu : un vrai zsh dans un pseudo-terminal (SwiftTerm), relancé à chaque changement de réglage.
import AppKit
import Combine
import SwiftTerm
import SwiftUI
import mZSHCore

struct TerminalPreview: NSViewRepresentable {
    let model: AppModel

    /// La vue suit elle-même `previewToken` : SwiftUI ne la met pas toujours à jour quand la fenêtre est masquée.
    @MainActor
    final class Host: NSView {
        private var terminal: LocalProcessTerminalView?
        private var watch: AnyCancellable?

        func follow(_ model: AppModel) {
            wantsLayer = true
            watch = model.$previewToken.receive(on: DispatchQueue.main).sink { [weak self, weak model] _ in
                MainActor.assumeIsolated { if let self, let model { self.restart(model) } }
            }
        }

        override func layout() { super.layout(); if bounds.width > 200 { terminal?.frame = bounds.insetBy(dx: 10, dy: 6) } }

        func stop() { terminal?.terminate(); terminal?.removeFromSuperview(); terminal = nil }

        private static func ns(_ hex: String) -> NSColor {
            let c = mZSHCore.ColorScheme.rgb(hex)
            return NSColor(srgbRed: c.0, green: c.1, blue: c.2, alpha: 1)
        }

        private func restart(_ model: AppModel) {
            stop()
            let look = model.draft.look
            layer?.backgroundColor = Self.ns(look.scheme.background).cgColor
            guard let p = try? ShellPreview.prepare(model.draft, paths: model.paths, dir: model.previewDir, scene: model.scene) else { return }
            // Avant la mise en page, la vue n'a pas de taille : certains thèmes bouclent sur un terminal trop étroit.
            let frame = bounds.width > 200 ? bounds.insetBy(dx: 10, dy: 6) : NSRect(x: 10, y: 6, width: 900, height: 170)
            let term = LocalProcessTerminalView(frame: frame)
            term.font = NSFont(name: look.font, size: CGFloat(look.size)) ?? .monospacedSystemFont(ofSize: CGFloat(look.size), weight: .regular)
            term.installColors(look.scheme.ansi.map {
                let c = mZSHCore.ColorScheme.rgb($0)
                return SwiftTerm.Color(red: UInt16(c.0 * 65535), green: UInt16(c.1 * 65535), blue: UInt16(c.2 * 65535))
            })
            term.nativeBackgroundColor = Self.ns(look.scheme.background)
            term.nativeForegroundColor = Self.ns(look.scheme.foreground)
            term.caretColor = Self.ns(look.scheme.foreground)
            term.setCursorStyle(look.cursor == .bar ? .steadyBar : look.cursor == .underline ? .steadyUnderline : .steadyBlock)
            addSubview(term)
            terminal = term
            term.startProcess(executable: "/bin/zsh", args: ["-i"], environment: p.env, currentDirectory: p.cwd.path)
            // Après l'affichage de l'invite, sinon la commande apparaît deux fois.
            let opening = ShellPreview.opening(model.scene)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self, weak term] in
                if let term, self?.terminal === term { term.send(txt: opening) }
            }
        }
    }

    func makeNSView(context: Context) -> Host {
        let h = Host()
        h.follow(model)
        return h
    }

    func updateNSView(_ host: Host, context: Context) {}
    static func dismantleNSView(_ host: Host, coordinator: ()) { host.stop() }
}
