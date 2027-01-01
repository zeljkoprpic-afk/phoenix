import '../settings/app_settings.dart';

/// Prijevodi sučelja (hrvatski i engleski).
class Strings {
  const Strings(this.language);

  final AppLanguage language;

  String _t(String hr, String en) => language == AppLanguage.hr ? hr : en;

  // Općenito / Home
  String get back => _t('Natrag', 'Back');
  String get close => _t('Zatvori', 'Close');
  String get highScoreLabel => _t('NAJBOLJI REZULTAT', 'HIGH SCORE');
  String get start1p => _t('IGRAJ 1 IGRAČA', 'START 1 PLAYER');
  String get start2p => _t('2 IGRAČA', 'START 2 PLAYERS');
  String get history => _t('POVIJEST REZULTATA', 'SCORE HISTORY');
  String get settings => _t('POSTAVKE', 'SETTINGS');
  String get howTo => _t('KAKO IGRATI', 'HOW TO PLAY');
  String get homeHint =>
      _t('POVUCI  •  PALI  •  ŠTIT', 'DRAG  •  FIRE  •  SHIELD');
  String get tagline =>
      _t('KLASIČNA ARKADNA PUCAČINA', 'CLASSIC ARCADE SHOOTER');

  // Postavke
  String get settingsTitle => _t('POSTAVKE', 'SETTINGS');
  String get sectionGame => _t('IGRA', 'GAME');
  String get sound => _t('Zvuk', 'Sound');
  String get soundSub => _t(
    'Efekti za pucanje, eksplozije, štit i dodatni život.',
    'Effects for shots, explosions, shield and extra life.',
  );
  String get music => _t('Glazba', 'Music');
  String get musicSub => _t(
    'Romance de Amor na početku i Für Elise nakon faze.',
    'Romance de Amor at the start and Für Elise after a stage.',
  );
  String get volume => _t('Glasnoća', 'Volume');
  String get volumeSub => _t(
    'Zajednička glasnoća zvuka i glazbe.',
    'Shared volume for sound and music.',
  );
  String get haptics => _t('Vibracija', 'Vibration');
  String get hapticsSub => _t(
    'Kratki odziv na pogodak i gubitak broda.',
    'Short feedback on hit and ship loss.',
  );
  String get crtEffect => _t('CRT efekt', 'CRT effect');
  String get crtEffectSub => _t(
    'Blage scanline linije i vinjeta u klasičnom stilu.',
    'Subtle scanlines and vignette in classic style.',
  );
  String get classicLook => _t('Klasični izgled', 'Classic look');
  String get classicLookSub => _t(
    'Zadano: grafika u duhu originalnog Phoenixa (1980.). Isključi za neonski stil.',
    'Default: graphics in the spirit of the original Phoenix (1980). Turn off for neon style.',
  );
  String get sectionLanguage => _t('JEZIK', 'LANGUAGE');
  String get languageHr => 'Hrvatski';
  String get languageEn => 'English';
  String get sectionControls => _t('UPRAVLJANJE', 'CONTROLS');
  String get controlTouch => _t(
    'Dodir: povuci prstom lijevo-desno po igralištu za kretanje broda.',
    'Touch: drag left-right across the playfield to move the ship.',
  );
  String get controlButtons => _t(
    'Gumbi PALI i ŠTIT: drži PALI za paljbu, pritisni ŠTIT za štit.',
    'FIRE and SHIELD buttons: hold FIRE to shoot, tap SHIELD to raise the shield.',
  );
  String get controlsSide => _t('Raspored gumba', 'Button layout');
  String get controlsSideSub => _t(
    'Strana na kojoj su gumbi PALI i ŠTIT.',
    'Side where the FIRE and SHIELD buttons are placed.',
  );
  String get controlsSideLeft => _t('Lijevo', 'Left');
  String get controlsSideRight => _t('Desno', 'Right');
  String get controlKeyboard => _t(
    'Tipkovnica: ← → ili A D za kretanje, Space ili Z za paljbu, Shift ili X za štit, P ili Esc za pauzu.',
    'Keyboard: ← → or A D to move, Space or Z to fire, Shift or X for shield, P or Esc to pause.',
  );
  String get controlMouse => _t(
    'Miš: povuci lijevo-desno za kretanje, klikni gumbe PALI i ŠTIT.',
    'Mouse: drag left-right to move, click the FIRE and SHIELD buttons.',
  );
  String get sectionAbout => _t('O IGRI', 'ABOUT');
  String get aboutText => _t(
    'Phoenix (1980.) — vjerna remake verzija klasične arkadne fixed shootera: 5 faza u krugu, štit, jaja i veliki phoenixi te matični brod. Rekordi se spremaju lokalno.',
    'Phoenix (1980) — a faithful remake of the classic fixed shooter: 5 stages per loop, shield, eggs and big phoenixes, and the mothership. Records are stored locally.',
  );
  String get sectionRecords => _t('REKORDI', 'RECORDS');
  String get resetScores => _t('Obriši rekorde', 'Clear records');
  String get resetScoresSub => _t(
    'Briše najbolji rezultat i povijest rezultata na ovom uređaju.',
    'Deletes the high score and score history on this device.',
  );
  String get resetConfirmTitle => _t('Obrisati rekorde?', 'Clear records?');
  String get resetConfirmText => _t(
    'Svi lokalno spremljeni rezultati bit će trajno izbrisani.',
    'All locally stored scores will be permanently deleted.',
  );
  String get cancel => _t('Odustani', 'Cancel');
  String get delete => _t('Obriši', 'Delete');
  String get resetDone => _t('Rekordi su obrisani.', 'Records cleared.');

  // Igra
  String get pauseTooltip => _t('Pauza', 'Pause');
  String get pause => _t('PAUZA', 'PAUSED');
  String get pausedSub => _t('Igra je zaustavljena', 'Game is paused');
  String get resume => _t('NASTAVI', 'RESUME');
  String get restart => _t('ISPOCETKA', 'RESTART');
  String get home => _t('POČETNA', 'HOME');
  String get gameOver => _t('IGRA ZAVRŠENA', 'GAME OVER');
  String get newRecord => _t('NOVI REKORD', 'NEW RECORD');
  String get score => _t('REZULTAT', 'SCORE');
  String get stageLabel => _t('FAZA', 'STAGE');
  String get loopLabel => _t('KRUG', 'LOOP');
  String get best => _t('REKORD', 'BEST');
  String get playAgain => _t('NOVA IGRA', 'PLAY AGAIN');
  String get fire => _t('PALI', 'FIRE');
  String get shield => _t('ŠTIT', 'SHIELD');
  String get player1 => _t('IGRAČ 1', 'PLAYER 1');
  String get player2 => _t('IGRAČ 2', 'PLAYER 2');
  String get winner => _t('POBJEDNIK', 'WINNER');
  String get draw => _t('NERIJEŠENO', 'DRAW');
  String get switchPlayerHint =>
      _t('Na redu je drugi igrač.', 'Player 2 is up next.');

  // Povijest
  String get historyTitle => _t('POVIJEST', 'HISTORY');
  String get historySubtitle =>
      _t('TOP 20 NAJBOLJIH REZULTATA', 'TOP 20 BEST SCORES');
  String get noScoresTitle => _t('JOŠ NEMA REZULTATA', 'NO SCORES YET');
  String get noScoresText => _t(
    'Odigraj prvu igru — ovdje se čuva tvojih 20 najboljih rezultata.',
    'Play your first game — your top 20 scores are kept here.',
  );
  String get legacyRecord => _t('STARI REKORD', 'LEGACY RECORD');
  String get mode1p => '1P';
  String get mode2p => '2P';

  // Kako igrač
  String get howToTitle => _t('KAKO IGRATI', 'HOW TO PLAY');
  String get howToSubtitle =>
      _t('SAVJETI ZA PREŽIVLJAVANJE', 'TIPS FOR SURVIVAL');
  String get goalTitle => _t('CILJ', 'GOAL');
  String get goalText1 => _t(
    'Preživi 5 faza u krugu: dvije formacije malih phoenixa, dva vala jaja iz kojih se izlegu veliki phoenixi te naposljetku matični brod.',
    'Survive 5 stages per loop: two small phoenix formations, two waves of eggs that hatch into big phoenixes, and finally the mothership.',
  );
  String get goalText2 => _t(
    'Nakon matičnog broda krug počinje iznova, brže i teže. Imaš 3 broda; dodatni život slijedi na 3.000 i 30.000 bodova.',
    'After the mothership the loop starts again, faster and harder. You have 3 ships; extra lives at 3,000 and 30,000 points.',
  );
  String get controlsTitle => _t('KONTROLE', 'CONTROLS');
  String get shieldTitle => _t('ŠTIT I ŽIVOTI', 'SHIELD AND LIVES');
  String get shieldBullet1 => _t(
    'Štit traje oko 4 sekunde, zatim se puni oko 5,5 sekundi. Prije kraka treperi.',
    'The shield lasts about 4 seconds, then recharges for about 5.5 seconds. It blinks near the end.',
  );
  String get shieldBullet2 => _t(
    'Aktivni štit zaustavlja neprijateljske projektile i uništava ptice koje poniru u tebe.',
    'An active shield blocks enemy shots and destroys birds diving into you.',
  );
  String get shieldBullet3 => _t(
    'Štit se resetira na početku svake faze i nakon smrti. Pogodak bez štita košta život.',
    'The shield resets at the start of each stage and after death. A hit without a shield costs a life.',
  );
  String get scoreTitle => _t('NEPRIJATELJI I BODOVI', 'ENEMIES AND SCORES');
  String get scoreFormation =>
      _t('Mala ptica — u formaciji', 'Small bird — in formation');
  String get scoreDiving => _t('Mala ptica — ponire', 'Small bird — diving');
  String get scoreReturning =>
      _t('Mala ptica — vrh zavoja (bonus)', 'Small bird — top of arc (bonus)');
  String get scoreEgg => _t('Jaje', 'Egg');
  String get scoreBigFolded =>
      _t('Veliki phoenix — sklopljena krila', 'Big phoenix — folded wings');
  String get scoreBigOpen =>
      _t('Veliki phoenix — raširena krila', 'Big phoenix — open wings');
  String get scoreWing =>
      _t('Pogodak krila velikog phoenixa', 'Big phoenix wing hit');
  String get scorePilot => _t('Matični brod — pilot', 'Mothership — pilot');
  String get scoreCombo => _t('Serijski pogoci', 'Consecutive hits');
  String get scoreComboValue => _t('x2, x4, x8', 'x2, x4, x8');
  String get scoreTrio =>
      _t('Trio bonus (3 ptice zaredom)', 'Trio bonus (3 birds in a row)');
  String get scoreTrioValue => '200.000';
  String get tipsTitle => _t('SAVJETI', 'TIPS');
  String get tip1 => _t(
    'Pucaj jednu po jednu odjednom — promašaj prekida serijsko udvostručenje bodova.',
    'Only one shot is on screen at a time — a miss breaks the consecutive hit multiplier.',
  );
  String get tip2 => _t(
    'Tri male ptice uništi zaredom u 2,5 sekunde za trio bonus 200.000.',
    'Destroy three small birds in a row within 2.5 seconds for the 200,000 trio bonus.',
  );
  String get tip3 => _t(
    'Kod velikih phoenixa gađaj krila (20) da smanjiš otpor; tijelo donosi 100–800 bodova.',
    'Against big phoenixes hit the wings (20) to weaken them; the body is worth 100–800 points.',
  );
  String get tip4 => _t(
    'Kod matičnog broda prokopaj oklop do pilota dok je još visoko — bonus pada s visinom (100–9.000).',
    'On the mothership carve through the armour to the pilot while it is still high — the bonus drops with altitude (100–9,000).',
  );
}
