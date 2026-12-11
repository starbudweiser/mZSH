// Powerlevel10k : lecture de votre .p10k.zsh et réglages par-dessus, sans le modifier.
import Foundation

public struct P10kConfig: Codable, Equatable {
    public enum Separator: String, Codable, CaseIterable { case keep, angle, round, flat }
    public enum Transient: String, Codable, CaseIterable { case keep, off, always, sameDir = "same-dir" }
    /// Faux : le .p10k.zsh s'applique tel quel.
    public var managed = false
    public var left: [String] = []
    public var right: [String] = []
    public var separator = Separator.keep
    public var transient = Transient.keep
    /// Couleurs 0 à 15 (palette du terminal), par segment.
    public var foreground: [String: Int] = [:]
    public var background: [String: Int] = [:]
    public init() {}
}

public struct P10kFile {
    public var left: [String] = []
    public var right: [String] = []
    /// Tous les segments cités dans le fichier, actifs ou non, avec leur description.
    public var available: [(name: String, summary: String)] = []
}

public enum P10k {
    static func identifier(_ s: String) -> Bool { s.range(of: "^[a-z][a-z0-9_]*$", options: .regularExpression) != nil }

    public static func read(_ url: URL) -> P10kFile? {
        guard let text = url.text else { return nil }
        var file = P10kFile()
        var seen = Set<String>()
        for (key, isLeft) in [("LEFT", true), ("RIGHT", false)] {
            guard let start = text.range(of: "POWERLEVEL9K_\(key)_PROMPT_ELEMENTS=(") else { continue }
            var active: [String] = []
            for raw in text[start.upperBound...].components(separatedBy: "\n").dropFirst() {
                let line = raw.trimmingCharacters(in: .whitespaces)
                if line.hasPrefix(")") { break }
                let commented = line.hasPrefix("#")
                let body = commented ? String(line.dropFirst()).trimmingCharacters(in: .whitespaces) : line
                let parts = body.components(separatedBy: "#")
                let name = parts[0].trimmingCharacters(in: .whitespaces)
                guard identifier(name) else { continue }
                if !commented { active.append(name) }
                if seen.insert(name).inserted {
                    file.available.append((name, parts.dropFirst().joined(separator: "#").trimmingCharacters(in: .whitespaces)))
                }
            }
            if isLeft { file.left = active } else { file.right = active }
        }
        return file
    }

    /// Lignes zsh de la surcharge ; vide si mZSH ne gère pas Powerlevel10k.
    public static func override(_ c: P10kConfig) -> [String] {
        guard c.managed else { return [] }
        var l = ["if (( $+functions[p10k] )); then"]
        func elements(_ v: [String]) -> String { v.filter(identifier).joined(separator: " ") }
        l.append("  typeset -g POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(\(elements(c.left)))")
        l.append("  typeset -g POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS=(\(elements(c.right)))")
        switch c.separator {
        case .keep: break
        case .angle: l += sep(left: #"\uE0B0"#, leftSub: #"%250F\uE0B1"#, right: #"\uE0B2"#, rightSub: #"%250F\uE0B3"#)
        case .round: l += sep(left: #"\uE0B4"#, leftSub: #"%250F\uE0B5"#, right: #"\uE0B6"#, rightSub: #"%250F\uE0B7"#)
        case .flat: l += sep(left: "", leftSub: " ", right: "", rightSub: " ")
        }
        if c.transient != .keep { l.append("  typeset -g POWERLEVEL9K_TRANSIENT_PROMPT=\(c.transient.rawValue)") }
        for (seg, n) in c.foreground.sorted(by: { $0.key < $1.key }) where identifier(seg) && (0...255).contains(n) {
            let name = seg.uppercased()
            if seg == "vcs" {
                for state in ["CLEAN", "UNTRACKED", "MODIFIED", "CONFLICTED", "LOADING"] { l.append("  typeset -g POWERLEVEL9K_VCS_\(state)_FOREGROUND=\(n)") }
            } else {
                l.append("  typeset -g POWERLEVEL9K_\(name)_FOREGROUND=\(n)")
            }
        }
        for (seg, n) in c.background.sorted(by: { $0.key < $1.key }) where identifier(seg) && (0...255).contains(n) {
            l.append("  typeset -g POWERLEVEL9K_\(seg.uppercased())_BACKGROUND=\(n)")
        }
        l.append("  p10k reload")
        l.append("fi")
        return l
    }

    /// Les symboles qui ouvrent et ferment chaque invite ne suivent pas les séparateurs tout seuls : on les fixe aussi.
    private static func sep(left: String, leftSub: String, right: String, rightSub: String) -> [String] {
        let rows: [(String, String)] = [
            ("LEFT_SEGMENT_SEPARATOR", left), ("LEFT_SUBSEGMENT_SEPARATOR", leftSub),
            ("RIGHT_SEGMENT_SEPARATOR", right), ("RIGHT_SUBSEGMENT_SEPARATOR", rightSub),
            ("LEFT_PROMPT_LAST_SEGMENT_END_SYMBOL", left), ("RIGHT_PROMPT_FIRST_SEGMENT_START_SYMBOL", right),
            ("LEFT_PROMPT_FIRST_SEGMENT_START_SYMBOL", right), ("RIGHT_PROMPT_LAST_SEGMENT_END_SYMBOL", left),
        ]
        return rows.map { "  typeset -g POWERLEVEL9K_\($0.0)='\($0.1)'" }
    }
}
