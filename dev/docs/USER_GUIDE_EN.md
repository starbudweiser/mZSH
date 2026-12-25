# mZSH: user guide

Version 1.0.0 · macOS 14 or later (Apple Silicon) · DESKTOP MAC TOOLKIT

mZSH sets up zsh and iTerm from one window. A real terminal inside the app shows the result before you apply it.

## Install and first launch

You need git (Xcode command line tools). Download the zip from [the releases page](https://github.com/starbudweiser/mZSH/releases), unzip it and move `mZSH.app` to Applications.

On first launch, the "Switch to mZSH" window lists what was found: theme, plugins, aliases, paths, variables, plain-text API keys and other `.zshrc` lines. "Later" changes nothing. "Back up and switch to mZSH" copies `.zshrc` and `.p10k.zsh`, then installs.

- Plain-text API keys move to the Keychain unless you turn the option off.
- If Oh My Zsh is installed, its catalog and your own themes, plugins and scripts are copied. The original folder stays. Otherwise the catalog is downloaded from GitHub.
- In `.zshrc`, imported settings are replaced by the mZSH block. Comments, blank lines and other lines stay in order. An `export` or PATH line separated from the block by a kept command stays where it is, so execution order does not change.
- A key you leave in plain text stays on its line.

## The window and the preview

The sidebar groups appearance (Themes, Prompt, iTerm appearance), the shell (Plugins, Aliases, Paths and variables, Shell options) and the application (Backups, Settings).

The preview is a real zsh in a sample folder, and you can type in it. Your history is neither read nor written, and keys are not passed to it. Its menu offers a folder with git, a plain folder or a prompt after an error. "Enlarge" and "Detach" give it more room. "Try in iTerm" opens the draft in a tab (in Terminal if iTerm is missing) and writes the mZSH iTerm profile at that point.

Nothing is applied until you click "Apply to Terminal". "Undo" returns to the applied configuration. New tabs pick up the new settings.

## Themes

Click a thumbnail; it shows the theme's real prompt. You can search, filter (Oh My Zsh, Mine, Add-ons, favorites), import a `.zsh-theme`, and right-click to duplicate a theme and edit it or show it in the Finder. Powerlevel10k is downloaded when you pick it.

## Prompt

With the mZSH theme:

- Pills, Powerline or Plain style, on one or two lines;
- Folder, Git, Time, Python, Duration, Error and Machine blocks, switched on and reordered by dragging;
- for each block: color, bold, left or right;
- full, short or folder-only path, and icons.

Pills and Powerline need a font that has these symbols, such as MesloLGS NF, which mZSH does not install. Other themes draw their own prompt.

With Powerlevel10k, turn on "Set up Powerlevel10k from mZSH" to change segments, separators, transient prompt and colors. Your `.p10k.zsh` stays untouched.

## iTerm appearance

Six color schemes or an `.itermcolors` file, font, size, cursor, opacity. mZSH writes its own dynamic profile; you can make it the default, from the next time iTerm starts.

## Plugins, aliases, paths

- Plugins: one switch each. Autosuggestions, syntax highlighting and completions are downloaded when enabled. "New plugin…" opens an editor.
- Aliases: shortcut (no spaces), command, on or off.
- PATH: drag to change priority; a check mark shows the folder exists.
- Variables: name and value.
- Secret keys: the value goes to the Keychain. Removing a key from the list does not delete it from the Keychain.
- Options: case, `-` and `_`, correction, waiting dots, tab title, `ls` colors, pasting, fast git repositories, history dates.

## Backups and uninstall

A copy is made before every apply, restore or uninstall, and on demand. The copy made before mZSH is always kept, along with the last 30 others. "Restore" brings back `.zshrc`, `.p10k.zsh` and your settings.

"Import" brings in the aliases, paths, variables and keys an installer added to `.zshrc`, without touching comments or the order of other lines. New keys move to the Keychain; those you chose to leave in plain text stay put.

"Uninstall…" makes a backup, removes the iTerm profile and moves `~/.config/mzsh` to the Trash, your additions included. With "Keep my paths, variables and aliases", only the mZSH block in `.zshrc` is replaced by those settings and the rest of the file stays. Without it, `.zshrc` is emptied. Oh My Zsh and `.p10k.zsh` are removed only if you ask. Keys stay in the Keychain.

If `.zshrc` is not UTF-8, mZSH shows a message and leaves it untouched.

## Settings

Dark, sand or automatic theme; French, English, Spanish or Italian; interface size (`⌥ +`, `⌥ −`, `⌥ 0`); legible font; text size; updates; catalog update; access to `~/.config/mzsh/perso`.

## License

MIT. Code: [github.com/starbudweiser/mZSH](https://github.com/starbudweiser/mZSH). Optional support: [GitHub Sponsors](https://github.com/sponsors/starbudweiser).
