// Vignettes des thèmes : quatre à la fois, les dernières demandées (donc visibles) d'abord.
import SwiftUI
import mZSHCore

@MainActor
final class Thumbnails: ObservableObject {
    @Published private(set) var raw: [String: String] = [:]
    private var waiting: [(theme: String, config: Config)] = []
    private var known: [String: String] = [:]
    private var free = [0, 1, 2, 3]

    func request(_ theme: String, config: Config, paths: Paths, dir: URL) {
        let key = theme == "mzsh" ? Generator.theme(config.prompt) : theme
        waiting.removeAll { $0.theme == theme }
        guard known[theme] != key else { return }
        var c = config
        c.theme = theme
        waiting.append((theme, c))
        next(paths: paths, dir: dir)
    }

    private func next(paths: Paths, dir: URL) {
        while !free.isEmpty, !waiting.isEmpty {
            let slot = free.removeLast()
            let job = waiting.removeLast()
            known[job.theme] = job.theme == "mzsh" ? Generator.theme(job.config.prompt) : job.theme
            let folder = dir.appendingPathComponent("vignettes-\(slot)")
            DispatchQueue.global(qos: .userInitiated).async {
                let out = (try? ShellPreview.sample(job.config, paths: paths, dir: folder)) ?? ""
                DispatchQueue.main.async {
                    self.raw[job.theme] = out
                    self.free.append(slot)
                    self.next(paths: paths, dir: dir)
                }
            }
        }
    }
}

struct ThumbnailView: View {
    /// `nil` : en cours de calcul.
    let raw: String?
    let scheme: mZSHCore.ColorScheme

    private func color(_ hex: String) -> Color {
        let c = mZSHCore.ColorScheme.rgb(hex)
        return Color(red: c.0, green: c.1, blue: c.2)
    }

    private func line(_ runs: [mZSHCore.Run]) -> AttributedString {
        runs.reduce(into: AttributedString()) { out, r in
            var a = AttributedString(r.text)
            a.foregroundColor = color(r.fg ?? scheme.foreground)
            if let bg = r.bg { a.backgroundColor = color(bg) }
            if r.bold { a.inlinePresentationIntent = .stronglyEmphasized }
            out += a
        }
    }

    var body: some View {
        let lines = raw.map { ShellPreview.runs($0, ansi: scheme.ansi) } ?? []
        VStack(alignment: .leading, spacing: 2) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, runs in
                Text(line(runs)).font(.custom("MesloLGS NF", fixedSize: 11)).lineLimit(1).truncationMode(.tail)
            }
            if lines.isEmpty {
                Text(raw == nil ? "…" : T("Visible dans l'aperçu")).font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(color(scheme.foreground).opacity(0.55))
            }
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, minHeight: 50, maxHeight: 50, alignment: .leading)
        .background(color(scheme.background))
        .clipped()
        .accessibilityHidden(true)
    }
}
