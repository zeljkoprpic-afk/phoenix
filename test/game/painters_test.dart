import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoenix/core/settings/app_settings.dart';
import 'package:phoenix/game/classic_painter.dart';
import 'package:phoenix/game/game_config.dart';
import 'package:phoenix/game/game_engine.dart';
import 'package:phoenix/game/game_models.dart';
import 'package:phoenix/game/game_painter.dart';
import 'package:phoenix/game/neon_painter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Renderira scenu kroz odabrani painter i provjeri da je slika nastala.
  void paintEngine(GameEngine engine, {bool neon = false}) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(2, 2);
    if (neon) {
      NeonScenePainter(engine).paint(canvas);
    } else {
      ClassicScenePainter(engine).paint(canvas);
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(448, 512);
    expect(image.width, 448);
    expect(image.height, 512);
    image.dispose();
    picture.dispose();
  }

  void paintFull(GameEngine engine, Size size) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    GamePainter(engine).paint(canvas, size);
    final picture = recorder.endRecording();
    if (size.isEmpty) {
      picture.dispose();
      return;
    }
    final image = picture.toImageSync(size.width.round(), size.height.round());
    expect(image.width, size.width.round());
    image.dispose();
    picture.dispose();
  }

  void goToStage(GameEngine engine, int index) {
    engine.startNewGame();
    engine.debugSkipIntro();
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
      engine.advance(GameConfig.stageClearDuration + 0.1);
      engine.debugSkipIntro();
    }
    engine.invulnerable = 1e6;
  }

  /// Očisti trenutnu fazu (0–3) i prijeđe na sljedeću.
  void clearStage(GameEngine engine) {
    expect(engine.phase, GamePhase.playing);
    var guard = 0;
    while (engine.phase == GamePhase.playing && guard++ < 4000) {
      engine.invulnerable = 1e6;
      engine.enemies.clear();
      engine.eggs.clear();
      engine.bigPhoenixes.clear();
      engine.update(0.05);
    }
    expect(engine.phase, GamePhase.stageClear);
    engine.advance(GameConfig.stageClearDuration + 0.1);
    expect(engine.phase, GamePhase.intro);
    engine.debugSkipIntro();
    expect(engine.phase, GamePhase.playing);
  }

  test('klasični renderer crta sve faze i vrste entiteta bez greške', () {
    final engine = GameEngine(
      settings: const AppSettings(classicLook: true),
      seed: 7,
    );
    engine.startNewGame();
    for (var stage = 0; stage < 5; stage++) {
      expect(engine.stageIndex, stage);
      engine.invulnerable = 1e6;
      engine.setFireHeld(true);
      for (var i = 0; i < 90; i++) {
        engine.update(0.03);
      }
      // Uključi efekte: štit, tresenje, bljesak, čestice, lebdeći tekst.
      engine.pressShield();
      engine.update(0.05);
      engine.setFireHeld(false);

      paintEngine(engine);
      paintFull(engine, const Size(448, 512));
      // Neonski renderer na istom stanju.
      paintEngine(engine, neon: true);

      if (stage < 4) {
        engine.setFireHeld(false);
        clearStage(engine);
      }
    }
  });

  test('klasični i neonski renderer rade u svim fazama igre', () {
    for (final classic in [true, false]) {
      final engine = GameEngine(
        settings: AppSettings(classicLook: classic),
        seed: 11,
      );
      engine.startNewGame();
      paintEngine(engine, neon: !classic); // intro
      engine.debugSkipIntro();
      engine.setFireHeld(true);
      engine.advance(1.5);
      paintEngine(engine, neon: !classic); // playing
      engine.setFireHeld(false);

      engine.pause();
      paintEngine(engine, neon: !classic); // pauza
      engine.resume();

      engine.enemies.clear();
      engine.update(0.001);
      expect(engine.phase, GamePhase.stageClear);
      paintEngine(engine, neon: !classic); // stage clear

      // Faza 3: jaja i veliki phoenixi.
      engine.advance(GameConfig.stageClearDuration + 0.1);
      engine.debugSkipIntro();
      engine.invulnerable = 1e6;
      engine.enemies.clear();
      engine.update(0.001);
      engine.advance(GameConfig.stageClearDuration + 0.1);
      engine.debugSkipIntro();
      engine.invulnerable = 1e6;
      engine.advance(0.45);
      final egg = engine.eggs.first;
      egg.hatchTimer = 0.01;
      engine.advance(0.05);
      expect(engine.bigPhoenixes, isNotEmpty);
      // Oštećeno krilo i čestice.
      engine.bigPhoenixes.first.wingDamage = 5;
      paintEngine(engine, neon: !classic);

      // Faza 5: matični brod i bonus.
      final boss = GameEngine(
        settings: AppSettings(classicLook: classic),
        seed: 13,
      );
      goToStage(boss, 4);
      boss.invulnerable = 1e6;
      boss.advance(4);
      paintEngine(boss, neon: !classic);
      boss.mothership!.alive = false;
      boss.phase = GamePhase.mothershipExploding;
      paintEngine(boss, neon: !classic);
      boss.phase = GamePhase.mothershipBonus;
      boss.lastBonus = 4500;
      paintEngine(boss, neon: !classic);

      // Game over i rekord.
      final over = GameEngine(
        settings: AppSettings(classicLook: classic),
        seed: 17,
      );
      over.startNewGame();
      over.debugSkipIntro();
      over.debugAddPoints(5000);
      over.invulnerable = 0;
      over.debugSetLives(1);
      over.enemyShots.add(
        EnemyShot(x: over.playerX, y: GameConfig.shipY, vx: 0, vy: 0),
      );
      over.update(1 / 60);
      over.advance(GameConfig.playerDyingDuration + 0.05);
      expect(over.phase, GamePhase.gameOver);
      expect(over.newRecord, isTrue);
      paintEngine(over, neon: !classic);
    }
  });

  test('CRT efekt se crta samo kad je uključen', () {
    final engine = GameEngine(
      settings: const AppSettings(classicLook: true, crtEffect: true),
      seed: 19,
    );
    engine.startNewGame();
    engine.debugSkipIntro();
    paintEngine(engine);

    engine.applySettings(
      const AppSettings(classicLook: true, crtEffect: false),
    );
    paintEngine(engine);
    expect(engine.crtEffect, isFalse);
  });

  test('GamePainter crta u različitim veličinama i praznom platnu', () {
    final engine = GameEngine(seed: 23);
    engine.startNewGame();
    engine.debugSkipIntro();
    engine.advance(0.5);
    final painter = GamePainter(engine);
    paintFull(engine, const Size(224, 256));
    paintFull(engine, const Size(600, 400));
    paintFull(engine, const Size(120, 300));
    paintFull(engine, Size.zero);
    expect(painter.shouldRepaint(GamePainter(engine)), isFalse);

    final other = GameEngine(seed: 23);
    expect(painter.shouldRepaint(GamePainter(other)), isTrue);

    // Prebacivanje stilova utječe na crtanje bez greške.
    engine.applySettings(const AppSettings(classicLook: false));
    paintFull(engine, const Size(448, 512));
    expect(engine.classicLook, isFalse);
  });
}
