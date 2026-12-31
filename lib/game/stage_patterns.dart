import 'dart:ui' show Offset;

import 'game_config.dart';
import 'game_models.dart';

/// Formacije, raspored jaja i tileovi matičnog broda.
class StagePatterns {
  const StagePatterns._();

  /// Pozicije 16 malih phoenixa za fazu [stageIndex] (0 = faza 1, 1 = faza 2).
  ///
  /// Faza 1: trokutasta formacija (redovi 1, 3, 5, 7).
  /// Faza 2: dijamantna formacija (redovi 1, 2, 3, 4, 3, 2, 1).
  static List<Offset> formationSlots(int stageIndex) {
    if (stageIndex == 1) {
      return _buildFormation(
        const [1, 2, 3, 4, 3, 2, 1],
        topY: 34,
        spacingX: 17,
        spacingY: 12,
      );
    }
    return _buildFormation(
      const [1, 3, 5, 7],
      topY: 42,
      spacingX: 18,
      spacingY: 13,
    );
  }

  static List<Offset> _buildFormation(
    List<int> rowCounts, {
    required double topY,
    required double spacingX,
    required double spacingY,
  }) {
    final slots = <Offset>[];
    const centerX = GameConfig.width / 2;
    for (var row = 0; row < rowCounts.length; row++) {
      final count = rowCounts[row];
      final y = topY + row * spacingY;
      for (var col = 0; col < count; col++) {
        final x = centerX + (col - (count - 1) / 2) * spacingX;
        slots.add(Offset(x, y));
      }
    }
    return slots;
  }

  /// Osnovna X pozicija jajeta [index] (0–7) u valu.
  static double eggBaseX(int index) => 28 + index * 24.0;

  /// Raspored tileova matičnog broda (16 × 10 tileova).
  ///
  /// `#` = uništivi oklop trupa, `P` = pilot (2 × 1 tile), `.` = praznina.
  static const List<String> mothershipLayout = [
    '....########....',
    '..############..',
    '.##############.',
    '################',
    '################',
    '#######PP#######',
    '################',
    '################',
    '.##############.',
    '..############..',
  ];

  /// Stvara matični brod s gornjim lijevim kutom u ([x], [y]).
  static Mothership createMothership({required double x, required double y}) {
    final rows = mothershipLayout.length;
    final cols = mothershipLayout.first.length;
    final hull = <List<bool>>[
      for (var r = 0; r < rows; r++)
        [for (var c = 0; c < cols; c++) mothershipLayout[r][c] == '#'],
    ];
    var minCol = cols;
    var maxCol = -1;
    var minRow = rows;
    var maxRow = -1;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (mothershipLayout[r][c] == 'P') {
          if (c < minCol) minCol = c;
          if (c > maxCol) maxCol = c;
          if (r < minRow) minRow = r;
          if (r > maxRow) maxRow = r;
        }
      }
    }
    const tile = GameConfig.tileSize;
    return Mothership(
      x: x,
      y: y,
      hull: hull,
      pilotLeft: minCol * tile.toDouble(),
      pilotTop: minRow * tile.toDouble(),
      pilotWidth: (maxCol - minCol + 1) * tile.toDouble(),
      pilotHeight: (maxRow - minRow + 1) * tile.toDouble(),
      cols: cols,
      rows: rows,
    );
  }
}
