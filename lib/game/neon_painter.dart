import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'game_config.dart';
import 'game_engine.dart';
import 'game_models.dart';
import 'pixel_font.dart';

/// Neonski renderer: isti engine i logika, drugačiji vizualni sloj —
/// tamni gradijenti, neon glow (cyan/magenta/jantar), čestice i moderni HUD.
class NeonScenePainter {
  NeonScenePainter(this.engine);

  final GameEngine engine;
  final Paint _paint = Paint()..style = PaintingStyle.fill;

  static const Color _bgTop = Color(0xFF070A18);
  static const Color _bgBottom = Color(0xFF04060D);
  static const Color _cyan = Color(0xFF22D3EE);
  static const Color _violet = Color(0xFFA78BFA);
  static const Color _pink = Color(0xFFF472B6);
  static const Color _amber = Color(0xFFFBBF24);
  static const Color _red = Color(0xFFFB7185);
  static const Color _green = Color(0xFF4ADE80);
  static const Color _white = Color(0xFFFFFFFF);

  void paint(Canvas canvas) {
    _drawBackground(canvas);
    _drawStars(canvas);

    final shake = engine.shake;
    canvas.save();
    if (shake > 0) {
      canvas.translate(
        math.sin(engine.time * 97) * shake * 2.5,
        math.cos(engine.time * 83) * shake * 2.0,
      );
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

    if (engine.flash > 0) {
      _paint
        ..style = PaintingStyle.fill
        ..color = _white.withValues(
          alpha: (engine.flash * 0.45).clamp(0.0, 0.45),
        );
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, GameConfig.width, GameConfig.height),
        _paint,
      );
    }

    _drawHud(canvas);
    _drawVignette(canvas);
  }

  // ---------------------------------------------------------------------------
  // Pomoćni neon crtači (slojeviti glow bez skupih filtera)
  // ---------------------------------------------------------------------------

  Color _alpha(Color c, double a) =>
      c.withValues(alpha: (c.a * a).clamp(0.0, 1.0));

  void _glowLine(
    Canvas canvas,
    Offset a,
    Offset b,
    Color color,
    double width, {
    double opacity = 1,
  }) {
    if (opacity <= 0) return;
    final passes = [(width * 3.4, 0.12), (width * 2.0, 0.26), (width, 0.95)];
    for (final pass in passes) {
      _paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = pass.$1
        ..strokeCap = StrokeCap.round
        ..color = _alpha(color, opacity * pass.$2);
      canvas.drawLine(a, b, _paint);
    }
  }

  void _glowPath(
    Canvas canvas,
    Path path,
    Color color,
    double width, {
    double opacity = 1,
    bool fill = false,
  }) {
    if (opacity <= 0) return;
    if (fill) {
      _paint
        ..style = PaintingStyle.fill
        ..shader = null
        ..color = _alpha(color, opacity * 0.85);
      canvas.drawPath(path, _paint);
      return;
    }
    final passes = [(width * 3.2, 0.14), (width * 1.8, 0.3), (width, 0.95)];
    for (final pass in passes) {
      _paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = pass.$1
        ..strokeJoin = StrokeJoin.round
        ..color = _alpha(color, opacity * pass.$2);
      canvas.drawPath(path, _paint);
    }
  }

  void _glowCircle(
    Canvas canvas,
    Offset center,
    double radius,
    Color color, {
    double opacity = 1,
    bool fill = false,
    double width = 1,
  }) {
    if (opacity <= 0) return;
    if (fill) {
      _paint
        ..style = PaintingStyle.fill
        ..color = _alpha(color, opacity * 0.16);
      canvas.drawCircle(center, radius * 2.0, _paint);
      _paint.color = _alpha(color, opacity * 0.9);
      canvas.drawCircle(center, radius, _paint);
      return;
    }
    _paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 3
      ..color = _alpha(color, opacity * 0.15);
    canvas.drawCircle(center, radius, _paint);
    _paint
      ..strokeWidth = width
      ..color = _alpha(color, opacity * 0.95);
    canvas.drawCircle(center, radius, _paint);
  }

  void _glowRect(
    Canvas canvas,
    Rect rect,
    Color color, {
    double opacity = 1,
    bool fill = false,
    double width = 1,
  }) {
    if (opacity <= 0) return;
    if (fill) {
      _paint
        ..style = PaintingStyle.fill
        ..color = _alpha(color, opacity * 0.85);
      canvas.drawRect(rect, _paint);
      return;
    }
    _paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 3
      ..color = _alpha(color, opacity * 0.13);
    canvas.drawRect(rect, _paint);
    _paint
      ..strokeWidth = width
      ..color = _alpha(color, opacity * 0.95);
    canvas.drawRect(rect, _paint);
  }

  void _glowText(
    Canvas canvas,
    String text,
    double x,
    double y,
    Color color, {
    int scale = 1,
    bool alignCenter = false,
    bool alignRight = false,
    double opacity = 1,
  }) {
    if (opacity <= 0) return;
    // Meki obrub iz nekoliko pomaknutih kopija.
    for (final offset in const [
      Offset(-1, 0),
      Offset(1, 0),
      Offset(0, -1),
      Offset(0, 1),
    ]) {
      drawPixelText(
        canvas,
        text,
        x + offset.dx,
        y + offset.dy,
        color,
        scale: scale,
        alignCenter: alignCenter,
        alignRight: alignRight,
        opacity: opacity * 0.3,
      );
    }
    drawPixelText(
      canvas,
      text,
      x,
      y,
      color,
      scale: scale,
      alignCenter: alignCenter,
      alignRight: alignRight,
      opacity: opacity,
    );
  }

  // ---------------------------------------------------------------------------
  // Pozadina i zvijezde
  // ---------------------------------------------------------------------------

  void _drawBackground(Canvas canvas) {
    const rect = Rect.fromLTWH(0, 0, GameConfig.width, GameConfig.height);
    _paint
      ..style = PaintingStyle.fill
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_bgTop, Color(0xFF0A1024), _bgBottom],
      ).createShader(rect);
    canvas.drawRect(rect, _paint);
    _paint.shader = null;

    final t = engine.time;
    _blob(
      canvas,
      Offset(46 + math.sin(t * 0.25) * 10, 78 + math.cos(t * 0.2) * 8),
      86,
      _pink,
      0.07,
    );
    _blob(
      canvas,
      Offset(184 + math.cos(t * 0.22) * 10, 168 + math.sin(t * 0.17) * 10),
      92,
      _cyan,
      0.06,
    );
    _blob(
      canvas,
      Offset(112 + math.sin(t * 0.15) * 12, 128),
      96,
      _violet,
      0.045,
    );
  }

  void _blob(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double alpha,
  ) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    _paint
      ..style = PaintingStyle.fill
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: alpha),
          color.withValues(alpha: 0),
        ],
      ).createShader(rect);
    canvas.drawCircle(center, radius, _paint);
    _paint.shader = null;
  }

  void _drawStars(Canvas canvas) {
    for (final star in engine.stars) {
      if (star.y < GameConfig.hudHeight) continue;
      final color = switch (star.layer) {
        0 => _violet,
        1 => _white,
        _ => _cyan,
      };
      final alpha = 0.35 + star.layer * 0.22;
      final pulse = 0.75 + 0.25 * math.sin(engine.time * 2 + star.x);
      final c = Offset(star.x, star.y);
      _paint
        ..style = PaintingStyle.fill
        ..color = _alpha(color, alpha * 0.22 * pulse);
      canvas.drawCircle(c, star.size + 1.6, _paint);
      _paint.color = _alpha(color, alpha * pulse);
      canvas.drawCircle(c, star.size * 0.7, _paint);
    }
  }

  // ---------------------------------------------------------------------------
  // Entiteti
  // ---------------------------------------------------------------------------

  void _drawEnemies(Canvas canvas, double opacity) {
    for (final enemy in engine.enemies) {
      final color = engine.stageIndex == 1
          ? _pink
          : (enemy.isAttacker ? _amber : _cyan);
      final wing = enemy.state == EnemyState.formation
          ? 4.5
          : 4.5 + ((engine.time * 10 + enemy.id).floor().isEven ? 1.5 : -1.0);
      final x = enemy.x;
      final y = enemy.y;
      // Tijelo u obliku ptice: dvostruki luk + središte.
      final path = Path()
        ..moveTo(x - wing * 1.9, y - 1.5)
        ..quadraticBezierTo(x - wing * 0.6, y - 4.2, x, y - 1)
        ..quadraticBezierTo(x + wing * 0.6, y - 4.2, x + wing * 1.9, y - 1.5);
      _glowPath(canvas, path, color, 1.0, opacity: opacity);
      final body = Path()
        ..moveTo(x, y - 3.2)
        ..lineTo(x + 2, y + 1.6)
        ..lineTo(x, y + 3.4)
        ..lineTo(x - 2, y + 1.6)
        ..close();
      _glowPath(canvas, body, _white, 0.8, opacity: opacity * 0.9, fill: true);
      _glowCircle(
        canvas,
        Offset(x, y),
        1.1,
        color,
        opacity: opacity,
        fill: true,
      );
    }
  }

  void _drawEggs(Canvas canvas, double opacity) {
    for (final egg in engine.eggs) {
      final color = egg.color == EggColor.blue ? _cyan : _pink;
      final blink = egg.hatchTimer < 1.5 && (engine.time * 12).floor().isEven;
      final a = opacity * (blink ? 0.45 : 1.0);
      final rect = Rect.fromCenter(
        center: Offset(egg.x, egg.y),
        width: 7,
        height: 10,
      );
      _paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..color = _alpha(color, a * 0.16);
      canvas.drawOval(rect.inflate(1.4), _paint);
      _paint
        ..strokeWidth = 1.1
        ..color = _alpha(color, a);
      canvas.drawOval(rect, _paint);
      _paint
        ..style = PaintingStyle.fill
        ..color = _alpha(_white, a * 0.75);
      canvas.drawCircle(Offset(egg.x - 1.2, egg.y - 2), 1.0, _paint);
    }
  }

  void _drawBigPhoenixes(Canvas canvas, double opacity) {
    for (final bird in engine.bigPhoenixes) {
      final color = bird.variant == EggColor.blue ? _cyan : _pink;
      final x = bird.x;
      final y = bird.y;
      if (bird.wingsOpen) {
        final len = bird.wingLength;
        for (final side in const [-1.0, 1.0]) {
          final wing = Path()
            ..moveTo(x + side * 5, y - 2)
            ..quadraticBezierTo(
              x + side * (5 + len * 0.7),
              y - 8 - len * 0.35,
              x + side * (5 + len),
              y - 4,
            )
            ..quadraticBezierTo(
              x + side * (5 + len * 0.7),
              y + 3,
              x + side * 5,
              y + 3,
            );
          _glowPath(canvas, wing, color, 1.1, opacity: opacity);
          // Oštećenje krila: kraći sjaj i pukotina.
          if (bird.wingDamage > 0) {
            final crackStart = Offset(x + side * (5 + len - 1), y - 5);
            final crackEnd = Offset(
              x + side * (5 + len - 2.0),
              y + 2 + bird.wingDamage * 0.2,
            );
            _glowLine(
              canvas,
              crackStart,
              crackEnd,
              _red,
              0.7,
              opacity: opacity * 0.85,
            );
          }
        }
      }
      final body = Path()
        ..moveTo(x, y - 7)
        ..lineTo(x + 5, y - 1)
        ..lineTo(x + 3, y + 6)
        ..lineTo(x - 3, y + 6)
        ..lineTo(x - 5, y - 1)
        ..close();
      _glowPath(canvas, body, color, 1.1, opacity: opacity);
      _glowCircle(
        canvas,
        Offset(x, y),
        1.8,
        _white,
        opacity: opacity,
        fill: true,
      );
    }
  }

  void _drawMothership(Canvas canvas) {
    final ms = engine.mothership;
    if (ms == null || !ms.alive) return;
    const tile = 8.0;
    final flashing = ms.flash > 0;
    for (var row = 0; row < ms.rows; row++) {
      for (var col = 0; col < ms.cols; col++) {
        if (!ms.hull[row][col]) continue;
        final rect = Rect.fromLTWH(
          ms.x + col * tile + 0.8,
          ms.y + row * tile + 0.8,
          tile - 1.6,
          tile - 1.6,
        );
        final color = flashing
            ? _white
            : ((row + col) % 4 == 0
                  ? _violet
                  : ((row + col).isEven ? _cyan : _pink));
        _glowRect(canvas, rect, color, opacity: 0.5, width: 0.8);
        _paint
          ..style = PaintingStyle.fill
          ..color = _alpha(color, 0.12);
        canvas.drawRect(rect, _paint);
      }
    }

    // Pilot: pulsirajuća meta.
    final pilot = ms.pilotRect;
    final c = pilot.center;
    final pulse = 0.5 + 0.5 * math.sin(engine.time * 12);
    _glowCircle(
      canvas,
      c,
      pilot.width * (0.55 + pulse * 0.15),
      _red,
      opacity: 0.8 + pulse * 0.2,
    );
    _glowCircle(canvas, c, 3.2, _amber, fill: true, opacity: 0.9);
    _glowCircle(canvas, c, 1.5, _white, fill: true);

    // Rotirajuća zaštitna traka.
    for (final tileRing in ms.ring) {
      if (!tileRing.alive) continue;
      final center = ms.ringTileCenter(tileRing.index);
      final rect = Rect.fromCenter(center: center, width: 6.4, height: 6.4);
      final color = tileRing.hitFlash > 0 ? _white : _amber;
      _glowRect(canvas, rect, color);
      _glowCircle(canvas, center, 1.2, _cyan, opacity: 0.9, fill: true);
    }
  }

  void _drawShots(Canvas canvas, double opacity) {
    for (final shot in engine.playerShots) {
      _glowLine(
        canvas,
        Offset(shot.x, shot.y + 4),
        Offset(shot.x, shot.y - 4),
        _cyan,
        1.8,
        opacity: opacity,
      );
      _glowLine(
        canvas,
        Offset(shot.x, shot.y - 4),
        Offset(shot.x, shot.y - 1),
        _white,
        1.0,
        opacity: opacity,
      );
    }
    for (final shot in engine.enemyShots) {
      final c = Offset(shot.x, shot.y);
      final diamond = Path()
        ..moveTo(c.dx, c.dy - 3)
        ..lineTo(c.dx + 2.4, c.dy)
        ..lineTo(c.dx, c.dy + 3)
        ..lineTo(c.dx - 2.4, c.dy)
        ..close();
      _glowPath(canvas, diamond, _amber, 1.0, opacity: opacity);
      _glowCircle(canvas, c, 1.1, _white, opacity: opacity, fill: true);
    }
  }

  void _drawPlayer(Canvas canvas, double opacity) {
    if (!engine.playerAlive) return;
    if (engine.phase == GamePhase.gameOver) return;
    if (engine.invulnerable > 0 &&
        engine.phase == GamePhase.playing &&
        (engine.time * 16).floor().isEven) {
      return;
    }
    final x = engine.playerX;
    const y = GameConfig.shipY;
    // Plamen motora.
    final flicker = 2.5 + math.sin(engine.time * 30) * 1.4;
    _glowLine(
      canvas,
      Offset(x - 2.5, y + 4),
      Offset(x - 2.5, y + 4 + flicker),
      _amber,
      1.2,
      opacity: opacity * 0.9,
    );
    _glowLine(
      canvas,
      Offset(x + 2.5, y + 4),
      Offset(x + 2.5, y + 4 + flicker),
      _amber,
      1.2,
      opacity: opacity * 0.9,
    );
    // Trup: šiljasti lovac.
    final ship = Path()
      ..moveTo(x, y - 8)
      ..lineTo(x + 3, y - 1)
      ..lineTo(x + 8, y + 4)
      ..lineTo(x + 3, y + 3)
      ..lineTo(x + 2, y + 5)
      ..lineTo(x - 2, y + 5)
      ..lineTo(x - 3, y + 3)
      ..lineTo(x - 8, y + 4)
      ..lineTo(x - 3, y - 1)
      ..close();
    _glowPath(canvas, ship, _cyan, 1.1, opacity: opacity);
    _glowLine(
      canvas,
      Offset(x, y - 5),
      Offset(x, y + 2),
      _white,
      1.0,
      opacity: opacity * 0.85,
    );
    _glowCircle(
      canvas,
      Offset(x, y - 1),
      1.2,
      _pink,
      opacity: opacity,
      fill: true,
    );

    if (engine.shieldActive) {
      if (!(engine.shieldBlinking && (engine.time * 14).floor().isEven)) {
        final pulse = 1 + math.sin(engine.time * 16) * 0.05;
        final color = engine.shieldBlinking ? _white : _cyan;
        _glowCircle(
          canvas,
          Offset(x, y - 1),
          GameConfig.shieldRadius * pulse * 0.9,
          color,
          opacity: 0.9,
          width: 1.2,
        );
        _glowCircle(
          canvas,
          Offset(x, y - 1),
          GameConfig.shieldRadius * pulse * 0.72,
          _violet,
          opacity: 0.45,
          width: 0.7,
        );
      }
    }
  }

  void _drawParticles(Canvas canvas) {
    for (final p in engine.particles) {
      final alpha = (p.life / p.maxLife).clamp(0.0, 1.0);
      final c = Offset(p.x, p.y);
      _paint
        ..style = PaintingStyle.fill
        ..color = _alpha(p.color, alpha * 0.22);
      canvas.drawCircle(c, p.size * 2.1, _paint);
      _paint.color = _alpha(p.color, alpha);
      canvas.drawCircle(c, p.size * 0.75, _paint);
    }
  }

  void _drawFloatingTexts(Canvas canvas) {
    for (final t in engine.floatingTexts) {
      final alpha = (t.life / 0.9).clamp(0.0, 1.0);
      _glowText(
        canvas,
        t.text,
        t.x,
        t.y,
        t.color,
        alignCenter: true,
        opacity: alpha,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Prijelazi
  // ---------------------------------------------------------------------------

  void _drawSpiral(Canvas canvas) {
    final p = engine.introProgress;
    if (p <= 0 || p >= 1) return;
    const cx = GameConfig.width / 2;
    const cy = 138.0;
    final fade = math.sin(math.pi * p);
    const colors = [_cyan, _violet, _pink, _white];
    for (var i = 0; i < 44; i++) {
      final t = i / 44;
      final theta = t * math.pi * 4.5 + engine.time * 5.2;
      final radius = t * 104 * p;
      final c = Offset(
        cx + math.cos(theta) * radius * 0.82,
        cy + math.sin(theta) * radius,
      );
      if (c.dy < GameConfig.hudHeight) continue;
      _glowCircle(
        canvas,
        c,
        1.0 + t * 0.8,
        colors[i % colors.length],
        opacity: fade * (0.4 + 0.6 * t),
        fill: true,
      );
    }
  }

  void _drawPanel(Canvas canvas, Rect rect) {
    _paint
      ..style = PaintingStyle.fill
      ..color = const Color(0xFF05070F).withValues(alpha: 0.88);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(6)),
      _paint,
    );
    _glowRect(canvas, rect, _cyan, opacity: 0.7, width: 0.8);
  }

  void _drawStageClear(Canvas canvas) {
    final elapsed = GameConfig.stageClearDuration - engine.phaseTimer;
    final alpha =
        (elapsed / 0.3).clamp(0.0, 1.0) *
        (engine.phaseTimer / 0.4).clamp(0.0, 1.0);
    if (alpha <= 0) return;
    _drawPanel(canvas, const Rect.fromLTWH(26, 106, 172, 42));
    _glowText(
      canvas,
      'STAGE CLEAR',
      GameConfig.width / 2,
      113,
      _cyan,
      scale: 2,
      alignCenter: true,
      opacity: alpha,
    );
    _glowText(
      canvas,
      'STAGE ${engine.stageIndex + 1} / ${GameConfig.stageCount}',
      GameConfig.width / 2,
      133,
      _amber,
      alignCenter: true,
      opacity: alpha,
    );
  }

  void _drawBonus(Canvas canvas) {
    _drawPanel(canvas, const Rect.fromLTWH(22, 98, 180, 54));
    _glowText(
      canvas,
      'BONUS',
      GameConfig.width / 2,
      106,
      _amber,
      scale: 2,
      alignCenter: true,
    );
    _glowText(
      canvas,
      engine.lastBonus.toString().padLeft(6, '0'),
      GameConfig.width / 2,
      125,
      _white,
      scale: 2,
      alignCenter: true,
    );
  }

  // ---------------------------------------------------------------------------
  // HUD
  // ---------------------------------------------------------------------------

  void _drawHud(Canvas canvas) {
    _paint
      ..style = PaintingStyle.fill
      ..color = const Color(0xFF05070F).withValues(alpha: 0.9);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, GameConfig.width, GameConfig.hudHeight),
      _paint,
    );
    _glowLine(
      canvas,
      const Offset(0, 23.5),
      const Offset(GameConfig.width, 23.5),
      _cyan,
      0.7,
      opacity: 0.55,
    );

    final score1 = engine.scores[0].toString().padLeft(6, '0');
    final score2 = engine.scores[1].toString().padLeft(6, '0');
    final high = engine.displayHighScore.toString().padLeft(6, '0');
    final p1Color = engine.currentPlayer == 0 ? _cyan : const Color(0xFF5B7A99);
    final p2Color = engine.currentPlayer == 1 ? _pink : const Color(0xFF5B7A99);

    _glowText(canvas, 'SCORE 1', 2, 1, _cyan, opacity: 0.85);
    _glowText(
      canvas,
      'HI-SCORE',
      112,
      1,
      _violet,
      alignCenter: true,
      opacity: 0.9,
    );
    _glowText(
      canvas,
      'SCORE 2',
      222,
      1,
      _pink,
      alignRight: true,
      opacity: 0.85,
    );

    _glowText(canvas, score1, 2, 9, p1Color);
    _glowText(canvas, high, 112, 9, _amber, alignCenter: true);
    _glowText(canvas, score2, 222, 9, p2Color, alignRight: true);

    // Životi: mali neonski trokutići.
    final ships = engine.lives.clamp(0, 6);
    for (var i = 0; i < ships; i++) {
      final x = 5.5 + i * 8.5;
      const y = 20.8;
      final path = Path()
        ..moveTo(x, y - 3.2)
        ..lineTo(x + 2.6, y + 2.2)
        ..lineTo(x - 2.6, y + 2.2)
        ..close();
      _glowPath(canvas, path, _cyan, 0.8, opacity: 0.95);
    }

    final shieldColor = switch (engine.shieldState) {
      ShieldState.ready => _cyan,
      ShieldState.active => _green,
      ShieldState.recharging => _amber,
    };
    _glowText(canvas, 'SHIELD', 74, 17, shieldColor, opacity: 0.9);
    const barRect = Rect.fromLTWH(114, 18, 30, 5);
    _glowRect(
      canvas,
      barRect,
      const Color(0xFF1E2A45),
      opacity: 0.9,
      width: 0.8,
    );
    final progress = engine.shieldProgress;
    final fillW = 28 * progress;
    if (fillW > 0.5) {
      final blinkOff =
          engine.shieldBlinking && (engine.time * 14).floor().isEven;
      _paint
        ..style = PaintingStyle.fill
        ..color = _alpha(blinkOff ? _white : shieldColor, 0.92);
      canvas.drawRect(Rect.fromLTWH(115, 19, fillW, 3), _paint);
    }
    _glowText(
      canvas,
      'ST${engine.stageIndex + 1} L${engine.loop}',
      222,
      17,
      _white,
      alignRight: true,
      opacity: 0.9,
    );
  }

  void _drawVignette(Canvas canvas) {
    const rect = Rect.fromLTWH(0, 0, GameConfig.width, GameConfig.height);
    final shader = const RadialGradient(
      center: Alignment.center,
      radius: 1.0,
      colors: [Color(0x00000000), Color(0x99000000)],
      stops: [0.58, 1.0],
    ).createShader(rect);
    _paint
      ..style = PaintingStyle.fill
      ..shader = shader;
    canvas.drawRect(rect, _paint);
    _paint.shader = null;
  }
}
