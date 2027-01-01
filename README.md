# Phoenix

Remake klasične arkadne pucačine **Phoenix** (Amstar / Taito 1980, Centuri 1981) u Flutteru za **web** i **Android**. Cilj je što vjernija mehanika, ritam, bodovanje, zvuk i izgled originala, prilagođeni tipkovnici, mišu i dodiru.

- Web (PWA): <https://phoenix.working-pig.com>
- Android APK (arm64): <https://phoenix.working-pig.com/download/>
- Paket: `hr.workingpig.phoenix` · Verzija: `1.0.0+1`

## Značajke

- **5 faza u krugu** s povećanjem težine svakim novim krugom:
  1. Formacija malih phoenixa (trokut) — rone prema igraču po lukovima i vraćaju se u formaciju.
  2. Formacija malih phoenixa (dijamant) — agresivnije ronjenje.
  3. Plava jaja — njišu se dok se spuštaju i izliježu u velike phoenixe.
  4. Roza jaja — brže izlijeganje i teži ritam.
  5. Matični brod — trup od uništivih tileova, rotirajuća zaštitna traka, pilot u sredini i napadači.
- **Klasični izgled je zadani**; neonski stil je opcionalan u postavkama.
- **CRT efekt** (blage scanline linije, vinjeta, sjaj) uključen po defaultu, može se isključiti.
- **1 igrač i 2 igrača naizmjenično** (P1 igra do game overa, zatim P2).
- **High score** zasebno za 1P i 2P te **povijest top 20 rezultata** (bodovi, faza, krug, mod, datum).
- **Dvojezično sučelje**: engleski (default) i hrvatski.
- Zvuk i glazba: generirani chiptune efekti, *Romance de Amor* na početku igre i *Für Elise* nakon završene faze.
- Radi offline kao PWA zahvaljujući vlastitom service workeru (`web/sw.js`).

## Kontrole

| Radnja | Tipkovnica | Dodir / miš |
|---|---|---|
| Kretanje lijevo/desno | `←`/`→` ili `A`/`D` | povlačenje prsta/miša po igralištu |
| Pali | `Space` ili `Z` (držanje ponavlja hitac) | držanje gumba **PALI** |
| Štit | `Shift` ili `X` | dodir gumba **ŠTIT** |
| Pauza / nastavak | `P` ili `Esc` | gumb za pauzu |
| Nastavak iz pauze | `Enter` | gumb **NASTAVI** |
| Ispočetka / nakon game overa | `Enter` | gumb **ISPOCETKA** / **NOVA IGRA** |

Gumbi **PALI** i **ŠTIT** zbijeni su jedan uz drugi: zadano su na lijevoj strani donje trake, a u **Postavkama → Raspored gumba** možeš ih prebaciti na desnu stranu. Tako jednom rukom povlačiš po igralištu i pomičeš brod, a palcem druge ruke držiš PALI i pritisneš ŠTIT.

Pauza radi i tijekom uvodne animacije faze. Na mobitelu je orijentacija zaključana na portret.

## Pravila

### Brod i štit

- Brod se kreće samo lijevo/desno pri dnu ekrana i ispaljuje **jedan projektil odjednom**; držanje gumba za paljbu ponavlja hitac kad prethodni nestane ili pogodi cilj.
- Svaki pogodak bez aktivnog štita (projektil ili roneća ptica) odnosi jedan život uz eksploziju i kratku stanku; nakon respawna slijedi kratka neranjivost.
- **Štit** traje oko **4 s** (pri kraju treperi), zatim slijedi punjenje od oko **5,5 s**. Dok je aktivan, blokira neprijateljske projektile i uništava ptice koje udare u brod.
- Štit se resetira na početku svake faze i nakon smrti igrača.

### Životi (fiksno kao u originalu)

- Broj života je **3** (bez podešavanja u postavkama).
- Dodatni životi dobivaju se na **3.000** i **30.000** bodova, svaki jednom po pragu. Najviše se može imati 6 života.
- U 2P modu svaki igrač ima svoje živote i svoje pragove dodatnih života.

### Bodovanje

| Meta | Bodovi |
|---|---|
| Mala ptica — čeka u formaciji | 20 |
| Mala ptica — ponire prema igraču | 40 |
| Mala ptica — vraća se u formaciju | 200 |
| Jaje | 50 |
| Veliki phoenix — sklopljena krila | 100 |
| Veliki phoenix — otvorena krila | 100 + 100 × oštećenje krila (100–800) |
| Pogodak krila velikog phoenixa | 20 (krilo se regenerira nakon 4 s) |
| Matični brod — tile oklopa ili trake | 20 |
| Matični brod — pilot | 100–9.000 (više što je brod viši u trenutku pogotka) |
| Trio bonus (tri male ptice zaredom unutar 2,5 s, u fazama formacije) | 200.000 |

- **Serijski pogoci:** svaki uzastopni pogodak bez promašaja udvostručuje vrijednost (×1 → ×2 → ×4 → ×8, najviše ×8). Promašaj (metak izađe iznad HUD-a) ili smrt prekidaju niz.
- Rezultat je ograničen na 999.999.
- U fazama 3–5 množitelj vrijedi za sve pogotke, ali trio bonus se dodjeljuje samo za male ptice u fazama formacije (1–2).

### Faze i prijelazi

- Faza je očišćena kad su svi neprijatelji (u fazama s jajima: sva jaja, veliki phoenixi i napadači) uništeni. Nakon toga slijedi kratki prijelaz uz *Für Elise*, uvodna animacija i nova faza.
- Nakon pete faze (pogodak pilota): eksplozija matičnog broda, ispis bonusa, pa novi krug od faze 1 s većom težinom (brže ronjenje, više napadača, brži štitni prsten, brže izlijeganje jaja).

## Izgled i zvuk

- **Klasični stil** (default): crna pozadina, pixel-art sprajtovi ograničene palete, pixel font, tile HUD u prvih 24 px (`SCORE 1`, `HI-SCORE`, `SCORE 2`, životi, štit), zvjezdano polje i spiralni fade-in.
- **Neonski stil**: isti engine i pravila, drugi render sloj — gradijenti, neon sjaj, čestice i moderni HUD.
- **CRT efekt** radi samo u klasičnom stilu i može se isključiti u postavkama.
- **Zvuk**: svi efekti i dvije glazbene dionice su generirani chiptune WAV-ovi u `assets/audio/` (skripta `tool/generate_audio.py`). Na webu se audio otključava prvim dodirom/klikom. Zvuk, glazba i glasnoća odvojeno se podešavaju; na Androidu se može uključiti i haptički odziv.
- Tijekom igre ekran se drži budnim (`wakelock_plus`), a odlazak aplikacije u pozadinu automatski pauzira igru.

## Postavke

- Zvuk (uključeno/isključeno), glazba (uključeno/isključeno), glasnoća.
- Vibracija (haptika).
- Klasični izgled (isključeno = neonski).
- CRT efekt.
- Jezik: engleski (default) / hrvatski.
- Brisanje svih rekorda i povijesti (uz potvrdu) te pregled uputa i podataka o igri.

Broj života i pragovi dodatnih života namjerno **nisu** podesivi — jednaki su originalu.

## Projekt i arhitektura

```
lib/
  main.dart                      pokretanje, učitavanje postavki i zvuka
  app.dart                       MaterialApp, tema, početni ekran
  core/
    app_info.dart                naziv, verzija, poveznice
    i18n/strings.dart            prijevodi (hr/en)
    theme/app_theme.dart         boje, tema, fontovi
    audio/                       AudioService (efekti + glazba), SoundEffect
    settings/                    AppSettings, SettingsController
    storage/                     AppStorage (shared_preferences), ScoreEntry
  game/                          engine i render (bez ovisnosti o widgetima)
    game_config.dart             dimenzije (224×256), bodovi, tajmeri, paleta
    game_models.dart             PlayerShot, Enemy, Egg, BigPhoenix, Mothership, ...
    stage_patterns.dart          formacije, jaja, raspored matičnog broda
    game_engine.dart             logika, fiksni korak 1/60 s, deterministički RNG
    classic_painter.dart         klasični pixel renderer + HUD + CRT
    neon_painter.dart            neonski renderer
    game_painter.dart            odabir stila i skaliranje logičkog platna
    pixel_font.dart              bitmap font za HUD i letjelice
  features/
    home/                        početni izbornik
    game/                        GameScreen, pauza, game over, kontrole
    settings/                    postavke
    history/                     povijest top 20
    how_to_play/                 upute i bodovanje
  widgets/                       NeonButton, GlassCard, StarfieldBackground
test/
  core/storage/app_storage_test.dart
  game/game_engine_test.dart     bodovanje, štit, životi, faze, boss, 2P, težina
  game/stage_generator_test.dart formacije, jaja, matični brod
  game/painters_test.dart        klasični i neonski renderer u svim stanjima
  widget_test.dart               ekrani, postavke, povijest, igra, kontrole
tool/
  generate_audio.py              generira WAV efekte i glazbu
  generate_icon.py               generira ikone (Android/web)
  release.ps1                    analiza, testovi, web + APK build i deploy
web/                             index.html, manifest, sw.js, _headers, download/
assets/
  audio/                         18 generiranih WAV datoteka
  fonts/                         Orbitron, Rajdhani
  icon/                          icon.png, icon_foreground.png
android/                         Android projekt (portret, launcher ikone)
.github/workflows/               CI (analiza, testovi, web build) i Pages deploy
```

### Engine

- Fiksni vremenski korak **1/60 s** (`GameEngine.advance`), neovisan o brzini rendera; `GameScreen` ga pokreće preko `Ticker`a.
- Deterministički RNG sa seedom (zadano `1980`) — isti seed i isti ulazi daju isto stanje.
- Stanja: `attract`, `intro`, `playing`, `playerDying`, `stageClear`, `mothershipExploding`, `mothershipBonus`, `gameOver`, `paused`.
- Logičko platno je **224×256** piksela (28×32 tile-a), HUD zauzima prva 24 px; `GamePainter` ga skalira uz očuvanje omjera stranica.
- Svi callbackovi (pogoci, eksplozije, štit, glazba, dodatni život, game over, promjena igrača) odvojeni su od zvuka i vrište se kroz `GameEngine`, pa engine radi i u testovima bez Flutterovih plugina.

## Pokretanje

Potreban je Flutter (razvijeno i testirano s Flutter 3.47 / Dart 3.13).

```powershell
flutter pub get
flutter run -d chrome          # web
flutter run -d android         # Android uređaj ili emulator
```

## Testovi i analiza

```powershell
dart format lib test
flutter analyze
flutter test
```

Testovi ne ovise o inicijaliziranom `AudioService`u (svi zvučni pozivi su sigurni no-op kada servis nije pokrenut) i ne trebaju mrežu.

## Build

```powershell
flutter build web --release --no-web-resources-cdn
flutter build apk --release --target-platform android-arm64
```

- Web build izlazi u `build/web` (APK se kopira u `build/web/downloads/`).
- Servisni radnik i `_headers` dolaze iz `web/`; Flutterov zastarjeli `flutter_service_worker.js` ne koristi se.
- Android: `minSdk`/`targetSdk` iz Flutter predloška, `applicationId` `hr.workingpig.phoenix`, orijentacija zaključana na portret (`AndroidManifest.xml`).

## Izdanje i deploy

### Lokalno izdanje (`tool/release.ps1`)

```powershell
powershell -ExecutionPolicy Bypass -File tool\release.ps1
# ili bez testova:  ... -SkipTests
```

Skripta:
1. čita verziju iz `pubspec.yaml`,
2. pokreće `flutter analyze` i `flutter test`,
3. gradi web (PWA) i Android APK (arm64),
4. kopira APK u `build/web/downloads/phoenix-<verzija>-<build>.apk` i `phoenix-latest.apk`,
5. popunjava `build/web/download/index.html` (verzija i poveznica na APK),
6. dodaje `?v=<build>` na `index.html`, `flutter_bootstrap.js`, `main.dart.js` i `sw.js` (cache-bust),
7. deploya `build/web` na Cloudflare Pages (`wrangler pages deploy`, projekt `phoenix`).

APK se **namjerno gradi lokalno**: svaki CI runner ima novi debug potpis pa bi Android odbio instalaciju preko postojeće aplikacije. Zato `release.ps1` treba pokrenuti prije pusha (ili barem jednom) kako bi produkcija imala APK; CI ga zatim samo preuzme s produkcije i sačuva tijekom deploya. Za `wrangler` je potrebna Cloudflare prijava (`npx wrangler login`) ili `CLOUDFLARE_API_TOKEN`/`CLOUDFLARE_ACCOUNT_ID` u okruženju.

Build oznaka je kratki git SHA; ako projekt nije u git repozitoriju, koristi se heksadecimalni vremenski žig.

### GitHub Actions

- `.github/workflows/ci.yml` — na push/PR: format provjera, `flutter analyze`, `flutter test`, web build.
- `.github/workflows/pages.yml` — na push u `main` (ili ručno): analiza, testovi, web build, preuzimanje postojećeg APK-a s produkcije, popuna stranice za preuzimanje, cache-bust i deploy na Cloudflare Pages.

Potrebni secrets u GitHub repozitoriju: `CLOUDFLARE_ACCOUNT_ID` i `CLOUDFLARE_API_TOKEN` (ili `CLOUDFLARE_API_KEY` + `CLOUDFLARE_EMAIL`). Projekt na Cloudflare Pages zove se `phoenix`, domena `phoenix.working-pig.com`.

## Generiranje sadržaja

```powershell
python tool\generate_audio.py     # svi WAV-ovi u assets/audio/
python tool\generate_icon.py      # ikone aplikacije i weba
dart run flutter_launcher_icons   # Android/web launcher ikone iz assets/icon/
```

- `generate_audio.py` koristi samo standardnu Python biblioteku (bez vanjskih paketa).
- Ikone i spriteovi su vlastiti pixel-art; u projektu nema ROM sadržaja, originalnih grafika ni zvukova.
- Glazba (*Romance de Amor*, *Für Elise*) je javno vlasništvo i ovdje je aranžirana kao jednostavan chiptune.

## Napomena o autorskim pravima

Igra je napravljena kao homage originalu *Phoenix* (1980.). Naziv i prava na original pripadaju njihovim vlasnicima; ovaj projekt je nekomercjalan i ne sadrži nikakav kod, grafiku ni zvuk iz originalne arkadne mašine ili ROM-a.
