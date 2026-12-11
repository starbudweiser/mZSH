// Vignettes : l'invite réelle d'un thème, avec ses couleurs.
import Foundation

public struct Run: Equatable {
    public var text: String
    public var fg: String?
    public var bg: String?
    public var bold = false
}

public extension ShellPreview {
    /// Invite du thème de `c`, produite par un vrai zsh (codes ANSI compris).
    static func sample(_ c: Config, paths: Paths, dir: URL) throws -> String {
        var c = c
        c.plugins = c.plugins.filter { $0 == "git" }
        c.aliases = []
        let p = try prepare(c, paths: paths, dir: dir)
        let rc = dir.appendingPathComponent(".zshrc")
        try rc.write("zstyle ':omz:alpha:lib:git' async-prompt no\n" + (rc.text ?? ""))
        let file = dir.appendingPathComponent("invite.txt")
        // `ulimit -t` : un thème qui boucle s'arrête même si l'appli est quittée. COLUMNS : certains bouclent sans largeur.
        let script = "ulimit -t 5; COLUMNS=100; LINES=30; cd \(Generator.quote(p.cwd.path)); for f in $precmd_functions; do $f; done; (( $+functions[precmd] )) && precmd; print -rn -- $'\\x02'; print -rP -- \"$PROMPT\""
        let out = try capture("/usr/bin/env", ["-i"] + p.env + ["COLUMNS=100", "LINES=30", "/bin/zsh", "-d", "-i", "-c", script], to: file, timeout: 8)
        return out.components(separatedBy: "\u{2}").last ?? ""
    }

    /// Sortie vers un fichier (un démon lancé par le thème ne bloque pas la lecture) et délai maximal.
    private static func capture(_ tool: String, _ args: [String], to file: URL, timeout: TimeInterval) throws -> String {
        FileManager.default.createFile(atPath: file.path, contents: nil)
        let p = Process()
        p.executableURL = URL(fileURLWithPath: tool)
        p.arguments = args
        p.standardInput = FileHandle.nullDevice
        p.standardOutput = try FileHandle(forWritingTo: file)
        p.standardError = FileHandle.nullDevice
        let done = DispatchSemaphore(value: 0)
        p.terminationHandler = { _ in done.signal() }
        try p.run()
        if done.wait(timeout: .now() + timeout) == .timedOut {
            kill(p.processIdentifier, SIGKILL)
            throw RunError("délai dépassé")
        }
        return String(decoding: try Data(contentsOf: file), as: UTF8.self)
    }

    /// Deux premières lignes non vides, découpées par couleur. `ansi` : les 16 couleurs du jeu choisi.
    static func runs(_ raw: String, ansi: [String]) -> [[Run]] {
        func indexed(_ n: Int) -> String {
            if n < 16 { return ansi[n] }
            if n >= 232 { let v = 8 + (n - 232) * 10; return String(format: "#%02x%02x%02x", v, v, v) }
            let i = n - 16, level = [0, 95, 135, 175, 215, 255]
            return String(format: "#%02x%02x%02x", level[i / 36], level[(i / 6) % 6], level[i % 6])
        }
        var lines: [[Run]] = [[]], style = Run(text: ""), reverse = false
        var chars = raw.unicodeScalars.makeIterator()
        func push(_ s: Unicode.Scalar) {
            var r = style
            if reverse { r.fg = style.bg ?? ansi[0]; r.bg = style.fg ?? ansi[7] }
            if var last = lines[lines.count - 1].last, last.fg == r.fg, last.bg == r.bg, last.bold == r.bold {
                last.text.unicodeScalars.append(s)
                lines[lines.count - 1][lines[lines.count - 1].count - 1] = last
            } else {
                r.text = String(s)
                lines[lines.count - 1].append(r)
            }
        }
        while let ch = chars.next() {
            if ch == "\u{1b}" {
                let kind = chars.next()
                if kind == "]" { while let x = chars.next(), x != "\u{7}" {} ; continue }
                guard kind == "[" else { continue }
                var params = "", final: Unicode.Scalar = "m"
                while let x = chars.next() {
                    if (0x40...0x7e).contains(x.value) { final = x; break }
                    params.unicodeScalars.append(x)
                }
                guard final == "m" else { continue }
                var codes = params.split(separator: ";", omittingEmptySubsequences: false).map { Int($0) ?? 0 }
                while !codes.isEmpty {
                    let n = codes.removeFirst()
                    switch n {
                    case 0: style = Run(text: ""); reverse = false
                    case 1: style.bold = true
                    case 22: style.bold = false
                    case 7: reverse = true
                    case 27: reverse = false
                    case 30...37: style.fg = indexed(n - 30)
                    case 90...97: style.fg = indexed(n - 82)
                    case 40...47: style.bg = indexed(n - 40)
                    case 100...107: style.bg = indexed(n - 92)
                    case 39: style.fg = nil
                    case 49: style.bg = nil
                    case 38, 48:
                        var color: String?
                        if codes.first == 5, codes.count >= 2 { color = indexed(max(0, min(255, codes[1]))); codes.removeFirst(2) }
                        else if codes.first == 2, codes.count >= 4 { color = String(format: "#%02x%02x%02x", codes[1], codes[2], codes[3]); codes.removeFirst(4) }
                        if n == 38 { style.fg = color } else { style.bg = color }
                    default: break
                    }
                }
            } else if ch == "\n" {
                lines.append([])
            } else if ch.value >= 32 {
                push(ch)
            }
        }
        return Array(lines.filter { !$0.map(\.text).joined().trimmingCharacters(in: .whitespaces).isEmpty }.prefix(2))
    }
}
