# mZSH : architecture

Appli macOS (SwiftUI, Swift Package) qui règle zsh et iTerm. Design : Socle standard. Maquette : `maquettes/detaillees.html`.

## Modules
| Module | Rôle |
|---|---|
| `Config` | `config.json`, seule source des réglages |
| `Generator` | écrit les fichiers zsh à partir de la configuration |
| `Preview` | terminal d'aperçu (SwiftTerm) |
| `Catalog` | thèmes, extensions, compléments, ajouts personnels |
| `Importer` | lecture de la config existante au premier lancement |
| `Backups` | copies, restauration, retour à Oh My Zsh |
| `ITerm` | profil dynamique, jeux de couleurs |
| `Secrets` | clés d'API dans le Trousseau |
| `Updater`, `About`, `Zoom`, `L10n` | communs au toolkit (fr, en, es, it) |

## Fichiers sur le Mac
- `~/.config/mzsh/config.json` : réglages.
- `~/.config/mzsh/init.zsh` et `prompt.zsh` : générés, jamais édités à la main.
- `~/.zshrc` : un bloc `# >>> mZSH >>>` qui charge `init.zsh`. « Appliquer » ne touche pas au reste du fichier. L'installation et la reprise des lignes ajoutées par des installateurs le réécrivent : bloc mZSH, puis lignes non reprises (commentaires et lignes vides hors blocs écartés ; copie dans les sauvegardes).
- `~/Library/Application Support/iTerm2/DynamicProfiles/mZSH.json` : le profil iTerm.
- `~/Library/Application Support/mZSH/Sauvegardes/`.

## Flux
1. Un réglage modifie un brouillon en mémoire.
2. `Generator` écrit ce brouillon dans un dossier temporaire.
3. L'aperçu recharge un vrai `zsh` avec `ZDOTDIR` sur ce dossier.
4. « Appliquer » : contrôle `zsh -n`, sauvegarde, puis remplacement atomique.
5. « Annuler » : retour à la configuration appliquée.

## Aperçu réel
- Un vrai pseudo-terminal dans la fenêtre : on peut taper, essayer les suggestions et les alias.
- Il tourne dans un dossier d'exemple (dépôt git factice). L'historique réel n'est ni lu ni écrit.
- Police, couleurs et curseur viennent du profil en cours de réglage.
- Limite : transparence, flou et quelques détails de rendu sont propres à iTerm. « Essayer dans iTerm » ouvre un onglet avec le brouillon.

## Moteur et catalogue
- Le moteur est celui de mZSH (`engine.zsh`). Il lit le format des thèmes et extensions d'Oh My Zsh.
- Le catalogue (`~/.config/mzsh/catalogue`) est repris d'un `~/.oh-my-zsh` existant, sinon téléchargé depuis le dépôt officiel au premier passage (licence MIT).
- `perso/` (vos thèmes, extensions, bibliothèques) passe avant le catalogue.
- Suggestions, coloration, complétions et Powerlevel10k sont téléchargés dans `ajouts/` quand on les active.
- Un thème Oh My Zsh dessine sa propre invite : l'éditeur de blocs ne vaut que pour le thème mZSH.

## Dépendances
- SwiftTerm (MIT) pour l'aperçu.
- zsh-autosuggestions (MIT), zsh-syntax-highlighting (BSD), Powerlevel10k (MIT), Oh My Zsh (MIT).

## Sécurité
- Les clés ne figurent ni dans `config.json`, ni dans les fichiers générés, ni dans les nouvelles sauvegardes. La sauvegarde d'origine contient `.zshrc` tel quel et reste lisible par vous seul.
- L'aperçu ne reçoit pas les clés.
