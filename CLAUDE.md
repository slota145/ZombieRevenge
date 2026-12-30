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
- Trupy wskrzesza przycisk, wszystkie w kręgu wokół władcy; same nie wstają. Pierwszy czar: fala dusz (odrzuca i rani).
- Ulepszenia w runie: częsty wybór 1 z 3, każde ma 5 poziomów (pierwszy słaby, piąty bardzo mocny) i stałą rzadkość z
  kolorem. Wyjątek od „same nie wstają": epickie ulepszenie „Sami wstają".
- Kamerę można obracać.
- Horda ma się trzymać razem, nie rozbiegać (uwaga autora po P2; pilnuje tego `tests/test_battle.gd`).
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

- Tłumy: `src/horde/crowd.gd` to wspólna logika (tablice zamiast węzłów, każdy myśli co 0,13 s), z niej są `horde.gd`
  (nieumarli) i `src/battle/people.gd` (ludzie). `crowd_view.gd` i `crowd.gdshader` rysują cały tłum naraz i animują na
  karcie graficznej. Nie dodawaj węzła na postać.
- Run: `src/battle/battle.gd` to zasady bez obrazu, `battle_scene.gd` obraz i sterowanie. Świat składa `field.gd` z
  kawałków w `pieces.gd`, ulepszenia są w `upgrades.gd`, bossowie dziedziczą
  po `boss.gd` (`huntsman.gd`, `paladin.gd`, `executioner.gd`), dzwony to `bell.gd`, strzały myśliwych i łuczników to `arrows.gd`. Jeden `Battle` to jedna strefa; `next()` przenosi run dalej. Po zmianie liczb puść
  `tests/test_battle.gd`: bot gra w nim cztery runy i wypisuje, jak mu poszło (ma wygrywać, ale nie z pełnym zdrowiem).
  Zrzuty: `tools/screenshot.sh <folder> 1600x720 battle`, farmy z `FARMS=1` z przodu. Farmy sprawdza `tests/test_farms.gd`, miasto
  `tests/test_city.gd` (zdjęcia: `CITY=1`). W mieście `Arena.narrow` pilnuje, żeby nikt nie widział, nie bił i nie ustawiał się przez domy.
- Zapis runu: `src/battle/saved_run.gd` sam zapisuje wszystkie zmienne `Battle`, władcy, obu tłumów, bossa i dzwonów, więc nowa
  zwykła zmienna nie wymaga niczego. Nowa tablica obiektów (jak sidła) wymaga dopisania. Numerów w `enum` ulepszeń, krypty i
  rodzajów trupów nie przestawiamy, nowe dodajemy na końcu. Testy ustawiają własny `SavedRun.file`.
- Rodzaj trupa ma ten sam numer co zawód za życia (`People.Kind` i `Horde.Kind`). Broń trupów (Pamięć mięśni) to
  `Horde.memory`; rysuje ją `crowd.gdshader`. Sprawdza to `tests/test_weapons.gd`, zdjęcia robi `ARMS=1` z `tools/screenshot.sh`.
- Krypta: `src/crypt/crypt.gd` to dusze, ceny i zapis (`user://crypt.cfg`), `crypt_scene.gd` sklep, `crypt_stage.gd` obraz.
  Testy i zrzuty ustawiają własny `Crypt.file`.

## Stan

P0 i P1 zrobione. Telefon autora (Galaxy S25 Ultra) ciągnie 1500 zombiaków w 119 kl./s z cieniami; słabszych telefonów nie
sprawdziliśmy. P2 (walka) autorowi się podoba, horda trzyma się razem. P3 (mały run) też („run fajny"),
po nim doszły poziomy i rzadkość ulepszeń, mróz, strach i samowskrzeszanie; autorowi się podobają. P4 (mała krypta) też („krypta
super"). P5 (farmy, Paladyn, brama między strefami, Zbyszek, skrót) też („farmy super"). Zapis w trakcie runu działa.
Pamięć mięśni autorowi się podoba („włócznie super"). Miasto z Katem zrobione, czeka na ocenę autora. Następna propozycja:
zamek z murami, na które horda wchodzi po sobie. Test hordy jest w ustawieniach.
