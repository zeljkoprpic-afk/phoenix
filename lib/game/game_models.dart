import 'dart:math' as math;
import 'dart:ui' show Color, Offset, Rect;

import 'game_config.dart';

/// Stanja igre (state machine u [GameEngine]).
enum GamePhase {
  attract,
  intro,
  playing,
  playerDying,
  stageClear,
  mothershipExploding,
  mothershipBonus,
  gameOver,
  paused,
}

/// Stanje malog phoenixa.
enum EnemyState { formation, attacking, returning }

/// Stanje štita igrača.
enum ShieldState { ready, active, recharging }

/// Boja jajeta / varijanta velikog phoenixa.
enum EggColor { blue, pink }

class Star {
  Star({
    required this.x,
    required this.y,
    required this.speed,
    required this.layer,
    required this.size,
  });

  double x;
  double y;
  final double speed;
  final int layer;
  final double size;
}

class Particle {
  Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.maxLife,
    required this.color,
    required this.size,
  });

  double x;
  double y;
  double vx;
  double vy;
  double life;
  final double maxLife;
  final Color color;
  final double size;
}

class FloatingText {
  FloatingText({
    required this.x,
    required this.y,
    required this.text,
    required this.color,
    this.life = 0.9,
  });

  double x;
  double y;
  final String text;
  final Color color;
  double life;
}

class PlayerShot {
  PlayerShot({required this.x, required this.y, required this.id});

  double x;
  double y;
  final int id;

  Rect get rect => Rect.fromCenter(
    center: Offset(x, y),
    width: GameConfig.shotWidth,
    height: GameConfig.shotHeight,
  );
}

class EnemyShot {
  EnemyShot({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
  });

  double x;
  double y;
  final double vx;
  final double vy;

  Rect get rect => Rect.fromCenter(center: Offset(x, y), width: 4, height: 4);
}

/// Mali phoenix — član formacije ili napadač koji ponire.
class Enemy {
  Enemy({
    required this.id,
    required this.state,
    required this.x,
    required this.y,
    required this.slotX,
    required this.slotY,
    this.isAttacker = false,
  });

  final int id;
  EnemyState state;
  double x;
  double y;

  /// Pozicija u formaciji (krajnja točka vraćanja).
  final double slotX;
  final double slotY;

  /// Napadač u fazi matičnog broda (nema mjesto u formaciji).
  final bool isAttacker;

  // Kubna Bezierova krivulja poniranja.
  double startX = 0;
  double startY = 0;
  double c1x = 0;
  double c1y = 0;
  double c2x = 0;
  double c2y = 0;
  double endX = 0;
  double endY = 0;

  double diveT = 0;
  double diveDuration = 2.2;
  double returnT = 0;
  double returnDuration = 1.7;
  bool hasFired = false;
  double shotTimer = 0.55;
  int side = 1;

  bool get inFormation => state == EnemyState.formation && !isAttacker;
  bool get isAlive => true;

  Offset get position => Offset(x, y);

  Rect get hitbox =>
      Rect.fromCenter(center: Offset(x, y), width: 11, height: 8);

  /// Bodovi ovisno o stanju u trenutku pogotka.
  int get baseScore => switch (state) {
    EnemyState.formation => GameConfig.scoreFormationBird,
    EnemyState.attacking => GameConfig.scoreDivingBird,
    EnemyState.returning => GameConfig.scoreReturningBird,
  };

  static Offset cubicPoint(
    Offset p0,
    Offset p1,
    Offset p2,
    Offset p3,
    double t,
  ) {
    final u = 1 - t;
    final uu = u * u;
    final tt = t * t;
    return Offset(
      uu * u * p0.dx + 3 * uu * t * p1.dx + 3 * u * tt * p2.dx + tt * t * p3.dx,
      uu * u * p0.dy + 3 * uu * t * p1.dy + 3 * u * tt * p2.dy + tt * t * p3.dy,
    );
  }

  void positionOnDive() {
    final p = cubicPoint(
      Offset(startX, startY),
      Offset(c1x, c1y),
      Offset(c2x, c2y),
      Offset(endX, endY),
      diveT,
    );
    x = p.dx;
    y = p.dy;
  }

  void positionOnReturn() {
    final p = cubicPoint(
      Offset(endX, endY),
      Offset(endX, endY - 40),
      Offset(slotX, slotY + 30),
      Offset(slotX, slotY),
      returnT,
    );
    x = p.dx;
    y = p.dy;
  }
}

/// Jaje koje se njiše lijevo-desno dok se spušta; ako preživi, izliježe se
/// u velikog phoenixa.
class Egg {
  Egg({
    required this.id,
    required this.baseX,
    required this.x,
    required this.y,
    required this.color,
    required this.hatchTimer,
    required this.swayAmp,
    required this.swaySpeed,
    required this.swayPhase,
    required this.fallSpeed,
    required this.stopY,
  });

  final int id;
  final double baseX;
  double x;
  double y;
  final EggColor color;

  /// Preostalo vrijeme do izlijeganja (sekunde).
  double hatchTimer;
  final double swayAmp;
  final double swaySpeed;
  final double swayPhase;
  final double fallSpeed;
  final double stopY;
  double age = 0;

  Rect get hitbox =>
      Rect.fromCenter(center: Offset(x, y), width: 8, height: 10);
}

/// Veliki phoenix — izliježe se iz jajeta, ima tijelo i oštećiva krila.
class BigPhoenix {
  BigPhoenix({
    required this.id,
    required this.x,
    required this.y,
    required this.baseX,
    required this.baseY,
    required this.variant,
  });

  final int id;
  double x;
  double y;
  final double baseX;
  final double baseY;
  final EggColor variant;

  bool wingsOpen = true;

  /// Oštećenje krila 0–7 (svaki pogodak krila +1, regenerira se nakon 4 s).
  int wingDamage = 0;
  double wingRegenTimer = 0;
  double age = 0;
  double shootTimer = GameConfig.bigPhoenixShootInterval;

  double get scoreValue {
    if (!wingsOpen) return GameConfig.scoreBigPhoenixFolded.toDouble();
    final raw =
        GameConfig.scoreBigPhoenixOpenBase +
        wingDamage * GameConfig.scoreBigPhoenixOpenPerDamage;
    return math.min(raw, GameConfig.scoreBigPhoenixOpenMax).toDouble();
  }

  Rect get bodyRect =>
      Rect.fromCenter(center: Offset(x, y), width: 10, height: 12);

  Rect get hitbox => Rect.fromCenter(
    center: Offset(x, y),
    width: wingsOpen ? 24 : 14,
    height: wingsOpen ? 14 : 12,
  );

  /// Vidljiva duljina krila (piksela) — smanjuje se s oštećenjem.
  double get wingLength => math.max(2.0, 8.0 - wingDamage);

  Rect? get leftWingRect => _wingRect(-1);
  Rect? get rightWingRect => _wingRect(1);

  Rect? _wingRect(int side) {
    if (!wingsOpen) return null;
    final len = wingLength;
    if (side < 0) {
      return Rect.fromLTWH(x - 5 - len, y - 6, len, 12);
    }
    return Rect.fromLTWH(x + 5, y - 6, len, 12);
  }
}

class RingTile {
  RingTile({required this.index});

  final int index;
  bool alive = true;
  double hitFlash = 0;
}

/// Matični brod (faza 5): trup od uništivih tileova + rotirajuća zaštitna
/// traka oko pilota.
class Mothership {
  Mothership({
    required this.x,
    required this.y,
    required this.hull,
    required this.pilotLeft,
    required this.pilotTop,
    required this.pilotWidth,
    required this.pilotHeight,
    required this.cols,
    required this.rows,
  }) : ring = [
         for (var i = 0; i < GameConfig.ringTileCount; i++) RingTile(index: i),
       ];

  double x;
  double y;

  /// `hull[row][col]` — true ako je tile trupa još prisutan.
  final List<List<bool>> hull;
  final double pilotLeft;
  final double pilotTop;
  final double pilotWidth;
  final double pilotHeight;
  final int cols;
  final int rows;

  final List<RingTile> ring;
  double ringAngle = 0;
  double flash = 0;
  bool alive = true;

  double get width => cols * GameConfig.tileSize.toDouble();
  double get height => rows * GameConfig.tileSize.toDouble();

  Offset get pilotCenter =>
      Offset(x + pilotLeft + pilotWidth / 2, y + pilotTop + pilotHeight / 2);

  Rect get pilotRect =>
      Rect.fromLTWH(x + pilotLeft, y + pilotTop, pilotWidth, pilotHeight);

  Rect tileRect(int col, int row) => Rect.fromLTWH(
    x + col * GameConfig.tileSize,
    y + row * GameConfig.tileSize,
    GameConfig.tileSize.toDouble(),
    GameConfig.tileSize.toDouble(),
  );

  Offset ringTileCenter(int index) {
    final angle = ringAngle + index * (2 * math.pi / GameConfig.ringTileCount);
    final c = pilotCenter;
    return Offset(
      c.dx + math.cos(angle) * GameConfig.ringRadius,
      c.dy + math.sin(angle) * GameConfig.ringRadius,
    );
  }

  Rect ringTileRect(int index) => Rect.fromCenter(
    center: ringTileCenter(index),
    width: GameConfig.ringTileSize,
    height: GameConfig.ringTileSize,
  );

  int get hullTilesRemaining {
    var count = 0;
    for (final row in hull) {
      for (final present in row) {
        if (present) count++;
      }
    }
    return count;
  }
}
