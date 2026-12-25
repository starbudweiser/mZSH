import XCTest
@testable import mZSHCore

final class CoreTests: XCTestCase {
    var home: URL!
    var store: Store!

    static let zshrc = """
    # commentaire
    if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
      source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
    fi
    export ZSH="$HOME/.oh-my-zsh"
    ZSH_THEME="powerlevel10k/powerlevel10k"
    plugins=(git)
    source $ZSH/oh-my-zsh.sh
    [[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
    alias python=python3
    export PATH="/opt/homebrew/bin:$PATH"
    export PATH=/Users/x/.opencode/bin:$PATH
    export LDFLAGS="-L/opt/lib"
    export PKG_CONFIG_PATH="/opt/pc"
    export GEMINI_API_KEY="abc"
    if [[ -n $X ]]; then
      alias inside=1
    fi
    test -e "${HOME}/.iterm2_shell_integration.zsh" && source "${HOME}/.iterm2_shell_integration.zsh"
    """

    override func setUpWithError() throws {
        home = FileManager.default.temporaryDirectory.appendingPathComponent("mzsh-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        store = Store(paths: Paths(home: home), keychain: "mZSH Tests")
    }
    override func tearDown() { try? FileManager.default.removeItem(at: home) }

    func testImport() {
        let r = Importer.parse(Self.zshrc)
        XCTAssertEqual(r.config.theme, "powerlevel10k")
        XCTAssertEqual(r.config.plugins, ["git"])
        XCTAssertEqual(r.config.aliases.map(\.name), ["python"])
        XCTAssertEqual(r.config.paths.map(\.value), ["/Users/x/.opencode/bin", "/opt/homebrew/bin"])
        XCTAssertEqual(r.config.variables.map(\.name), ["LDFLAGS", "PKG_CONFIG_PATH"])
        XCTAssertEqual(r.secrets, ["GEMINI_API_KEY": "abc"])
        XCTAssertEqual(r.otherLines, 4)
        XCTAssertTrue(r.kept.contains("  alias inside=1"))
    }

    func testInstallApplyRestoreReset() throws {
        try store.paths.zshrc.write(Self.zshrc)
        var found = store.scan()
        found.secrets = [:]; found.config.secrets = []   // le Trousseau n'est pas touché par les tests
        try store.install(found, moveSecrets: true)
        XCTAssertTrue(store.installed)
        XCTAssertTrue(store.paths.zshrc.text!.contains(Importer.block))
        var c = store.load()!
        c.theme = "mzsh"
        c.aliases.append(Entry("salut", "echo l'ami"))
        try store.apply(c)
        XCTAssertTrue(store.paths.iTermProfile.exists)

        // Le shell généré démarre sans erreur et connaît les réglages.
        let script = "source '\(store.paths.initFile.path)'; _mzsh_precmd; alias salut; print -r -- $PROMPT; print $PATH"
        let out = try mZSHCore.run("/bin/zsh", ["-f", "-c", script])
        XCTAssertTrue(out.contains("echo l"), out)
        XCTAssertTrue(out.contains("❯"), out)
        XCTAssertTrue(out.contains("/Users/x/.opencode/bin:/opt/homebrew/bin"), out)

        let origin = store.backups().first { $0.label == "origin" }!
        try store.restore(origin)
        XCTAssertEqual(store.paths.zshrc.text, Self.zshrc)

        try store.apply(c)
        try store.reset(keepPaths: false, removeOhMyZsh: false)
        XCTAssertEqual(store.paths.zshrc.text, "# Terminal d'origine, remis par mZSH.\n")
        XCTAssertFalse(store.paths.dir.exists)
        XCTAssertFalse(store.paths.iTermProfile.exists)
    }

    func testHostileNamesAreDropped() throws {
        var c = Config()
        c.plugins = ["git", "$(rm -rf /)"]
        c.aliases = [Entry("a;b", "x")]
        c.variables = [Entry("A B", "x")]
        c.theme = "x';boom"
        let s = Generator.initScript(c, paths: store.paths, themeFile: store.paths.mzshTheme, keychain: "t")
        XCTAssertFalse(s.contains("rm -rf"))
        XCTAssertFalse(s.contains("a;b"))
        XCTAssertFalse(s.contains("boom"))
        try mZSHCore.run("/bin/zsh", ["-f", "-n"], input: s)
    }

    func testConfigToleratesMissingKeys() throws {
        let c = try Config.decode(Data(#"{"theme":"ys","look":{"size":15}}"#.utf8))
        XCTAssertEqual(c.theme, "ys")
        XCTAssertEqual(c.look.size, 15)
        XCTAssertEqual(c.look.font, "MesloLGS NF")
    }
}

extension CoreTests {
    func testPreviewShellStarts() throws {
        var c = Config()
        c.plugins = []
        c.secrets = ["API_KEY"]
        let dir = home.appendingPathComponent("apercu")
        let p = try ShellPreview.prepare(c, paths: store.paths, dir: dir)
        XCTAssertFalse(dir.appendingPathComponent("init.zsh").text!.contains("API_KEY"))
        let env = p.env + ["PWD=\(p.cwd.path)"]
        let out = try mZSHCore.run("/usr/bin/env", ["-i"] + env + ["/bin/zsh", "-d", "-i", "-c", "cd '\(p.cwd.path)'; _mzsh_precmd; print -r -- $PROMPT"])
        XCTAssertTrue(out.contains("main ±2"), out)
    }
}

extension CoreTests {
    func testANSIRuns() {
        let lines = ShellPreview.runs("\u{1b}[1m\u{1b}[32mok\u{1b}[0m \u{1b}[48;5;196mrouge\u{1b}[49m\n\n$ ", ansi: ColorScheme.builtIn[0].ansi)
        XCTAssertEqual(lines.count, 2)
        XCTAssertEqual(lines[0][0], mZSHCore.Run(text: "ok", fg: "#8fe0a3", bg: nil, bold: true))
        XCTAssertEqual(lines[0].last?.bg, "#ff0000")
    }

    func testSampleIsRealPrompt() throws {
        var c = Config()
        c.plugins = []
        c.prompt.style = .plain
        let raw = try ShellPreview.sample(c, paths: store.paths, dir: home.appendingPathComponent("v"))
        XCTAssertTrue(ShellPreview.runs(raw, ansi: c.look.scheme.ansi).flatMap { $0 }.map(\.text).joined().contains("main ±2"), raw)
    }
}

extension CoreTests {
    func testP10kParseAndOverride() throws {
        let file = home.appendingPathComponent(".p10k.zsh")
        try file.write("""
        () {
          typeset -g POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(
            os_icon                 # os identifier
            dir                     # current directory
            # vcs                   # git status
            newline                 # \\n
          )
          typeset -g POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS=(
            status                  # exit code
            # time                  # current time
          )
        }
        """)
        let f = try XCTUnwrap(P10k.read(file))
        XCTAssertEqual(f.left, ["os_icon", "dir", "newline"])
        XCTAssertEqual(f.right, ["status"])
        XCTAssertEqual(f.available.map(\.name), ["os_icon", "dir", "vcs", "newline", "status", "time"])
        XCTAssertEqual(f.available[2].summary, "git status")

        var c = Config()
        c.theme = "powerlevel10k"
        c.p10k.managed = true
        c.p10k.left = ["dir", "vcs", "$(boom)"]
        c.p10k.separator = .round
        c.p10k.foreground = ["dir": 4, "vcs": 2]
        let s = Generator.initScript(c, paths: store.paths, themeFile: store.paths.mzshTheme, keychain: "t")
        XCTAssertTrue(s.contains("LEFT_PROMPT_ELEMENTS=(dir vcs)"))
        XCTAssertFalse(s.contains("boom"))
        XCTAssertTrue(s.contains("POWERLEVEL9K_VCS_CLEAN_FOREGROUND=2"))
        try mZSHCore.run("/bin/zsh", ["-f", "-n"], input: s)
        c.p10k.managed = false
        XCTAssertFalse(Generator.initScript(c, paths: store.paths, themeFile: store.paths.mzshTheme, keychain: "t").contains("LEFT_PROMPT_ELEMENTS"))
    }
}

// Cas où le .zshrc ou un réglage de l'utilisateur pouvait être perdu ou dénaturé.
extension CoreTests {
    func testRestoringOldestBackupKeepsIt() throws {
        try store.paths.zshrc.write("# plus ancienne\n")
        let oldest = try store.backup("manual")
        try store.paths.zshrc.write("# actuelle\n")
        for _ in 0..<29 { try store.backup("manual") }
        try store.restore(oldest)
        XCTAssertEqual(store.paths.zshrc.text, "# plus ancienne\n")
    }

    func testNonUTF8ZshrcIsNeverRewritten() throws {
        let latin1 = Data("# r\u{e9}glages\nalias a=b\n".unicodeScalars.map { UInt8($0.value) })
        try latin1.write(to: store.paths.zshrc)
        XCTAssertThrowsError(try store.apply(Config()))
        XCTAssertThrowsError(try store.install(store.scan(), moveSecrets: false))
        XCTAssertThrowsError(try store.adopt(Config()))
        XCTAssertEqual(try Data(contentsOf: store.paths.zshrc), latin1)
    }

    func testResetNeverPutsCurrentFolderInPath() throws {
        var c = Config()
        c.paths = [Entry("", ""), Entry("", "/opt/x", on: false)]
        c.variables = [Entry("", "")]
        c.aliases = [Entry("", "")]
        try store.apply(c)
        try store.reset(keepPaths: true, removeOhMyZsh: false)
        XCTAssertEqual(store.paths.zshrc.text, "# Terminal d'origine, remis par mZSH.\n")
    }

    func testLiteralValuesAreNotReinterpreted() throws {
        let lines = [#"export A='pa$$word'"#, #"export MY_TOKEN='ab$cd'"#, #"export B="x\$y""#]
        let r = Importer.parse(lines.joined(separator: "\n"))
        XCTAssertEqual(r.kept, lines)
        XCTAssertTrue(r.config.variables.isEmpty)
    }

    func testBlocksKeepCommentsAndBlankLines() {
        let block = "f() {\n  cat <<FIN\n# titre\n\nFIN\n}"
        XCTAssertEqual(Importer.parse(block).kept.joined(separator: "\n"), block)
    }

    func testOhMyZshCustomScriptsAreAdopted() throws {
        let custom = store.paths.ohMyZsh.appendingPathComponent("custom")
        try custom.appendingPathComponent("mes-alias.zsh").write("alias salut=true\n")
        try custom.appendingPathComponent("example.zsh").write("# exemple\n")
        try custom.appendingPathComponent("lib/git.zsh").write("# le mien\n")
        try store.paths.ohMyZsh.appendingPathComponent("lib/git.zsh").write("# d'origine\n")
        try store.install(store.scan(), moveSecrets: false)
        XCTAssertEqual(store.paths.perso.appendingPathComponent("mes-alias.zsh").text, "alias salut=true\n")
        XCTAssertEqual(store.paths.perso.appendingPathComponent("lib/git.zsh").text, "# le mien\n")
        XCTAssertFalse(store.paths.perso.appendingPathComponent("example.zsh").exists)
    }
}

// Le .zshrc garde ses commentaires, ses autres lignes et leur ordre.
extension CoreTests {
    static let ordered = """
    # en tête

    eval "$(/opt/homebrew/bin/brew shellenv)"
    # mes chemins
    export TOOLS="$HOME/tools"
    export PATH="$TOOLS/bin:$PATH"

    export DEMO_API_KEY="abc"
    greet() { echo; }
    [[ -d $X ]] && source $X
    export PATH="$HOME/late:$PATH"
    # fin
    """

    private func lines(_ s: String) -> [String] { s.components(separatedBy: "\n") }

    func testInstallKeepsCommentsAndOrder() throws {
        try store.paths.zshrc.write(Self.ordered + "\n")
        try store.install(store.scan(), moveSecrets: false)
        var expected = lines(Self.ordered + "\n")
        expected.removeAll { $0.hasPrefix("export TOOLS") || $0 == #"export PATH="$TOOLS/bin:$PATH""# }
        expected.insert(contentsOf: lines(Importer.block), at: 4)
        XCTAssertEqual(lines(store.paths.zshrc.text!), expected)
    }

    func testVariablesAreDefinedBeforeThePathThatUsesThem() throws {
        try store.paths.zshrc.write("export TOOLS=\"/opt/tools\"\nexport PATH=\"$TOOLS/bin:$PATH\"\n")
        try store.install(store.scan(), moveSecrets: false)
        let out = try mZSHCore.run("/bin/zsh", ["-f", "-c", "source '\(store.paths.initFile.path)'; print -r -- $PATH"])
        XCTAssertTrue(out.hasPrefix("/opt/tools/bin:"), out)
    }

    func testDeclinedKeyIsNotAnAddedLine() throws {
        try store.paths.zshrc.write("export DEMO_API_KEY=\"abc\"\nalias a=\"b\"\n")
        try store.install(store.scan(), moveSecrets: false)
        XCTAssertTrue(store.added().secrets.isEmpty)
        let c = try store.adopt(store.load()!)
        XCTAssertTrue(c.secrets.isEmpty)
        XCTAssertTrue(store.paths.zshrc.text!.contains("export DEMO_API_KEY=\"abc\""))
    }

    func testAdoptKeepsCommentsAndOrder() throws {
        try store.install(store.scan(), moveSecrets: false)
        let added = "\n# ajouté par un installateur\nalias new=\"x\"\neval \"$(true)\"\nexport PATH=\"/late:$PATH\"\n"
        try store.paths.zshrc.write(store.paths.zshrc.text! + added)
        _ = try store.adopt(store.load()!)
        XCTAssertEqual(store.paths.zshrc.text!, Importer.block + "\n" + added.replacingOccurrences(of: "alias new=\"x\"\n", with: ""))
    }

    func testResetKeepingSettingsOnlyRemovesTheBlock() throws {
        try store.paths.zshrc.write("# haut\neval \"$(true)\"\nalias a=\"b\"\nf() {\n  echo\n}\n")
        try store.install(store.scan(), moveSecrets: false)
        try store.reset(keepPaths: true, removeOhMyZsh: false)
        XCTAssertEqual(store.paths.zshrc.text!, "# haut\neval \"$(true)\"\n# Terminal d'origine, remis par mZSH.\nalias a='b'\nf() {\n  echo\n}\n")
    }
}
