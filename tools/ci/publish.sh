#!/usr/bin/env bash
# Publishes build/ (tools/build.sh) as the GitHub release "nightly": full installs, update packs, version.json.
# version.json goes last, so a game never sees a new build before its pack is there.
# Needs GH_TOKEN with contents: write (CI) and GITHUB_REPOSITORY.
set -euo pipefail

project="$(cd "$(dirname "$0")/../.." && pwd)"
out="$project/build"
tag="nightly"
read -r build commit version < <(python3 -c 'import json,sys; v=json.load(open(sys.argv[1])); print(v["build"], v["commit"], v["version"])' "$out/version.json")
notes="Najnowsza wersja testowa: $version, kompilacja $build (kod $commit).

- Android: pobierz \`OneCorpseArmy.apk\` na telefonie i zainstaluj. Kolejne wersje gra pobiera sama (przycisk „Aktualizuj” w menu).
- Windows / Linux: pobierz i rozpakuj \`OneCorpseArmy-windows.zip\` albo \`OneCorpseArmy-linux.zip\`.

Pliki \`game-*.pck\` i \`version.json\` służą aktualizacjom w grze."

if ! gh release view "$tag" --repo "$GITHUB_REPOSITORY" >/dev/null 2>&1; then
    gh release create "$tag" --repo "$GITHUB_REPOSITORY" --prerelease --title "Wersja testowa (nightly)" --notes "$notes"
fi
gh release upload "$tag" --repo "$GITHUB_REPOSITORY" --clobber \
    "$out/OneCorpseArmy.apk" "$out/OneCorpseArmy-windows.zip" "$out/OneCorpseArmy-linux.zip" \
    "$out/game-android.pck" "$out/game-desktop.pck"
# Up to build 7 the game was called ZombieRevenge and asks for a full download under that name.
cp "$out/OneCorpseArmy.apk" "$out/ZombieRevenge.apk"
gh release upload "$tag" --repo "$GITHUB_REPOSITORY" --clobber "$out/ZombieRevenge.apk"
for old in ZombieRevenge-windows.zip ZombieRevenge-linux.zip; do
    gh release delete-asset "$tag" "$old" --repo "$GITHUB_REPOSITORY" --yes 2>/dev/null || true
done
gh release upload "$tag" --repo "$GITHUB_REPOSITORY" --clobber "$out/version.json"
gh release edit "$tag" --repo "$GITHUB_REPOSITORY" --title "Wersja testowa $version (kompilacja $build)" --notes "$notes"
echo "Published build $build: https://github.com/$GITHUB_REPOSITORY/releases/tag/$tag"
