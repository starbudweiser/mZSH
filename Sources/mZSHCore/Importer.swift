// Lecture d'un .zshrc existant : ce que mZSH sait reprendre, et ce qu'il laisse en place.
import Foundation

public struct ImportResult {
    public var config = Config()
    public var secrets: [String: String] = [:]
    /// Lignes laissées dans .zshrc, hors du bloc mZSH : commentaires et lignes vides compris, dans leur ordre.
    public var kept: [String] = []
    /// Place du bloc mZSH parmi elles.
    public var anchor = 0
    public init() {}

    /// Lignes gardées qui font quelque chose (ni vides ni commentaires).
    public var otherLines: Int {
        kept.filter { let t = $0.trimmingCharacters(in: .whitespaces); return !t.isEmpty && !t.hasPrefix("#") }.count
    }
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

    private enum Item {
        case keep(code: Bool)
        /// `export` ou PATH : repris seulement si aucune commande gardée ne le sépare du bloc.
        case value((inout ImportResult, inout [String]) -> Void, secret: Bool)
        /// Repris quelle que soit sa place (thème, extensions, alias, options).
        case setting((inout ImportResult) -> Void)
        case ohMyZsh, block, drop
    }

    /// `leaving` : clés que l'utilisateur garde en clair ; leurs lignes restent en place.
    public static func parse(_ zshrc: String, leaving: Set<String> = []) -> ImportResult {
        var items: [(line: String, item: Item)] = []
        var inBlock = false, skipInstantPrompt = false, depth = 0, pluginsOpen: String?

        for line in zshrc.components(separatedBy: "\n") {
            let t = line.trimmingCharacters(in: .whitespaces)
            func add(_ item: Item) { items.append((line, item)) }
            if t == begin { inBlock = true; add(.block); continue }
            if t == end { inBlock = false; continue }
            if inBlock { continue }
            if skipInstantPrompt { if t == "fi" { skipInstantPrompt = false }; continue }
            if t.hasPrefix("if ") && t.contains("p10k-instant-prompt") { skipInstantPrompt = true; continue }
            if var acc = pluginsOpen {
                acc += " " + t.components(separatedBy: "#")[0]
                if t.contains(")") { pluginsOpen = nil; let w = words(acc); add(.setting { $0.config.plugins = w }) } else { pluginsOpen = acc; add(.drop) }
                continue
            }
            if t.isEmpty || t.hasPrefix("#") { add(.keep(code: false)); continue }

            // L'intérieur d'une condition, d'une boucle ou d'une fonction reste tel quel.
            let opens = t.range(of: #"^(if|for|while|case|function)\b|\{$"#, options: .regularExpression) != nil
            let closes = t.range(of: #"^(fi|done|esac|\})(\s|;|$)"#, options: .regularExpression) != nil
            if depth > 0 || opens {
                if opens && !t.hasSuffix("; fi") && !t.hasSuffix("; done") { depth += 1 }
                if closes { depth -= 1 }
                add(.keep(code: true)); continue
            }

            if t.hasPrefix("plugins=(") {
                if t.contains(")") { let w = words(t); add(.setting { $0.config.plugins = w }) } else { pluginsOpen = t; add(.drop) }
            } else if let g = groups(t, #"^ZSH_THEME=(.*)$"#), let v = unquote(g[0]) {
                add(.setting { $0.config.theme = (v as NSString).lastPathComponent })
            } else if t.contains("oh-my-zsh.sh") {
                add(.ohMyZsh)
            } else if groups(t, #"^(export )?ZSH(_CUSTOM)?="#) != nil || t.contains(".p10k.zsh") {
                add(.setting { _ in })
            } else if let g = groups(t, #"^([A-Z_]+)=(.*)$"#), ShellOption(rawValue: g[0]) != nil {
                let on = unquote(g[1]) == "true"
                add(.setting { if on { $0.config.options.append(g[0]) } })
            } else if let g = groups(t, #"^HIST_STAMPS=(.*)$"#), let v = unquote(g[0]) {
                add(.setting { $0.config.histStamps = v })
            } else if let g = groups(t, #"^alias ([^=\s-][^=\s]*)=(.*)$"#), let v = unquote(g[1]) {
                add(.setting { r in
                    r.config.aliases.removeAll { $0.name == g[0] }
                    r.config.aliases.append(Entry(g[0], v))
                })
            } else if let g = groups(t, #"^export PATH=(.*)$"#), let v = unquote(g[0]), v.hasSuffix(":$PATH") {
                add(.value({ _, prepends in prepends.append(contentsOf: v.dropLast(6).split(separator: ":").map(String.init).reversed()) }, secret: false))
            } else if let g = groups(t, #"^export ([A-Za-z_][A-Za-z0-9_]*)=(.*)$"#), g[0] != "PATH", let v = unquote(g[1], literal: true) {
                if leaving.contains(g[0]) {
                    add(.keep(code: false))
                } else if isSecret(g[0]) && !v.contains("$") {
                    add(.value({ r, _ in
                        r.secrets[g[0]] = v
                        if !r.config.secrets.contains(g[0]) { r.config.secrets.append(g[0]) }
                    }, secret: true))
                } else {
                    add(.value({ r, _ in
                        r.config.variables.removeAll { $0.name == g[0] }
                        r.config.variables.append(Entry(g[0], v))
                    }, secret: false))
                }
            } else {
                add(.keep(code: true))
            }
        }

        // Le bloc va là où était le bloc existant, sinon là où Oh My Zsh était chargé, sinon au premier réglage repris.
        func first(_ match: (Item) -> Bool) -> Int? { items.firstIndex { match($0.item) } }
        let anchor = first { if case .block = $0 { true } else { false } }
            ?? first { if case .ohMyZsh = $0 { true } else { false } }
            ?? first { if case .value = $0 { true } else { false } }
            ?? first { if case .setting = $0 { true } else { false } }
            ?? 0

        // En s'éloignant du bloc : passé une commande gardée, un export ne peut plus être déplacé sans changer l'ordre.
        var stays = Set<Int>()
        for side in [Array(stride(from: anchor - 1, through: 0, by: -1)), Array(anchor..<items.count)] {
            var crossed = false
            for i in side {
                switch items[i].item {
                case .keep(true): crossed = true
                // Une clé littérale peut remonter : rien ne dépend de son absence.
                case .value(_, let secret) where crossed && !(secret && i > anchor): stays.insert(i)
                default: break
                }
            }
        }

        var r = ImportResult()
        r.config.theme = ""
        r.config.plugins = []
        var prepends: [String] = []
        var placed = false
        for (i, entry) in items.enumerated() {
            if i == anchor { r.anchor = r.kept.count; placed = true }
            switch entry.item {
            case .keep: r.kept.append(entry.line)
            case .value(let take, _): if stays.contains(i) { r.kept.append(entry.line) } else { take(&r, &prepends) }
            case .setting(let take): take(&r)
            case .ohMyZsh, .block, .drop: break
            }
        }
        if !placed { r.anchor = 0 }
        // Chaque ligne ajoutait au début du PATH : la dernière a la priorité.
        var seen = Set<String>()
        r.config.paths = prepends.reversed().filter { seen.insert($0).inserted }.map { Entry("", $0) }
        return r
    }

    private static func words(_ s: String) -> [String] {
        guard let a = s.firstIndex(of: "("), let b = s.lastIndex(of: ")"), a < b else { return [] }
        return s[s.index(after: a)..<b].split(whereSeparator: \.isWhitespace).map(String.init)
    }

    /// Nouveau .zshrc : les lignes conservées, le bloc mZSH à sa place parmi elles.
    public static func zshrc(_ found: ImportResult) -> String {
        var lines = found.kept
        lines.insert(contentsOf: block.components(separatedBy: "\n"), at: min(found.anchor, lines.count))
        let text = lines.joined(separator: "\n")
        return text.hasSuffix("\n") ? text : text + "\n"
    }

    /// Ajoute le bloc à un .zshrc sans toucher au reste.
    public static func ensureBlock(_ zshrc: String) -> String {
        zshrc.contains(begin) ? zshrc : block + "\n" + (zshrc.isEmpty ? "" : "\n" + zshrc)
    }

    /// Met `lines` à la place du bloc mZSH, sans toucher au reste.
    public static func replaceBlock(_ zshrc: String, with lines: [String]) -> String {
        var all = zshrc.components(separatedBy: "\n")
        let trim = { (s: String) in s.trimmingCharacters(in: .whitespaces) }
        if let a = all.firstIndex(where: { trim($0) == begin }), let b = all[a...].firstIndex(where: { trim($0) == end }) {
            all.replaceSubrange(a...b, with: lines)
        } else {
            if all.last == "" { all.removeLast() }
            all += lines
        }
        let text = all.joined(separator: "\n")
        return text.hasSuffix("\n") ? text : text + "\n"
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
