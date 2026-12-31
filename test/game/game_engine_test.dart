import 'package:flutter_test/flutter_test.dart';
import 'package:phoenix/core/settings/app_settings.dart';
import 'package:phoenix/game/game_config.dart';
import 'package:phoenix/game/game_engine.dart';
import 'package:phoenix/game/game_models.dart';

void main() {
  GameEngine makeEngine({
    AppSettings settings = const AppSettings(),
    int highScore = 0,
    int players = 1,
  }) => GameEngine(
    settings: settings,
    highScore: highScore,
    players: players,
    seed: 1980,
  );

  void startPlaying(GameEngine engine) {
    engine.startNewGame();
    engine.debugSkipIntro();
    expect(engine.phase, GamePhase.playing);
  }

  /// Ispali metak koji će u sljedećem malom koraku pogoditi ([x], [y]).
  void hitAt(GameEngine engine, double x, double y) {
    engine.playerShots.add(PlayerShot(x: x, y: y, id: 9000));
    engine.update(0.001);
  }

  /// Dovede engine u fazu [index] (0–4) u stanju `playing`.
  void goToStage(GameEngine engine, int index) {
    startPlaying(engine);
    for (var stage = 0; stage < index; stage++) {
      engine.invulnerable = 1e6;
      if (stage <= 1) {
        engine.enemies.clear();
        engine.update(0.001);
      } else {
        var guard = 0;
        while (engine.phase == GamePhase.playing && guard++ < 2000) {
          engine.eggs.clear();
          engine.bigPhoenixes.clear();
          engine.update(0.05);
        }
      }
      expect(engine.phase, GamePhase.stageClear, reason: 'faza $stage');
      engine.advance(GameConfig.stageClearDuration + 0.1);
      expect(engine.stageIndex, stage + 1);
      expect(engine.phase, GamePhase.intro);
      engine.debugSkipIntro();
      expect(engine.phase, GamePhase.playing);
    }
  }

  test('početno stanje prije početka igre', () {
    final engine = makeEngine(highScore: 1234);
    expect(engine.phase, GamePhase.attract);
    expect(engine.score, 0);
    expect(engine.scores, [0, 0]);
    expect(engine.lives, GameConfig.startLives);
    expect(engine.stageIndex, 0);
    expect(engine.loop, 1);
    expect(engine.highScore, 1234);
    expect(engine.newRecord, isFalse);
    expect(engine.classicLook, isTrue);
    expect(engine.crtEffect, isTrue);
    expect(engine.stars, hasLength(GameConfig.starCount));
    expect(engine.enemies, isEmpty);
    expect(engine.mothership, isNull);
    engine.update(1);
    expect(engine.phase, GamePhase.attract);
  });

  test('nova igra kreće s uvodom i glazbom Romance de Amor', () {
    final engine = makeEngine();
    var stageStarts = 0;
    var romance = 0;
    engine.onStageStart = () => stageStarts++;
    engine.onRomanceMusic = () => romance++;

    engine.startNewGame();
    expect(engine.phase, GamePhase.intro);
    expect(engine.stageIndex, 0);
    expect(engine.lives, GameConfig.startLives);
    expect(engine.enemies, hasLength(GameConfig.birdsPerFormation));
    expect(stageStarts, 1);
    expect(romance, 1);
    expect(engine.introProgress, closeTo(0, 1e-9));

    engine.advance(GameConfig.introDuration / 2);
    expect(engine.phase, GamePhase.intro);
    expect(engine.introProgress, closeTo(0.5, 0.05));

    engine.advance(GameConfig.introDuration / 2 + 0.05);
    expect(engine.phase, GamePhase.playing);
    expect(engine.introProgress, 1);
  });

  test('postavke se primjenjuju na engine', () {
    final engine = makeEngine(
      settings: const AppSettings(classicLook: false, crtEffect: false),
    );
    expect(engine.classicLook, isFalse);
    expect(engine.crtEffect, isFalse);

    engine.applySettings(const AppSettings(classicLook: true, crtEffect: true));
    expect(engine.classicLook, isTrue);
    expect(engine.crtEffect, isTrue);
  });

  test('brod se pomiče tipkovnicom i povlačenjem, uz granice', () {
    final engine = makeEngine();
    engine.dragShip(50);
    expect(engine.playerX, GameConfig.width / 2);

    engine.startNewGame();
    engine.debugSkipIntro();
    // Neranjivost da ptice ne prekinu test kretanja.
    engine.invulnerable = 1e6;
    final start = engine.playerX;
    engine.setMoveDirection(1);
    engine.advance(0.5);
    expect(engine.playerX, closeTo(start + GameConfig.shipSpeed * 0.5, 0.01));

    engine.setMoveDirection(-1);
    engine.advance(0.25);
    expect(engine.playerX, closeTo(start + GameConfig.shipSpeed * 0.25, 0.01));

    engine.setMoveDirection(1);
    engine.advance(5);
    expect(engine.playerX, GameConfig.shipMaxX);
    engine.setMoveDirection(-1);
    engine.advance(5);
    expect(engine.playerX, GameConfig.shipMinX);
    engine.setMoveDirection(0);

    engine.dragShip(40);
    expect(engine.playerX, GameConfig.shipMinX + 40);
    engine.dragShip(10000);
    expect(engine.playerX, GameConfig.shipMaxX);
  });

  test('pucanje: jedan projektil, cooldown i promašaj', () {
    final engine = makeEngine();
    startPlaying(engine);
    var shots = 0;
    engine.onPlayerShot = () => shots++;

    engine.fire();
    expect(engine.playerShots, hasLength(1));
    expect(shots, 1);
    final shot = engine.playerShots.single;
    expect(shot.x, engine.playerX);
    expect(shot.y, GameConfig.shipY - 9);

    // Drugi hitac ne prolazi dok je prvi na ekranu.
    engine.fire();
    expect(engine.playerShots, hasLength(1));

    // Projektil leti prema gore brzinom 320 px/s.
    engine.update(0.1);
    expect(
      engine.playerShots.single.y,
      closeTo(GameConfig.shipY - 9 - 32, 0.01),
    );

    engine.advance(0.6);
    expect(engine.playerShots, isEmpty);

    // Cooldown 0.1 s vrijedi i kad je ekran prazan.
    engine.playerShots.clear();
    engine.fire();
    expect(engine.playerShots, hasLength(1));
    engine.playerShots.clear();
    engine.fire();
    expect(engine.playerShots, isEmpty);
    engine.update(GameConfig.shotCooldown + 0.002);
    engine.fire();
    expect(engine.playerShots, hasLength(1));
    expect(shots, 3);
  });

  test('štit: aktivacija, trajanje, punjenje i blokiranje projektila', () {
    final engine = makeEngine();
    startPlaying(engine);
    engine.invulnerable = 1e6;
    var on = 0;
    var off = 0;
    var hits = 0;
    engine.onShieldOn = () => on++;
    engine.onShieldOff = () => off++;
    engine.onShieldHit = () => hits++;

    expect(engine.shieldState, ShieldState.ready);
    expect(engine.shieldProgress, 1);

    engine.pressShield();
    expect(engine.shieldState, ShieldState.active);
    expect(engine.shieldActive, isTrue);
    expect(on, 1);
    engine.pressShield();
    expect(on, 1);

    // Aktivni štit zaustavlja neprijateljski projektil i čuva život.
    engine.enemyShots.add(
      EnemyShot(x: engine.playerX, y: GameConfig.shipY, vx: 0, vy: 0),
    );
    engine.update(1 / 60);
    expect(engine.enemyShots, isEmpty);
    expect(hits, 1);
    expect(engine.phase, GamePhase.playing);
    expect(engine.lives, GameConfig.startLives);

    engine.advance(3.05);
    expect(engine.shieldState, ShieldState.active);
    expect(engine.shieldBlinking, isTrue);

    engine.advance(1.1);
    expect(engine.shieldState, ShieldState.recharging);
    expect(off, 1);
    expect(engine.shieldProgress, lessThan(0.2));

    // Za vrijeme punjenja štit se ne može ponovno aktivirati.
    engine.pressShield();
    expect(engine.shieldState, ShieldState.recharging);

    engine.advance(GameConfig.shieldRechargeDuration + 0.05);
    expect(engine.shieldState, ShieldState.ready);
    expect(engine.shieldProgress, 1);
    engine.pressShield();
    expect(engine.shieldState, ShieldState.active);
  });

  test('aktivan štit uništava roneću pticu koja udari u brod', () {
    final engine = makeEngine();
    startPlaying(engine);
    engine.invulnerable = 0;
    engine.pressShield();

    final bird = engine.enemies.first;
    engine.enemies.removeWhere((e) => e != bird);
    bird.state = EnemyState.attacking;
    // Ravna putanja ravno u brod igrača.
    bird.startX = engine.playerX;
    bird.startY = GameConfig.shipY;
    bird.c1x = engine.playerX;
    bird.c1y = GameConfig.shipY;
    bird.c2x = engine.playerX;
    bird.c2y = GameConfig.shipY;
    bird.endX = engine.playerX;
    bird.endY = GameConfig.shipY;
    bird.x = engine.playerX;
    bird.y = GameConfig.shipY;
    engine.update(1 / 60);

    expect(engine.enemies, isEmpty);
    expect(engine.playerAlive, isTrue);
    expect(engine.lives, GameConfig.startLives);
    expect(engine.score, 40); // roneća ptica uz x1
  });

  test('smrt igrača, respawn s neranjivošću i game over', () {
    final engine = makeEngine();
    startPlaying(engine);
    var hits = 0;
    var gameOvers = 0;
    engine.onPlayerHit = () => hits++;
    engine.onGameOver = () => gameOvers++;
    engine.invulnerable = 0;

    engine.enemyShots.add(
      EnemyShot(x: engine.playerX, y: GameConfig.shipY, vx: 0, vy: 0),
    );
    engine.update(1 / 60);
    expect(engine.phase, GamePhase.playerDying);
    expect(engine.playerAlive, isFalse);
    expect(engine.lives, GameConfig.startLives - 1);
    expect(engine.enemyShots, isEmpty);
    expect(hits, 1);

    engine.advance(GameConfig.playerDyingDuration + 0.05);
    expect(engine.phase, GamePhase.playing);
    expect(engine.playerAlive, isTrue);
    expect(engine.playerX, GameConfig.width / 2);
    expect(engine.invulnerable, greaterThan(1.2));

    // Neranjivost štiti od novog pogotka.
    engine.enemyShots.add(
      EnemyShot(x: engine.playerX, y: GameConfig.shipY, vx: 0, vy: 0),
    );
    engine.update(1 / 60);
    expect(engine.phase, GamePhase.playing);
    expect(engine.lives, GameConfig.startLives - 1);

    // Posljednji život vodi u game over.
    engine.invulnerable = 0;
    engine.debugSetLives(1);
    engine.enemyShots.add(
      EnemyShot(x: engine.playerX, y: GameConfig.shipY, vx: 0, vy: 0),
    );
    engine.update(1 / 60);
    expect(engine.phase, GamePhase.playerDying);
    engine.advance(GameConfig.playerDyingDuration + 0.05);
    expect(engine.phase, GamePhase.gameOver);
    expect(engine.lives, 0);
    expect(gameOvers, 1);
    expect(engine.newRecord, isFalse);

    // U game overu se simulacija ne pomiče.
    final time = engine.time;
    engine.advance(1);
    expect(engine.time, time);
  });

  test('pauza zaustavlja simulaciju i otpušta tipke', () {
    final engine = makeEngine();
    startPlaying(engine);
    engine.setMoveDirection(1);
    engine.setFireHeld(true);
    expect(engine.playerShots, hasLength(1));

    engine.pause();
    expect(engine.phase, GamePhase.paused);
    expect(engine.firingHeld, isFalse);
    final x = engine.playerX;
    final time = engine.time;
    engine.advance(2);
    expect(engine.time, time);
    expect(engine.playerX, x);

    engine.resume();
    expect(engine.phase, GamePhase.playing);
    engine.togglePause();
    expect(engine.phase, GamePhase.paused);
    engine.togglePause();
    expect(engine.phase, GamePhase.playing);

    // Pauza radi i tijekom uvoda te se nastavlja točno u uvodu.
    final intro = makeEngine();
    intro.startNewGame();
    intro.advance(1);
    expect(intro.phase, GamePhase.intro);
    intro.pause();
    expect(intro.phase, GamePhase.paused);
    final timer = intro.phaseTimer;
    intro.advance(3);
    expect(intro.phase, GamePhase.paused);
    expect(intro.phaseTimer, timer);
    intro.resume();
    expect(intro.phase, GamePhase.intro);
    intro.advance(2);
    expect(intro.phase, GamePhase.playing);
  });

  test('bodovanje malih ptica: 20, 40 i trio bonus 200.000', () {
    final engine = makeEngine();
    startPlaying(engine);
    engine.invulnerable = 1e6;
    var extraLives = 0;
    engine.onExtraLife = () => extraLives++;

    // Tri ptice u formaciji uništi zaredom.
    for (var i = 0; i < 3; i++) {
      final bird = engine.enemies.first;
      hitAt(engine, bird.x, bird.y);
    }
    expect(engine.score, 20 + 40 + GameConfig.trioBonus);
    expect(engine.score, 200060);
    expect(engine.lastAward, GameConfig.trioBonus);
    expect(engine.enemies, hasLength(13));
    // 200.060 prelazi oba praga (3.000 i 30.000) → dva dodatna života.
    expect(engine.lives, GameConfig.startLives + 2);
    expect(extraLives, 2);
  });

  test('promašaj prekida serijski niz i trio', () {
    final engine = makeEngine();
    startPlaying(engine);
    engine.invulnerable = 1e6;

    hitAt(engine, engine.enemies.first.x, engine.enemies.first.y);
    expect(engine.score, 20);

    // Promašaj: metak izlazi iznad HUD-a.
    engine.playerShots.add(PlayerShot(x: 2, y: 30, id: 9001));
    engine.advance(0.2);
    expect(engine.playerShots, isEmpty);

    final bird = engine.enemies.first;
    hitAt(engine, bird.x, bird.y);
    expect(engine.score, 40);
    final second = engine.enemies.first;
    hitAt(engine, second.x, second.y);
    expect(engine.score, 80);
    // Treći pogodak više nije trio jer je niz prekinut.
    expect(engine.score, lessThan(GameConfig.trioBonus));
  });

  test('jaja: 50 bodova i množitelj serijskih pogodaka do x8', () {
    final engine = makeEngine();
    goToStage(engine, 2);
    engine.invulnerable = 1e6;

    // Pričekaj 5 jaja (interval ~1 s, izlijeganje nakon 9 s).
    var guard = 0;
    while (engine.eggs.length < 5 && guard++ < 300) {
      engine.advance(0.1);
    }
    expect(engine.eggs, hasLength(5));
    expect(engine.eggs.first.color, EggColor.blue);

    final targets = [for (final egg in engine.eggs) (egg.x, egg.y)];
    final awards = <int>[];
    for (final (x, y) in targets) {
      hitAt(engine, x, y);
      awards.add(engine.lastAward);
    }
    expect(awards, [50, 100, 200, 400, 400]);
    expect(engine.score, 1150);
    expect(awards.last, 50 * GameConfig.comboMultiplierCap);
    expect(engine.eggs, isEmpty);
  });

  test('dodatni životi na 3.000 i 30.000 te gornja granica rezultata', () {
    final engine = makeEngine();
    startPlaying(engine);
    var extraLives = 0;
    engine.onExtraLife = () => extraLives++;

    engine.debugAddPoints(2999);
    expect(engine.lives, GameConfig.startLives);
    engine.debugAddPoints(1);
    expect(engine.score, 3000);
    expect(engine.lives, GameConfig.startLives + 1);
    expect(extraLives, 1);

    engine.debugAddPoints(26000);
    expect(engine.score, 29000);
    expect(engine.lives, GameConfig.startLives + 1);

    engine.debugAddPoints(1000);
    expect(engine.score, 30000);
    expect(engine.lives, GameConfig.startLives + 2);
    expect(extraLives, 2);

    engine.debugAddPoints(500000);
    expect(engine.lives, GameConfig.startLives + 2);
    expect(extraLives, 2);

    engine.debugAddPoints(2000000);
    expect(engine.score, GameConfig.maxScore);
  });

  test('dodatni život ne prelazi najveći broj života', () {
    final engine = makeEngine();
    startPlaying(engine);
    engine.debugSetLives(GameConfig.maxLives);
    engine.debugAddPoints(30000);
    expect(engine.lives, GameConfig.maxLives);
  });

  test('faze 3 i 4: jaja se izlegu u velike phoenixe', () {
    final engine = makeEngine();
    goToStage(engine, 2);
    engine.invulnerable = 1e6;
    var hatches = 0;
    engine.onEggHatch = () => hatches++;

    engine.advance(0.45);
    expect(engine.eggs, hasLength(1));
    final egg = engine.eggs.single;
    expect(egg.color, EggColor.blue);
    expect(egg.baseX, 28);

    egg.hatchTimer = 0.01;
    engine.advance(0.05);
    expect(engine.eggs, isEmpty);
    expect(engine.bigPhoenixes, hasLength(1));
    expect(hatches, 1);
    final bird = engine.bigPhoenixes.single;
    expect(bird.variant, EggColor.blue);
    expect(bird.wingsOpen, isTrue);
    expect(bird.wingDamage, 0);
  });

  test('veliki phoenix: krila 20 + oštećenje, tijelo 100–800', () {
    final engine = makeEngine();
    goToStage(engine, 2);
    engine.invulnerable = 1e6;

    engine.advance(0.45);
    engine.eggs.single.hatchTimer = 0.01;
    engine.advance(0.05);
    final bird = engine.bigPhoenixes.single;
    expect(bird.scoreValue, 100);

    // Pogodak lijevog krila: 20 bodova, oštećenje 1 → tijelo vrijedi 200.
    hitAt(engine, bird.x - 9, bird.y);
    expect(engine.lastAward, 20);
    expect(bird.wingDamage, 1);
    expect(bird.scoreValue, 200);

    // Pogodak desnog krila: 20 × 2 = 40, oštećenje 2 → tijelo 300.
    hitAt(engine, bird.x + 9, bird.y);
    expect(engine.lastAward, 40);
    expect(bird.wingDamage, 2);
    expect(bird.scoreValue, 300);

    // Pogodak tijela: 300 × 4 (treći uzastopni pogodak).
    hitAt(engine, bird.x, bird.y);
    expect(engine.lastAward, 1200);
    expect(engine.bigPhoenixes, isEmpty);
    expect(engine.score, 20 + 40 + 1200);
  });

  test('veliki phoenix: vrijednost i granice oštećenja krila', () {
    final bird = BigPhoenix(
      id: 1,
      x: 100,
      y: 80,
      baseX: 100,
      baseY: 80,
      variant: EggColor.pink,
    );
    expect(bird.scoreValue, 100);
    for (var damage = 1; damage <= 9; damage++) {
      bird.wingDamage = damage;
      expect(bird.scoreValue, (100 + damage * 100).clamp(100, 800));
    }
    bird.wingDamage = GameConfig.bigPhoenixMaxWingDamage;
    expect(bird.scoreValue, 800);
    expect(bird.wingLength, greaterThanOrEqualTo(2));
    bird.wingsOpen = false;
    expect(bird.scoreValue, 100);
    expect(bird.leftWingRect, isNull);
    expect(bird.rightWingRect, isNull);
  });

  test('veliki phoenix: krila se regeneriraju nakon 4 sekunde', () {
    final engine = makeEngine();
    goToStage(engine, 2);
    engine.invulnerable = 1e6;

    engine.advance(0.45);
    engine.eggs.single.hatchTimer = 0.01;
    engine.advance(0.05);
    final bird = engine.bigPhoenixes.single;

    hitAt(engine, bird.x - 9, bird.y);
    expect(bird.wingDamage, 1);

    engine.advance(GameConfig.bigPhoenixWingRegen + 0.1);
    expect(bird.wingDamage, 0);
    expect(bird.wingRegenTimer, 0);
  });

  test('faza 4: jaja su roza i brže se izlegu', () {
    final engine = makeEngine();
    goToStage(engine, 3);
    engine.invulnerable = 1e6;

    expect(engine.eggHatchTime, GameConfig.eggHatchTimeStage4);
    expect(engine.eggFallSpeed, GameConfig.eggFallSpeedStage4);
    engine.advance(0.45);
    expect(engine.eggs, hasLength(1));
    expect(engine.eggs.single.color, EggColor.pink);
  });

  test('prijelaz faze: Für Elise nakon čišćenja i nova faza', () {
    final engine = makeEngine();
    startPlaying(engine);
    var clears = 0;
    var elise = 0;
    var starts = 0;
    engine.onStageClear = () => clears++;
    engine.onFurEliseMusic = () => elise++;
    engine.onStageStart = () => starts++;

    engine.enemies.clear();
    engine.update(0.001);
    expect(engine.phase, GamePhase.stageClear);
    expect(clears, 1);
    expect(elise, 1);
    expect(starts, 0);

    // Tijekom stageClear nema pucanja ni kretanja.
    engine.setMoveDirection(1);
    engine.advance(GameConfig.stageClearDuration / 2);
    expect(engine.phase, GamePhase.stageClear);

    engine.advance(GameConfig.stageClearDuration / 2 + 0.05);
    expect(engine.phase, GamePhase.intro);
    expect(engine.stageIndex, 1);
    expect(engine.enemies, hasLength(GameConfig.birdsPerFormation));
    expect(starts, 1);
    expect(engine.shieldState, ShieldState.ready);

    engine.debugSkipIntro();
    expect(engine.phase, GamePhase.playing);
    expect(engine.enemies, hasLength(16));
  });

  test('bodovi za male ptice ovise o stanju (formacija/ronjenje/povratak)', () {
    final engine = makeEngine();
    startPlaying(engine);
    engine.invulnerable = 1e6;

    final bird = engine.enemies.first;
    engine.enemies.removeWhere((e) => e != bird);
    bird.state = EnemyState.attacking;
    hitAt(engine, bird.x, bird.y);
    expect(engine.score, 40);
    expect(engine.phase, GamePhase.stageClear);

    // Povratak (200) samo u novoj igri radi jednostavnosti.
    final engine2 = makeEngine();
    startPlaying(engine2);
    engine2.invulnerable = 1e6;
    final returning = engine2.enemies.first;
    engine2.enemies.removeWhere((e) => e != returning);
    returning.state = EnemyState.returning;
    hitAt(engine2, returning.x, returning.y);
    expect(engine2.score, 200);
  });

  test('matični brod: spuštanje, rotirajuća traka i pogodak oklopa', () {
    final engine = makeEngine();
    goToStage(engine, 4);
    engine.invulnerable = 1e6;
    final ms = engine.mothership!;
    expect(ms.y, GameConfig.mothershipSpawnY);
    expect(ms.hullTilesRemaining, greaterThan(0));
    var hitSounds = 0;
    engine.onMothershipHit = () => hitSounds++;

    engine.advance(1);
    const expectedY =
        GameConfig.mothershipSpawnY +
        (GameConfig.mothershipTargetY - GameConfig.mothershipSpawnY) /
            GameConfig.mothershipDescendDuration;
    expect(ms.y, closeTo(expectedY, 0.05));

    final angleBefore = ms.ringAngle;
    engine.advance(0.5);
    expect(ms.ringAngle, greaterThan(angleBefore));

    // Spusti brod do konačne visine i pogodi gornji tile oklopa.
    final remaining =
        (GameConfig.mothershipTargetY - ms.y) /
        ((GameConfig.mothershipTargetY - GameConfig.mothershipSpawnY) /
            GameConfig.mothershipDescendDuration);
    engine.advance(remaining + 0.5);
    expect(ms.y, closeTo(GameConfig.mothershipTargetY, 0.01));

    final hullBefore = ms.hullTilesRemaining;
    final tile = ms.tileRect(4, 0).center;
    expect(ms.hull[0][4], isTrue);
    hitAt(engine, tile.dx, tile.dy);
    expect(ms.hull[0][4], isFalse);
    expect(ms.hullTilesRemaining, hullBefore - 1);
    expect(engine.score, 20);
    expect(hitSounds, 1);
  });

  test('matični brod: pilot, bonus, eksplozija i novi krug', () {
    final engine = makeEngine();
    goToStage(engine, 4);
    engine.invulnerable = 1e6;
    final ms = engine.mothership!;
    var explosions = 0;
    engine.onMothershipExplode = () => explosions++;

    engine.advance(30);
    expect(ms.y, GameConfig.mothershipTargetY);

    // Ukloni oklop i traku da metak dođe ravno do pilota.
    for (final row in ms.hull) {
      for (var col = 0; col < row.length; col++) {
        row[col] = false;
      }
    }
    for (final tile in ms.ring) {
      tile.alive = false;
    }

    final pilot = ms.pilotCenter;
    hitAt(engine, pilot.dx, pilot.dy);
    expect(engine.phase, GamePhase.mothershipExploding);
    expect(ms.alive, isFalse);
    expect(engine.lastBonus, GameConfig.pilotBonusMin);
    expect(engine.score, GameConfig.pilotBonusMin);
    expect(explosions, 1);
    expect(engine.playerShots, isEmpty);
    expect(engine.enemies, isEmpty);

    engine.advance(GameConfig.mothershipExplodingDuration + 0.05);
    expect(engine.phase, GamePhase.mothershipBonus);
    expect(engine.score, engine.lastBonus);

    engine.advance(GameConfig.mothershipBonusDuration + 0.05);
    expect(engine.loop, 2);
    expect(engine.stageIndex, 0);
    expect(engine.phase, GamePhase.intro);
    expect(engine.enemies, hasLength(GameConfig.birdsPerFormation));
    expect(engine.mothership, isNull);
    expect(engine.score, GameConfig.pilotBonusMin);
  });

  test('bonus za pilota pada s visinom i kvantiziran je na 100', () {
    expect(
      GameEngine.pilotBonusForY(GameConfig.mothershipSpawnY),
      GameConfig.pilotBonusMax,
    );
    expect(
      GameEngine.pilotBonusForY(GameConfig.mothershipSpawnY - 50),
      GameConfig.pilotBonusMax,
    );
    expect(
      GameEngine.pilotBonusForY(GameConfig.mothershipTargetY),
      GameConfig.pilotBonusMin,
    );
    expect(
      GameEngine.pilotBonusForY(GameConfig.mothershipTargetY + 50),
      GameConfig.pilotBonusMin,
    );
    expect(GameEngine.pilotBonusForY(-40), 6500);
    expect(GameEngine.pilotBonusForY(0), 4000);

    var previous = GameConfig.pilotBonusMax + 1;
    for (
      var y = GameConfig.mothershipSpawnY;
      y <= GameConfig.mothershipTargetY;
      y += 2
    ) {
      final bonus = GameEngine.pilotBonusForY(y);
      expect(bonus, inInclusiveRange(100, 9000));
      expect(bonus % 100, 0);
      expect(bonus, lessThanOrEqualTo(previous));
      previous = bonus;
    }
  });

  test('dva igrača: naizmjenično, P1 rezultat spremljen prije promjene', () {
    final engine = makeEngine(players: 2, highScore: 600);
    final events = <String>[];
    var romance = 0;
    var gameOvers = 0;
    engine.onRomanceMusic = () => romance++;
    engine.onGameOver = () => gameOvers++;
    engine.onPlayerSwitch = () {
      events.add('switch:${engine.currentPlayer}:${engine.scores[0]}');
    };
    expect(engine.isTwoPlayer, isTrue);

    startPlaying(engine);
    engine.debugAddPoints(700);
    engine.invulnerable = 0;
    engine.debugSetLives(1);
    engine.enemyShots.add(
      EnemyShot(x: engine.playerX, y: GameConfig.shipY, vx: 0, vy: 0),
    );
    engine.update(1 / 60);
    expect(engine.phase, GamePhase.playerDying);
    engine.advance(GameConfig.playerDyingDuration + 0.05);

    expect(events, ['switch:0:700']);
    expect(engine.currentPlayer, 1);
    expect(engine.phase, GamePhase.intro);
    expect(engine.stageIndex, 0);
    expect(engine.loop, 1);
    expect(engine.lives, GameConfig.startLives);
    expect(engine.scores, [700, 0]);
    expect(romance, 2); // Romance ponovno za drugog igrača
    expect(engine.newRecord, isFalse);

    // Drugi igrač ima svoj prag za dodatni život.
    engine.debugSkipIntro();
    engine.debugAddPoints(3000);
    expect(engine.lives, GameConfig.startLives + 1);

    engine.invulnerable = 0;
    engine.debugSetLives(1);
    engine.enemyShots.add(
      EnemyShot(x: engine.playerX, y: GameConfig.shipY, vx: 0, vy: 0),
    );
    engine.update(1 / 60);
    engine.advance(GameConfig.playerDyingDuration + 0.05);

    expect(engine.phase, GamePhase.gameOver);
    expect(gameOvers, 1);
    expect(engine.scores, [700, 3000]);
    expect(engine.newRecord, isTrue);
    expect(engine.highScore, 3000);
    expect(engine.displayHighScore, 3000);
  });

  test('novi rekord se mjeri prema početnom rekodu', () {
    final engine = makeEngine(highScore: 5000);
    startPlaying(engine);
    engine.debugAddPoints(4000);
    engine.invulnerable = 0;
    engine.debugSetLives(1);
    engine.enemyShots.add(
      EnemyShot(x: engine.playerX, y: GameConfig.shipY, vx: 0, vy: 0),
    );
    engine.update(1 / 60);
    engine.advance(GameConfig.playerDyingDuration + 0.05);
    expect(engine.phase, GamePhase.gameOver);
    expect(engine.newRecord, isFalse);
    expect(engine.highScore, 5000);
    expect(engine.displayHighScore, 5000);
  });

  test('težina raste s krugom', () {
    final engine = makeEngine();
    engine.loop = 1;
    final diveInterval1 = engine.diveInterval;
    final maxDivers1 = engine.maxDivers;
    final diveDuration1 = engine.diveDuration;
    final returnDuration1 = engine.returnDuration;
    final shotSpeed1 = engine.enemyShotSpeed;
    final descend1 = engine.bossDescendDuration;
    final ring1 = engine.ringSpeed;
    final attacker1 = engine.attackerInterval;
    final eggHatch1 = engine.eggHatchTime;

    engine.loop = 3;
    expect(engine.diveInterval, lessThan(diveInterval1));
    expect(engine.maxDivers, greaterThan(maxDivers1));
    expect(engine.diveDuration, lessThan(diveDuration1));
    expect(engine.returnDuration, lessThan(returnDuration1));
    expect(engine.enemyShotSpeed, greaterThan(shotSpeed1));
    expect(engine.bossDescendDuration, lessThan(descend1));
    expect(engine.ringSpeed, greaterThan(ring1));
    expect(engine.attackerInterval, lessThan(attacker1));
    expect(engine.eggHatchTime, lessThan(eggHatch1));

    // Vrijednosti su ograničene na donje/gornje granice.
    engine.loop = 999;
    expect(engine.diveInterval, GameConfig.minDiveInterval);
    expect(engine.maxDivers, GameConfig.maxDiversCap);
    expect(engine.diveDuration, GameConfig.minDiveDuration);
    expect(engine.returnDuration, GameConfig.minReturnDuration);
    expect(engine.enemyShotSpeed, GameConfig.maxEnemyShotSpeed);
    expect(engine.bossDescendDuration, GameConfig.minMothershipDescendDuration);
    expect(engine.ringSpeed, GameConfig.ringMaxSpeed);
    expect(engine.attackerInterval, GameConfig.minAttackerInterval);
    expect(engine.eggHatchTime, GameConfig.minEggHatchTime);
  });

  test('ptice u fazi 1 poniru i vraćaju se u formaciju', () {
    final engine = makeEngine();
    startPlaying(engine);
    engine.invulnerable = 1e6;

    var sawDiving = false;
    var sawReturning = false;
    for (var i = 0; i < 600 && !(sawDiving && sawReturning); i++) {
      engine.update(0.02);
      if (engine.phase != GamePhase.playing) break;
      for (final bird in engine.enemies) {
        if (bird.state == EnemyState.attacking) sawDiving = true;
        if (bird.state == EnemyState.returning) sawReturning = true;
      }
      engine.invulnerable = 1e6;
    }
    expect(sawDiving, isTrue);
    expect(sawReturning, isTrue);
    // Formacija i dalje ima isti broj ptica (nijedna nije poginula).
    expect(engine.enemies, hasLength(GameConfig.birdsPerFormation));
  });
}
