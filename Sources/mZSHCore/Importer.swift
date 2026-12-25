// Lecture d'un .zshrc existant : ce que mZSH sait reprendre, et ce qu'il laisse en place.
import Foundation

public struct ImportResult {
    public var config = Config()
    public var secrets: [String: String] = [:]
    /// Lignes laissées dans .zshrc, hors du bloc mZSH.
    public var kept: [String] = []
    public init() {}
}

public enum Importer {
    public static let begin = "# >>> mZSH >>>"
    public static let end = "# <<< mZSH <<<"
    public static let block = [begin, #"[[ -r "$HOME/.config/mzsh/init.zsh" ]] && source "$HOME/.config/mzsh/init.zsh""#, end].joined(separator: "\n")

    public static func isSecret(_ name: String) -> Bool {
        name.range(of: "KEY|TOKEN|SECRET|PASSWORD|PASSWD", options: [.regularExpression, .caseInsensitive]) != nil
            && name != "PKG_CONFIG_PATH"
    }

    private static func groups(_ line: String, _ pattern: String) -> [String]? {
        guard let re = try? NSRegularExpression(pattern: pattern),
              let m = re.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) else { return nil }
        return (1..<m.numberOfRanges).map { Range(m.range(at: $0), in: line).map { String(line[$0]) } ?? "" }
    }

    /// Valeur sans ses guillemets ; `nil` si la ligne est trop complexe pour être reprise sans la dénaturer.
    /// `literal` : la valeur sera réécrite entre guillemets doubles ; on écarte celles qui changeraient de sens.
    private static func unquote(_ raw: String, literal: Bool = false) -> String? {
        let s = raw.trimmingCharacters(in: .whitespaces)
        if s.count >= 2, let q = s.first, q == "\"" || q == "'", s.last == q {
            let inner = String(s.dropFirst().dropLast())
            if literal && (inner.contains("\\") || (q == "'" && inner.contains("$"))) { return nil }
            return inner.contains(q) || inner.contains("$(") || inner.contains("`") ? nil : inner
        }
        return s.rangeOfCharacter(from: CharacterSet(charactersIn: " \"';&|`()#")) == nil ? s : nil
    }

    public static func parse(_ zshrc: String) -> ImportResult {
        var r = ImportResult()
        r.config.theme = ""
        r.config.plugins = []
        var prepends: [String] = []
        var inBlock = false, skipInstantPrompt = false, depth = 0, pluginsOpen: String?

        for line in zshrc.components(separatedBy: "\n") {
            let t = line.trimmingCharacters(in: .whitespaces)
            if t == begin { inBlock = true; continue }
            if t == end { inBlock = false; continue }
            if inBlock { continue }
            if skipInstantPrompt { if t == "fi" { skipInstantPrompt = false }; continue }
            if t.hasPrefix("if ") && t.contains("p10k-instant-prompt") { skipInstantPrompt = true; continue }
            if var acc = pluginsOpen {
                acc += " " + t.components(separatedBy: "#")[0]
                if t.contains(")") { pluginsOpen = nil; r.config.plugins = words(acc) } else { pluginsOpen = acc }
                continue
            }
            // Dans un bloc (fonction, condition), les commentaires et lignes vides restent à leur place.
            if t.isEmpty || t.hasPrefix("#") {
                if depth > 0 { r.kept.append(line) }
                continue
            }

            // L'intérieur d'une condition, d'une boucle ou d'une fonction reste tel quel.
            let opens = t.range(of: #"^(if|for|while|case|function)\b|\{$"#, options: .regularExpression) != nil
            let closes = t.range(of: #"^(fi|done|esac|\})(\s|;|$)"#, options: .regularExpression) != nil
            if depth > 0 || opens {
                if opens && !t.hasSuffix("; fi") && !t.hasSuffix("; done") { depth += 1 }
                if closes { depth -= 1 }
                r.kept.append(line); continue
            }

            if t.hasPrefix("plugins=(") {
                if t.contains(")") { r.config.plugins = words(t) } else { pluginsOpen = t }
            } else if let g = groups(t, #"^ZSH_THEME=(.*)$"#), let v = unquote(g[0]) {
                r.config.theme = (v as NSString).lastPathComponent
            } else if groups(t, #"^(export )?ZSH(_CUSTOM)?="#) != nil || t.contains("oh-my-zsh.sh") || t.contains(".p10k.zsh") {
                continue
            } else if let g = groups(t, #"^([A-Z_]+)=(.*)$"#), ShellOption(rawValue: g[0]) != nil {
                if unquote(g[1]) == "true" { r.config.options.append(g[0]) }
            } else if let g = groups(t, #"^HIST_STAMPS=(.*)$"#), let v = unquote(g[0]) {
                r.config.histStamps = v
            } else if let g = groups(t, #"^alias ([^=\s-][^=\s]*)=(.*)$"#), let v = unquote(g[1]) {
                r.config.aliases.removeAll { $0.name == g[0] }
                r.config.aliases.append(Entry(g[0], v))
            } else if let g = groups(t, #"^export PATH=(.*)$"#), let v = unquote(g[0]), v.hasSuffix(":$PATH") {
                prepends.append(contentsOf: v.dropLast(6).split(separator: ":").map(String.init).reversed())
            } else if let g = groups(t, #"^export ([A-Za-z_][A-Za-z0-9_]*)=(.*)$"#), g[0] != "PATH", let v = unquote(g[1], literal: true) {
                if isSecret(g[0]) && !v.contains("$") {
                    r.secrets[g[0]] = v
                    if !r.config.secrets.contains(g[0]) { r.config.secrets.append(g[0]) }
                } else {
                    r.config.variables.removeAll { $0.name == g[0] }
                    r.config.variables.append(Entry(g[0], v))
                }
            } else {
                r.kept.append(line)
            }
        }
        // Chaque ligne ajoutait au début du PATH : la dernière a la priorité.
        var seen = Set<String>()
        r.config.paths = prepends.reversed().filter { seen.insert($0).inserted }.map { Entry("", $0) }
        return r
    }

    private static func words(_ s: String) -> [String] {
        guard let a = s.firstIndex(of: "("), let b = s.lastIndex(of: ")"), a < b else { return [] }
        return s[s.index(after: a)..<b].split(whereSeparator: \.isWhitespace).map(String.init)
    }

    /// Nouveau .zshrc : le bloc mZSH puis les lignes conservées.
    public static func zshrc(kept: [String]) -> String {
        block + "\n" + (kept.isEmpty ? "" : "\n" + kept.joined(separator: "\n") + "\n")
    }

    /// Ajoute le bloc à un .zshrc sans toucher au reste.
    public static func ensureBlock(_ zshrc: String) -> String {
        zshrc.contains(begin) ? zshrc : block + "\n\n" + zshrc
    }

    public static func removeBlock(_ zshrc: String) -> String {
        var inBlock = false
        return zshrc.components(separatedBy: "\n").filter { line in
            let t = line.trimmingCharacters(in: .whitespaces)
            if t == begin { inBlock = true; return false }
            if t == end { inBlock = false; return false }
            return !inBlock
        }.joined(separator: "\n")
    }
}
