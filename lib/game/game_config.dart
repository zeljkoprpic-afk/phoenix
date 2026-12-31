import 'dart:ui' show Color;

/// Sve konstante igre: dimenzije, bodovi, tajmeri i tempo.
///
/// Vrijednosti su podešene prema originalu (Phoenix, 1980.) i lako se
/// mijenjaju na jednom mjestu.
class GameConfig {
  const GameConfig._();

  // ---------------------------------------------------------------------------
  // Platno i HUD
  // ---------------------------------------------------------------------------

  /// Logička širina platna u pikselima (28 tileova × 8).
  static const double width = 224;

  /// Logička visina platna u pikselima (32 tilea × 8).
  static const double height = 256;

  /// Visina HUD-a: prva 3 tile reda (24 px).
  static const double hudHeight = 24;

  /// Fiksni korak simulacije (60 Hz).
  static const double fixedStep = 1 / 60;

  static const int tileSize = 8;

  // ---------------------------------------------------------------------------
  // Brod igrača
  // ---------------------------------------------------------------------------

  static const double shipHalfWidth = 6;
  static const double shipY = 224;
  static const double shipSpeed = 118;
  static const double shipMinX = 10;
  static const double shipMaxX = width - 10;

  // ---------------------------------------------------------------------------
  // Pucanje
  // ---------------------------------------------------------------------------

  static const double shotSpeed = 320;
  static const double shotWidth = 2;
  static const double shotHeight = 5;
  static const double shotCooldown = 0.1;
  static const int maxPlayerShots = 1;

  // ---------------------------------------------------------------------------
  // Štit
  // ---------------------------------------------------------------------------

  static const double shieldActiveDuration = 4.0;
  static const double shieldRechargeDuration = 5.5;
  static const double shieldBlinkTime = 1.0;
  static const double shieldRadius = 17;

  // ---------------------------------------------------------------------------
  // Životi i bodovi
  // ---------------------------------------------------------------------------

  static const int startLives = 3;
  static const int maxLives = 6;
  static const int extraLifeScore1 = 3000;
  static const int extraLifeScore2 = 30000;
  static const int maxScore = 999999;

  static const int scoreFormationBird = 20;
  static const int scoreDivingBird = 40;
  static const int scoreReturningBird = 200;
  static const int scoreEgg = 50;
  static const int scoreBigPhoenixFolded = 100;
  static const int scoreBigPhoenixOpenBase = 100;
  static const int scoreBigPhoenixOpenPerDamage = 100;
  static const int scoreBigPhoenixOpenMax = 800;
  static const int scoreWingHit = 20;
  static const int scoreMothershipTile = 20;
  static const int pilotBonusMax = 9000;
  static const int pilotBonusMin = 100;
  static const int pilotBonusStep = 100;

  /// Najveći množitelj serijskih pogodaka (1, 2, 4, 8).
  static const int comboMultiplierCap = 8;

  /// Trio bonus: tri male ptice zaredom unutar [trioWindow] sekundi.
  static const int trioBonus = 200000;
  static const double trioWindow = 2.5;

  // ---------------------------------------------------------------------------
  // Faze i prijelazi
  // ---------------------------------------------------------------------------

  static const int stageCount = 5;
  static const double introDuration = 2.4;
  static const double stageClearDuration = 2.4;
  static const double playerDyingDuration = 1.6;
  static const double respawnInvulnerability = 1.5;
  static const double mothershipExplodingDuration = 1.8;
  static const double mothershipBonusDuration = 2.2;

  // ---------------------------------------------------------------------------
  // Male ptice (faze 1 i 2)
  // ---------------------------------------------------------------------------

  static const int birdsPerFormation = 16;
  static const double formationSwayAmplitude = 6;
  static const double formationSwaySpeed = 0.9;

  static const double diveIntervalStage1 = 1.45;
  static const double diveIntervalStage2 = 1.05;
  static const double minDiveInterval = 0.42;
  static const double diveIntervalPerLoop = 0.08;

  static const int maxDiversStage1 = 2;
  static const int maxDiversStage2 = 3;
  static const int maxDiversPerLoop = 1;
  static const int maxDiversCap = 6;

  static const double diveDurationStage1 = 2.5;
  static const double diveDurationStage2 = 2.2;
  static const double minDiveDuration = 1.15;
  static const double diveDurationPerLoop = 0.14;

  static const double returnDuration = 1.7;
  static const double minReturnDuration = 0.9;

  static const double enemyShotSpeed = 92;
  static const double enemyShotSpeedPerLoop = 8;
  static const double maxEnemyShotSpeed = 150;

  // ---------------------------------------------------------------------------
  // Jaja i veliki phoenixi (faze 3 i 4)
  // ---------------------------------------------------------------------------

  static const int eggsPerWave = 8;
  static const double eggSpawnIntervalStage3 = 1.0;
  static const double eggSpawnIntervalStage4 = 0.85;
  static const double eggHatchTimeStage3 = 9.0;
  static const double eggHatchTimeStage4 = 7.5;
  static const double minEggHatchTime = 4.0;
  static const double eggHatchTimePerLoop = 0.6;
  static const double eggFallSpeedStage3 = 15;
  static const double eggFallSpeedStage4 = 19;
  static const double eggMinStopY = 66;
  static const double eggMaxStopY = 112;

  static const double bigPhoenixWingRegen = 4.0;
  static const int bigPhoenixMaxWingDamage = 7;
  static const double bigPhoenixShootInterval = 2.6;
  static const double minBigPhoenixShootInterval = 1.1;
  static const double bigPhoenixShootPerLoop = 0.15;

  // ---------------------------------------------------------------------------
  // Matični brod (faza 5)
  // ---------------------------------------------------------------------------

  static const int mothershipCols = 16;
  static const int mothershipRows = 10;

  /// Početna Y pozicija matičnog broda (potpuno iznad ekrana).
  static const double mothershipSpawnY = -mothershipRows * 8.0;
  static const double mothershipTargetY = 62;
  static const double mothershipDescendDuration = 22;
  static const double mothershipDescendPerLoop = 2.2;
  static const double minMothershipDescendDuration = 9;
  static const int ringTileCount = 10;
  static const double ringRadius = 28;
  static const double ringTileSize = 7;
  static const double ringSpeed = 1.05;
  static const double ringSpeedPerLoop = 0.12;
  static const double ringMaxSpeed = 2.2;

  static const double attackerInterval = 3.4;
  static const double attackerIntervalPerLoop = 0.3;
  static const double minAttackerInterval = 1.3;
  static const int maxAttackers = 2;

  // ---------------------------------------------------------------------------
  // Zvijezde i čestice
  // ---------------------------------------------------------------------------

  static const int starCount = 56;
  static const double starSpeedMin = 14;
  static const double starSpeedMax = 70;

  // ---------------------------------------------------------------------------
  // Paleta (klasični stil)
  // ---------------------------------------------------------------------------

  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);
  static const Color lightGray = Color(0xFFB8C0D8);
  static const Color blue = Color(0xFF1831FF);
  static const Color skyBlue = Color(0xFF33C8FF);
  static const Color cyan = Color(0xFF00E0FF);
  static const Color red = Color(0xFFFF200F);
  static const Color darkRed = Color(0xFFB01000);
  static const Color orange = Color(0xFFFF9215);
  static const Color yellow = Color(0xFFF8E000);
  static const Color pink = Color(0xFFFF5FB0);
  static const Color magenta = Color(0xFFE000D9);
  static const Color violet = Color(0xFF8500D9);
  static const Color green = Color(0xFF14C900);
  static const Color steel = Color(0xFF8A8AA8);
  static const Color steelLight = Color(0xFFD8D8F0);
  static const Color steelDark = Color(0xFF3A3A5C);
}
