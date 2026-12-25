# mZSH : guide de l'utilisateur

Version 1.0.0 · macOS 14 ou plus récent (Apple Silicon) · DESKTOP MAC TOOLKIT

mZSH règle zsh et iTerm depuis une fenêtre. Un vrai terminal, dans l'appli, montre le résultat avant que vous l'appliquiez.

## Installation et premier lancement

Il faut git (outils en ligne de commande de Xcode). Téléchargez le zip sur [la page des versions](https://github.com/starbudweiser/mZSH/releases), décompressez-le et placez `mZSH.app` dans Applications.

Au premier lancement, la fenêtre « Passer à mZSH » liste ce qui a été trouvé : thème, extensions, alias, chemins, variables, clés d'API en clair et autres lignes de `.zshrc`. « Plus tard » ne modifie rien. « Sauvegarder et passer à mZSH » copie `.zshrc` et `.p10k.zsh`, puis installe.

- Les clés d'API en clair vont dans le Trousseau, sauf si vous désactivez l'option.
- Si Oh My Zsh est installé, son catalogue et vos thèmes, extensions et scripts personnels sont copiés. Le dossier d'origine reste en place. Sinon le catalogue est téléchargé depuis GitHub.
- Dans `.zshrc`, les réglages repris sont remplacés par le bloc mZSH. Commentaires, lignes vides et autres lignes restent dans leur ordre. Un `export` ou un PATH séparé du bloc par une commande gardée reste à sa place, pour ne pas changer l'ordre d'exécution.
- Une clé laissée en clair reste sur sa ligne.

## La fenêtre et l'aperçu

La barre latérale regroupe l'apparence (Thèmes, Invite, Apparence iTerm), le shell (Extensions, Alias, Chemins et variables, Options) et l'application (Sauvegardes, Réglages).

L'aperçu est un vrai zsh dans un dossier d'exemple : vous pouvez y taper. Votre historique n'est ni lu ni écrit et les clés ne lui sont pas transmises. Son menu propose un dossier avec git, un dossier simple ou une invite après erreur. « Agrandir » et « Détacher » lui donnent plus de place. « Essayer dans iTerm » ouvre le brouillon dans un onglet (dans Terminal si iTerm est absent) et écrit alors le profil iTerm mZSH.

Rien ne s'applique avant « Appliquer au Terminal ». « Annuler » revient à la configuration appliquée. Les nouveaux onglets prennent les nouveaux réglages.

## Thèmes

Cliquez sur une vignette, elle montre l'invite réelle du thème. Vous pouvez chercher, filtrer (Oh My Zsh, Perso, Compléments, favoris), importer un `.zsh-theme`, et par clic droit dupliquer un thème pour le modifier ou l'afficher dans le Finder. Powerlevel10k se télécharge quand vous le choisissez.

## Invite

Avec le thème mZSH :

- style Pastilles, Powerline ou Sobre, sur une ou deux lignes ;
- blocs Dossier, Git, Heure, Python, Durée, Erreur et Machine, à activer et à ordonner en les glissant ;
- pour chaque bloc : couleur, gras, position à gauche ou à droite ;
- chemin complet, raccourci ou dossier seul, et pictogrammes.

Pastilles et Powerline demandent une police avec ces symboles, comme MesloLGS NF, que mZSH n'installe pas. Les autres thèmes dessinent leur propre invite.

Avec Powerlevel10k, activez « Régler Powerlevel10k depuis mZSH » pour changer les segments, les séparateurs, l'invite transitoire et les couleurs. Votre `.p10k.zsh` reste intact.

## Apparence iTerm

Six jeux de couleurs ou un fichier `.itermcolors`, police, taille, curseur, opacité. mZSH écrit son propre profil dynamique ; vous pouvez en faire le profil par défaut, pris en compte au prochain lancement d'iTerm.

## Extensions, alias, chemins

- Extensions : un interrupteur par extension. Suggestions, coloration et complétions sont téléchargées à l'activation. « Nouvelle extension… » ouvre un éditeur.
- Alias : raccourci (sans espace), commande, activé ou non.
- PATH : glissez pour changer la priorité ; une coche indique que le dossier existe.
- Variables : nom et valeur.
- Clés secrètes : la valeur va dans le Trousseau. La retirer de la liste ne l'efface pas du Trousseau.
- Options : casse, `-` et `_`, correction, points d'attente, titre de l'onglet, couleurs de `ls`, collage, dépôts git rapides, date de l'historique.

## Sauvegardes et désinstallation

Une copie est faite avant chaque application, restauration ou désinstallation, et à la demande. La copie d'avant mZSH est toujours gardée, avec les 30 dernières autres. « Restaurer » remet `.zshrc`, `.p10k.zsh` et vos réglages.

« Reprendre » importe les alias, chemins, variables et clés qu'un installateur a ajoutés à `.zshrc`, sans toucher aux commentaires ni à l'ordre des autres lignes. Les nouvelles clés vont dans le Trousseau ; celles que vous avez choisi de laisser en clair ne bougent pas.

« Désinstaller… » fait une sauvegarde, retire le profil iTerm et met `~/.config/mzsh` à la Corbeille, vos ajouts compris. Avec « Garder mes chemins, variables et alias », seul le bloc mZSH de `.zshrc` est remplacé par ces réglages ; le reste du fichier ne change pas. Sans cette option, `.zshrc` est vidé. Oh My Zsh et `.p10k.zsh` ne sont retirés que si vous le demandez. Les clés restent dans le Trousseau.

Si `.zshrc` n'est pas encodé en UTF-8, mZSH affiche un message et ne le réécrit pas.

## Réglages

Thème sombre, sable ou automatique ; français, anglais, espagnol ou italien ; taille de l'interface (`⌥ +`, `⌥ −`, `⌥ 0`) ; police très lisible ; taille du texte ; mises à jour ; mise à jour du catalogue ; accès à `~/.config/mzsh/perso`.

## Licence

MIT. Code : [github.com/starbudweiser/mZSH](https://github.com/starbudweiser/mZSH). Soutien facultatif : [GitHub Sponsors](https://github.com/sponsors/starbudweiser).
