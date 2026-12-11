#!/bin/zsh
# Construit « mZSH.app », la signe puis l'installe dans INSTALL_DIR. NO_INSTALL=1 : ne pas installer.
# DEV=1 : « mZSH Dev.app » (fr.stephan.mzsh.dev), laissée dans le dossier du projet, jamais installée.
set -euo pipefail
cd "$(dirname "$0")"
APP="mZSH.app"
if [ -n "${DEV:-}" ]; then APP="mZSH Dev.app"; NO_INSTALL=1; fi
DEST="${INSTALL_DIR:-$HOME/Applications/Applications Personnelles}"
swift build -c release
BIN="$(swift build -c release --show-bin-path)"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
ditto "$BIN/mZSH" "$APP/Contents/MacOS/mZSH"
for b in "$BIN"/*.bundle(N); do ditto "$b" "$APP/Contents/Resources/${b:t}"; done
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp assets/AppIcon.icns assets/AtkinsonHyperlegibleNext.ttf assets/OFL.txt "$APP/Contents/Resources/"
for l in fr en es it; do mkdir -p "$APP/Contents/Resources/$l.lproj"; done
if [ -n "${DEV:-}" ]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier fr.stephan.mzsh.dev" -c "Set :CFBundleName mZSH Dev" "$APP/Contents/Info.plist"
fi
"/Volumes/OWC 6To/TAF/DEV/_TOOLS/sign_app.sh" "$APP"
if [ -z "${NO_INSTALL:-}" ]; then
  mkdir -p "$DEST"
  ditto "$APP" "$DEST/$APP"
  echo "Installée : $DEST/$APP"
fi
echo "OK : $APP"
