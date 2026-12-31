import 'dart:math' as math;
import 'dart:ui' show Color, Offset, Rect;

import 'package:flutter/foundation.dart';

import '../core/settings/app_settings.dart';
import 'game_config.dart';
import 'game_models.dart';
import 'stage_patterns.dart';

/// Cijela logika igre, neovisna o widgetima i o Flutter renderu.
///
/// [update] prima proteklo vrijeme u sekundama i poziva se fiksnim korakom
/// od 1/60 s. Testovi mogu zvati [advance] ili [update] ručno.
class GameEngine extends ChangeNotifier {
  GameEngine({
    AppSettings settings = const AppSettings(),
    int highScore = 0,
    this.players = 1,
    int seed = 1980,
  }) : _initialHighScore = highScore,
       highScore = highScore,
       _random = math.Random(seed) {
    _settings = settings;
    _initStars();
  }

  // ---------------------------------------------------------------------------
  // Postavke i osnovno stanje
  // ---------------------------------------------------------------------------

  final int players;
  final math.Random _random;
  AppSettings _settings = const AppSettings();
  final int _initialHighScore;
  int highScore;
  bool newRecord = false;

  GamePhase phase = GamePhase.attract;
  int currentPlayer = 0;
  final List<int> scores = [0, 0];
  int lives = GameConfig.startLives;
  int stageIndex = 0;
  int loop = 1;
  double time = 0;
  double phaseTimer = 0;
  double stageTime = 0;
  double stageIntroDuration = GameConfig.introDuration;

  // Brod igrača
  double playerX = GameConfig.width / 2;
  bool playerAlive = true;
  double invulnerable = 0;
  ShieldState shieldState = ShieldState.ready;
  double shieldTimer = 0;

  // Efekti
  double shake = 0;
  double flash = 0;
  int lastBonus = 0;
  int lastAward = 0;

  // Entiteti
  final List<Enemy> enemies = [];
  final List<PlayerShot> playerShots = [];
  final List<EnemyShot> enemyShots = [];
  final List<Egg> eggs = [];
  final List<BigPhoenix> bigPhoenixes = [];
  final List<Particle> particles = [];
  final List<FloatingText> floatingTexts = [];
  final List<Star> stars = [];
  Mothership? mothership;

  // Unos
  bool firingHeld = false;
  double _moveDir = 0;
  double _shotCooldown = 0;

  // Stanje faze
  double _diveTimer = 0;
  int _diveCursor = 0;
  int _eggsLeftToSpawn = 0;
  int _eggSpawnIndex = 0;
  double _eggSpawnTimer = 0;
  double _bossAttackerTimer = 0;
  int _attackerSpawnIndex = 0;
  int _nextEntityId = 1;
  int _nextShotId = 1;

  // Bodovanje
  int _combo = 0;
  int _smallBirdCombo = 0;
  double _smallBirdComboTimer = 0;
  int _nextExtraLifeIndex = 0;

  // Zvuk/vibraciju i glazbu dodaje ekran preko ovih povratnih poziva.
  VoidCallback? onPlayerShot;
  VoidCallback? onEnemyHit;
  VoidCallback? onEnemyExplode;
  VoidCallback? onPlayerHit;
  VoidCallback? onShieldOn;
  VoidCallback? onShieldHit;
  VoidCallback? onShieldOff;
  VoidCallback? onWingHit;
  VoidCallback? onEggHatch;
  VoidCallback? onMothershipHit;
  VoidCallback? onMothershipExplode;
  VoidCallback? onExtraLife;
  VoidCallback? onGameOver;
  VoidCallback? onStageStart;
  VoidCallback? onStageClear;
  VoidCallback? onPlayerSwitch;
  VoidCallback? onRomanceMusic;
  VoidCallback? onFurEliseMusic;

  // ---------------------------------------------------------------------------
  // Getteri
  // ---------------------------------------------------------------------------

  int get score => scores[currentPlayer];
  int get activePlayerNumber => currentPlayer + 1;
  bool get isTwoPlayer => players == 2;

  /// Rekord koji HUD prikazuje (stari rekord ili trenutni najbolji rezultat).
  int get displayHighScore =>
      math.max(highScore, math.max(scores[0], scores[1]));

  bool get classicLook => _settings.classicLook;
  bool get crtEffect => _settings.crtEffect;
  bool get reducedEffects =>
      false; // Efekti su dovoljno lagani; zadržano za kompatibilnost.

  double get playerY => GameConfig.shipY;

  Rect get playerHitbox => Rect.fromCenter(
    center: Offset(playerX, GameConfig.shipY),
    width: 11,
    height: 7,
  );

  double get introProgress {
    if (phase != GamePhase.intro || stageIntroDuration <= 0) return 1;
    return (1 - phaseTimer / stageIntroDuration).clamp(0.0, 1.0);
  }

  bool get shieldActive => shieldState == ShieldState.active;
  bool get shieldRecharging => shieldState == ShieldState.recharging;

  /// Napredak štita 0–1 (aktivan: preostalo trajanje, punjenje: napredak).
  double get shieldProgress {
    switch (shieldState) {
      case ShieldState.ready:
        return 1;
      case ShieldState.active:
        return (shieldTimer / GameConfig.shieldActiveDuration).clamp(0.0, 1.0);
      case ShieldState.recharging:
        return (1 - shieldTimer / GameConfig.shieldRechargeDuration).clamp(
          0.0,
          1.0,
        );
    }
  }

  /// Štit treperi prije isteka.
  bool get shieldBlinking =>
      shieldActive && shieldTimer <= GameConfig.shieldBlinkTime;

  // Tempo ovisan o krugu (loop).
  double get diveInterval {
    final base = stageIndex == 1
        ? GameConfig.diveIntervalStage2
        : GameConfig.diveIntervalStage1;
    return math.max(
      GameConfig.minDiveInterval,
      base - (loop - 1) * GameConfig.diveIntervalPerLoop,
    );
  }

  int get maxDivers {
    final base = stageIndex == 1
        ? GameConfig.maxDiversStage2
        : GameConfig.maxDiversStage1;
    return math.min(
      GameConfig.maxDiversCap,
      base + (loop - 1) * GameConfig.maxDiversPerLoop,
    );
  }

  double get diveDuration {
    final base = stageIndex == 1
        ? GameConfig.diveDurationStage2
        : GameConfig.diveDurationStage1;
    return math.max(
      GameConfig.minDiveDuration,
      base - (loop - 1) * GameConfig.diveDurationPerLoop,
    );
  }

  double get returnDuration => math.max(
    GameConfig.minReturnDuration,
    GameConfig.returnDuration - (loop - 1) * 0.1,
  );

  double get enemyShotSpeed => math.min(
    GameConfig.maxEnemyShotSpeed,
    GameConfig.enemyShotSpeed + (loop - 1) * GameConfig.enemyShotSpeedPerLoop,
  );

  double get eggSpawnInterval => stageIndex == 3
      ? GameConfig.eggSpawnIntervalStage4
      : GameConfig.eggSpawnIntervalStage3;

  double get eggHatchTime => math.max(
    GameConfig.minEggHatchTime,
    (stageIndex == 3
            ? GameConfig.eggHatchTimeStage4
            : GameConfig.eggHatchTimeStage3) -
        (loop - 1) * GameConfig.eggHatchTimePerLoop,
  );

  double get bigPhoenixShootInterval => math.max(
    GameConfig.minBigPhoenixShootInterval,
    GameConfig.bigPhoenixShootInterval -
        (loop - 1) * GameConfig.bigPhoenixShootPerLoop,
  );

  double get bossDescendDuration => math.max(
    GameConfig.minMothershipDescendDuration,
    GameConfig.mothershipDescendDuration -
        (loop - 1) * GameConfig.mothershipDescendPerLoop,
  );

  double get ringSpeed => math.min(
    GameConfig.ringMaxSpeed,
    GameConfig.ringSpeed + (loop - 1) * GameConfig.ringSpeedPerLoop,
  );

  double get attackerInterval => math.max(
    GameConfig.minAttackerInterval,
    GameConfig.attackerInterval -
        (loop - 1) * GameConfig.attackerIntervalPerLoop,
  );

  double get eggFallSpeed => stageIndex == 3
      ? GameConfig.eggFallSpeedStage4
      : GameConfig.eggFallSpeedStage3;

  void applySettings(AppSettings settings) {
    _settings = settings;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Zvijezde
  // ---------------------------------------------------------------------------

  void _initStars() {
    stars.clear();
    for (var i = 0; i < GameConfig.starCount; i++) {
      final layer = i % 3;
      final t = layer / 2;
      stars.add(
        Star(
          x: _random.nextDouble() * GameConfig.width,
          y:
              GameConfig.hudHeight +
              _random.nextDouble() * (GameConfig.height - GameConfig.hudHeight),
          speed:
              GameConfig.starSpeedMin +
              (GameConfig.starSpeedMax - GameConfig.starSpeedMin) * t,
          layer: layer,
          size: layer == 2 ? 2 : 1,
        ),
      );
    }
  }

  void _updateStars(double dt) {
    for (final star in stars) {
      star.y += star.speed * dt;
      if (star.y > GameConfig.height) {
        star.y = GameConfig.hudHeight - 1;
        star.x = _random.nextDouble() * GameConfig.width;
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Tijek igre
  // ---------------------------------------------------------------------------

  void startNewGame() {
    scores[0] = 0;
    scores[1] = 0;
    currentPlayer = 0;
    lives = GameConfig.startLives;
    loop = 1;
    time = 0;
    newRecord = false;
    lastBonus = 0;
    lastAward = 0;
    _nextExtraLifeIndex = 0;
    _combo = 0;
    _smallBirdCombo = 0;
    _smallBirdComboTimer = 0;
    _resetPlayerForNewGame();
    _beginStage(0, playRomance: true);
    notifyListeners();
  }

  void _resetPlayerForNewGame() {
    playerX = GameConfig.width / 2;
    playerAlive = true;
    invulnerable = 0;
    firingHeld = false;
    _moveDir = 0;
    _shotCooldown = 0;
    _resetShield();
  }

  void _resetShield() {
    shieldState = ShieldState.ready;
    shieldTimer = 0;
  }

  void _beginStage(int index, {required bool playRomance}) {
    stageIndex = index;
    stageTime = 0;
    phase = GamePhase.intro;
    stageIntroDuration = GameConfig.introDuration;
    phaseTimer = stageIntroDuration;
    enemies.clear();
    enemyShots.clear();
    playerShots.clear();
    eggs.clear();
    bigPhoenixes.clear();
    mothership = null;
    _diveTimer = diveInterval * 0.6;
    _diveCursor = 0;
    _eggsLeftToSpawn = 0;
    _eggSpawnIndex = 0;
    _eggSpawnTimer = 0;
    _bossAttackerTimer = 0;
    _attackerSpawnIndex = 0;
    _combo = 0;
    _smallBirdCombo = 0;
    _smallBirdComboTimer = 0;
    _shotCooldown = 0;
    firingHeld = false;
    _moveDir = 0;
    playerAlive = true;
    playerX = GameConfig.width / 2;
    invulnerable = 0.8;
    _resetShield();

    if (index <= 1) {
      final slots = StagePatterns.formationSlots(index);
      for (final slot in slots) {
        enemies.add(
          Enemy(
            id: _nextEntityId++,
            state: EnemyState.formation,
            x: slot.dx,
            y: slot.dy,
            slotX: slot.dx,
            slotY: slot.dy,
          ),
        );
      }
    } else if (index <= 3) {
      _eggsLeftToSpawn = GameConfig.eggsPerWave;
      _eggSpawnTimer = 0.45;
    } else {
      mothership = StagePatterns.createMothership(
        x:
            (GameConfig.width -
                GameConfig.mothershipCols * GameConfig.tileSize) /
            2,
        y: GameConfig.mothershipSpawnY,
      );
    }

    onStageStart?.call();
    if (playRomance) onRomanceMusic?.call();
  }

  void _onPlayingStarted() {
    phase = GamePhase.playing;
    phaseTimer = 0;
    if (stageIndex <= 1) _diveTimer = diveInterval * 0.7;
    if (stageIndex == 2 || stageIndex == 3) _eggSpawnTimer = 0.35;
    if (stageIndex == 4) _bossAttackerTimer = 2.6;
  }

  /// Faza u kojoj je igra bila prije pauze (igra ili uvod).
  GamePhase _phaseBeforePause = GamePhase.playing;

  /// Pauzira igru tijekom igranja ili uvoda; u ostalim prijelazima ne radi.
  void pause() {
    if (phase != GamePhase.playing && phase != GamePhase.intro) return;
    _phaseBeforePause = phase;
    phase = GamePhase.paused;
    _releaseInputs();
    notifyListeners();
  }

  void resume() {
    if (phase != GamePhase.paused) return;
    phase = _phaseBeforePause;
    notifyListeners();
  }

  void togglePause() {
    if (phase == GamePhase.playing || phase == GamePhase.intro) {
      pause();
    } else if (phase == GamePhase.paused) {
      resume();
    }
  }

  void _releaseInputs() {
    firingHeld = false;
    _moveDir = 0;
  }

  // ---------------------------------------------------------------------------
  // Unos
  // ---------------------------------------------------------------------------

  /// Smjer tipkovnice: -1 lijevo, 0 stani, +1 desno.
  void setMoveDirection(double dir) {
    _moveDir = dir.clamp(-1.0, 1.0);
  }

  /// Povlačenje prsta/miša: pomiče brod za [dx] logičkih piksela.
  void dragShip(double dx) {
    if (phase != GamePhase.playing || !playerAlive) return;
    playerX = (playerX + dx).clamp(GameConfig.shipMinX, GameConfig.shipMaxX);
  }

  void setFireHeld(bool held) {
    firingHeld = held;
    if (held) _tryFire();
    notifyListeners();
  }

  void fire() => _tryFire();

  /// Pritisak gumba ŠTIT (aktivira štit ako je spreman).
  void pressShield() {
    if (phase != GamePhase.playing || !playerAlive) return;
    if (shieldState != ShieldState.ready) return;
    shieldState = ShieldState.active;
    shieldTimer = GameConfig.shieldActiveDuration;
    _spawnBurst(
      playerX,
      GameConfig.shipY,
      count: 8,
      colors: const [GameConfig.cyan, GameConfig.white],
      speedMin: 18,
      speedMax: 55,
    );
    onShieldOn?.call();
    notifyListeners();
  }

  void _tryFire() {
    if (phase != GamePhase.playing || !playerAlive) return;
    if (_shotCooldown > 0 || playerShots.length >= GameConfig.maxPlayerShots) {
      return;
    }
    playerShots.add(
      PlayerShot(x: playerX, y: GameConfig.shipY - 9, id: _nextShotId++),
    );
    _shotCooldown = GameConfig.shotCooldown;
    onPlayerShot?.call();
  }

  // ---------------------------------------------------------------------------
  // Simulacija
  // ---------------------------------------------------------------------------

  /// Pomakni simulaciju za [seconds] fiksnim korakom (korisno u testovima).
  void advance(double seconds, {double step = GameConfig.fixedStep}) {
    var remaining = seconds;
    while (remaining > 1e-9) {
      final dt = math.min(step, remaining);
      update(dt);
      remaining -= dt;
    }
  }

  void update(double dt) {
    if (dt <= 0) return;
    // U pauzi, atraktu i nakon game overa simulacija stoji.
    if (phase == GamePhase.paused ||
        phase == GamePhase.attract ||
        phase == GamePhase.gameOver) {
      return;
    }

    time += dt;
    _updateStars(dt);
    _updateEffects(dt);

    switch (phase) {
      case GamePhase.intro:
        phaseTimer -= dt;
        if (phaseTimer <= 0) _onPlayingStarted();
      case GamePhase.playing:
        _updatePlaying(dt);
      case GamePhase.playerDying:
        phaseTimer -= dt;
        if (phaseTimer <= 0) _afterPlayerDeath();
      case GamePhase.stageClear:
        phaseTimer -= dt;
        if (phaseTimer <= 0) {
          _beginStage(stageIndex + 1, playRomance: false);
        }
      case GamePhase.mothershipExploding:
        phaseTimer -= dt;
        if (phaseTimer <= 0) {
          phase = GamePhase.mothershipBonus;
          phaseTimer = GameConfig.mothershipBonusDuration;
        }
      case GamePhase.mothershipBonus:
        phaseTimer -= dt;
        if (phaseTimer <= 0) {
          loop++;
          _beginStage(0, playRomance: false);
        }
      case GamePhase.gameOver:
      case GamePhase.paused:
      case GamePhase.attract:
        break;
    }
    notifyListeners();
  }

  void _updateEffects(double dt) {
    shake = math.max(0, shake - dt * 2.4);
    flash = math.max(0, flash - dt * 3.2);

    if (_smallBirdComboTimer > 0) {
      _smallBirdComboTimer -= dt;
      if (_smallBirdComboTimer <= 0) {
        _smallBirdComboTimer = 0;
        _smallBirdCombo = 0;
      }
    }

    for (var i = particles.length - 1; i >= 0; i--) {
      final p = particles[i];
      p.life -= dt;
      if (p.life <= 0) {
        particles.removeAt(i);
        continue;
      }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 26 * dt;
    }

    for (var i = floatingTexts.length - 1; i >= 0; i--) {
      final t = floatingTexts[i];
      t.life -= dt;
      if (t.life <= 0) {
        floatingTexts.removeAt(i);
        continue;
      }
      t.y -= 14 * dt;
    }
  }

  void _updatePlaying(double dt) {
    stageTime += dt;
    if (invulnerable > 0) invulnerable = math.max(0, invulnerable - dt);
    if (_shotCooldown > 0) _shotCooldown = math.max(0, _shotCooldown - dt);

    _updateShield(dt);

    // Kretanje broda.
    if (playerAlive && _moveDir != 0) {
      playerX = (playerX + _moveDir * GameConfig.shipSpeed * dt).clamp(
        GameConfig.shipMinX,
        GameConfig.shipMaxX,
      );
    }

    // Paljba (držanje ponavlja hitac kad prethodni nestane).
    if (firingHeld) _tryFire();

    _updatePlayerShots(dt);
    if (phase != GamePhase.playing) return;

    _updateStage(dt);
    if (phase != GamePhase.playing) return;

    _updateEnemyShots(dt);
    if (phase != GamePhase.playing) return;

    _checkEnemyCollisions();
    if (phase != GamePhase.playing) return;

    _checkStageClear();
  }

  void _updateShield(double dt) {
    switch (shieldState) {
      case ShieldState.ready:
        break;
      case ShieldState.active:
        shieldTimer -= dt;
        if (shieldTimer <= 0) {
          shieldState = ShieldState.recharging;
          shieldTimer = GameConfig.shieldRechargeDuration;
          onShieldOff?.call();
        }
      case ShieldState.recharging:
        shieldTimer -= dt;
        if (shieldTimer <= 0) {
          shieldState = ShieldState.ready;
          shieldTimer = 0;
        }
    }
  }

  // ---------------------------------------------------------------------------
  // Pucanje i sudari
  // ---------------------------------------------------------------------------

  void _updatePlayerShots(double dt) {
    var i = playerShots.length - 1;
    while (i >= 0) {
      // Pogodak u pilota čisti sve projektile i mijenja fazu.
      if (i >= playerShots.length) {
        i = playerShots.length - 1;
        continue;
      }
      final shot = playerShots[i];
      shot.y -= GameConfig.shotSpeed * dt;
      if (shot.y + GameConfig.shotHeight / 2 < GameConfig.hudHeight) {
        playerShots.removeAt(i);
        _onShotMissed();
        i--;
        continue;
      }
      if (_hitWithShot(shot) && i < playerShots.length) {
        if (identical(playerShots[i], shot)) playerShots.removeAt(i);
      }
      if (phase != GamePhase.playing) return;
      i--;
    }
  }

  void _onShotMissed() {
    _combo = 0;
    _smallBirdCombo = 0;
    _smallBirdComboTimer = 0;
  }

  bool _hitWithShot(PlayerShot shot) {
    final shotRect = shot.rect;

    // 1. Matični brod: zaštitna traka → trup → pilot.
    final ms = mothership;
    if (ms != null && ms.alive) {
      for (final tile in ms.ring) {
        if (!tile.alive) continue;
        if (ms.ringTileRect(tile.index).overlaps(shotRect)) {
          tile.alive = false;
          tile.hitFlash = 0.1;
          ms.flash = 0.08;
          _awardMothershipTile(shot);
          return true;
        }
      }
      for (var row = 0; row < ms.rows; row++) {
        for (var col = 0; col < ms.cols; col++) {
          if (!ms.hull[row][col]) continue;
          if (ms.tileRect(col, row).overlaps(shotRect)) {
            ms.hull[row][col] = false;
            ms.flash = 0.08;
            _awardMothershipTile(shot);
            return true;
          }
        }
      }
      if (ms.pilotRect.overlaps(shotRect)) {
        _hitPilot(shot);
        return true;
      }
    }

    // 2. Jaja.
    for (var i = 0; i < eggs.length; i++) {
      final egg = eggs[i];
      if (!egg.hitbox.overlaps(shotRect)) continue;
      eggs.removeAt(i);
      final points = _awardHit(GameConfig.scoreEgg);
      _spawnBurst(
        egg.x,
        egg.y,
        count: 10,
        colors: const [GameConfig.white, GameConfig.cyan, GameConfig.yellow],
        speedMin: 18,
        speedMax: 70,
      );
      _addFloating(egg.x, egg.y - 6, '$points', GameConfig.yellow);
      onEnemyHit?.call();
      onEnemyExplode?.call();
      return true;
    }

    // 3. Veliki phoenixi: tijelo pa krila.
    for (var i = 0; i < bigPhoenixes.length; i++) {
      final bird = bigPhoenixes[i];
      if (bird.bodyRect.overlaps(shotRect)) {
        bigPhoenixes.removeAt(i);
        final points = _awardHit(bird.scoreValue.round());
        _spawnBigExplosion(bird.x, bird.y, scale: 1.2);
        _addFloating(bird.x, bird.y - 8, '$points', GameConfig.yellow);
        onEnemyExplode?.call();
        return true;
      }
      final wingHit =
          (bird.leftWingRect?.overlaps(shotRect) ?? false) ||
          (bird.rightWingRect?.overlaps(shotRect) ?? false);
      if (wingHit) {
        bird.wingDamage = math.min(
          bird.wingDamage + 1,
          GameConfig.bigPhoenixMaxWingDamage,
        );
        bird.wingRegenTimer = GameConfig.bigPhoenixWingRegen;
        final points = _awardHit(GameConfig.scoreWingHit);
        _spawnBurst(
          shot.x,
          shot.y,
          count: 6,
          colors: const [GameConfig.white, GameConfig.orange],
          speedMin: 12,
          speedMax: 45,
        );
        _addFloating(shot.x, shot.y - 5, '$points', GameConfig.white);
        onWingHit?.call();
        return true;
      }
    }

    // 4. Mali phoenixi.
    for (var i = 0; i < enemies.length; i++) {
      final enemy = enemies[i];
      if (!enemy.hitbox.overlaps(shotRect)) continue;
      enemies.removeAt(i);
      final isSmallBird = !enemy.isAttacker && stageIndex <= 1;
      int points;
      if (isSmallBird) {
        points = _awardSmallBirdKill(enemy.baseScore);
      } else {
        points = _awardHit(enemy.baseScore);
      }
      _spawnBurst(
        enemy.x,
        enemy.y,
        count: 10,
        colors: const [GameConfig.white, GameConfig.orange, GameConfig.yellow],
        speedMin: 16,
        speedMax: 65,
      );
      _addFloating(enemy.x, enemy.y - 6, '$points', GameConfig.yellow);
      onEnemyHit?.call();
      onEnemyExplode?.call();
      return true;
    }

    return false;
  }

  void _awardMothershipTile(PlayerShot shot) {
    final points = _awardHit(GameConfig.scoreMothershipTile, applyCombo: true);
    _spawnBurst(
      shot.x,
      shot.y,
      count: 5,
      colors: const [
        GameConfig.steelLight,
        GameConfig.orange,
        GameConfig.white,
      ],
      speedMin: 12,
      speedMax: 50,
    );
    _addFloating(shot.x, shot.y - 5, '$points', GameConfig.orange);
    onMothershipHit?.call();
  }

  /// Formula bonusa za pilota: najviše 9.000 na vrhu, najmanje 100 na dnu.
  static int pilotBonusForY(
    double y, {
    double startY = GameConfig.mothershipSpawnY,
    double targetY = GameConfig.mothershipTargetY,
  }) {
    final span = targetY - startY;
    final progress = span <= 0 ? 1.0 : ((y - startY) / span).clamp(0.0, 1.0);
    final raw =
        GameConfig.pilotBonusMax -
        (GameConfig.pilotBonusMax - GameConfig.pilotBonusMin) * progress;
    final quantized =
        (raw / GameConfig.pilotBonusStep).round() * GameConfig.pilotBonusStep;
    return quantized.clamp(GameConfig.pilotBonusMin, GameConfig.pilotBonusMax);
  }

  void _hitPilot(PlayerShot shot) {
    final ms = mothership;
    if (ms == null || !ms.alive) return;
    ms.alive = false;
    lastBonus = pilotBonusForY(ms.y);
    _combo = 0;
    _smallBirdCombo = 0;
    _smallBirdComboTimer = 0;
    _addPoints(lastBonus);
    _spawnBigExplosion(ms.pilotCenter.dx, ms.pilotCenter.dy, scale: 3.2);
    _spawnBigExplosion(
      ms.x + ms.width * 0.25,
      ms.y + ms.height * 0.4,
      scale: 1.6,
    );
    _spawnBigExplosion(
      ms.x + ms.width * 0.75,
      ms.y + ms.height * 0.6,
      scale: 1.6,
    );
    enemies.clear();
    enemyShots.clear();
    playerShots.clear();
    firingHeld = false;
    _moveDir = 0;
    phase = GamePhase.mothershipExploding;
    phaseTimer = GameConfig.mothershipExplodingDuration;
    shake = 1;
    flash = 1;
    onMothershipExplode?.call();
  }

  // ---------------------------------------------------------------------------
  // Bodovanje
  // ---------------------------------------------------------------------------

  int _currentMultiplier() {
    final shift = math.min(_combo, 3);
    return math.min(1 << shift, GameConfig.comboMultiplierCap);
  }

  /// Dodaje bodove za pogodak s pripadajućim serijskim množiteljem.
  int _awardHit(num base, {bool applyCombo = true}) {
    final baseInt = base.round();
    final multiplier = applyCombo ? _currentMultiplier() : 1;
    final points = baseInt * multiplier;
    if (applyCombo) _combo++;
    _addPoints(points);
    lastAward = points;
    return points;
  }

  /// Trio bonus: treća mala ptica zaredom unutar 2,5 s donosi 200.000.
  int _awardSmallBirdKill(int base) {
    if (_smallBirdCombo >= 2 && _smallBirdComboTimer > 0) {
      _smallBirdCombo = 0;
      _smallBirdComboTimer = 0;
      _combo++;
      _addPoints(GameConfig.trioBonus);
      lastAward = GameConfig.trioBonus;
      return GameConfig.trioBonus;
    }
    final points = _awardHit(base);
    _smallBirdCombo++;
    _smallBirdComboTimer = GameConfig.trioWindow;
    return points;
  }

  void _addPoints(int points) {
    if (points <= 0) return;
    scores[currentPlayer] = math.min(
      GameConfig.maxScore,
      scores[currentPlayer] + points,
    );
    _checkExtraLives();
  }

  void _checkExtraLives() {
    const thresholds = [GameConfig.extraLifeScore1, GameConfig.extraLifeScore2];
    while (_nextExtraLifeIndex < thresholds.length &&
        score >= thresholds[_nextExtraLifeIndex]) {
      _nextExtraLifeIndex++;
      if (lives < GameConfig.maxLives) lives++;
      onExtraLife?.call();
      _spawnBurst(
        playerX,
        GameConfig.shipY,
        count: 12,
        colors: const [GameConfig.yellow, GameConfig.white, GameConfig.cyan],
        speedMin: 18,
        speedMax: 70,
      );
      _addFloating(playerX, GameConfig.shipY - 16, '1UP', GameConfig.yellow);
    }
  }

  // ---------------------------------------------------------------------------
  // Faze
  // ---------------------------------------------------------------------------

  void _updateStage(double dt) {
    if (stageIndex <= 1) {
      _updateSmallBirds(dt);
    } else if (stageIndex <= 3) {
      _updateEggWave(dt);
    } else {
      _updateMothership(dt);
    }
  }

  // --- Faze 1 i 2: male ptice -------------------------------------------------

  void _updateSmallBirds(double dt) {
    final sway =
        math.sin(stageTime * GameConfig.formationSwaySpeed) *
        GameConfig.formationSwayAmplitude;

    for (var i = enemies.length - 1; i >= 0; i--) {
      final enemy = enemies[i];
      switch (enemy.state) {
        case EnemyState.formation:
          enemy.x = enemy.slotX + sway;
          enemy.y = enemy.slotY;
        case EnemyState.attacking:
          if (!enemy.hasFired) {
            enemy.shotTimer -= dt;
            if (enemy.shotTimer <= 0 && enemy.diveT >= 0.18) {
              _enemyFire(enemy);
              enemy.hasFired = true;
            }
          }
          enemy.diveT += dt / enemy.diveDuration;
          if (enemy.diveT >= 1) {
            enemy.diveT = 1;
            if (enemy.isAttacker) {
              enemies.removeAt(i);
              continue;
            }
            enemy.positionOnDive();
            enemy.state = EnemyState.returning;
            enemy.returnT = 0;
          } else {
            enemy.positionOnDive();
          }
        case EnemyState.returning:
          enemy.returnT += dt / enemy.returnDuration;
          if (enemy.returnT >= 1) {
            enemy.returnT = 1;
            enemy.state = EnemyState.formation;
            enemy.x = enemy.slotX + sway;
            enemy.y = enemy.slotY;
          } else {
            enemy.positionOnReturn();
            // Vraćanje završava u formaciji čiji se centar njiše.
            enemy.x += sway * enemy.returnT;
          }
      }
    }

    _diveTimer -= dt;
    final activeDivers = enemies
        .where((e) => e.state != EnemyState.formation)
        .length;
    if (_diveTimer <= 0 && activeDivers < maxDivers) {
      if (_launchDive(sway)) {
        _diveTimer = diveInterval * (0.82 + _random.nextDouble() * 0.36);
      } else {
        _diveTimer = 0.25;
      }
    }
  }

  bool _launchDive(double sway) {
    final candidates = enemies.where((e) => e.inFormation).toList();
    if (candidates.isEmpty) return false;
    final enemy = candidates[_diveCursor % candidates.length];
    _diveCursor++;

    enemy.state = EnemyState.attacking;
    enemy.diveT = 0;
    enemy.hasFired = false;
    enemy.shotTimer = 0.55 + _random.nextDouble() * 0.35;
    enemy.startX = enemy.x;
    enemy.startY = enemy.y;
    final dir = enemy.x >= GameConfig.width / 2 ? 1.0 : -1.0;
    enemy.side = dir.toInt();
    // Petlja prema van i gore, pa strmi ponor prema igraču.
    enemy.c1x = (enemy.startX + dir * 32).clamp(10.0, GameConfig.width - 10);
    enemy.c1y = math.max(GameConfig.hudHeight + 4, enemy.startY - 24);
    final jitter = (_random.nextDouble() * 2 - 1) * 20;
    enemy.endX = (playerX + jitter).clamp(12.0, GameConfig.width - 12);
    enemy.endY = GameConfig.height - 10;
    enemy.c2x = (enemy.endX + dir * 12).clamp(8.0, GameConfig.width - 8);
    enemy.c2y = 132;
    enemy.diveDuration = math.max(
      GameConfig.minDiveDuration,
      diveDuration * (0.9 + _random.nextDouble() * 0.2),
    );
    enemy.returnDuration = returnDuration;
    return true;
  }

  // --- Faze 3 i 4: jaja i veliki phoenixi -------------------------------------

  void _updateEggWave(double dt) {
    if (_eggsLeftToSpawn > 0) {
      _eggSpawnTimer -= dt;
      if (_eggSpawnTimer <= 0) {
        _spawnEgg();
        _eggsLeftToSpawn--;
        _eggSpawnTimer = eggSpawnInterval * (0.85 + _random.nextDouble() * 0.3);
      }
    }

    for (var i = eggs.length - 1; i >= 0; i--) {
      final egg = eggs[i];
      egg.age += dt;
      egg.hatchTimer -= dt;
      if (egg.y < egg.stopY) {
        egg.y = math.min(egg.stopY, egg.y + egg.fallSpeed * dt);
      }
      egg.x =
          egg.baseX +
          math.sin(egg.age * egg.swaySpeed + egg.swayPhase) * egg.swayAmp;
      if (egg.hatchTimer <= 0) {
        eggs.removeAt(i);
        _hatchEgg(egg);
      }
    }

    for (final bird in bigPhoenixes) {
      bird.age += dt;
      if (bird.wingRegenTimer > 0) {
        bird.wingRegenTimer -= dt;
        if (bird.wingRegenTimer <= 0) {
          bird.wingRegenTimer = 0;
          bird.wingDamage = 0;
        }
      }
      final swayAmp = stageIndex == 3 ? 26.0 : 20.0;
      final targetX =
          bird.baseX + math.sin(bird.age * 0.9 + bird.id * 1.3) * swayAmp;
      final targetY = bird.baseY + math.cos(bird.age * 0.7 + bird.id) * 6;
      bird.x = targetX.clamp(14.0, GameConfig.width - 14);
      bird.y = targetY.clamp(38.0, 150.0);

      bird.shootTimer -= dt;
      if (bird.shootTimer <= 0 && enemyShots.length < 24) {
        bird.shootTimer =
            bigPhoenixShootInterval * (0.8 + _random.nextDouble() * 0.4);
        _fireFrom(bird.x, bird.y + 6);
      }
    }
  }

  void _spawnEgg() {
    final index = _eggSpawnIndex++;
    final baseX = StagePatterns.eggBaseX(index % GameConfig.eggsPerWave);
    final swayAmp = 10.0 + (index % 3) * 3.0 + (stageIndex == 3 ? 3 : 0);
    final swaySpeed = 1.3 + (index % 4) * 0.16 + (stageIndex == 3 ? 0.25 : 0);
    final stopY =
        GameConfig.eggMinStopY +
        _random.nextDouble() *
            (GameConfig.eggMaxStopY - GameConfig.eggMinStopY);
    final color = stageIndex == 3 ? EggColor.pink : EggColor.blue;
    eggs.add(
      Egg(
        id: _nextEntityId++,
        baseX: baseX,
        x: baseX,
        y: GameConfig.hudHeight + 2,
        color: color,
        hatchTimer: eggHatchTime,
        swayAmp: swayAmp,
        swaySpeed: swaySpeed,
        swayPhase: index * 0.9,
        fallSpeed: eggFallSpeed,
        stopY: stopY,
      ),
    );
  }

  void _hatchEgg(Egg egg) {
    final baseX = egg.baseX.clamp(22.0, GameConfig.width - 22);
    final baseY = egg.y.clamp(52.0, 132.0);
    final bird = BigPhoenix(
      id: _nextEntityId++,
      x: egg.x,
      y: egg.y,
      baseX: baseX,
      baseY: baseY,
      variant: egg.color,
    );
    bird.shootTimer = bigPhoenixShootInterval * 0.6;
    bigPhoenixes.add(bird);
    _spawnBurst(
      egg.x,
      egg.y,
      count: 10,
      colors: const [GameConfig.white, GameConfig.cyan, GameConfig.yellow],
      speedMin: 14,
      speedMax: 55,
    );
    onEggHatch?.call();
  }

  // --- Faza 5: matični brod ---------------------------------------------------

  void _updateMothership(double dt) {
    final ms = mothership;
    if (ms == null) return;
    if (ms.alive) {
      ms.flash = math.max(0, ms.flash - dt);
      for (final tile in ms.ring) {
        if (tile.hitFlash > 0) tile.hitFlash = math.max(0, tile.hitFlash - dt);
      }
      if (ms.y < GameConfig.mothershipTargetY) {
        final startY = -ms.height;
        final speed =
            (GameConfig.mothershipTargetY - startY) / bossDescendDuration;
        ms.y = math.min(GameConfig.mothershipTargetY, ms.y + speed * dt);
      }
      ms.ringAngle = (ms.ringAngle + ringSpeed * dt) % (2 * math.pi);
    }

    // Povremeni napadači koji ometaju igrača.
    _bossAttackerTimer -= dt;
    final attackers = enemies.where((e) => e.isAttacker).length;
    if (_bossAttackerTimer <= 0 && attackers < GameConfig.maxAttackers) {
      _spawnAttacker();
      _bossAttackerTimer =
          attackerInterval * (0.85 + _random.nextDouble() * 0.3);
    }

    // Ažuriraj napadače (nemaju formaciju).
    for (var i = enemies.length - 1; i >= 0; i--) {
      final enemy = enemies[i];
      if (enemy.state == EnemyState.attacking) {
        if (!enemy.hasFired) {
          enemy.shotTimer -= dt;
          if (enemy.shotTimer <= 0 && enemy.diveT >= 0.18) {
            _enemyFire(enemy);
            enemy.hasFired = true;
          }
        }
        enemy.diveT += dt / enemy.diveDuration;
        if (enemy.diveT >= 1) {
          enemies.removeAt(i);
          continue;
        }
        enemy.positionOnDive();
      }
    }
  }

  void _spawnAttacker() {
    final fromLeft = _attackerSpawnIndex.isEven;
    _attackerSpawnIndex++;
    final spawnX = fromLeft ? 26.0 : GameConfig.width - 26.0;
    final dir = fromLeft ? 1.0 : -1.0;
    final targetX = playerX.clamp(16.0, GameConfig.width - 16);
    final enemy = Enemy(
      id: _nextEntityId++,
      state: EnemyState.attacking,
      x: spawnX,
      y: GameConfig.hudHeight + 4,
      slotX: spawnX,
      slotY: GameConfig.hudHeight + 4,
      isAttacker: true,
    );
    enemy.startX = spawnX;
    enemy.startY = GameConfig.hudHeight + 4;
    enemy.c1x = spawnX + dir * 22;
    enemy.c1y = 86;
    enemy.c2x = targetX - dir * 18;
    enemy.c2y = 156;
    enemy.endX = targetX;
    enemy.endY = GameConfig.height - 8;
    enemy.diveT = 0;
    enemy.diveDuration = math.max(
      GameConfig.minDiveDuration,
      diveDuration * 0.92,
    );
    enemy.shotTimer = 0.5;
    enemy.hasFired = false;
    enemy.side = dir.toInt();
    enemies.add(enemy);
  }

  // --- Zajedničko za neprijatelje ---------------------------------------------

  void _enemyFire(Enemy enemy) {
    if (enemyShots.length >= 24) return;
    _fireFrom(enemy.x, enemy.y + 4);
  }

  void _fireFrom(double x, double y) {
    if (enemyShots.length >= 24) return;
    final speed = enemyShotSpeed;
    final dx = playerX - x;
    final dy = math.max(20.0, GameConfig.shipY - y);
    final dist = math.sqrt(dx * dx + dy * dy);
    enemyShots.add(
      EnemyShot(x: x, y: y, vx: dx / dist * speed, vy: dy / dist * speed),
    );
  }

  void _updateEnemyShots(double dt) {
    for (var i = enemyShots.length - 1; i >= 0; i--) {
      final shot = enemyShots[i];
      shot.x += shot.vx * dt;
      shot.y += shot.vy * dt;
      if (shot.y > GameConfig.height + 4 ||
          shot.y < GameConfig.hudHeight - 4 ||
          shot.x < -4 ||
          shot.x > GameConfig.width + 4) {
        enemyShots.removeAt(i);
        continue;
      }
      if (!playerAlive || !shot.rect.overlaps(playerHitbox)) continue;
      if (shieldState == ShieldState.active) {
        enemyShots.removeAt(i);
        _spawnBurst(
          shot.x,
          shot.y,
          count: 5,
          colors: const [GameConfig.cyan, GameConfig.white],
          speedMin: 15,
          speedMax: 50,
        );
        onShieldHit?.call();
        continue;
      }
      if (invulnerable > 0) continue;
      enemyShots.removeAt(i);
      _killPlayer();
      return;
    }
  }

  void _checkEnemyCollisions() {
    if (!playerAlive) return;
    final playerRect = playerHitbox;
    for (var i = enemies.length - 1; i >= 0; i--) {
      final enemy = enemies[i];
      if (!enemy.hitbox.overlaps(playerRect)) continue;
      if (shieldState == ShieldState.active) {
        enemies.removeAt(i);
        _spawnBurst(
          enemy.x,
          enemy.y,
          count: 10,
          colors: const [GameConfig.white, GameConfig.cyan, GameConfig.yellow],
          speedMin: 16,
          speedMax: 65,
        );
        final points = _awardHit(enemy.baseScore);
        _addFloating(enemy.x, enemy.y - 6, '$points', GameConfig.yellow);
        onShieldHit?.call();
        onEnemyExplode?.call();
        continue;
      }
      if (invulnerable > 0) continue;
      enemies.removeAt(i);
      _spawnBurst(
        enemy.x,
        enemy.y,
        count: 10,
        colors: const [GameConfig.white, GameConfig.orange, GameConfig.red],
        speedMin: 16,
        speedMax: 65,
      );
      _killPlayer();
      return;
    }
  }

  void _checkStageClear() {
    if (phase != GamePhase.playing) return;
    switch (stageIndex) {
      case 0:
      case 1:
        if (enemies.isEmpty) _stageCleared();
      case 2:
      case 3:
        if (_eggsLeftToSpawn == 0 &&
            eggs.isEmpty &&
            bigPhoenixes.isEmpty &&
            enemies.isEmpty) {
          _stageCleared();
        }
      case 4:
        break;
    }
  }

  void _stageCleared() {
    phase = GamePhase.stageClear;
    phaseTimer = GameConfig.stageClearDuration;
    enemyShots.clear();
    playerShots.clear();
    firingHeld = false;
    _moveDir = 0;
    onStageClear?.call();
    onFurEliseMusic?.call();
  }

  // ---------------------------------------------------------------------------
  // Smrt igrača i prijelaz između igrača
  // ---------------------------------------------------------------------------

  void _killPlayer() {
    if (!playerAlive || phase != GamePhase.playing) return;
    if (invulnerable > 0 || shieldState == ShieldState.active) return;
    playerAlive = false;
    lives = math.max(0, lives - 1);
    playerShots.clear();
    enemyShots.clear();
    phase = GamePhase.playerDying;
    phaseTimer = GameConfig.playerDyingDuration;
    _resetShield();
    _combo = 0;
    _smallBirdCombo = 0;
    _smallBirdComboTimer = 0;
    firingHeld = false;
    _moveDir = 0;
    _spawnBigExplosion(playerX, GameConfig.shipY, scale: 1.7);
    shake = 1;
    onPlayerHit?.call();
  }

  void _afterPlayerDeath() {
    if (lives <= 0) {
      _handlePlayerOut();
      return;
    }
    playerAlive = true;
    playerX = GameConfig.width / 2;
    invulnerable = GameConfig.respawnInvulnerability;
    _resetShield();
    phase = GamePhase.playing;
    phaseTimer = 0;
  }

  void _handlePlayerOut() {
    if (players == 2 && currentPlayer == 0) {
      // Javi ekranu prije promjene igrača da može spremiti rezultat prvog
      // igrača zajedno s fazom i krugom u kojima je završio.
      onPlayerSwitch?.call();
      currentPlayer = 1;
      lives = GameConfig.startLives;
      loop = 1;
      _nextExtraLifeIndex = 0;
      _combo = 0;
      _smallBirdCombo = 0;
      _smallBirdComboTimer = 0;
      _resetPlayerForNewGame();
      _beginStage(0, playRomance: true);
      return;
    }
    phase = GamePhase.gameOver;
    phaseTimer = 0;
    firingHeld = false;
    _moveDir = 0;
    final best = math.max(scores[0], scores[1]);
    newRecord = best > _initialHighScore;
    if (best > highScore) highScore = best;
    onGameOver?.call();
  }

  // ---------------------------------------------------------------------------
  // Efekti
  // ---------------------------------------------------------------------------

  void _spawnBurst(
    double x,
    double y, {
    required int count,
    required List<Color> colors,
    double speedMin = 20,
    double speedMax = 80,
    double size = 2,
  }) {
    for (var i = 0; i < count; i++) {
      final angle = _random.nextDouble() * math.pi * 2;
      final speed = speedMin + _random.nextDouble() * (speedMax - speedMin);
      final life = 0.35 + _random.nextDouble() * 0.45;
      particles.add(
        Particle(
          x: x,
          y: y,
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed,
          life: life,
          maxLife: life,
          color: colors[_random.nextInt(colors.length)],
          size: size,
        ),
      );
    }
    if (particles.length > 320) {
      particles.removeRange(0, particles.length - 320);
    }
  }

  void _spawnBigExplosion(double x, double y, {double scale = 1.0}) {
    _spawnBurst(
      x,
      y,
      count: (24 * scale).round().clamp(8, 80),
      colors: const [
        GameConfig.white,
        GameConfig.yellow,
        GameConfig.orange,
        GameConfig.red,
      ],
      speedMin: 24,
      speedMax: 120 * scale,
      size: scale >= 2 ? 3 : 2,
    );
    _spawnBurst(
      x,
      y,
      count: (10 * scale).round().clamp(4, 30),
      colors: const [GameConfig.white, GameConfig.cyan],
      speedMin: 10,
      speedMax: 55 * scale,
      size: 2,
    );
  }

  void _addFloating(double x, double y, String text, Color color) {
    floatingTexts.add(FloatingText(x: x, y: y, text: text, color: color));
    if (floatingTexts.length > 24) {
      floatingTexts.removeAt(0);
    }
  }

  // ---------------------------------------------------------------------------
  // Pomoćnici za testove
  // ---------------------------------------------------------------------------

  /// Preskače intro i odmah ulazi u igru (samo za testove).
  @visibleForTesting
  void debugSkipIntro() {
    if (phase == GamePhase.intro) {
      _onPlayingStarted();
      notifyListeners();
    }
  }

  /// Dodaje bodove izravno (za testove pragova dodatnih života).
  @visibleForTesting
  void debugAddPoints(int points) {
    _addPoints(points);
    notifyListeners();
  }

  /// Postavlja broj preostalih života (za testove).
  @visibleForTesting
  void debugSetLives(int value) {
    lives = value.clamp(0, GameConfig.maxLives);
    notifyListeners();
  }
}
