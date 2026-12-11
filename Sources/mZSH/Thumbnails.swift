// Vignettes des thèmes, calculées à la demande, une à la fois.
import SwiftUI
import mZSHCore

@MainActor
final class Thumbnails: ObservableObject {
    @Published private(set) var raw: [String: String] = [:]
    private var asked = Set<String>()
    private let queue = DispatchQueue(label: "mzsh.vignettes", qos: .utility)

    func request(_ theme: String, config: Config, paths: Paths, dir: URL) {
        let key = theme == "mzsh" ? "mzsh \(Generator.theme(config.prompt).hashValue)" : theme
        guard theme != "powerlevel10k", asked.insert(key).inserted else { return }
        var c = config
        c.theme = theme
        let folder = dir.appendingPathComponent("vignettes")
        queue.async {
            let out = (try? ShellPreview.sample(c, paths: paths, dir: folder)) ?? ""
            DispatchQueue.main.async { self.raw[theme] = out }
        }
    }
}

struct ThumbnailView: View {
    let raw: String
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
        VStack(alignment: .leading, spacing: 2) {
            ForEach(Array(ShellPreview.runs(raw, ansi: scheme.ansi).enumerated()), id: \.offset) { _, runs in
                Text(line(runs)).font(.custom("MesloLGS NF", fixedSize: 11)).lineLimit(1).truncationMode(.tail)
            }
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, minHeight: 50, maxHeight: 50, alignment: .leading)
        .background(color(scheme.background))
        .clipped()
        .accessibilityHidden(true)
    }
}
