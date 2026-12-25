"""mZSH, document « Présentation » (FR | EN)."""
from socle_pdf import *


def shot2(name, cap):
    """Capture dans chaque langue."""
    return fig((img(f"{IMG}/{name}-fr.png"), img(f"{IMG}/{name}-en.png")), cap, shot=True)


d = Doc("presentation", ("Présentation", "Overview"), "cover-presentation.jpg")
d.cover(("Régler zsh et iTerm sur Mac depuis une fenêtre, avec un vrai terminal pour voir le résultat avant de l'appliquer.",
         "Set up zsh and iTerm on your Mac from one window, with a real terminal showing the result before you apply it."))
d.toc()

d.opener("1", ("Pourquoi mZSH", "Why mZSH"),
         ("Changer de thème ou ajouter un alias demande d'ouvrir .zshrc, de retrouver la bonne ligne et d'espérer ne rien casser. mZSH pose ces réglages dans une fenêtre.",
          "Changing a theme or adding an alias means opening .zshrc, finding the right line and hoping nothing breaks. mZSH puts those settings in a window."),
         "why.jpg", ("Présentation", "Overview"))

d.add(title(("Présentation", "Overview"), ("Ce que fait mZSH", "What mZSH does")) +
      cards([("Thèmes et extensions", "Les thèmes et extensions d'Oh My Zsh, chargés par le moteur de mZSH. Les vôtres s'ajoutent à côté et passent avant.",
              "Themes and plugins", "Oh My Zsh themes and plugins, loaded by mZSH's own engine. Yours sit next to them and take priority."),
             ("Aperçu réel", "Un vrai zsh dans la fenêtre, relancé à chaque réglage. Vous pouvez taper dedans.",
              "Live preview", "A real zsh in the window, restarted on every change. You can type in it."),
             ("Invite et terminal", "Un éditeur de blocs pour l'invite, les réglages de Powerlevel10k et un profil iTerm pour les couleurs, la police et le curseur.",
              "Prompt and terminal", "A block editor for the prompt, Powerlevel10k settings, and an iTerm profile for colors, font and cursor."),
             ("Retour possible", "Une copie avant chaque application, et un bouton pour revenir à un Terminal d'origine.",
              "A way back", "A copy before every apply, and one button to return to a stock Terminal.")]) +
      shot2("themes", ("Chaque vignette montre l'invite réelle du thème.", "Each thumbnail shows the theme's real prompt.")),
      ("Présentation", "Overview"))

d.opener("2", ("Comment ça marche", "How it works"),
         ("Au premier lancement, mZSH lit votre configuration et vous la montre. Il attend votre accord avant d'écrire.",
          "On first launch, mZSH reads your setup and shows it to you. It waits for your approval before writing anything."),
         "start.jpg", ("Fonctionnement", "How it works"), right=True)

d.add(title(("Fonctionnement", "How it works"), ("En quatre étapes", "In four steps")) +
      steps([("<b>Constater.</b> Thème, extensions, alias, chemins, variables et clés d'API en clair sont listés.",
              "<b>Review.</b> Theme, plugins, aliases, paths, variables and plain-text API keys are listed."),
             ("<b>Passer à mZSH.</b> Vos fichiers sont copiés, puis .zshrc charge la configuration générée.",
              "<b>Switch.</b> Your files are copied, then .zshrc loads the generated configuration."),
             ("<b>Essayer.</b> Chaque réglage relance l'aperçu. « Essayer dans iTerm » ouvre le brouillon dans un onglet.",
              "<b>Try.</b> Each change restarts the preview. “Try in iTerm” opens the draft in a tab."),
             ("<b>Appliquer.</b> Les fichiers sont contrôlés avec <code>zsh -n</code> avant de remplacer les anciens.",
              "<b>Apply.</b> Files are checked with <code>zsh -n</code> before they replace the old ones.")]) +
      shot2("premier", ("La liste de ce qui a été trouvé (données d'exemple).", "What was found (sample data).")),
      ("Fonctionnement", "How it works"))

d.opener("3", ("Vos fichiers", "Your files"),
         ("Ce que mZSH écrit, ce qu'il garde et ce qu'il copie.",
          "What mZSH writes, what it keeps and what it copies."),
         "safety.jpg", ("Vos fichiers", "Your files"))

d.add(title(("Vos fichiers", "Your files"), ("Ce qui change sur le Mac", "What changes on your Mac")) +
      table((["Emplacement", "Contenu"], ["Location", "Content"]),
            [(["<code>~/.zshrc</code>", "un bloc mZSH, puis les lignes qu'il ne sait pas reprendre"], ["<code>~/.zshrc</code>", "an mZSH block, then the lines it cannot import"]),
             (["<code>~/.config/mzsh</code>", "réglages, fichiers générés, catalogue, vos ajouts"], ["<code>~/.config/mzsh</code>", "settings, generated files, catalog, your additions"]),
             (["Profil iTerm <code>mZSH</code>", "un profil dynamique à part, les vôtres ne bougent pas"], ["<code>mZSH</code> iTerm profile", "a separate dynamic profile, yours stay as they are"]),
             (["Trousseau", "les valeurs des clés d'API que vous choisissez d'y placer"], ["Keychain", "values of the API keys you choose to move there"]),
             (["<code>~/Library/Application Support/mZSH</code>", "les sauvegardes"], ["<code>~/Library/Application Support/mZSH</code>", "the backups"])]) +
      note(("En reprenant .zshrc, mZSH ne conserve ni les commentaires ni les lignes vides situés hors des blocs. Le fichier d'origine reste dans les sauvegardes.",
            "When mZSH rewrites .zshrc, comments and blank lines outside blocks are not carried over. The original file stays in the backups.")),
      ("Vos fichiers", "Your files"))

d.opener("4", ("En bref", "At a glance"),
         ("Fiche technique et limites.", "Specs and limits."),
         "shell.jpg", ("En bref", "At a glance"), right=True)

d.add(title(("En bref", "At a glance"), ("Fiche technique", "Facts and limits")) +
      table((["Sujet", "Détail"], ["Topic", "Detail"]),
            [(["Version", "1.0.0, licence MIT"], ["Version", "1.0.0, MIT license"]),
             (["Système", "macOS 14 ou plus, Apple Silicon"], ["System", "macOS 14 or later, Apple Silicon"]),
             (["Prérequis", "git (outils en ligne de commande de Xcode)"], ["Requires", "git (Xcode command line tools)"]),
             (["Langues", "français, anglais, espagnol, italien"], ["Languages", "French, English, Spanish, Italian"]),
             (["Apparence", "sombre ou sable"], ["Appearance", "dark or sand"])]) +
      h3(("Limites", "Limits")) +
      bullets([("La transparence et certains détails de rendu se jugent dans iTerm.", "Transparency and some rendering details have to be judged in iTerm."),
               ("L'éditeur de blocs ne vaut que pour le thème mZSH. Les autres thèmes dessinent leur propre invite.", "The block editor only applies to the mZSH theme. Other themes draw their own prompt."),
               ("Catalogue et compléments se téléchargent depuis GitHub.", "The catalog and add-ons are downloaded from GitHub.")]),
      ("En bref", "At a glance"))

d.chapter("5", ("Licence et soutien", "License and support"))
d.add(title(("Licence et soutien", "License and support"), ("Libre et gratuit", "Free and open source")) +
      identity("mZSH fait partie du DESKTOP MAC TOOLKIT.", "mZSH is part of the DESKTOP MAC TOOLKIT.") +
      text(["mZSH est publié sous <b>licence MIT</b>. Le code est sur <b>github.com/starbudweiser/mZSH</b>.",
            "Il utilise Oh My Zsh, SwiftTerm et Powerlevel10k (MIT), zsh-autosuggestions (MIT), zsh-syntax-highlighting (BSD) et la police Atkinson Hyperlegible Next (OFL)."],
           ["mZSH is released under the <b>MIT license</b>. The code is at <b>github.com/starbudweiser/mZSH</b>.",
            "It uses Oh My Zsh, SwiftTerm and Powerlevel10k (MIT), zsh-autosuggestions (MIT), zsh-syntax-highlighting (BSD) and the Atkinson Hyperlegible Next font (OFL)."], tags=True) +
      note(("<b>♥ Soutenir le projet</b> est facultatif et ne débloque rien : github.com/sponsors/starbudweiser.",
            "<b>♥ Support the project</b> is optional and unlocks nothing: github.com/sponsors/starbudweiser.")),
      ("Licence", "License"))
