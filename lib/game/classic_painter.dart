import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'game_config.dart';
import 'game_engine.dart';
import 'game_models.dart';
import 'pixel_font.dart';

/// Klasični (arkadni) renderer u duhu originalnog Phoenixa (1980.):
/// crna pozadina, pixel-art sprajtovi ograničene palete, tile HUD u prva
/// 24 px, spiralni fade-in i opcionalni CRT efekt.
class ClassicScenePainter {
  ClassicScenePainter(this.engine);

  final GameEngine engine;
  final Paint _paint = Paint()..isAntiAlias = false;

  // ---------------------------------------------------------------------------
  // Sprajtovi (vlastite pixel mape prema originalu)
  // ---------------------------------------------------------------------------

  static const List<String> _shipSprite = [
    '.......W.......',
    '......WWW......',
    '.....WWWWW.....',
    '.W...WWCWW...W.',
    'WWW.WWWRWWW.WWW',
    'WWWWWWWRWWWWWWW',
    'WWWWRRRRRRRWWWW',
    'WW.WW.RRR.WW.WW',
  ];
  static const Map<String, Color> _shipPalette = {
    'W': GameConfig.white,
    'R': GameConfig.red,
    'C': GameConfig.cyan,
  };

  static const List<String> _birdFrameA = [
    '..B......B..',
    '.BBW....WBB.',
    'BBWWW..WWWBB',
    'BWWWWWWWWWWB',
    '.BWWWRRWWWB.',
    '..BWRRRRWB..',
    '...BWRRWB...',
    '....B..B....',
  ];
  static const List<String> _birdFrameB = [
    '....B..B....',
    '...BWRRWB...',
    '..BWRRRRWB..',
    '.BWWWRRWWWB.',
    'BWWWWWWWWWWB',
    'BBWWW..WWWBB',
    '.BBW....WBB.',
    '..B......B..',
  ];
  static const Map<String, Color> _birdPaletteStage1 = {
    'W': GameConfig.white,
    'B': GameConfig.skyBlue,
    'R': GameConfig.red,
  };
  static const Map<String, Color> _birdPaletteStage2 = {
    'W': GameConfig.white,
    'B': GameConfig.red,
    'R': GameConfig.yellow,
  };

  static const List<String> _eggSprite = [
    '..CCCC..',
    '.CWWWWC.',
    'CWWWWWWC',
    'CWDDDDWC',
    'CWCCCCWC',
    'CWDDDDWC',
    'CWCCCCWC',
    'CWWWWWWC',
    '.CWWWWC.',
    '..CCCC..',
  ];
  static const Map<String, Color> _eggPaletteBlue = {
    'C': GameConfig.skyBlue,
    'D': GameConfig.blue,
    'W': GameConfig.white,
  };
  static const Map<String, Color> _eggPalettePink = {
    'C': GameConfig.pink,
    'D': GameConfig.magenta,
    'W': GameConfig.white,
  };

  static const List<String> _bigPhoenixBody = [
    '....CC....',
    '...CWWC...',
    '..CWWWWC..',
    '..CWCCWC..',
    '.CWWWWWWC.',
    'CWRWWWWRWC',
    'CWWWRRWWWC',
    '.CWWWWWWC.',
    '..CWWWWC..',
    '...CWWC...',
    '....WW....',
    '....RR....',
  ];
  static const Map<String, Color> _bigPaletteBlue = {
    'C': GameConfig.cyan,
    'W': GameConfig.white,
    'R': GameConfig.blue,
  };
  static const Map<String, Color> _bigPalettePink = {
    'C': GameConfig.pink,
    'W': GameConfig.white,
    'R': GameConfig.red,
  };

  static const List<String> _tinyShip = [
    '...W...',
    '..WWW..',
    '.WWCWW.',
    'WWWRWWW',
    'W.WWW.W',
  ];
  static const Map<String, Color> _tinyShipPalette = {
    'W': GameConfig.white,
    'R': GameConfig.red,
    'C': GameConfig.cyan,
  };

  // ---------------------------------------------------------------------------
  // Ulaz u crtanje
  // ---------------------------------------------------------------------------

  void paint(Canvas canvas) {
    // Pozadina.
    _paint.color = GameConfig.black;
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, GameConfig.width, GameConfig.height),
      _paint,
    );

    _drawStars(canvas);

    // Svijet se trese pri eksplozijama (HUD ostaje miran).
    final shakeAmount = engine.shake;
    canvas.save();
    if (shakeAmount > 0) {
      final dx = math.sin(engine.time * 97) * shakeAmount * 2.5;
      final dy = math.cos(engine.time * 83) * shakeAmount * 2.0;
      canvas.translate(dx, dy);
    }

    final fade = engine.phase == GamePhase.intro ? engine.introProgress : 1.0;

    _drawEggs(canvas, fade);
    _drawBigPhoenixes(canvas, fade);
    _drawEnemies(canvas, fade);
    _drawMothership(canvas);
    _drawShots(canvas, fade);
    _drawPlayer(canvas, fade);
    _drawParticles(canvas);
    _drawFloatingTexts(canvas);
    canvas.restore();

    if (engine.phase == GamePhase.intro) _drawSpiral(canvas);
    if (engine.phase == GamePhase.stageClear) _drawStageClear(canvas);
    if (engine.phase == GamePhase.mothershipBonus) _drawBonus(canvas);

    // Bijeli bljesak (eksplozije, prijelazi).
    if (engine.flash > 0) {
      _paint.color = GameConfig.white.withValues(
        alpha: (engine.flash * 0.55).clamp(0.0, 0.55),
      );
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, GameConfig.width, GameConfig.height),
        _paint,
      );
    }

    _drawHud(canvas);

    if (engine.crtEffect) _drawCrt(canvas);
  }

  // ---------------------------------------------------------------------------
  // Pomoćni crtači
  // ---------------------------------------------------------------------------

  void _pixel(
    Canvas canvas,
    double x,
    double y,
    double w,
    double h,
    Color color, {
    double opacity = 1,
  }) {
    if (opacity <= 0) return;
    _paint.color = color.withValues(alpha: (color.a * opacity).clamp(0.0, 1.0));
    canvas.drawRect(Rect.fromLTWH(x, y, w, h), _paint);
  }

  void _drawSprite(
    Canvas canvas,
    List<String> rows,
    Map<String, Color> palette,
    double centerX,
    double centerY, {
    double opacity = 1,
    bool flash = false,
  }) {
    if (opacity <= 0) return;
    final width = rows.first.length;
    final height = rows.length;
    final originX = (centerX - width / 2).roundToDouble();
    final originY = (centerY - height / 2).roundToDouble();
    for (var row = 0; row < height; row++) {
      final line = rows[row];
      for (var col = 0; col < line.length; col++) {
        final ch = line[col];
        if (ch == '.') continue;
        final color = flash ? GameConfig.white : palette[ch];
        if (color == null) continue;
        _pixel(
          canvas,
          originX + col,
          originY + row,
          1,
          1,
          color,
          opacity: opacity,
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Zvijezde
  // ---------------------------------------------------------------------------

  void _drawStars(Canvas canvas) {
    for (final star in engine.stars) {
      if (star.y < GameConfig.hudHeight) continue;
      final color = switch (star.layer) {
        0 => GameConfig.lightGray,
        1 => GameConfig.white,
        _ => GameConfig.skyBlue,
      };
      final alpha = 0.38 + star.layer * 0.2;
      _pixel(
        canvas,
        star.x.roundToDouble(),
        star.y.roundToDouble(),
        star.size,
        star.size,
        color,
        opacity: alpha,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Entiteti
  // ---------------------------------------------------------------------------

  void _drawEnemies(Canvas canvas, double opacity) {
    final palette = engine.stageIndex == 1
        ? _birdPaletteStage2
        : _birdPaletteStage1;
    for (final enemy in engine.enemies) {
      // U formaciji ptice miruju (okvir A), u letu mašu krilima.
      final flap = enemy.state == EnemyState.formation
          ? _birdFrameA
          : ((engine.time * 10 + enemy.id).floor().isEven
                ? _birdFrameA
                : _birdFrameB);
      _drawSprite(canvas, flap, palette, enemy.x, enemy.y, opacity: opacity);
    }
  }

  Map<String, Color> _eggPalette(EggColor color) =>
      color == EggColor.blue ? _eggPaletteBlue : _eggPalettePink;

  Map<String, Color> _bigPalette(EggColor color) =>
      color == EggColor.blue ? _bigPaletteBlue : _bigPalettePink;

  void _drawEggs(Canvas canvas, double opacity) {
    for (final egg in engine.eggs) {
      // Pred izlijeganje jaje treperi.
      final blink = egg.hatchTimer < 1.5 && (engine.time * 12).floor().isEven;
      _drawSprite(
        canvas,
        _eggSprite,
        _eggPalette(egg.color),
        egg.x,
        egg.y,
        opacity: blink ? opacity * 0.5 : opacity,
      );
    }
  }

  void _drawBigPhoenixes(Canvas canvas, double opacity) {
    for (final bird in engine.bigPhoenixes) {
      final palette = _bigPalette(bird.variant);
      if (bird.wingsOpen) _drawWings(canvas, bird, palette, opacity);
      _drawSprite(
        canvas,
        _bigPhoenixBody,
        palette,
        bird.x,
        bird.y,
        opacity: opacity,
      );
    }
  }

  void _drawWings(
    Canvas canvas,
    BigPhoenix bird,
    Map<String, Color> palette,
    double opacity,
  ) {
    final len = bird.wingLength.round().clamp(2, 8);
    final accent = palette['C']!;
    final light = palette['W']!;
    final tip = palette['R']!;
    for (final side in const [-1, 1]) {
      for (var k = 0; k < len; k++) {
        final x = side < 0 ? bird.x - 5 - k - 1 : bird.x + 5 + k;
        final height = (4 + k * 1.1).round();
        final top = (bird.y - height / 2 - k * 0.35).roundToDouble();
        final color = k >= len - 2 ? accent : light;
        _pixel(
          canvas,
          x.roundToDouble(),
          top,
          1,
          height.toDouble(),
          color,
          opacity: opacity,
        );
        if (k == len - 1) {
          _pixel(canvas, x.roundToDouble(), top, 1, 1, tip, opacity: opacity);
          _pixel(
            canvas,
            x.roundToDouble(),
            top + height - 1,
            1,
            1,
            tip,
            opacity: opacity,
          );
        }
      }
      // Oštećenje krila: pukotina u boji palete.
      if (bird.wingDamage > 0) {
        final crackX = side < 0 ? bird.x - 7 : bird.x + 6;
        _pixel(
          canvas,
          crackX.roundToDouble(),
          (bird.y - 2).roundToDouble(),
          1,
          4,
          GameConfig.darkRed,
          opacity: opacity,
        );
      }
    }
  }

  void _drawMothership(Canvas canvas) {
    final ms = engine.mothership;
    if (ms == null || !ms.alive) return;
    final flashing = ms.flash > 0;
    const tile = 8.0;
    for (var row = 0; row < ms.rows; row++) {
      for (var col = 0; col < ms.cols; col++) {
        if (!ms.hull[row][col]) continue;
        final x = ms.x + col * tile;
        final y = ms.y + row * tile;
        if (flashing) {
          _pixel(canvas, x, y, tile, tile, GameConfig.white);
          continue;
        }
        final base = (row + col).isEven
            ? GameConfig.steel
            : const Color(0xFF6A6A8E);
        _pixel(canvas, x, y, tile, tile, base);
        _pixel(canvas, x, y, tile, 1, GameConfig.steelLight);
        _pixel(canvas, x, y, 1, tile, GameConfig.steelLight);
        _pixel(canvas, x, y + tile - 1, tile, 1, GameConfig.steelDark);
        _pixel(canvas, x + tile - 1, y, 1, tile, GameConfig.steelDark);
        _pixel(
          canvas,
          x + 3,
          y + 3,
          2,
          2,
          (row + col) % 3 == 0 ? GameConfig.orange : GameConfig.steelDark,
        );
      }
    }

    // Pilot — pulsirajuća vatrena jezgra.
    final pilot = ms.pilotRect;
    final pulse = (math.sin(engine.time * 14) + 1) / 2;
    _pixel(
      canvas,
      pilot.left,
      pilot.top,
      pilot.width,
      pilot.height,
      GameConfig.darkRed,
    );
    _pixel(
      canvas,
      pilot.left + 1,
      pilot.top + 1,
      pilot.width - 2,
      pilot.height - 2,
      GameConfig.red,
    );
    _pixel(
      canvas,
      pilot.left + 3,
      pilot.top + 2,
      pilot.width - 6,
      pilot.height - 4,
      GameConfig.orange,
    );
    _pixel(
      canvas,
      pilot.left + 5,
      pilot.top + 2,
      pilot.width - 10,
      pilot.height - 4,
      pulse > 0.4 ? GameConfig.yellow : GameConfig.white,
    );

    // Rotirajuća zaštitna traka.
    for (final tileRing in ms.ring) {
      if (!tileRing.alive) continue;
      final rect = ms.ringTileRect(tileRing.index);
      final x = rect.left.roundToDouble();
      final y = rect.top.roundToDouble();
      if (tileRing.hitFlash > 0) {
        _pixel(canvas, x, y, rect.width, rect.height, GameConfig.white);
        continue;
      }
      _pixel(canvas, x, y, rect.width, rect.height, GameConfig.yellow);
      _pixel(
        canvas,
        x + 1,
        y + 1,
        rect.width - 2,
        rect.height - 2,
        GameConfig.cyan,
      );
      _pixel(
        canvas,
        x + 2,
        y + 2,
        rect.width - 4,
        rect.height - 4,
        GameConfig.white,
      );
    }
  }

  void _drawShots(Canvas canvas, double opacity) {
    // Igračev projektil.
    for (final shot in engine.playerShots) {
      _pixel(
        canvas,
        shot.x - 1,
        shot.y - 3,
        2,
        6,
        GameConfig.cyan,
        opacity: opacity,
      );
      _pixel(
        canvas,
        shot.x - 1,
        shot.y - 3,
        2,
        2,
        GameConfig.white,
        opacity: opacity,
      );
    }
    // Neprijateljski projektili.
    for (final shot in engine.enemyShots) {
      _pixel(
        canvas,
        shot.x - 2,
        shot.y - 2,
        4,
        4,
        GameConfig.orange,
        opacity: opacity,
      );
      _pixel(
        canvas,
        shot.x - 1,
        shot.y - 1,
        2,
        2,
        GameConfig.yellow,
        opacity: opacity,
      );
    }
  }

  void _drawPlayer(Canvas canvas, double opacity) {
    if (!engine.playerAlive) return;
    if (engine.phase == GamePhase.gameOver) return;
    if (engine.invulnerable > 0 &&
        engine.phase == GamePhase.playing &&
        (engine.time * 16).floor().isEven) {
      return; // treptanje nakon respawna
    }
    _drawSprite(
      canvas,
      _shipSprite,
      _shipPalette,
      engine.playerX,
      GameConfig.shipY,
      opacity: opacity,
    );
    _drawShield(canvas);
  }

  void _drawShield(Canvas canvas) {
    if (!engine.shieldActive) return;
    if (engine.shieldBlinking && (engine.time * 14).floor().isEven) return;
    final pulse = 1 + math.sin(engine.time * 18) * 0.04;
    final cx = engine.playerX;
    const cy = GameConfig.shipY;
    final radius = GameConfig.shieldRadius * pulse;
    final color = engine.shieldBlinking ? GameConfig.white : GameConfig.cyan;
    for (var i = 0; i <= 30; i++) {
      final angle = math.pi * 0.92 + (i / 30) * math.pi * 1.16;
      final x = (cx + math.cos(angle) * radius).roundToDouble();
      final y = (cy + math.sin(angle) * radius * 0.82).roundToDouble();
      _pixel(canvas, x - 1, y - 1, 2, 2, color, opacity: 0.9);
      if (i.isEven) {
        _pixel(canvas, x - 1, y - 1, 2, 2, GameConfig.white, opacity: 0.65);
      }
    }
    // Donje rubove štita spajamo kratkim lukom ispod broda.
    for (var i = 0; i <= 12; i++) {
      final angle = (i / 12) * math.pi;
      final x = (cx + math.cos(angle) * radius * 0.9).roundToDouble();
      final y = (cy + 3 + math.sin(angle) * 3).roundToDouble();
      _pixel(canvas, x, y, 1, 1, color, opacity: 0.55);
    }
  }

  void _drawParticles(Canvas canvas) {
    for (final p in engine.particles) {
      final alpha = (p.life / p.maxLife).clamp(0.0, 1.0);
      _pixel(
        canvas,
        p.x.roundToDouble(),
        p.y.roundToDouble(),
        p.size,
        p.size,
        p.color,
        opacity: alpha,
      );
    }
  }

  void _drawFloatingTexts(Canvas canvas) {
    for (final t in engine.floatingTexts) {
      final alpha = (t.life / 0.9).clamp(0.0, 1.0);
      drawPixelText(
        canvas,
        t.text,
        t.x.roundToDouble(),
        t.y.roundToDouble(),
        t.color,
        alignCenter: true,
        opacity: alpha,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Prijelazi i poruke
  // ---------------------------------------------------------------------------

  void _drawSpiral(Canvas canvas) {
    final p = engine.introProgress;
    if (p <= 0 || p >= 1) return;
    const cx = GameConfig.width / 2;
    const cy = 138.0;
    final fade = math.sin(math.pi * p);
    const colors = [
      GameConfig.blue,
      GameConfig.cyan,
      GameConfig.white,
      GameConfig.yellow,
    ];
    for (var i = 0; i < 56; i++) {
      final t = i / 56;
      final theta = t * math.pi * 5 + engine.time * 5.5;
      final radius = t * 108 * p;
      final x = (cx + math.cos(theta) * radius * 0.82).roundToDouble();
      final y = (cy + math.sin(theta) * radius).roundToDouble();
      if (y < GameConfig.hudHeight) continue;
      _pixel(
        canvas,
        x,
        y,
        2,
        2,
        colors[i % colors.length],
        opacity: fade * (0.35 + 0.65 * t),
      );
    }
  }

  void _drawPanel(Canvas canvas, double x, double y, double w, double h) {
    _pixel(canvas, x, y, w, h, GameConfig.black, opacity: 0.82);
    _pixel(canvas, x, y, w, 1, GameConfig.cyan, opacity: 0.7);
    _pixel(canvas, x, y + h - 1, w, 1, GameConfig.cyan, opacity: 0.7);
  }

  void _drawStageClear(Canvas canvas) {
    final elapsed = GameConfig.stageClearDuration - engine.phaseTimer;
    final alpha =
        (elapsed / 0.3).clamp(0.0, 1.0) *
        (engine.phaseTimer / 0.4).clamp(0.0, 1.0);
    if (alpha <= 0) return;
    _drawPanel(canvas, 30, 112, 164, 30);
    drawPixelText(
      canvas,
      'STAGE CLEAR',
      GameConfig.width / 2,
      118,
      GameConfig.yellow,
      scale: 2,
      alignCenter: true,
      opacity: alpha,
    );
    drawPixelText(
      canvas,
      'STAGE ${engine.stageIndex + 1} / ${GameConfig.stageCount}',
      GameConfig.width / 2,
      134,
      GameConfig.white,
      alignCenter: true,
      opacity: alpha,
    );
    _paint.color = GameConfig.black;
  }

  void _drawBonus(Canvas canvas) {
    _drawPanel(canvas, 26, 100, 172, 48);
    drawPixelText(
      canvas,
      'BONUS',
      GameConfig.width / 2,
      108,
      GameConfig.yellow,
      scale: 2,
      alignCenter: true,
    );
    drawPixelText(
      canvas,
      engine.lastBonus.toString().padLeft(6, '0'),
      GameConfig.width / 2,
      126,
      GameConfig.white,
      scale: 2,
      alignCenter: true,
    );
  }

  // ---------------------------------------------------------------------------
  // HUD (prva 3 tile reda = 24 px)
  // ---------------------------------------------------------------------------

  void _drawHud(Canvas canvas) {
    // Crna podloga preko prvih 24 px.
    _pixel(
      canvas,
      0,
      0,
      GameConfig.width,
      GameConfig.hudHeight,
      GameConfig.black,
    );
    _pixel(canvas, 0, 23, GameConfig.width, 1, GameConfig.steelDark);

    final score1 = engine.scores[0].toString().padLeft(6, '0');
    final score2 = engine.scores[1].toString().padLeft(6, '0');
    final high = engine.displayHighScore.toString().padLeft(6, '0');
    final p1Color = engine.currentPlayer == 0
        ? GameConfig.white
        : GameConfig.lightGray;
    final p2Color = engine.currentPlayer == 1
        ? GameConfig.white
        : GameConfig.lightGray;

    drawPixelText(canvas, 'SCORE 1', 2, 1, GameConfig.white);
    drawPixelText(
      canvas,
      'HI-SCORE',
      112,
      1,
      GameConfig.white,
      alignCenter: true,
    );
    drawPixelText(
      canvas,
      'SCORE 2',
      222,
      1,
      GameConfig.white,
      alignRight: true,
    );

    drawPixelText(canvas, score1, 2, 9, p1Color);
    drawPixelText(canvas, high, 112, 9, GameConfig.yellow, alignCenter: true);
    drawPixelText(canvas, score2, 222, 9, p2Color, alignRight: true);

    // Red 3: životi (mali brodovi), štit i faza/krug.
    final ships = engine.lives.clamp(0, 6);
    for (var i = 0; i < ships; i++) {
      _drawSprite(canvas, _tinyShip, _tinyShipPalette, 5.5 + i * 8.5, 20.5);
    }

    // Štit: oznaka + traka stanja.
    final shieldColor = switch (engine.shieldState) {
      ShieldState.ready => GameConfig.cyan,
      ShieldState.active => GameConfig.green,
      ShieldState.recharging => GameConfig.orange,
    };
    drawPixelText(canvas, 'SHIELD', 74, 17, shieldColor);
    const barX = 114.0;
    const barY = 18.0;
    const barW = 30.0;
    const barH = 5.0;
    _pixel(
      canvas,
      barX - 1,
      barY - 1,
      barW + 2,
      barH + 2,
      GameConfig.steelDark,
    );
    _pixel(canvas, barX, barY, barW, barH, const Color(0xFF10162A));
    var progress = engine.shieldProgress;
    if (engine.shieldState == ShieldState.recharging) {
      progress = engine.shieldProgress;
    }
    final fillW = (barW * progress).floorToDouble();
    if (fillW > 0) {
      final blinkOff =
          engine.shieldBlinking && (engine.time * 14).floor().isEven;
      _pixel(
        canvas,
        barX,
        barY,
        fillW,
        barH,
        blinkOff ? GameConfig.white : shieldColor,
      );
    }
    final stageText = 'ST${engine.stageIndex + 1} L${engine.loop}';
    drawPixelText(
      canvas,
      stageText,
      222,
      17,
      GameConfig.white,
      alignRight: true,
    );
  }

  // ---------------------------------------------------------------------------
  // CRT efekt: blage scanline linije + vinjeta
  // ---------------------------------------------------------------------------

  void _drawCrt(Canvas canvas) {
    _paint.color = GameConfig.black.withValues(alpha: 0.16);
    for (var y = 0.0; y < GameConfig.height; y += 2) {
      canvas.drawRect(Rect.fromLTWH(0, y, GameConfig.width, 1), _paint);
    }
    const rect = Rect.fromLTWH(0, 0, GameConfig.width, GameConfig.height);
    final shader = const RadialGradient(
      center: Alignment.center,
      radius: 0.95,
      colors: [Color(0x00000000), Color(0x66000000)],
      stops: [0.55, 1.0],
    ).createShader(rect);
    _paint.color = GameConfig.white;
    canvas.drawRect(rect, _paint..shader = shader);
    _paint.shader = null;
  }
}
