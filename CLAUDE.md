# One Corpse Army: notatki dla Claude Code

## Jak rozmawiamy (życzenie autora, dotyczy każdej sesji)

- Po polsku, w sposób miły, przyjacielski i zabawny. Żarty i „:D” mile widziane.
- Szczerze: jeśli jakiś pomysł Ci się nie podoba, napisz to wprost i powiedz dlaczego.

## Ustalone z autorem

- **Tytuł gry: One Corpse Army.** Nie tłumaczymy go na polski. Repo i identyfikator aplikacji Android zostają przy starej
  nazwie roboczej (ZombieRevenge), żeby działały aktualizacje i instalacja na starą wersję.
- Pomysł: gracz jest władcą nieumarłych w klimacie Nocnego Króla. Zaczyna od bardzo małej skali, wskrzesza
  coraz więcej nieumarłych i stopniowo powiększa armię, aż da radę pokonać stolicę ludzi.
- Zróżnicowany świat.
- Grafika voxelowa, jak w grze autora NewHaven. Można używać assetów z NewHaven.
- Narzędzia: Godot 4.7.2 i Blender.
- Gracz steruje władcą osobiście, armia idzie za nim.
- Platformy: PC i telefon.
- Klimat: mroczny świat z głupkowatymi zombiakami.
- Roguelike: runy, a pomiędzy nimi ulepszenia w krypcie.
- Władca dowodzi, czaruje i walczy wręcz.
- Run zaczyna się bez armii: pierwszych rekrutów gracz musi położyć własnoręcznie.
- Na początku można wskrzeszać tylko świeże trupy. Krypta daje też nowe możliwości, np. wskrzeszanie
  starych zmarłych (szkielety z cmentarza).
- Świat do zwiedzania podzielony na różne strefy o rosnącej trudności, na końcu stolica. Przykład autora:
  las, farmy, miasta, zamki, stolica (konkretne strefy do wymyślenia).
- Zbyszek: weteran, który przechodzi do następnego runu; odblokowuje go ulepszenie krypty.
- Poziom alarmu ludzi, który rośnie z czasem i hałasem.
- Skróty: po pokonaniu bossa można zaczynać run od dalszej strefy, ale z mniejszą liczbą ulepszeń.
- Gdy władca padnie, może wstać kosztem części armii.
- Na drodze stoją naprawdę silni przeciwnicy, żeby bez ulepszeń nie było za łatwo.
- Krypta ma też proste ulepszenia: atak i obrona wskrzeszanych trupów.
- Trupy potrafią ułożyć się w wielką kupę i wejść po sobie np. na mury (jak w World War Z).
- Limit wielkości armii, który rośnie w trakcie runu.
- Władca wstaje raz na run; bez armii nie wstanie.
- Ulepszenia ataku i obrony mają kilka poziomów i górny limit.
- Menu główne i system aktualizacji jak w NewHaven są w grze od prototypu.

## Dokumenty

- **Projekt gry: `docs/GDD.md`** (z planem etapów). Znaczek [P] to propozycja Claude, której autor jeszcze nie zatwierdził.
  Nową decyzję autora zapisz tam od razu.

## Git

- Autor dał **ogólną zgodę na scalanie do `main` bez pytania**.

- Push na `main` publikuje wersję dla graczy (wydanie `nightly`), więc trafia tam tylko kod z zielonymi testami.

## Zasady w kodzie

- Kod i commity po angielsku, dokumenty i teksty w grze po polsku. Statyczne typowanie wszędzie (brak typu to błąd).
- Przed commitem `tests/run_tests.sh`; przy zmianach wyglądu obejrzyj `tools/screenshot.sh`, także w rozmiarze telefonu 1600x720.
- Pliki `*.uid` i `*.import` commitujemy, `.godot/` i `build/` nie.
- Zmiana `project.godot`, `export_presets.cfg`, `src/core/updater.gd` albo wersji Godota wymaga podbicia `BASE_LEVEL`
  w `src/core/updater.gd` i pełnego pobrania gry. Dlatego ustawienia robimy w miarę możliwości w kodzie (np. szyny dźwięku).
- Repo jest publiczne: bez danych prywatnych i materiałów z cudzych gier.

- Horda: `src/horde/horde.gd` to sama logika (tablice zamiast węzłów, każdy zombiak myśli co 0,13 s), `horde_view.gd`
  i `horde.gdshader` rysują całość naraz i animują na karcie graficznej. Nie dodawaj węzła na zombiaka.

## Stan

P0 i P1 zrobione. Telefon autora (Galaxy S25 Ultra) ciągnie 1500 zombiaków w 119 kl./s z cieniami; słabszych telefonów nie
sprawdziliśmy. Następny etap: P2, walka. Zacznij go, gdy autor da znać.
