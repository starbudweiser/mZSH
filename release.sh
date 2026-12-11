#!/bin/zsh
# Publie une version : compile, notarise (Apple), zippe puis crée la release GitHub.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)"
TAG="v$VERSION"
DIST="$PWD/dist"
git diff --quiet && git diff --cached --quiet || { echo "Modifications non commitées." >&2; exit 1; }
! git rev-parse "$TAG" >/dev/null 2>&1 || { echo "La version $TAG existe déjà." >&2; exit 1; }
swift test
NO_INSTALL=1 ./build_app.sh
DIST="$DIST" "/Volumes/OWC 6To/TAF/DEV/_TOOLS/notarize_app.sh" mZSH.app
ZIP="$DIST/mZSH-$VERSION.zip"
mv "$DIST/mZSH.zip" "$ZIP"
(cd "$DIST" && shasum -a 256 "${ZIP:t}" > "${ZIP:t}.sha256")
git tag "$TAG" && git push -q origin "$TAG"
python3 "/Volumes/OWC 6To/TAF/DEV/_TOOLS/release_notes.py" mZSH "$VERSION" --sha "$ZIP.sha256" -o "$DIST/notes.md"
gh release create "$TAG" "$ZIP" "$ZIP.sha256" --title "mZSH $VERSION" --notes-file "$DIST/notes.md"
