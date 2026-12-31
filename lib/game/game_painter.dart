import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import 'classic_painter.dart';
import 'game_config.dart';
import 'game_engine.dart';
import 'neon_painter.dart';

/// Crta cijelu scenu u logičkim koordinatama 224×256 i skalira je na
/// raspoloživu površinu uz očuvanje omjera stranica.
///
/// Ovisno o postavci [GameEngine.classicLook] bira klasični (arkadni, 1980.)
/// ili neonski renderer.
class GamePainter extends CustomPainter {
  GamePainter(this.engine) : super(repaint: engine);

  final GameEngine engine;
  late final ClassicScenePainter _classic = ClassicScenePainter(engine);
  late final NeonScenePainter _neon = NeonScenePainter(engine);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final scale = math.min(
      size.width / GameConfig.width,
      size.height / GameConfig.height,
    );
    final offsetX = (size.width - GameConfig.width * scale) / 2;
    final offsetY = (size.height - GameConfig.height * scale) / 2;
    canvas.save();
    canvas.translate(offsetX, offsetY);
    canvas.scale(scale);
    canvas.clipRect(
      const Rect.fromLTWH(0, 0, GameConfig.width, GameConfig.height),
    );
    if (engine.classicLook) {
      _classic.paint(canvas);
    } else {
      _neon.paint(canvas);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) =>
      oldDelegate.engine != engine;
}
