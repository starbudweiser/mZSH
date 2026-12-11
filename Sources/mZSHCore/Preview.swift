// Brouillon jetable pour le terminal d'aperçu : un vrai zsh, sans toucher à vos fichiers ni à vos clés.
import Foundation

public enum ShellPreview {
    public enum Scene: String, CaseIterable { case git, plain, error }

    /// Écrit le brouillon dans `dir` et renvoie l'environnement et le dossier de départ du shell.
    public static func prepare(_ c: Config, paths: Paths, dir: URL, scene: Scene = .git) throws -> (env: [String], cwd: URL) {
        let fm = FileManager.default
        let home = dir.appendingPathComponent("home")
        let project = home.appendingPathComponent("DEV/projet")
        if !project.appendingPathComponent(".git").exists {
            try project.appendingPathComponent("README.md").write("projet\n")
            try run("/usr/bin/git", ["-C", project.path, "init", "-q", "-b", "main"])
            try run("/usr/bin/git", ["-C", project.path, "add", "README.md"])
            try run("/usr/bin/git", ["-C", project.path, "-c", "user.name=mZSH", "-c", "user.email=mzsh@localhost", "commit", "-q", "-m", "init"])
            try project.appendingPathComponent("README.md").write("projet\nmodifié\n")
            try project.appendingPathComponent("Prompt.swift").write("// essai\n")
        }
        let plain = home.appendingPathComponent("Documents")
        try fm.createDirectory(at: plain, withIntermediateDirectories: true)

        let theme = dir.appendingPathComponent("mzsh.zsh-theme")
        try theme.write(Generator.theme(c.prompt))
        try dir.appendingPathComponent("engine.zsh").write(Generator.engine)
        var script = Generator.initScript(c, paths: paths, themeFile: theme, keychain: "", previewHome: paths.home)
        var swaps = [(paths.engine, dir.appendingPathComponent("engine.zsh")), (paths.cache, dir.appendingPathComponent("cache"))]
        // Avant le premier passage, on lit l'installation Oh My Zsh existante.
        if !paths.catalog.exists { swaps.append((paths.catalog, paths.ohMyZsh)) }
        if !paths.perso.exists { swaps.append((paths.perso, paths.ohMyZsh.appendingPathComponent("custom"))) }
        for (from, to) in swaps { script = script.replacingOccurrences(of: Generator.quote(from.path), with: Generator.quote(to.path)) }
        try dir.appendingPathComponent("init.zsh").write(script)
        try dir.appendingPathComponent(".zshrc").write("""
        export XDG_CACHE_HOME=\(Generator.quote(paths.home.appendingPathComponent(".cache").path))
        source \(Generator.quote(dir.appendingPathComponent("init.zsh").path))
        HISTFILE=/dev/null
        SAVEHIST=0

        """)
        let env = [
            "HOME=\(home.path)", "ZDOTDIR=\(dir.path)", "TERM=xterm-256color", "COLORTERM=truecolor",
            "LANG=fr_FR.UTF-8", "SHELL=/bin/zsh", "SHELL_SESSIONS_DISABLE=1", "USER=\(NSUserName())",
            "PATH=/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin", "POWERLEVEL9K_DISABLE_CONFIGURATION_WIZARD=true",
        ]
        return (env, scene == .plain ? plain : project)
    }

    /// Commandes tapées à l'ouverture pour montrer le résultat.
    public static func opening(_ scene: Scene) -> String {
        switch scene {
        case .git: " git status -s\n"
        case .plain: " ls\n"
        case .error: " cat absent.txt\n"
        }
    }
}
