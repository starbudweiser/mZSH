import Foundation

/// Tous les emplacements, relatifs à un dossier personnel remplaçable (`MZSH_HOME` pour les essais).
public struct Paths {
    public let home: URL
    public let sandbox: Bool

    public init(home: URL? = nil) {
        if let home { self.home = home; sandbox = true }
        else if let env = ProcessInfo.processInfo.environment["MZSH_HOME"] { self.home = URL(fileURLWithPath: env); sandbox = true }
        else { self.home = URL(fileURLWithPath: NSHomeDirectory()); sandbox = false }
    }

    private func at(_ p: String) -> URL { home.appendingPathComponent(p) }
    public var dir: URL { at(".config/mzsh") }
    public var config: URL { dir.appendingPathComponent("config.json") }
    public var initFile: URL { dir.appendingPathComponent("init.zsh") }
    public var engine: URL { dir.appendingPathComponent("engine.zsh") }
    public var mzshTheme: URL { dir.appendingPathComponent("mzsh.zsh-theme") }
    public var cache: URL { dir.appendingPathComponent("cache") }
    /// Catalogue Oh My Zsh : thèmes, extensions, bibliothèques.
    public var catalog: URL { dir.appendingPathComponent("catalogue") }
    /// Nos ajouts et les vôtres : ils priment sur le catalogue.
    public var perso: URL { dir.appendingPathComponent("perso") }
    /// Compléments tiers téléchargés (suggestions, coloration, Powerlevel10k).
    public var addons: URL { dir.appendingPathComponent("ajouts") }
    public var zshrc: URL { at(".zshrc") }
    public var p10k: URL { at(".p10k.zsh") }
    public var ohMyZsh: URL { at(".oh-my-zsh") }
    public var backups: URL { at("Library/Application Support/mZSH/Sauvegardes") }
    public var iTermProfile: URL { at("Library/Application Support/iTerm2/DynamicProfiles/mZSH.json") }
    public var trash: URL { at(".Trash") }
}

public extension URL {
    var exists: Bool { FileManager.default.fileExists(atPath: path) }
    var text: String? { try? String(contentsOf: self, encoding: .utf8) }
    func write(_ s: String) throws {
        try FileManager.default.createDirectory(at: deletingLastPathComponent(), withIntermediateDirectories: true)
        try s.write(to: resolvingSymlinksInPath(), atomically: true, encoding: .utf8)
    }
}

public struct RunError: LocalizedError {
    public let message: String
    public var errorDescription: String? { message }
    public init(_ message: String) { self.message = message }
}

@discardableResult
public func run(_ tool: String, _ args: [String], input: String? = nil) throws -> String {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: tool)
    p.arguments = args
    let out = Pipe(), err = Pipe(), stdin = Pipe()
    p.standardOutput = out; p.standardError = err; p.standardInput = stdin
    var env = ProcessInfo.processInfo.environment
    env["GIT_TERMINAL_PROMPT"] = "0"
    p.environment = env
    try p.run()
    if let input { stdin.fileHandleForWriting.write(Data(input.utf8)) }
    try? stdin.fileHandleForWriting.close()
    var errData = Data()
    let group = DispatchGroup()
    DispatchQueue.global().async(group: group) { errData = err.fileHandleForReading.readDataToEndOfFile() }
    let data = out.fileHandleForReading.readDataToEndOfFile()
    group.wait()
    p.waitUntilExit()
    if p.terminationStatus != 0 { throw RunError(String(decoding: errData, as: UTF8.self)) }
    return String(decoding: data, as: UTF8.self)
}

func mZSHRun(_ tool: String, _ args: [String]) throws -> String { try run(tool, args) }
