import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoenix/game/game_config.dart';
import 'package:phoenix/game/stage_patterns.dart';

void main() {
  test('formacije faza 1 i 2 imaju 16 phoenixa unutar igrališta', () {
    for (final stage in [0, 1]) {
      final slots = StagePatterns.formationSlots(stage);
      expect(slots, hasLength(GameConfig.birdsPerFormation));
      for (final slot in slots) {
        expect(slot.dx, inInclusiveRange(4, GameConfig.width - 4));
        expect(slot.dy, greaterThan(GameConfig.hudHeight + 8));
        expect(slot.dy, lessThan(GameConfig.shipY - 100));
      }
      // Formacija je simetrična oko sredine ekrana.
      const center = GameConfig.width / 2;
      final sumX = slots.fold<double>(0, (sum, slot) => sum + slot.dx);
      expect(sumX / slots.length, closeTo(center, 1e-9));
    }
  });

  test(
    'faza 1 je trokut (1, 3, 5, 7), a faza 2 dijamant (1, 2, 3, 4, 3, 2, 1)',
    () {
      List<int> rowCounts(List<dynamic> slots) {
        final byY = <double, int>{};
        for (final slot in slots) {
          final y = (slot.dy as double).toStringAsFixed(3);
          final key = double.parse(y);
          byY[key] = (byY[key] ?? 0) + 1;
        }
        final ys = byY.keys.toList()..sort();
        return [for (final y in ys) byY[y]!];
      }

      expect(rowCounts(StagePatterns.formationSlots(0)), [1, 3, 5, 7]);
      expect(rowCounts(StagePatterns.formationSlots(1)), [1, 2, 3, 4, 3, 2, 1]);
    },
  );

  test('jaja se pojavljuju ravnomjerno po širini', () {
    final xs = [
      for (var i = 0; i < GameConfig.eggsPerWave; i++)
        StagePatterns.eggBaseX(i),
    ];
    expect(xs, hasLength(GameConfig.eggsPerWave));
    expect(xs.first, greaterThan(16));
    expect(xs.last, lessThan(GameConfig.width - 16));
    for (var i = 1; i < xs.length; i++) {
      expect(xs[i], greaterThan(xs[i - 1]));
    }
  });

  test(
    'matični brod ima 16×10 tileova, simetričan trup i pilota u sredini',
    () {
      expect(StagePatterns.mothershipLayout, hasLength(10));
      for (final row in StagePatterns.mothershipLayout) {
        expect(row.length, 16);
      }
      expect(StagePatterns.mothershipLayout[5][7], 'P');
      expect(StagePatterns.mothershipLayout[5][8], 'P');

      final ms = StagePatterns.createMothership(x: 48, y: 62);
      expect(ms.cols, GameConfig.mothershipCols);
      expect(ms.rows, GameConfig.mothershipRows);
      expect(ms.width, 128);
      expect(ms.height, 80);
      expect(ms.ring, hasLength(GameConfig.ringTileCount));

      // Pilot je točno u sredini trupa.
      expect(ms.pilotCenter.dx, closeTo(48 + 64, 1e-9));
      expect(ms.pilotCenter.dy, closeTo(62 + 44, 1e-9));
      expect(ms.pilotRect.width, 16);
      expect(ms.pilotRect.height, 8);

      // Svaki redak je zrcalno simetričan; uglovi su prazni, sredina puna.
      for (var r = 0; r < StagePatterns.mothershipLayout.length; r++) {
        final row = StagePatterns.mothershipLayout[r];
        expect(row, row.split('').reversed.join());
        final isFull = r >= 3 && r <= 7;
        expect(row[0], isFull ? '#' : '.', reason: 'redak $r');
        expect(row[15], isFull ? '#' : '.', reason: 'redak $r');
      }
      expect(StagePatterns.mothershipLayout[0].substring(0, 4), '....');
      expect(StagePatterns.mothershipLayout[3], '################');

      expect(ms.hullTilesRemaining, greaterThan(100));
      expect(ms.hull[0][4], isTrue);
      expect(ms.hull[0][0], isFalse);
      expect(ms.hull[5][7], isFalse);

      // Tileovi i traka vraćaju ispravne pravokutnike.
      final tile = ms.tileRect(4, 0);
      expect(tile, const Rect.fromLTWH(48 + 32, 62, 8, 8));
      final ringTile = ms.ringTileRect(0);
      expect(ringTile.width, GameConfig.ringTileSize);
      expect(ringTile.center.dx, closeTo(112 + GameConfig.ringRadius, 1e-9));
      expect(ringTile.center.dy, closeTo(106, 1e-9));

      ms.ringAngle = 1.0;
      const step = 2 * math.pi / GameConfig.ringTileCount;
      final second = ms.ringTileRect(1).center;
      expect(
        second.dx,
        closeTo(112 + GameConfig.ringRadius * math.cos(1.0 + step), 1e-9),
      );
      expect(
        second.dy,
        closeTo(106 + GameConfig.ringRadius * math.sin(1.0 + step), 1e-9),
      );
    },
  );
}
