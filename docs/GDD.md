# One Corpse Army: projekt gry

> Tytuł: **One Corpse Army**, nie tłumaczymy go. Nazwa robocza, która została w adresie repozytorium: ZombieRevenge.
> **[P]** = propozycja Claude, autor jeszcze jej nie zatwierdził. Bez znaczka = ustalone z autorem.
> Liczby są punktem startu, poprawimy je po graniu.

## 1. Gra w trzech zdaniach

Jesteś władcą nieumarłych i budzisz się bez armii. Kładziesz pierwszych ludzi własnoręcznie, wskrzeszasz ich
i z garstki głupkowatych zombiaków robisz hordę, która wejdzie po sobie na mury stolicy. Gdy przegrasz, wracasz
do krypty, ulepszasz ją i próbujesz znowu.

- **Gatunek:** roguelike akcji z armią. **Platformy:** PC i telefon (Android).
- **Wygląd:** voxelowy, jak w NewHaven. **Klimat:** mroczny świat, głupkowate zombiaki.
- **Narzędzia:** Godot 4.7.2 i Blender.
- Inspiracją jest motyw Nocnego Króla, ale władca, świat i nazwy są nasze własne.

## 2. Przebieg runu

1. Wychodzisz z krypty, sam.
2. Zwiedzasz strefę: szukasz ofiar, trupów i skarbów.
3. Walczysz, wskrzeszasz poległych, wybierasz ulepszenia na ten run.
4. Pokonujesz bossa strefy i idziesz dalej.
5. Zdobywasz stolicę albo giniesz. Tak czy inaczej wracasz do krypty z duszami.

**Zapis w trakcie runu** (jest): gra zapisuje run sama co 10 sekund, po wyborze ulepszenia, w bramie, w pauzie i przy wyjściu.
W menu pojawia się „Kontynuuj". Śmierć i wygrana od razu kasują zapis, więc nie da się cofnąć porażki. **[P]** Zakupy z krypty
działają od następnego runu. Gdy aktualizacja zmieni mapę, strefa zaczyna się od nowa z tą samą armią i ulepszeniami.

**[P]** Cel: pierwsze runy 10–20 minut, pełny run około godziny, z zapisem w trakcie (ważne na telefonie).

## 3. Władca

- Sterujesz nim osobiście. Walczy wręcz, czaruje i dowodzi.
- Na początku runu jego ciosy są kluczowe. Później główną robotę robi horda, a on dobija, czaruje i kieruje.
- **Pierwszy czar: fala dusz.** Odrzuca i rani wrogów przed władcą, potem musi odpocząć.
- **Wskrzeszanie:** przycisk podnosi wszystkie trupy w kręgu wokół władcy. Same nie wstają.
- Rozkazy: za mną i atak (P2). **[P]** Później: trzymaj pozycję, wchodź na mur.
- Widok z góry, lekko zza pleców. **Kamerę można obracać:** palcem po prawej stronie ekranu, prawym przyciskiem myszy
  albo Q i E. „W górę" na gałce to zawsze „od kamery".
- Telefon: gałka po lewej, ciosy, czar, wskrzeszanie i rozkaz po prawej.
- **Druga szansa:** gdy padnie, raz na run wstaje kosztem części armii. Bez armii nie wstanie. **[P]** Kosztuje połowę armii.

## 4. Horda

- **Wróg jest surowcem.** Na początku wskrzeszasz tylko świeże trupy; krypta odblokowuje kolejne rodzaje.
- **Wielkość hordy:** na początku kilka do kilkunastu, w środku runu 100–200, pod stolicą 500–800, z szalonymi
  ulepszeniami do 1000.
- **Trzyma się razem:** idzie w zwartej grupie za władcą, a w ataku poluje jak wataha na jeden wspólny cel.
- **Limit armii:** władca utrzyma tylko określoną moc nieumarłych. Limit rośnie w trakcie runu.
- **[P]** Z kogo powstał, takim jest nieumarłym:

| Trup | Nieumarły | Rola |
|---|---|---|
| chłop | zombiak | tani tłum |
| myśliwy (jest, sporadycznie w lesie) | łucznik | trzyma dystans i strzela; po śmierci z Pamięcią mięśni strzela dla nas |
| rycerz | upiorny rycerz | mocny, zajmuje dużo limitu |
| zwierzę (ulepszenie krypty) | zombie wilk, niedźwiedź, krowa | szybkość albo siła |

- **[P]** Zombiaki się potykają, gubią głowy i zagapiają. Żarty nie mogą przeszkadzać w słuchaniu rozkazów.

### Kupa trupów

Trupy układają się w wielką kupę i wchodzą po sobie na mury, jak w World War Z.

- **[P]** Wskazujesz mur, horda biegnie i układa się w rampę, a reszta i władca wchodzą po niej.
- **[P]** Wyższy mur wymaga większej hordy: palisada kilkunastu trupów, stolica prawdziwych tłumów.
- **[P]** Obrońcy rozwalają kupę ogniem i wrzątkiem. Opłaca się najpierw ich uciszyć.
- **Jak działa (P1):** bez fizyki. Kto nie może wejść wyżej, kładzie się i staje się schodkiem dla następnych, więc rampa
  rośnie sama. Pierwszy zombiak wchodzi, gdy w kupie leży około: palisada 2 m: 13, mur miasta 3 m: 49, mur zamku 4,5 m: 124,
  mur stolicy 6 m: 187.

## 5. Świat

Świat do zwiedzania, podzielony na strefy o rosnącej trudności. Każda ma inny problem, nie tylko mocniejszych ludzi.

**Zrobione: las i farmy.** Po pokonaniu bossa alarm cichnie i otwiera się zielona brama; do następnej strefy przechodzi cała
armia, ulepszenia, limit i dusze. Alarm liczy się tam od zera.

- **[P] Farmy (P5):** około 90 ludzi, strażnicy o 30% silniejsi. Trzy dzwony: uciekający chłop biegnie do najbliższego i dzwoni
  do trzech razy, a każde uderzenie to +6 alarmu i strażnicy z okolicy. Dzwon można rozwalić kosturem.

- **[P] Miasto:** około 100 ludzi, strażnicy o 50% silniejsi, dwa dzwony, kilku łuczników. Kamienice stoją gęsto, a między nimi są
  uliczki i place. Przez domy nikt nie widzi ani nie bije, a horda rozlewa się po ulicach wokół władcy.

**[P]** Lista stref (autor podał przykład: las, farmy, miasta, zamki, stolica):

| Strefa | Problem |
|---|---|
| Las | mało ludzi, polujesz na pojedyncze ofiary |
| Farmy | dużo słabych trupów, ale dzwon wzywa pomoc |
| Miasto (jest) | wąskie uliczki, horda się korkuje |
| Klasztor | kapłani odsyłają nieumarłych do ziemi |
| Zamek | mury, łucznicy i brama |
| Stolica | wszystko naraz |

- **Alarm:** rośnie z czasem i hałasem, a z nim siła patroli. Zwiedzanie jest dozwolone, ale kosztuje.
- **Skróty:** po pokonaniu bossa możesz zaczynać od dalszej strefy, ale z mniejszą liczbą ulepszeń.
  Są od P5: start wybiera się w krypcie. **[P]** Na farmach zaczynasz sam, z dwoma ulepszeniami i limitem większym o 8, w mieście z czterema i o 16.
- **[P]** Strefa składa się losowo z ręcznie zrobionych kawałków, żeby las się nie znudził. Tak działa P3: 15 kawałków
  po 30 m, las z pasem farmy, na północy polana Łowczego.
- **[P] Alarm w P3:** pasek 0–100. Rośnie z czasem, od krzyków, rogów, fali i wybuchów. Co 20 punktów przychodzi patrol
  (2, 3, 4, 5, 6 strażników), a przy pełnym alarmie następny co 30 s. Patrol szuka władcy, aż go znajdzie.
- **[P] Skrzynie:** trzy na mapie, z boku drogi. Każda daje dodatkowe ulepszenie.
- **[P]** Miejsca „na później": cmentarz widać od pierwszego runu, a korzystasz z niego po odblokowaniu szkieletów.

## 6. Silni przeciwnicy

Stoją na drodze, żeby bez ulepszeń nie było za łatwo. **[P]** Są trudni, ale możliwi do pokonania bez ulepszeń:
każdy ma słabość.

| Przeciwnik [P] | Co robi | Jak go pokonać |
|---|---|---|
| Łowczy (las) | strzela z daleka, zastawia sidła | zapędzić w róg |
| Paladyn (farmy) | rozwala po kilka zombiaków naraz | związać walką osobiście |
| Kat (miasto) | toporem ścina do 7 zombiaków naraz i dobija leżące trupy | odwołać hordę przed zamachem, wrócić, gdy łapie oddech |
| Inkwizytor (klasztor) | pali zwłoki | wskrzeszać szybciej, niż pali |

**Łowczy w P3 [P]:** celuje (czerwona linia, można uskoczyć), ucieka, zostawia sidła i odkopuje tych, którzy go obskoczą.
Po długim biegu musi złapać oddech i wtedy da się go dopaść. W połowie zdrowia wzywa trzech strażników i strzela po trzy
strzały naraz.

**Kat (autor zatwierdził pomysł, liczby to [P]):** 6000 zdrowia. Zamach trwa 1,5 s i pokazuje go czerwone koło. Ścięci nie wstają nawet
z ulepszeniem „Zgubiona głowa"; Zbyszka ratuje garnek. Potem Kat 2,4 s łapie oddech i dostaje prawie trzy razy mocniej niż zwykle.
Między zamachami chodzi do świeżych trupów i ścina je, żeby nie dało się ich wskrzesić. Od połowy zdrowia woła czterech strażników
i kręci młynek dwa razy.

**Paladyn w P5 [P]:** za tarczą bierze od hordy tylko ćwierć obrażeń i miażdży po kilka zombiaków. Gdy władca uderzy go osobiście,
opuszcza tarczę i chce pojedynku: bije w czerwone koło (można uskoczyć), a potem młot więźnie w ziemi i horda ma chwilę na atak.
W połowie zdrowia woła czterech strażników i bierze większy zamach.

**[P]** Pokonanego silnego przeciwnika można wskrzesić na resztę runu.

## 7. Ulepszenia

### W trakcie runu (znikają po nim)

Wybierasz 1 z 3. Wybór jest po 3, 8, 14, 21, 29, 38, 48 i 60 pokonanych oraz ze skrzyń, a bitwa wtedy czeka.

- **5 poziomów:** pierwszy słaby, piąty bardzo mocny. Jedna z trzech kart zawsze ulepsza coś, co już masz, więc w jednym
  runie da się dojść do szczytu z jedną lub dwiema rzeczami.
- **Rzadkość:** każde ulepszenie ma stały kolor. Rzadsze trafia się rzadziej, ale mocniej zmienia grę.
- Liczby wszystkich poziomów są w `src/battle/upgrades.gd`.

| Rzadkość | Ulepszenia |
|---|---|
| Zwykłe (białe) | Grube kości, Dłuższy kostur, Większe stado, Filcowe kapcie, Szeroki gest |
| Rzadkie (niebieskie) | Grobowe espresso, Echo dusz, Wybuchowe zombiaki, Grobowy mróz, Paraliż ze strachu |
| Epickie (fioletowe) | Zgubiona głowa, Sami wstają |

- **Grobowy mróz** (pomysł autora): ludzie blisko hordy tracą zdrowie i zwalniają, na piątym poziomie zamarzają na kość.
  Obrażenia nie zależą od liczby zombiaków.
- **Sami wstają** (pomysł autora): pokonany ma szansę 10–60% wstać sam, w ramach limitu armii. To jedyny wyjątek od zasady,
  że trupy same nie wstają.
- **Paraliż ze strachu** (z pomysłu autora „wrogowie nie uciekają"): ludzie na widok hordy zamierają i nie krzyczą, od
  trzeciego poziomu także strażnicy. Łowczy się nie boi.
- **[P]** Później, razem ze szkieletami: Kości z odzysku, trzy poległe szkielety składają się w kolosa.

### W krypcie (na stałe, za dusze)

Dusze zostawia każdy pokonany: chłop 1, strażnik 2, Łowczy 25, Paladyn 40, Kat 60. Zostają też po przegranej. Liczby są w `src/crypt/crypt.gd`.

- **Stare Kości** (jest, 50 dusz): WSTAŃ! działa też na groby. **[P]** Szkielety są szybkie i kruche, a groby odpowiadają
  dopiero, gdy władca ma już kogoś w armii, żeby pierwszych rekrutów dalej kładł własnoręcznie.
- **Atak i obrona nieumarłych** (są: Ostre zęby i Twarde czaszki): po 5 poziomów, każdy +8%, najwyżej +40%.
- **Pamięć mięśni** (jest, pomysł autora; ceny 60, 90 i 120 dusz [P]): umarli walczą tym, czym za życia. Poziom 1: strażnicy mają
  włócznie i sięgają zza pleców kolegów, a Zbyszek ogłusza patelnią. Poziom 2: chłopi biorą widły i sierpy (+35% obrażeń).
  Poziom 3: myśliwi strzelają z łuków. Szkielety nic nie pamiętają. **[P]** Później w runie: karta wzmacniająca broń,
  pojawia się dopiero z Pamięcią mięśni.
- **Trumna Zbyszka** (jest, 40 dusz): weteran Zbyszek przechodzi do następnego runu i rusza z władcą od początku.
  **[P]** Za każdy przeżyty run (z co najmniej 20 pokonanymi) awansuje, od Świeżaka do Generała Garnka: +12% siły i zdrowia za
  stopień. Gdy padnie, nie awansuje, ale wraca w następnym runie. Sam nie liczy się jako armia: nie kopie grobów i nie daje
  drugiej szansy. Lepszy garnek na głowę może dojść później.
- **[P] Zwierzyniec:** wskrzeszanie zwierząt.
- **[P] Krawiec:** zszywa kilka trupów w jednego wielkiego.
- **[P] Topielec:** wyciąga umarłych z bagien i jezior.

## 8. Menu główne i aktualizacje (od prototypu)

Działają jak w NewHaven, są w grze od pierwszej wersji do pobrania.

**Menu główne:** tytuł, przyciski, wyciszanie muzyki i dźwięków, w rogu numer wersji i aktualizacja. **[P]** Przyciski
prototypu: Graj, Ustawienia, Wyjdź. „Kontynuuj" (gdy jest zapisany run) i „Krypta" już są.

**Aktualizacja:**
1. Menu samo sprawdza, czy jest nowa wersja.
2. Przycisk „Aktualizuj" pobiera małą paczkę z grą zamiast całej aplikacji i pokazuje postęp.
3. Nowa wersja działa po ponownym uruchomieniu gry.
4. Gdy paczka nie wystarczy (np. nowy Godot), gra prosi o pobranie całości. Brak internetu nie blokuje grania.

**Technicznie:** przenosimy z NewHaven `src/core/updater.gd`, `tools/build.sh`, `tools/ci/` i workflow CI. Adresy, nazwa gry
i identyfikator aplikacji Android muszą być własne, żeby obie gry działały obok siebie. Push na `main` uruchamia testy,
a potem publikuje wydanie `nightly` (Android, Windows, Linux i paczki). Zmiany, których paczka nie przeniesie, wymagają
podbicia `BASE_LEVEL`; pilnuje tego CI.

## 9. Co bierzemy z innych gier autora

- **NewHaven:** domy, drzewa, zwierzęta i ludziki. To kod budujący modele, nie pliki z Blendera. Ludziki są tam rysowane
  hurtowo, co jest dobrą bazą dla hordy.
- **Voxel RPG [P]:** szkielety z tarczą i łukiem, Kostny Kolos. Rysowane pojedynczo, dla hordy trzeba je przerobić.
- **Blender [P]:** władca, bossowie i potwory.

## 10. Plan

### Prototyp

| Etap | Co powstaje | Kiedy gotowe |
|---|---|---|
| **P0. Szkielet** ✅ | projekt, menu główne, aktualizacje, wersje na PC i Androida | gra na telefonie aktualizuje się z menu |
| **P1. Test hordy** ✅ | plac z murem, tłum i kupa trupów, licznik płynności | wiemy, ilu nieumarłych uciągnie telefon autora |
| **P2. Walka** ✅ | władca, ciosy, jeden czar, ludzie, wskrzeszanie świeżych trupów, rozkazy | pierwsze 20 zombiaków bawi |
| **P3. Mały run** ✅ | las z kawałkiem farmy, alarm, około 6 ulepszeń, Łowczy, druga szansa | da się wygrać i przegrać |
| **P4. Mała krypta** ✅ | dusze, Stare Kości, atak i obrona | po przegranej chce się kliknąć „jeszcze raz" |
| **P5. Dalej niż las** ✅ | farmy z dzwonami, Paladyn, brama między strefami, Zbyszek, skrót | druga strefa gra się inaczej niż las |

P0 jest pierwszy, bo dzięki niemu każdy następny etap trafia na telefon jednym przyciskiem.
Po P5 doszedł zapis w trakcie runu, a potem Pamięć mięśni i myśliwi w lesie („włócznie super"), a teraz miasto z Katem (zrobione, autor sprawdza).

Po P4 decydujemy, czy gra bawi i co zmienić, zanim zaczniemy robić więcej treści.

### Później

Reszta stref i bossów, stolica, więcej władców **[P]**, pozostałe ulepszenia krypty, muzyka i szlif.

## 11. Największe ryzyka

1. **Telefon i wielka horda.** Zmierzone w P1 na Galaxy S25 Ultra (Adreno 830, z cieniami): 1500 nieumarłych, 119 kl./s,
   mózg hordy 1,7 ms. To jeden z najmocniejszych telefonów, słabszych nie sprawdziliśmy. Walka i ludzie też będą kosztować.
2. **Kupa trupów** działa (P1). Do sprawdzenia: jak wypadnie, gdy obrońcy zaczną ją rozwalać.
3. **Kula śniegowa:** duża armia wygrywa sama. Pilnują tego limit, alarm i silni przeciwnicy.
4. **Za silny władca** i armia jest zbędna, za słaby i start jest nudny. W P2 sprawdza to
   bot w testach: ostrożny z armią wygrywa, samotny atak na strażników kończy się klęską. Czy to bawi, ocenia autor.
5. **Za dużo treści.** Nowe strefy dopiero wtedy, gdy las bawi.
