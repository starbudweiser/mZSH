"""mZSH, document « Guide de l'utilisateur » (FR | EN)."""
from socle_pdf import *


def shot2(name, cap, width=None):
    return fig((img(f"{IMG}/{name}-fr.png"), img(f"{IMG}/{name}-en.png")), cap, shot=True, width=width)


d = Doc("guide", ("Guide de l'utilisateur", "User guide"), "cover-guide.jpg")
d.cover(("Installer mZSH, choisir un thème, composer l'invite, régler le shell et revenir en arrière.",
         "Install mZSH, pick a theme, build your prompt, tune the shell and undo changes."))
d.toc()

# 1
d.opener("1", ("Démarrer", "Getting started"),
         ("Installation, premier lancement et fenêtre principale.", "Installation, first launch and the main window."),
         "start.jpg", ("Démarrer", "Start"))

d.add(title(("Démarrer", "Start"), ("Premier lancement", "First launch")) +
      steps([("Téléchargez le zip sur la page des versions GitHub, décompressez-le et placez <b>mZSH.app</b> dans Applications.",
              "Download the zip from the GitHub releases page, unzip it and move <b>mZSH.app</b> to Applications."),
             ("La fenêtre « Passer à mZSH » montre ce qui a été trouvé. Les clés d'API en clair peuvent aller dans le Trousseau.",
              "The “Switch to mZSH” window shows what was found. Plain-text API keys can go to the Keychain."),
             ("« Sauvegarder et passer à mZSH » lance l'installation. « Plus tard » ne modifie rien.",
              "“Back up and switch to mZSH” installs. “Later” changes nothing.")]) +
      shot2("premier", ("Données d'exemple.", "Sample data."), width="88%") +
      note(("Avec Oh My Zsh déjà installé, son catalogue et vos thèmes, extensions et scripts personnels sont copiés dans mZSH ; le dossier d'origine reste en place. Sans lui, le catalogue est téléchargé depuis GitHub.",
            "If Oh My Zsh is already installed, its catalog and your own themes, plugins and scripts are copied into mZSH and the original folder stays. Without it, the catalog is downloaded from GitHub.")),
      ("Démarrer", "Start"))

d.add(title(("Démarrer", "Start"), ("La fenêtre et l'aperçu", "The window and the preview")) +
      table((["Zone", "Rôle"], ["Area", "Purpose"]),
            [(["Barre latérale", "Apparence (Thèmes, Invite, Apparence iTerm), Shell (Extensions, Alias, Chemins et variables, Options), Application (Sauvegardes, Réglages)"], ["Sidebar", "Appearance (Themes, Prompt, iTerm appearance), Shell (Plugins, Aliases, Paths and variables, Options), Application (Backups, Settings)"]),
             (["Aperçu en direct", "Un vrai zsh dans un dossier d'exemple. Votre historique n'est ni lu ni écrit, et les clés ne lui sont pas transmises."], ["Live preview", "A real zsh in a sample folder. Your history is neither read nor written, and keys are not passed to it."]),
             (["Menu de l'aperçu", "Dossier avec git, dossier simple ou après une erreur"], ["Preview menu", "Folder with git, plain folder or after an error"]),
             (["Agrandir, Détacher", "Agrandit l'aperçu ou l'ouvre dans sa propre fenêtre"], ["Enlarge, Detach", "Makes the preview bigger or opens it in its own window"]),
             (["Essayer dans iTerm", "Ouvre le brouillon dans un onglet (Terminal si iTerm est absent). Le profil iTerm mZSH est alors écrit."], ["Try in iTerm", "Opens the draft in a tab (Terminal if iTerm is missing). The mZSH iTerm profile is written at that point."])]) +
      note(("Rien ne s'applique à votre Terminal avant « Appliquer au Terminal ». « Annuler » revient à la configuration appliquée. Les nouveaux onglets prennent les nouveaux réglages.",
            "Nothing reaches your Terminal until you click “Apply to Terminal”. “Undo” returns to the applied configuration. New tabs pick up the new settings.")),
      ("Démarrer", "Start"))

# 2
d.opener("2", ("Apparence", "Appearance"),
         ("Thèmes, invite et profil iTerm.", "Themes, prompt and iTerm profile."),
         "look.jpg", ("Apparence", "Appearance"), right=True)

d.add(title(("Apparence", "Appearance"), ("Thèmes", "Themes")) +
      shot2("themes", ("Cliquez sur une vignette : l'aperçu change aussitôt.", "Click a thumbnail and the preview changes at once.")) +
      bullets([("Recherche et filtres : tous, Oh My Zsh, les vôtres, compléments, favoris (★).", "Search and filters: all, Oh My Zsh, yours, add-ons, favorites (★)."),
               ("« Importer un thème… » ajoute un fichier <code>.zsh-theme</code>.", "“Import a theme…” adds a <code>.zsh-theme</code> file."),
               ("Clic droit sur un thème : le dupliquer pour le modifier, ou l'afficher dans le Finder. Les vôtres se modifient directement.", "Right-click a theme to duplicate and edit it, or show it in the Finder. Yours can be edited directly."),
               ("Powerlevel10k se télécharge quand vous le choisissez.", "Powerlevel10k is downloaded when you pick it.")]),
      ("Apparence", "Appearance"))

d.add(title(("Apparence", "Appearance"), ("Composer l'invite", "Build the prompt")) +
      shot2("prompt", ("Le thème mZSH et ses blocs.", "The mZSH theme and its blocks.")) +
      table((["Réglage", "Choix"], ["Setting", "Choices"]),
            [(["Style", "Pastilles, Powerline, Sobre ; une ou deux lignes"], ["Style", "Pills, Powerline, Plain; one or two lines"]),
             (["Blocs", "Dossier, Git, Heure, Python, Durée, Erreur, Machine ; à activer et à glisser"], ["Blocks", "Folder, Git, Time, Python, Duration, Error, Machine; switch on and drag"]),
             (["Par bloc", "couleur, gras, à gauche ou à droite"], ["Per block", "color, bold, left or right"]),
             (["Chemin, pictogrammes", "complet, raccourci ou dossier seul ; icônes sur tous les blocs"], ["Path, icons", "full, short or folder only; icons on every block"])]) +
      note(("Les styles Pastilles et Powerline ont besoin d'une police avec ces symboles, comme MesloLGS NF. mZSH ne l'installe pas.",
            "Pills and Powerline need a font that has these symbols, such as MesloLGS NF. mZSH does not install it.")),
      ("Apparence", "Appearance"))

d.add(title(("Apparence", "Appearance"), ("Powerlevel10k et profil iTerm", "Powerlevel10k and iTerm profile")) +
      text("Avec le thème Powerlevel10k, activez « Régler Powerlevel10k depuis mZSH » : ordre et côté des segments, séparateurs, invite transitoire et couleurs. Votre <code>.p10k.zsh</code> n'est pas modifié.",
           "With the Powerlevel10k theme, turn on “Set up Powerlevel10k from mZSH” to change segment order and side, separators, transient prompt and colors. Your <code>.p10k.zsh</code> is not modified.", tags=True) +
      shot2("look", ("La page « Apparence iTerm ».", "The “iTerm appearance” page."), width="92%") +
      bullets([("Six jeux de couleurs, ou l'import d'un fichier <code>.itermcolors</code>.", "Six color schemes, or import an <code>.itermcolors</code> file."),
               ("Police, taille, curseur, opacité.", "Font, size, cursor, opacity."),
               ("Profil par défaut d'iTerm en option, pris en compte à son prochain lancement.", "Optionally the default iTerm profile, from its next launch.")]),
      ("Apparence", "Appearance"))

# 3
d.opener("3", ("Le shell", "The shell"),
         ("Extensions, alias, chemins, clés et options.", "Plugins, aliases, paths, keys and options."),
         "shell.jpg", ("Shell", "Shell"))

d.add(title(("Shell", "Shell"), ("Extensions", "Plugins")) +
      shot2("plugins", ("Un interrupteur par extension.", "One switch per plugin.")) +
      bullets([("Filtres : actives, compléments, les vôtres, Oh My Zsh.", "Filters: enabled, add-ons, yours, Oh My Zsh."),
               ("Suggestions, coloration et complétions se téléchargent à l'activation.", "Autosuggestions, syntax highlighting and completions are downloaded when enabled."),
               ("« Nouvelle extension… » ouvre un éditeur pour vos alias et fonctions.", "“New plugin…” opens an editor for your aliases and functions.")]),
      ("Shell", "Shell"))

d.add(title(("Shell", "Shell"), ("Alias, chemins et clés", "Aliases, paths and keys")) +
      shot2("alias", ("Un alias sans espace dans son raccourci, activable à part.", "An alias has no space in its shortcut and can be switched off.")) +
      shot2("paths", ("Le premier chemin a la priorité ; la coche indique que le dossier existe.", "The first path wins; the check mark shows the folder exists.")) +
      text("La valeur d'une clé secrète va dans le Trousseau. Le fichier généré la relit à l'ouverture de chaque shell. Retirer une clé de la liste ne l'efface pas du Trousseau.",
           "A secret key's value goes to the Keychain. The generated file reads it back when each shell opens. Removing a key from the list does not delete it from the Keychain."),
      ("Shell", "Shell"))

d.add(title(("Shell", "Shell"), ("Options du shell", "Shell options")) +
      shot2("options", ("Comportement de zsh et date de l'historique.", "zsh behavior and history dates.")) +
      text("La complétion peut respecter la casse ou confondre - et _. zsh peut aussi proposer des corrections, et git ignorer les fichiers non suivis pour accélérer l'invite.",
           "Completion can be case sensitive or treat - and _ alike. zsh can also suggest corrections, and git can skip untracked files to speed up the prompt."),
      ("Shell", "Shell"))

# 4
d.opener("4", ("Revenir en arrière", "Going back"),
         ("Sauvegardes, lignes ajoutées par d'autres programmes, désinstallation et réglages.",
          "Backups, lines added by other programs, uninstalling and settings."),
         "safety.jpg", ("Sauvegardes", "Backups"), right=True)

d.add(title(("Sauvegardes", "Backups"), ("Sauvegardes et reprise", "Backups and import")) +
      shot2("sauvegardes", ("La page Sauvegardes.", "The Backups page."), width="92%") +
      bullets([("Une copie avant chaque application, restauration ou désinstallation, et à la demande.", "A copy before every apply, restore or uninstall, and on demand."),
               ("La copie d'avant mZSH est toujours gardée, avec les 30 dernières autres.", "The copy made before mZSH is always kept, along with the last 30 others."),
               ("« Restaurer » remet <code>.zshrc</code>, <code>.p10k.zsh</code> et vos réglages.", "“Restore” brings back <code>.zshrc</code>, <code>.p10k.zsh</code> and your settings."),
               ("« Reprendre » importe les alias, chemins, variables et clés ajoutés à <code>.zshrc</code>. Les clés vont alors dans le Trousseau, y compris celles que vous aviez laissées en clair.",
                "“Import” brings in aliases, paths, variables and keys added to <code>.zshrc</code>. Keys then move to the Keychain, including any you had left in plain text.")]),
      ("Sauvegardes", "Backups"))

d.add(title(("Sauvegardes", "Backups"), ("Tout désinstaller", "Uninstall everything")) +
      steps([("Une sauvegarde est faite.", "A backup is made."),
             ("<code>.zshrc</code> est remplacé par un fichier minimal. En option, vos chemins, variables et alias y sont réécrits. Les autres lignes ne subsistent que dans la sauvegarde.",
              "<code>.zshrc</code> is replaced by a minimal file. Optionally your paths, variables and aliases are written into it. Other lines survive only in the backup."),
             ("Le profil iTerm mZSH est retiré et <code>~/.config/mzsh</code> va à la Corbeille, vos ajouts compris.",
              "The mZSH iTerm profile is removed and <code>~/.config/mzsh</code> goes to the Trash, your additions included."),
             ("Si vous le demandez, Oh My Zsh et <code>.p10k.zsh</code> y vont aussi.", "If you ask, Oh My Zsh and <code>.p10k.zsh</code> go there too.")]) +
      note(("Les clés rangées dans le Trousseau y restent.", "Keys stored in the Keychain stay there.")) +
      note(("Si <code>.zshrc</code> n'est pas encodé en UTF-8, mZSH affiche un message et ne le réécrit pas.",
            "If <code>.zshrc</code> is not UTF-8, mZSH shows a message and leaves it untouched.")),
      ("Sauvegardes", "Backups"))

d.add(title(("Application", "Application"), ("Réglages", "Settings")) +
      shot2("reglages", ("Apparence, langue, mises à jour et catalogue.", "Appearance, language, updates and catalog."), width="92%") +
      bullets([("Thème de l'appli sombre, sable ou automatique ; français, anglais, espagnol, italien.", "Dark, sand or automatic app theme; French, English, Spanish, Italian."),
               ("Taille de l'interface avec <kbd>⌥ +</kbd>, <kbd>⌥ −</kbd>, <kbd>⌥ 0</kbd> ; police très lisible et taille du texte.", "Interface size with <kbd>⌥ +</kbd>, <kbd>⌥ −</kbd>, <kbd>⌥ 0</kbd>; legible font and text size."),
               ("Recherche quotidienne des mises à jour, installation automatique en option.", "Daily update check, optional automatic install.")]),
      ("Application", "Application"))

d.chapter("5", ("Licence et soutien", "License and support"))
d.add(title(("Licence et soutien", "License and support"), ("Libre et gratuit", "Free and open source")) +
      identity("mZSH fait partie du DESKTOP MAC TOOLKIT.", "mZSH is part of the DESKTOP MAC TOOLKIT.") +
      text("mZSH est publié sous <b>licence MIT</b>. Le code est sur <b>github.com/starbudweiser/mZSH</b>. Soutien facultatif : github.com/sponsors/starbudweiser.",
           "mZSH is released under the <b>MIT license</b>. The code is at <b>github.com/starbudweiser/mZSH</b>. Optional support: github.com/sponsors/starbudweiser.", tags=True),
      ("Licence", "License"))
