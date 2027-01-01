# Phoenix (1980) — plan igre

Remake klasičnog arkadnog fixed shootera **Phoenix** (Amstar / Taito Japan 1980, Centuri SAD 1981) u Flutteru za **web** i **Android**, što vjerniji originalu.

- **Klasična verzija je zadana (default).** Neonska verzija je opcionalna u postavkama.
- Novi, odvojeni projekt u `\\DESKTOP-PI0O3HB\Sources\AndroidProjekti\phoenix` (Scramble se ne dira).
- Igra ima 5 faza koje se ponavljaju u krug, s povećanom težinom.
- Cilj: vjerna mehanika, ritam, bodovanje, zvuk i izgled originala, prilagođeno tipkama, mišu i dodiru na mobitelu.
- **Status: implementirano (M0–M7).** Odgovori na pitanja iz poglavlja 0 ugrađeni su u igru; sažetak stanja je u poglavlju 14, a upute za korištenje u `README.md`.

---

## 0. Odluke (odgovoreno prije implementacije)

| # | Pitanje | Odgovor |
|---|---|---|
| 1 | **Orijentacija ekrana** | **Portret**, logično platno 224×256, zaključano na mobitelu |
| 2 | **2 igrača** | **Odmah u prvoj verziji**, naizmjenično (P1 do game overa, zatim P2) |
| 3 | **Domena i Android paket** | Domena `phoenix.working-pig.com`; `applicationId` `hr.workingpig.phoenix` |
| 4 | **Životi i dodatni životi** | **Fiksno kao original:** 3 broda, dodatni životi na 3.000 i 30.000; **bez** podešavanja broja života i pragova u postavkama |
| 5 | **CRT filter u klasičnom stilu** | **Uključen po defaultu**, može se isključiti |
| 6 | **Jezik sučelja** | **Oba:** engleski (default) + hrvatski, prekidač u postavkama |

Prihvaćene tehničke pretpostavke:
- aplikacija se gradi u istom stilu kao Scramble (Flutter, web + Android APK, Cloudflare Pages/GitHub Actions);
- glazba i zvuk su generirani chiptune WAV-ovi u `assets/audio/` (bez originalnih ROM zvukova);
- spriteovi i tileovi su vlastite pixel-art mape prema originalu (bez distribucije ROM sadržaja).

---

## 1. Format ekrana (odlučeno)

Original koristi **vertikalni monitor** (ROT90), raster približno **224 × 256** piksela (28 × 32 tile-a od 8 × 8), s HUD-om u prva 3 reda (24 px).

**Odluka: portretna orijentacija** (zaključana na mobitelu), logično platno **224 × 256** koje se skalira preko cijelog ekrana uz očuvanje omjera; bočne trake su dio zvjezdanog polja, a donji dio ekrana služi za dodirne kontrole. Tako je igra najvjernija originalu.

---

## 2. Istraženi izvori i činjenice o originalu

- Wikipedia: *Phoenix (1980 video game)* — 5 faza, boss brod, shield ~nekoliko sekundi pa ~5 s pauze, 2-way joystick + Fire + Shield.
- Centuri instruction card (PDF) — kontrole, bodovanje, dodatni životi, savjeti.
- KLOV / Arcade Museum — opis, dip sklopke, broj igrača.
- Computer Archeology: *Phoenix* disassembly, RAM/tile/color data — točan tijek faza, bodovanje, shield, jaja, krila, mothership armor i bonus.
- MAME `phoenix.cpp` + MAME driver — hardver: Z80/8085 @ 2.75 MHz, 256 boja, tile grafika 8×8 (bg/fg), TMS36xx (MM6221AA) melodijski IC + diskretni zvuk.

Ključne činjenice:

- Fixed shooter, 1 igrač ili naizmjenično 2 igrača.
- Kontrole: lijevo/desno + **Fire** + **Shield** (nema kretanja gore/dolje).
- 5 faza u krugu: 2 faze malih phoenixa → 2 faze jaja/velikih phoenixa → mothership boss. Nakon toga krug počinje iznova, teže.
- Život se gubi svakim pogotkom bez aktivnog štita. Broj života 3–6 (dip sklopka; default 3).
- Dodatni životi na 3.000 i 30.000 bodova (dip: prvi prag 3.000/4.000/5.000/6.000, drugi 30.000/40.000/50.000/60.000).
- Glazba: **Romance de Amor** na početku igre, **Für Elise** nakon završene faze (obje su javno vlasništvo).
- Zvjezdano pozadinsko polje s pomicanjem prema dolje; tranzicije između faza imaju spiralni fade-in efekt.

---

## 3. Mehanike i pravila

### 3.1 Brod igrača

- Kreće se samo lijevo/desno po donjem dijelu ekrana (originalno ~y = 216–232 od 256).
- Ispaljuje jedan projektil odjednom (kao u originalu); držanje Fire ponavlja hitac kad prethodni nestane/udari, uz kratki cooldown.
- Jedan pogodak bez štita = gubitak života, eksplozija broda, kratka pauza i respawn s kratkom neranjivošću.
- Nema sudara s vlastitim projektilima; sudar s neprijateljem koji ponire također ubija bez štita.

### 3.2 Shield (štit)

- Aktivira se tipkom **Shield** (tap/klik), traje **~4 s** (vrijednost iz originala, provjeriti na ROM-u), zatim slijedi **~5–6 s** regeneracije.
- Dok je aktivan, štiti od neprijateljskih projektila i napadača koji poniru; pri kraju treperi.
- HUD prikazuje stanje štita (spreman / aktivan / punjenje) kao u originalu.
- Shield se resetira na početku svake faze i nakon smrti igrača.

### 3.3 Faze

| Faza | Sadržaj | Ponašanje |
|---|---|---|
| 1 | Formacija malih phoenixa | 16 ptica u formaciji (trokutasta formacija), fade-in sa spiralom; ptice naizmjence rone prema igraču po lukovima, pa se vraćaju u formaciju. |
| 2 | Formacija malih phoenixa | Druga formacija (dijamant), agresivnije ronjenje, brži napadi; isti broj ptica. |
| 3 | Jaja („blue birds” val) | 8 jaja koja se njišu lijevo-desno dok se spuštaju; ako se ne unište na vrijeme, izliježu se u velike phoenixe. |
| 4 | Jaja („pink birds” val) | Isto, ali druga boja/pattern i teži ritam. |
| 5 | Mothership (utvrda) | Veliki brod se spušta odozgo; male ptice povremeno napadaju; treba probiti trup/rotirajuću zaštitnu traku i pogoditi pilota. |

- Nakon 5. faze slijedi eksplozija matičnog broda, ispis bonus bodova, kratka stanka i novi krug od faze 1 s povećanom težinom (brže ronjenje, češći napadi, agresivniji mothership).
- Prijelaz između faza prati original: kratki clear, spirala/fade-in, glazba *Für Elise* nakon završene faze.

### 3.4 Bodovanje (prema originalnoj instruction kartici)

| Meta | Bodovi |
|---|---|
| Mala ptica — čeka u formaciji | 20 |
| Mala ptica — napada / ponire | 40 |
| Mala ptica — u letu / vrh zavoja (bonus eksplozija) | 200 |
| Jaje (dok je još jaje) | 50 |
| Veliki phoenix — sklopljena krila | 100 |
| Veliki phoenix — raširena krila | 100–800 (više što su krila više oštećena) |
| Pogodak krila velikog phoenixa | 20 (krilo se regenerira nakon nekoliko sekundi) |
| Pogodak u tijelo velikog phoenixa | uništenje, bodovi prema stanju krila |
| Mothership — pilot | 100–9.000 (najviše 9.000 ako se pilot pogodi dok je brod još visoko) |

- **Serijski pogoci:** „points are doubled in continuous hits” — uzastopni pogoci bez promašaja povećavaju vrijednost. Točan cap i reset provjeriti prema originalu prije implementacije.
- **Trio bonus:** tri male ptice pogodene određenim trikom u 2–3 s daju **200.000** (umjesto uobičajenih 200 za tri ptice). Točan okidač provjeriti na ROM-u prije uključivanja.
- Rezultat je 6-znamenkasti BCD broj (kao u originalu), HUD prikazuje `SCORE 1`, `HI-SCORE`, `SCORE 2`.
- **High score** se pamti lokalno (po igraču / modu).

### 3.5 Životi i dodatni životi

- **Fiksno kao original:** 3 broda na početku, najviše 6 života; broj života i pragovi se ne podešavaju u postavkama.
- Dodatni život na **3.000** i **30.000** bodova (jednom po pragu), uz zvučnu i vizualnu najavu.
- U 2P modu svaki igrač ima svoje živote i vlastite pragove dodatnih života.
- Game over kad igrač ostane bez brodova; u 2P naizmjeničnom modu tada na red dolazi drugi igrač (s 3 života i pragovima od početka).

### 3.6 Mothership (faza 5) — detalji

- Matični brod se spušta s vrha; vanjski trup i rotirajuća zaštitna traka sastavljeni su od uništivih tileova.
- Pogodak u pojas/trup „otkida” sloj oklopa (ne prolazi odmah); potrebno je prokopati put do pilota.
- Pilot je u središtu; kada je pogođen, slijedi velika eksplozija i ispis bonusa koji opada s preostalom visinom broda (max 9.000), pa prijelaz u novi krug.
- Tijekom bossa povremeno izlaze male ptice koje ometaju igrača.

---

## 4. Upravljanje

- **Dodir (mobile):** povlačenje prstom lijevo/desno po igralištu pomiče brod (relativno, s osjetljivošću); **SHIELD** i **FIRE** (držanje = ponavljanje) zbijeni su jedan uz drugi na donjoj traci (zadano lijevo, u postavkama se bira lijevo/desno), da ih druga ruka (palac) dosegne bez premještanja. Gumbi su poluprozirni i ne prekrivaju igralište.
- **Tipkovnica:** `←`/`→` ili `A`/`D` za kretanje, `Space` ili `Z` za Fire, `Shift` ili `X` za Shield, `P`/`Esc` pauza, `Enter` start/potvrda.
- **Miš:** povlačenje za kretanje + klik na gumbe (kao u Scrambleu).
- **Gamepad (opcionalno kasnije):** lijevo/desno + A = Fire, B = Shield.
- Orijentacija: portret zaključan na mobitelu.

---

## 5. Vizualni stilovi

### 5.1 Klasični (default)

- Logično platno **224 × 256**, tile grid 8 × 8, 28 × 32 tile-a.
- Gornja 3 reda (24 px) su HUD: `SCORE 1`, `HI-SCORE`, `SCORE 2`, broj novčića/kredita, životi (mali brodovi) i shield indikator.
- Pixel-art sprajtovi u duhu originala: mali phoenix (bijelo/plavo/crveno), jaja (plava/roza), veliki phoenix s animacijom krila, mothership s tileovima oklopa i rotirajućom trakom, eksplozije s kaotičnim česticama i ispisom bodova.
- Paleta: crna pozadina, ograničena originalna paleta (bijela, plava, crvena, narančasta, žuta, ljubičasta); rekonstruirati vlastite pixel mape prema referencama (bez distribucije originalnih ROM-ova).
- Zvjezdano polje: nekoliko slojeva zvijezda koje se spuštaju različitim brzinama; spiralni fade-in prijelazi.
- CRT efekt: blage scanline linije, vinjeta i blagi bloom — može se isključiti u postavkama.
- Font: pixel font što bliži originalnom 8×8 fontu (npr. ugrađeni bitmap font ili font u stilu arkade).

### 5.2 Neonski (opcionalno)

- Isti engine, fizika i bodovanje; mijenja se samo render sloj.
- Tamna svemirska pozadina s gradijentima, neonski glow (cyan/magenta/jantar), bloom, čestični trailovi, pulsirajući štit, moderne eksplozije.
- HUD u neonskom stilu, ali s istim informacijama i rasporedom kao klasični.

### 5.3 Prebacivanje stilova

- U postavkama prekidač **„Klasični izgled”** (default uključen) / **„Neonski izgled”**.
- Izbornik, postavke, pauza i povijest rezultata ostaju u zajedničkom neonskom UI stilu (kao Scramble).
- Odabir se pamti između pokretanja.

---

## 6. Zvuk i glazba

- Generirani WAV/chiptune efekti u `assets/audio/` (skripta `tool/generate_audio.py`, kao u Scrambleu):
  - player shot (kratki „pew”), pogodak neprijatelja, eksplozija mala/velika, pogodak u shield, shield on/off, otkazivanje štita, pucanje krila, leženje jajeta, mothership hit (metalni „clank”), mothership eksplozija, dodatni život, game over, start faze, UI klik.
- Glazba:
  - *Romance de Amor* — kratki aranžman na početku igre / atraktu.
  - *Für Elise* — kratki aranžman nakon završene faze.
  - Oba kao mono chiptune u duhu TMS36xx (jednostavni kvadratni/trounkutni tonovi), generirani u WAV ili svirani sekvencerom.
- Postavke: uključi/isključi zvuk i glazbu odvojeno, glasnoća.
- Na webu: audio se otključava prvim dodirom/klikom (web autoplay politika).
- Na Androidu: `audioplayers` (kao Scramble) + `wakelock_plus` za držanje ekrana budnim tijekom igre.
- Haptika na Androidu za pogodak/gubitak života (opcionalno, prekidač).

---

## 7. Arhitektura (po uzoru na Scramble)

```
lib/
  main.dart
  app.dart
  core/
    app_info.dart
    app_theme.dart
    audio/audio_service.dart, sound_effect.dart
    settings/app_settings.dart, settings_controller.dart
    storage/app_storage.dart, score_entry.dart
  game/
    game_config.dart        # dimenzije, podešavanja, palette, bodovi, tajmeri
    game_models.dart        # Player, Shot, Enemy, Egg, Phoenix, Mothership, Particle, Star, HudState
    game_engine.dart        # čista logika, fiksni korak 1/60 s, stanja igre
    stage_patterns.dart     # formacije, putanje ronjenja, raspored jaja, tileovi mothershipa
    classic_painter.dart    # klasični tile/pixel renderer + HUD + CRT
    game_painter.dart       # odabir classic/neon + zajednički sloj
    neon_painter.dart       # neonski glow/particle renderer
  features/
    home/                   # naslov, START 1P/2P, high score, opcije
    game/                   # GameScreen, pause/game over overlay, touch kontrole
    settings/               # stil, zvuk, shield/lives opcije, CRT, haptika
    history/                # tablica rekorda
    how_to_play/            # upute i bodovanje
  widgets/
    neon_button.dart, glass_card.dart, starfield_background.dart
test/
  game/                     # engine, bodovanje, faze, shield, mothership, painter golden
  core/                     # storage, settings
  widget_test.dart
tool/
  generate_audio.py
  generate_icon.py
  release.ps1
```

### 7.1 Engine

- **Fiksni vremenski korak 60 Hz** (`step(dt = 1/60)`), odvojen od rendera; akumulator u `GameScreen` tickeru.
- Deterministički RNG sa seedom (za testove i ponovljivost).
- Ulaz: `left`, `right`, `fire`, `shield` (boolean stanja).
- Stanja: `attract`, `intro` (faza fade-in / glazba), `playing`, `playerDying`, `stageClear`, `mothershipExploding`, `mothershipBonus`, `gameOver`.
- Model entiteta s jasnim hitboxovima (pravokutnici u logical pixelima).
- Svi tajmeri i brojke u `game_config.dart` (lako podešavanje prema originalu).
- Bez Flutter zavisnosti u engineu → brzi unit testovi.

### 7.2 Render

- `CustomPainter` s `Canvas` skaliranjem iz 224×256 u widget veličinu (po potrebi nearest-neighbor / pixel-perfect).
- Klasični renderer crta tileove i sprajtove iz ugrađenih bitmap/mapa (bez vanjskih slika u runtimeu, osim fonta/ikona).
- Neonski renderer koristi iste entitete, crta vektorski/glow stil.
- `RepaintBoundary` oko igrališta, bez alokacija u `paint` petlji gdje je moguće.
- Cilj: stabilnih 60 FPS na webu i Androidu.

---

## 8. Zasloni i tok igre

1. **Home:** Phoenix logo (klasični pixel ili neon), `START 1 PLAYER`, `START 2 PLAYERS`, high score, `How to Play`, `Settings`, `History`, prekidač stila.
2. **Attract / demo (opcionalno u kasnijoj fazi):** originalni način s izmjenom prikaza i demo igrom; za prvu verziju dovoljan statički/animirani attract s uputama.
3. **Game:** igralište + HUD + touch kontrole; pauza na `P`/gumb.
4. **Pause overlay:** nastavi, restart, postavke, izlaz.
5. **Stage clear:** kratki prikaz, glazba, prijelaz u sljedeću fazu/krug.
6. **Game over:** rezultat, upis u high score tablicu ako je rekord, `Play again` / `Home`.
7. **Settings:** klasični/neonski stil, zvuk, glazba, glasnoća, CRT efekt, haptika, jezik (hr/en), reset rekorda. Broj života i pragovi dodatnih života nisu podesivi (fiksno kao original).
8. **How to Play:** kontrole, tablica bodovanja, opis faza i shielda.

---

## 9. Pohrana podataka

- `shared_preferences` (ključevi `phoenix.*.v1`):
  - high score (1P i 2P, uz migraciju sa zajedničkog `phoenix.highScore.v1`),
  - postavke (stil, zvuk, glazba, glasnoća, CRT, haptika, jezik),
  - povijest top 20 rezultata (datum, bodovi, faza, krug, mod, `runId`).
- Model `ScoreEntry` kao u Scrambleu; ponovni upis iste partije (`runId`) ažurira zapis bez duplikata.

---

## 10. Testovi i QA

### Unit testovi (engine)
- Bodovanje: sve vrijednosti iz tablice (20/40/200/50/100/100–800/100–9000), serijsko udvostručenje, cap, reset.
- Dodatni životi: fiksni pragovi 3.000/30.000, jednokratnost, max 6 života.
- Shield: trajanje, cooldown, blokiranje projektila i sudara, reset nakon smrti/faze, vizualni timer.
- Faze: prijelazi 1→2→3→4→5→1, broj neprijatelja po fazi, uvjeti čišćenja.
- Jaja: timer izlijeganja, tranzicija u velikog phoenixa, pogodak jajeta (50).
- Veliki phoenix: pogodak krila (20), regeneracija nakon X s, bodovi tijela ovisno o krilima (100–800).
- Mothership: erozija oklopa, rotirajuća traka, pogodak pilota, formula bonusa (100–9.000), max 9.000, prijelaz u novi krug.
- Game over i 2P naizmjenično.
- Determinizam: isti seed + isti ulazi = isto stanje.

### Render testovi
- Prolazak klasičnog i neonskog renderera kroz sva stanja (uvod, igra, pauza, stage clear, jaja/veliki phoenix, boss/eksplozija/bonus, game over) i kroz razne veličine platna (uključujući prazno) bez grešaka (`test/game/painters_test.dart`).
- Golden snapshotovi nisu uvedeni (razilka piksela po platformama); umjesto njih testiraju se geometrija i logika crtanja kroz engine i modele.

### Widget / integracijski testovi
- Home → start → pauza → postavke → nazad; promjena stila se odmah vidi.
- Touch kontrole: povlačenje pomiče brod, Fire/Shield rade.
- Tipkovnica na webu.
- Audio unlock na webu (ručna provjera u pregledniku).

### Ručna QA (preporučeno prije objave)
- Chrome (desktop i mobile emulacija) + Android APK na uređaju.
- 60 FPS, bez trzanja; provjera zvuka, audio unlocka i orijentacije; dugo igranje kroz više krugova.
- Vizualna usporedba s originalnim snimkama/ROM-om (MAME) za spriteove, paletu i ritam.

---

## 11. Build, release i dokumentacija

- Projekt: `flutter create` u `C:\+Sources\AndroidProjekti\phoenix`, paket npr. `hr.workingpig.phoenix` (ili isti org kao Scramble — potvrditi).
- Verzija: `1.0.0+1`.
- Web: `flutter build web --release --no-web-resources-cdn`.
- Android: `flutter build apk --release --target-platform android-arm64` (portret zaključan u `AndroidManifest.xml`).
- GitHub Actions workflow po uzoru na Scramble `.github/workflows/pages.yml` (Flutter build + `wrangler pages deploy`).
- Ciljana domena: npr. `phoenix.working-pig.com` (potvrditi) + `/download/` za APK kao kod Scramblea.
- `tool/release.ps1` za lokalni build APK + deploy; `tool/generate_audio.py`, `tool/generate_icon.py`.
- `README.md` na hrvatskom: opis, kontrole, pravila, bodovanje, stilovi, build/deploy.

---

## 12. Redoslijed implementacije (milestones)

> Svi milestones (M0–M7) su završeni; pojedinosti su u poglavlju 14.

1. **M0 — Skelet projekta:** Flutter projekt, struktura foldera, tema, `app_settings`/storage, home/settings/how-to-play skeleton, orijentacija, osnovni test setup.
2. **M1 — Jezgrena igra:** engine (fiksni korak, input, stanja), brod, pucanje, shield, životi, game over, starfield, klasični renderer + HUD, tipkovnica/miš/dodir.
3. **M2 — Faze 1–2:** formacije malih phoenixa, fade-in/spirala, ronjenje po lukovima, bodovanje 20/40/200, serijski pogoci, prijelaz faze, *Für Elise* kratko.
4. **M3 — Faze 3–4:** jaja, njišuće putanje, izlijeganje, veliki phoenix, krila (20, regeneracija), bodovi 100–800, balans.
5. **M4 — Faza 5:** mothership tileovi/oklop, rotirajuća traka, pilot, bonus 100–9.000, eksplozija, prelazak u novi krug, skaliranje težine po krugu.
6. **M5 — Sadržaj i poliranje:** glazba (*Romance de Amor*, *Für Elise*), svi zvučni efekti, 2P naizmjenično, high score/history, pauza, postavke, upute.
7. **M6 — Neonski stil:** `neon_painter.dart`, glow/particles, prebacivanje stilova, CRT opcija.
8. **M7 — Finalizacija:** svi testovi (unit/golden/widget), ručna QA na webu i Androidu, ikona/splash, README, release skripta, deploy.

Procjena: M0–M2 čine prvu igrivu verziju; M0–M5 potpuna klasična igra; M6–M7 završna verzija.

---

## 13. Rizici i stvari koje treba verificirati na originalu (MAME/ROM)

- Točna trajanja: shield aktivnost (~3–4 s) i cooldown (~5–6 s), respawn neranjivost.
- Točna pravila serijskog udvostručenja bodova (cap, reset) i trio bonusa 200.000.
- Točne formacije i putanje za sve faze i krugove (disassembly sadrži tablice; prepisati u `stage_patterns.dart`).
- Točan broj i ponašanje jaja/velikih phoenixa u fazama 3 i 4 te razlika između njih.
- Mothership: raspored tileova, broj slojeva oklopa, brzina spuštanja, formula bonusa, spawn malih ptica.
- Točan izgled spriteova i paleta (rekonstruirati iz tile stranica, ne kopirati ROM).
- Ritam i trajanje glazbenih dionica.
- Strane koje nisu dostupne preko `webfetch` (StrategyWiki, arcade-history) — po potrebi koristiti MAME/ROM i Computer Archeology.

---

## 14. Status implementacije

- **Trenutno stanje:** implementirani su M0–M7; projekt je igriv na webu i Androidu.
  - **M0 — skelet:** Flutter projekt (`hr.workingpig.phoenix`), tema, `AppStorage`/`SettingsController`, `Strings` (hr/en), svi ekrani, ikone, fontovi, Android portret.
  - **M1 — jezgra:** `GameEngine` (fiksni korak 1/60 s, deterministički RNG, stanja uključujući `paused`), brod, pucanje, štit (~4 s aktivan, ~5,5 s punjenje, treperenje pri kraju), životi, game over, 2P naizmjenično, zvjezdano polje, klasični renderer + pixel HUD + CRT.
  - **M2 — faze 1–2:** dvije formacije (trokut 1-3-5-7 i dijamant 1-2-3-4-3-2-1), ronjenje kubnim Bezierom, povratak, bodovi 20/40/200, serijski množitelj ×1–×8, trio bonus 200.000 (tri male ptice zaredom u 2,5 s), *Für Elise* nakon faze.
  - **M3 — faze 3–4:** 8 plavih odnosno roza jaja, njišuće spuštanje, izlijeganje (9 s / 7,5 s, kraće s krugom), veliki phoenix s krilima (20 + regeneracija 4 s) i tijelom 100–800.
  - **M4 — faza 5:** matični brod (16×10 tileova), rotirajuća traka od 10 tileova, pilot 2×1, bonus 100–9.000 po visini (korak 100), napadači, eksplozija i bonus prikaz, novi krug s težim parametrima.
  - **M5 — sadržaj:** 16 WAV efekata + *Romance de Amor* i *Für Elise*, audio unlock na webu, 2P, high score (1P/2P) i povijest top 20, pauza (uključujući tijekom uvoda), postavke (zvuk, glazba, glasnoća, haptika, stil, CRT, jezik), upute, povijest, brisanje rekorda.
  - **M6 — neonski stil:** `NeonScenePainter` (gradijenti, neon sjaj, čestice, moderan HUD), prebacivanje u postavkama uz CRT samo za klasični stil.
  - **M7 — finalizacija:** 56 testova (`test/core`, `test/game`, `test/widget_test.dart`), `tool/generate_audio.py`, `tool/generate_icon.py`, launcher ikone, `web/` (PWA manifest, `sw.js` s offline kešom, `_headers`, stranica za preuzimanje), CI i Pages workflowi, `tool/release.ps1`, `README.md`.
- **Provjere:** `flutter analyze` bez problema; `flutter test` — svih 56 testova prolazi; `flutter build web --release --no-web-resources-cdn` i `flutter build apk --release --target-platform android-arm64` prolaze (APK ~19,6 MB).
- **Lokacija:** `\\DESKTOP-PI0O3HB\Sources\AndroidProjekti\phoenix`.
- **Napomene:**
  - Projekt lokalno nije git repozitorij; za deploy kroz GitHub Actions treba `git init` i postaviti secrets (`CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_API_TOKEN` ili `CLOUDFLARE_API_KEY` + `CLOUDFLARE_EMAIL`).
  - `tool/release.ps1` gradi APK lokalno (stabilan potpis) i deploya na Cloudflare Pages; ako nema git repozitorija, build oznaka je heksadecimalni vremenski žig.
  - Ručna QA na stvarnom Android uređaju i u pregledniku (zvuk, audio unlock, 60 FPS, orijentacija) nije provedena u ovoj sesiji.
  - Stvari iz poglavlja 13 (točna trajanja i balans prema ROM-u) vrijedi dodatno provjeriti na MAME/ROM snimkama prije šire objave.
- **Sažetak istraživanja:** ključne činjenice o originalu (faze, bodovanje, shield, životi, zvuk, hardver) nalaze se u poglavljima 2–6; otvorene stvari koje treba provjeriti na MAME/ROM-u navedene su u poglavlju 13.
- **Referentna arhitektura:** Scramble (`S:\lib\game\` i `S:\test\game\`) poslužio je samo kao uzor za strukturu enginea, rendera, testova i build/deploy; Phoenix je zaseban projekt i Scramble nije mijenjan.
