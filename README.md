# One Corpse Army

Voxelowy roguelike o władcy nieumarłych, który zaczyna od jednego trupa, a kończy z hordą pod murami stolicy
(Godot 4.7.2, PC i Android). Repozytorium nosi starą, roboczą nazwę.

- Projekt gry i plan: [docs/GDD.md](docs/GDD.md)

## Pobieranie i aktualizacje

Najnowsza wersja testowa leży w wydaniu [`nightly`](https://github.com/slota145/ZombieRevenge/releases/tag/nightly):
`OneCorpseArmy.apk` na Androida, Windows i Linux jako `.zip`. CI publikuje je po każdym pushu na `main`.

Zainstalowana gra aktualizuje się z menu przyciskiem „Aktualizuj": pobiera małą paczkę z grą zamiast całej aplikacji.
Nowa wersja działa po ponownym uruchomieniu. Paczka nie przenosi zmian w `project.godot`, `export_presets.cfg`,
`src/core/updater.gd` ani nowej wersji Godota. Wtedy trzeba podbić `BASE_LEVEL` w `src/core/updater.gd`, a gra poprosi
o pobranie całości. CI nie opublikuje wersji, jeśli o tym zapomnisz.

## Dla twórców

| Co | Jak (Linux) |
|---|---|
| Testy bez okna | `tests/run_tests.sh` |
| Zrzuty menu i hordy, a z `battle` bitwy | `tools/screenshot.sh [folder] [rozmiar, np. 1600x720] [battle]` |
| Wszystkie wersje gry | `tools/build.sh` → `build/` |
| Dźwięki | `python3 tools/make_sounds.py` |
| Ikona | `xvfb-run -a godot --path . -s res://tools/make_icon.gd` |

APK jest podpisany publicznym kluczem testowym (`tools/android/debug.keystore`). To nie jest klucz do Google Play.
