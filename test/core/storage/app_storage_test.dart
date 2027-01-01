import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoenix/core/settings/app_settings.dart';
import 'package:phoenix/core/storage/app_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('zadane postavke odgovaraju planu', () async {
    final storage = AppStorage();
    final defaults = await storage.loadSettings();
    expect(defaults.sound, isTrue);
    expect(defaults.music, isTrue);
    expect(defaults.volume, 0.8);
    expect(defaults.haptics, isTrue);
    expect(defaults.crtEffect, isTrue);
    expect(defaults.classicLook, isTrue);
    expect(defaults.language, AppLanguage.en);
    expect(defaults.controlsSide, AppControlsSide.left);
  });

  test('postavke se spremaju i učitavaju iz nove instance', () async {
    final storage = AppStorage();
    await storage.saveSettings(
      const AppSettings(
        sound: false,
        music: false,
        volume: 0.35,
        haptics: false,
        crtEffect: false,
        classicLook: false,
        language: AppLanguage.hr,
        controlsSide: AppControlsSide.right,
      ),
    );

    final reloaded = await AppStorage().loadSettings();
    expect(reloaded.sound, isFalse);
    expect(reloaded.music, isFalse);
    expect(reloaded.volume, closeTo(0.35, 1e-9));
    expect(reloaded.haptics, isFalse);
    expect(reloaded.crtEffect, isFalse);
    expect(reloaded.classicLook, isFalse);
    expect(reloaded.language, AppLanguage.hr);
    expect(reloaded.controlsSide, AppControlsSide.right);
  });

  test('neispravne postavke vraćaju zadane vrijednosti', () async {
    SharedPreferences.setMockInitialValues({
      AppStorage.settingsKey: 'nije-json',
    });
    expect((await AppStorage().loadSettings()).classicLook, isTrue);

    SharedPreferences.setMockInitialValues({
      AppStorage.settingsKey: jsonEncode({'volume': 9, 'language': 'xx'}),
    });
    final settings = await AppStorage().loadSettings();
    expect(settings.volume, 1.0);
    expect(settings.language, AppLanguage.en);
    expect(settings.sound, isTrue);
  });

  test('povijest čuva najviše 20 rezultata od najvećeg prema manjem', () async {
    final storage = AppStorage();
    for (var i = 1; i <= 25; i++) {
      await storage.recordScore(
        runId: i,
        score: i * 10,
        stage: 1 + (i % 5),
        loop: 1 + (i % 3),
        players: i.isEven ? 2 : 1,
        date: DateTime(2026, 1, 1, 0, i),
      );
    }

    final entries = await storage.loadScores();
    expect(entries, hasLength(AppStorage.maxScores));
    expect(entries.first.score, 250);
    expect(entries.last.score, 60);
    expect(entries.map((entry) => entry.score).toList(), [
      for (var s = 25; s > 5; s--) s * 10,
    ]);
    // Najveći (25 × 10) je neparan → 1P; najveći parni je 24 × 10 → 2P.
    expect(entries.first.players, 1);
    expect(entries.first.runId, 25);
    expect(entries[1].players, 2);
    expect(await storage.loadHighScore(players: 1), 250);
    expect(await storage.loadHighScore(players: 2), 240);
    expect(await storage.loadHighScore(players: 0), 250);
  });

  test('ponovni upis iste partije ažurira zapis bez duplikata', () async {
    final storage = AppStorage();

    await storage.recordScore(
      runId: 101,
      score: 300,
      stage: 1,
      loop: 1,
      date: DateTime(2026, 1, 1, 10),
    );
    await storage.recordScore(
      runId: 202,
      score: 500,
      stage: 2,
      loop: 1,
      date: DateTime(2026, 1, 2, 10),
    );
    await storage.recordScore(
      runId: 101,
      score: 800,
      stage: 4,
      loop: 2,
      date: DateTime(2026, 1, 3, 10),
    );
    // Isti rezultat, faza i krug ne stvaraju novi zapis.
    await storage.recordScore(runId: 101, score: 800, stage: 4, loop: 2);

    final entries = await storage.loadScores();
    expect(entries.map((entry) => entry.score).toList(), [800, 500]);
    expect(entries.first.stage, 4);
    expect(entries.first.loop, 2);
    expect(entries.first.runId, 101);
    expect(entries.first.date, DateTime(2026, 1, 1, 10));
    expect(await storage.loadHighScore(players: 1), 800);
  });

  test('nulti i negativni rezultati se ne spremaju', () async {
    final storage = AppStorage();
    await storage.recordScore(runId: 1, score: 0, stage: 1, loop: 1);
    await storage.recordScore(runId: 2, score: -50, stage: 1, loop: 1);
    expect(await storage.loadScores(), isEmpty);
    expect(await storage.loadHighScore(), 0);
  });

  test(
    'kod istog rezultata veći krug, pa faza, pa noviji datum idu naprijed',
    () async {
      final storage = AppStorage();

      await storage.recordScore(
        runId: 1,
        score: 500,
        stage: 3,
        loop: 1,
        date: DateTime(2026, 1, 5),
      );
      await storage.recordScore(
        runId: 2,
        score: 500,
        stage: 2,
        loop: 2,
        date: DateTime(2026, 1, 1),
      );
      await storage.recordScore(
        runId: 3,
        score: 500,
        stage: 5,
        loop: 1,
        date: DateTime(2026, 1, 2),
      );
      await storage.recordScore(
        runId: 4,
        score: 500,
        stage: 5,
        loop: 1,
        date: DateTime(2026, 1, 3),
      );

      final entries = await storage.loadScores();
      expect(entries.map((entry) => entry.runId).toList(), [2, 4, 3, 1]);
    },
  );

  test('stariji pojedinačni rekord migrira u povijest', () async {
    SharedPreferences.setMockInitialValues({AppStorage.highScoreKey: 1500});
    final storage = AppStorage();

    final entries = await storage.loadScores();
    expect(entries, hasLength(1));
    expect(entries.single.score, 1500);
    expect(entries.single.stage, 0);
    expect(entries.single.loop, 0);
    expect(entries.single.hasStage, isFalse);
    expect(entries.single.hasDate, isFalse);
    expect(await storage.loadHighScore(players: 1), 1500);

    await storage.recordScore(runId: 5, score: 900, stage: 2, loop: 1);
    final after = await storage.loadScores();
    expect(after.map((entry) => entry.score).toList(), [1500, 900]);
  });

  test('neispravan zapis u pohrani ne ruši povijest', () async {
    SharedPreferences.setMockInitialValues({
      AppStorage.scoresKey: 'nije-json',
      AppStorage.highScoreKey: 700,
    });
    final storage = AppStorage();
    expect((await storage.loadScores()).single.score, 700);

    await storage.recordScore(runId: 9, score: 950, stage: 3, loop: 1);
    final after = await storage.loadScores();
    expect(after.map((entry) => entry.score).toList(), [950, 700]);
  });

  test('zapis s neispravnim stavkama zadržava samo valjane', () async {
    SharedPreferences.setMockInitialValues({
      AppStorage.scoresKey: jsonEncode([
        {'score': 100, 'stage': 2, 'loop': 1, 'runId': 7, 'players': 1},
        {'score': 'krivo'},
        {'score': 0, 'stage': 3, 'loop': 1},
        {'score': 300, 'players': 2},
        null,
      ]),
    });
    final entries = await AppStorage().loadScores();
    expect(entries.map((entry) => entry.score).toList(), [300, 100]);
    expect(entries.first.stage, 0);
    expect(entries.first.players, 2);
    expect(entries.last.stage, 2);
    expect(entries.last.runId, 7);
  });

  test('clearScores briše povijest i rekorde obaju modova', () async {
    final storage = AppStorage();
    await storage.recordScore(
      runId: 1,
      score: 1200,
      stage: 2,
      loop: 1,
      players: 1,
    );
    await storage.recordScore(
      runId: 2,
      score: 2400,
      stage: 3,
      loop: 1,
      players: 2,
    );
    expect(await storage.loadHighScore(players: 1), 1200);
    expect(await storage.loadHighScore(players: 2), 2400);

    await storage.clearScores();
    expect(await storage.loadScores(), isEmpty);
    expect(await storage.loadHighScore(players: 1), 0);
    expect(await storage.loadHighScore(players: 2), 0);
  });
}
