// Écriture des fichiers zsh : le moteur, l'initialisation et le thème mZSH.
import Foundation

public enum Generator {
    /// Chargeur de mZSH, au format des extensions et thèmes d'Oh My Zsh. `perso` passe avant le catalogue.
    public static let engine = #"""
    # Moteur mZSH. Généré : ne pas modifier.
    autoload -Uz compaudit compinit colors
    setopt prompt_subst
    mkdir -p "$ZSH_CACHE_DIR/completions"
    fpath=("$ZSH_CACHE_DIR/completions" $fpath)

    mzsh_plugin() {
      local base
      for base in "$ZSH_CUSTOM/plugins/$1" "$MZSH_ADDONS/$1" "$ZSH/plugins/$1"; do
        [[ -d $base ]] && { print -r -- "$base"; return 0; }
      done
      return 1
    }
    is_plugin() { [[ -f $1/plugins/$2/$2.plugin.zsh || -f $1/plugins/$2/_$2 ]] }
    is_theme() { [[ -f $1/$2.zsh-theme ]] }

    for plugin in $plugins; do
      dir=$(mzsh_plugin $plugin) && fpath=("$dir" $fpath)
    done
    [[ -d $MZSH_ADDONS/zsh-completions/src ]] && (( ${plugins[(Ie)zsh-completions]} )) && fpath=("$MZSH_ADDONS/zsh-completions/src" $fpath)
    compinit -i -d "$ZSH_CACHE_DIR/zcompdump-$ZSH_VERSION"
    colors

    for lib in "$ZSH"/lib/*.zsh(N); do
      [[ -f $ZSH_CUSTOM/lib/${lib:t} ]] && lib="$ZSH_CUSTOM/lib/${lib:t}"
      source "$lib"
    done
    for lib in "$ZSH_CUSTOM"/lib/*.zsh(N); do
      [[ -f $ZSH/lib/${lib:t} ]] || source "$lib"
    done

    # La coloration doit être chargée en dernier.
    for plugin in ${plugins:#zsh-syntax-highlighting} ${(M)plugins:#zsh-syntax-highlighting}; do
      dir=$(mzsh_plugin $plugin) || continue
      for f in "$dir/$plugin.plugin.zsh" "$dir/$plugin.zsh"; do
        [[ -f $f ]] && { source "$f"; break; }
      done
    done
    for f in "$ZSH_CUSTOM"/*.zsh(N); do source "$f"; done
    unset plugin dir lib f

    if [[ -n $ZSH_THEME ]]; then
      for f in "$ZSH_THEME_FILE" "$ZSH_CUSTOM/themes/$ZSH_THEME.zsh-theme" "$ZSH_CUSTOM/themes/$ZSH_THEME/$ZSH_THEME.zsh-theme" "$MZSH_ADDONS/$ZSH_THEME/$ZSH_THEME.zsh-theme" "$ZSH/themes/$ZSH_THEME.zsh-theme"; do
        [[ -n $f && -f $f ]] && { source "$f"; break; }
      done
      unset f
    fi
    """#

    public static func quote(_ s: String) -> String { "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'" }
    /// Entre guillemets doubles : `$HOME` et les autres variables restent interprétés, comme dans un .zshrc.
    static func expandable(_ s: String) -> String {
        "\"" + s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }
    static func readsPath(_ v: String) -> Bool { v.range(of: #"\$\{?PATH\b"#, options: .regularExpression) != nil }
    static func identifier(_ s: String) -> Bool { s.range(of: "^[A-Za-z_][A-Za-z0-9_]*$", options: .regularExpression) != nil }
    static func aliasName(_ s: String) -> Bool { !s.isEmpty && s.rangeOfCharacter(from: CharacterSet(charactersIn: " ='\"$`;&|<>()\\\n\t")) == nil }
    static func moduleName(_ s: String) -> Bool { s.range(of: "^[A-Za-z0-9_.+-]+$", options: .regularExpression) != nil }

    /// `previewHome` non nul : brouillon pour l'aperçu, sans les clés secrètes, avec les `$HOME` du vrai dossier.
    public static func initScript(_ c: Config, paths: Paths, themeFile: URL, keychain: String, previewHome: URL? = nil) -> String {
        let preview = previewHome != nil
        func real(_ s: String) -> String {
            guard preview else { return s }
            var v = s.replacingOccurrences(of: "$HOME", with: paths.home.path).replacingOccurrences(of: "${HOME}", with: paths.home.path)
            if v.hasPrefix("~/") { v = paths.home.path + v.dropFirst(1) }
            return v
        }
        var l = ["# Généré par mZSH : vos réglages se font dans l'appli."]
        let p10k = c.theme == "powerlevel10k"
        if p10k && !preview {
            l += [#"if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then"#,
                  #"  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh""#, "fi"]
        }
        l += ["export ZSH=\(quote(paths.catalog.path))",
              "export ZSH_CUSTOM=\(quote(paths.perso.path))",
              "export ZSH_CACHE_DIR=\(quote(paths.cache.path))",
              "MZSH_ADDONS=\(quote(paths.addons.path))"]
        l += c.options.filter { ShellOption(rawValue: $0) != nil }.map { "\($0)=\"true\"" }
        if !c.histStamps.isEmpty { l.append("HIST_STAMPS=\(quote(c.histStamps))") }
        // Les variables d'abord : le PATH peut s'en servir. Celles qui lisent le PATH viennent après.
        let variables = c.variables.filter { $0.on && identifier($0.name) }
        func exports(_ list: [Entry]) -> [String] { list.map { "export \($0.name)=\(expandable(real($0.value)))" } }
        l += exports(variables.filter { !readsPath($0.value) })
        let entries = c.paths.filter { $0.on && !$0.value.isEmpty }
        if !entries.isEmpty {
            l.append("typeset -U path PATH")
            l.append("path=(\(entries.map { expandable(real($0.value)) }.joined(separator: " ")) $path)")
            l.append("export PATH")
        }
        l += exports(variables.filter { readsPath($0.value) })
        if !preview {
            l += c.secrets.filter(identifier).map { "export \($0)=\"$(/usr/bin/security find-generic-password -s \(quote(keychain)) -a \($0) -w 2>/dev/null)\"" }
        }
        let theme = moduleName(c.theme) ? c.theme : "mzsh"
        l.append("ZSH_THEME=\(quote(theme))")
        if theme == "mzsh" { l.append("ZSH_THEME_FILE=\(quote(themeFile.path))") }
        l.append("plugins=(\(c.plugins.filter(moduleName).joined(separator: " ")))")
        l.append("source \(quote(paths.engine.path))")
        if p10k {
            l.append("[[ -f \(quote(paths.p10k.path)) ]] && source \(quote(paths.p10k.path))")
            l += P10k.override(c.p10k)
        }
        // Après le moteur : vos alias priment sur ceux des extensions.
        l += c.aliases.filter { $0.on && aliasName($0.name) }.map { "alias \($0.name)=\(quote($0.value))" }
        return l.joined(separator: "\n") + "\n"
    }

    public static func theme(_ p: PromptConfig) -> String {
        let blocks = p.blocks.filter(\.on)
        func spec(_ list: [Block]) -> String { list.map { "\($0.kind.rawValue):\($0.color):\($0.bold ? 1 : 0)" }.joined(separator: " ") }
        return """
        # Thème mZSH. Généré par l'appli.
        MZSH_STYLE=\(p.style.rawValue)
        MZSH_PATH=\(p.path.rawValue)
        MZSH_ICONS=\(p.icons ? 1 : 0)
        MZSH_TWO=\(p.twoLines ? 1 : 0)
        MZSH_LEFT=(\(spec(blocks.filter { !$0.right })))
        MZSH_RIGHT=(\(spec(blocks.filter(\.right))))

        """ + themeBody
    }

    private static let themeBody = #"""
    zmodload zsh/datetime
    autoload -Uz add-zsh-hook
    setopt prompt_subst

    _mzsh_preexec() { _mzsh_start=$EPOCHREALTIME }
    _mzsh_text() {
      local t= icon=
      case $1 in
        dir)
          case $MZSH_PATH in full) t='%/';; last) t='%1~';; *) t='%(5~|%-1~/…/%3~|%~)';; esac
          icon='📁' ;;
        git)
          local b n
          b=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null) || return
          n=${#${(f)"$(git status --porcelain 2>/dev/null)"}}
          t=${b//\%/%%}; (( n )) && t+=" ±$n"; icon='⎇' ;;
        time) t='%D{%H:%M}'; icon='◷' ;;
        python) [[ -n $VIRTUAL_ENV ]] || return; t=${VIRTUAL_ENV:t}; icon='🐍' ;;
        duration) (( _mzsh_secs >= 1 )) || return; t="$(printf '%.1f' $_mzsh_secs) s"; icon='⏱' ;;
        error) (( _mzsh_status )) || return; t="✘ $_mzsh_status" ;;
        host) t='%n@%m' ;;
      esac
      (( MZSH_ICONS )) && [[ -n $icon ]] && t="$icon $t"
      REPLY=$t
    }
    _mzsh_render() {
      local spec out= prev= kind color bold t
      for spec in "$@"; do
        kind=${spec%%:*}; color=${${spec#*:}%:*}; bold=${spec##*:}
        REPLY=; _mzsh_text $kind; t=$REPLY
        [[ -n $t ]] || continue
        (( bold )) && t="%B$t%b"
        case $MZSH_STYLE in
          pills) out+="%F{$color}"$''"%K{$color}%F{black}$t%k%F{$color}"$''"%f " ;;
          power)
            if [[ -n $prev ]]; then out+=" %K{$color}%F{$prev}"$''; else out+="%K{$color}"; fi
            out+="%F{black} $t"; prev=$color ;;
          *) out+="%F{$color}$t%f " ;;
        esac
      done
      [[ $MZSH_STYLE == power && -n $prev ]] && out+=" %k%F{$prev}"$''"%f "
      REPLY=$out
    }
    _mzsh_precmd() {
      _mzsh_status=$?
      _mzsh_secs=0
      [[ -n $_mzsh_start ]] && _mzsh_secs=$(( EPOCHREALTIME - _mzsh_start ))
      _mzsh_start=
      local left
      _mzsh_render $MZSH_LEFT; left=$REPLY
      _mzsh_render $MZSH_RIGHT; RPROMPT=$REPLY
      if (( MZSH_TWO )); then PROMPT="$left"$'\n'"%F{2}❯%f "; else PROMPT="$left%F{2}❯%f "; fi
    }
    add-zsh-hook preexec _mzsh_preexec
    add-zsh-hook precmd _mzsh_precmd
    """#
}
