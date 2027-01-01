import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoenix/app.dart';
import 'package:phoenix/core/settings/app_settings.dart';
import 'package:phoenix/core/settings/settings_controller.dart';
import 'package:phoenix/core/storage/app_storage.dart';
import 'package:phoenix/features/game/game_screen.dart';
import 'package:phoenix/features/history/history_screen.dart';
import 'package:phoenix/game/game_painter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<SettingsController> pumpApp(
    WidgetTester tester, {
    double width = 900,
    // Većina testova provjerava hrvatske tekstove; zadani jezik aplikacije
    // (engleski) zasebno se provjerava u testu ispod.
    AppSettings initial = const AppSettings(language: AppLanguage.hr),
  }) async {
    // Visoko platno da svi elementi (postavke, upute) budu vidljivi bez
    // skrolanja u testu.
    tester.view.physicalSize = Size(width, 1700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final storage = AppStorage();
    final controller = SettingsController(initial: initial, storage: storage);
    await tester.pumpWidget(PhoenixApp(storage: storage, settings: controller));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump();
    return controller;
  }

  Future<void> pumpRoute(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
  }

  testWidgets('početni ekran prikazuje naslov, rekorde i glavne akcije', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('PHOENIX'), findsOneWidget);
    expect(find.text('IGRAJ 1 IGRAČA'), findsOneWidget);
    expect(find.text('2 IGRAČA'), findsOneWidget);
    expect(find.text('POVIJEST REZULTATA'), findsOneWidget);
    expect(find.text('KAKO IGRATI'), findsOneWidget);
    expect(find.text('POSTAVKE'), findsOneWidget);
    expect(find.text('NAJBOLJI REZULTAT'), findsOneWidget);
    expect(find.text('000000'), findsNWidgets(3));
  });

  testWidgets('zadani jezik sučelja je engleski', (tester) async {
    final controller = await pumpApp(tester, initial: const AppSettings());

    expect(controller.language, AppLanguage.en);
    expect(find.text('START 1 PLAYER'), findsOneWidget);
    expect(find.text('START 2 PLAYERS'), findsOneWidget);
    expect(find.text('HOW TO PLAY'), findsOneWidget);
    expect(find.text('SETTINGS'), findsOneWidget);
    expect(find.text('IGRAJ 1 IGRAČA'), findsNothing);
  });

  testWidgets('povijest prikazuje rezultate od najvećeg prema manjem', (
    tester,
  ) async {
    final storage = AppStorage();
    await storage.recordScore(
      runId: 1,
      score: 320,
      stage: 2,
      loop: 1,
      players: 1,
      date: DateTime(2026, 12, 20, 18, 5),
    );
    await storage.recordScore(
      runId: 2,
      score: 1750,
      stage: 4,
      loop: 2,
      players: 2,
      date: DateTime(2026, 12, 28, 21, 30),
    );
    await storage.recordScore(
      runId: 3,
      score: 640,
      stage: 3,
      loop: 1,
      players: 1,
      date: DateTime(2026, 12, 25, 9, 15),
    );

    // Uži ekran → povijest je u jednom stupcu pa se redovi slažu po visini.
    await pumpApp(tester, width: 520);
    await tester.tap(find.text('POVIJEST REZULTATA'));
    await pumpRoute(tester);

    final history = find.byType(HistoryScreen);
    Finder inHistory(String text) =>
        find.descendant(of: history, matching: find.text(text));

    expect(inHistory('POVIJEST'), findsOneWidget);
    expect(inHistory('TOP 20 NAJBOLJIH REZULTATA'), findsOneWidget);
    expect(inHistory('001750'), findsOneWidget);
    expect(inHistory('000640'), findsOneWidget);
    expect(inHistory('000320'), findsOneWidget);
    expect(inHistory('FAZA 4/5  ·  KRUG 2'), findsOneWidget);
    expect(inHistory('FAZA 3/5  ·  KRUG 1'), findsOneWidget);
    expect(inHistory('FAZA 2/5  ·  KRUG 1'), findsOneWidget);
    expect(inHistory('2P'), findsOneWidget);
    expect(inHistory('1P'), findsNWidgets(2));
    expect(inHistory('28.12.2026.'), findsOneWidget);
    expect(inHistory('21:30'), findsOneWidget);

    final top = tester.getTopLeft(inHistory('001750')).dy;
    final middle = tester.getTopLeft(inHistory('000640')).dy;
    final low = tester.getTopLeft(inHistory('000320')).dy;
    expect(top, lessThan(middle));
    expect(middle, lessThan(low));
  });

  testWidgets('prazna povijest pokazuje poruku', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('POVIJEST REZULTATA'));
    await pumpRoute(tester);

    expect(find.text('JOŠ NEMA REZULTATA'), findsOneWidget);
  });

  testWidgets('postavke mijenjaju zvuk, vibraciju, izgled, CRT i jezik', (
    tester,
  ) async {
    final controller = await pumpApp(tester);
    await tester.tap(find.text('POSTAVKE'));
    await pumpRoute(tester);

    expect(find.text('Zvuk'), findsOneWidget);
    expect(find.text('Glazba'), findsOneWidget);
    expect(find.text('Glasnoća'), findsOneWidget);
    expect(find.text('Vibracija'), findsOneWidget);
    expect(find.text('Klasični izgled'), findsOneWidget);
    expect(find.text('CRT efekt'), findsOneWidget);
    // Broj života i pragovi nisu podesivi.
    expect(find.textContaining('života'), findsNothing);

    expect(controller.sound, isTrue);
    expect(controller.music, isTrue);
    expect(controller.haptics, isTrue);
    expect(controller.classicLook, isTrue);
    expect(controller.crtEffect, isTrue);

    // Prekidači: 0 zvuk, 1 glazba, 2 vibracija, 3 klasični izgled, 4 CRT.
    await tester.tap(find.byType(Switch).at(2));
    await tester.pump();
    expect(controller.haptics, isFalse);

    await tester.tap(find.byType(Switch).at(3));
    await tester.pump();
    expect(controller.classicLook, isFalse);
    expect(controller.sound, isTrue);

    await tester.tap(find.byType(Switch).at(4));
    await tester.pump();
    expect(controller.crtEffect, isFalse);

    await tester.tap(find.byType(Switch).at(0));
    await tester.pump();
    expect(controller.sound, isFalse);

    await tester.tap(find.byType(Switch).at(1));
    await tester.pump();
    expect(controller.music, isFalse);

    // Jezik: engleski.
    await tester.tap(find.text('English'));
    await tester.pump();
    expect(controller.language, AppLanguage.en);
    expect(find.text('SETTINGS'), findsOneWidget);
    expect(find.text('Sound'), findsOneWidget);

    // Natrag na početnu — i ona je na engleskom.
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await pumpRoute(tester);
    expect(find.text('START 1 PLAYER'), findsOneWidget);
    expect(find.text('SCORE HISTORY'), findsOneWidget);
  });

  testWidgets('brisanje rekorda traži potvrdu i briše povijest', (
    tester,
  ) async {
    final storage = AppStorage();
    await storage.recordScore(runId: 1, score: 420, stage: 2, loop: 1);
    await pumpApp(tester);
    await tester.tap(find.text('POSTAVKE'));
    await pumpRoute(tester);

    Future<void> settleDialog() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump();
    }

    await tester.tap(find.widgetWithText(TextButton, 'Obriši'));
    await settleDialog();
    expect(find.text('Obrisati rekorde?'), findsOneWidget);

    // Odustani ne briše ništa.
    await tester.tap(find.widgetWithText(TextButton, 'Odustani'));
    await settleDialog();
    expect(find.text('Obrisati rekorde?'), findsNothing);
    expect(await storage.loadScores(), hasLength(1));

    await tester.tap(find.widgetWithText(TextButton, 'Obriši'));
    await settleDialog();
    await tester.tap(find.widgetWithText(FilledButton, 'Obriši'));
    await settleDialog();
    expect(await storage.loadScores(), isEmpty);
    expect(find.text('Rekordi su obrisani.'), findsOneWidget);
  });

  testWidgets('upute za igru prikazuju sve sekcije i bodove', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('KAKO IGRATI'));
    await pumpRoute(tester);

    expect(find.text('CILJ'), findsOneWidget);
    expect(find.text('KONTROLE'), findsOneWidget);
    expect(find.text('ŠTIT I ŽIVOTI'), findsOneWidget);
    expect(find.text('NEPRIJATELJI I BODOVI'), findsOneWidget);
    expect(find.text('SAVJETI'), findsOneWidget);
    expect(find.text('200.000'), findsOneWidget);
    expect(find.text('100–9.000'), findsOneWidget);
    expect(find.textContaining('3.000 i 30.000'), findsOneWidget);
  });

  testWidgets('igra 1P: otvara se, pauza radi, restart i povratak na početnu', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('IGRAJ 1 IGRAČA'));
    await pumpRoute(tester);

    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(find.text('PALI'), findsOneWidget);
    expect(find.text('ŠTIT'), findsOneWidget);
    expect(find.text('1P'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('PAUZA'), findsOneWidget);

    await tester.tap(find.text('NASTAVI'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('PAUZA'), findsNothing);

    // Tipkovnica: P pauzira i nastavlja igru.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('PAUZA'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('PAUZA'), findsNothing);

    // Escape također pauzira.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('PAUZA'), findsOneWidget);

    // Ispočetka iz pauze.
    await tester.tap(find.text('ISPOCETKA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('PAUZA'), findsNothing);
    expect(find.byType(GameScreen), findsOneWidget);

    // Pauza pa povratak na početnu.
    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('POČETNA'));
    await pumpRoute(tester);

    expect(find.byType(GameScreen), findsNothing);
    expect(find.text('PHOENIX'), findsOneWidget);
  });

  testWidgets('igra 2P: prikazuje igrača 1 i kontrolnu traku', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('2 IGRAČA'));
    await pumpRoute(tester);

    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.text('IGRAČ 1'), findsOneWidget);
    expect(find.text('PALI'), findsOneWidget);
    expect(find.text('ŠTIT'), findsOneWidget);

    // Tipkovnica: strelice pomiču brod, Space pali, X aktivira štit.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
    expect(find.byType(GameScreen), findsOneWidget);
  });

  testWidgets('PALI i ŠTIT su zadano zbijeni na lijevoj strani', (
    tester,
  ) async {
    await pumpApp(tester, width: 900);

    await tester.tap(find.text('IGRAJ 1 IGRAČA'));
    await pumpRoute(tester);

    final fire = tester.getCenter(find.text('PALI'));
    final shield = tester.getCenter(find.text('ŠTIT'));

    // Dovoljno blizu da ih isti palac dosegne bez premještanja ruke.
    expect((fire.dx - shield.dx).abs(), lessThan(110));
    // Oba na lijevoj strani.
    expect(fire.dx, lessThan(450));
    expect(shield.dx, lessThan(fire.dx));
  });

  testWidgets('postavka raspored gumba prebacuje PALI i ŠTIT desno', (
    tester,
  ) async {
    final controller = await pumpApp(tester, width: 900);

    await tester.tap(find.text('POSTAVKE'));
    await pumpRoute(tester);

    expect(find.text('Raspored gumba'), findsOneWidget);
    expect(controller.controlsSide, AppControlsSide.left);

    await tester.tap(find.text('Desno'));
    await tester.pump();
    expect(controller.controlsSide, AppControlsSide.right);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await pumpRoute(tester);
    await tester.tap(find.text('IGRAJ 1 IGRAČA'));
    await pumpRoute(tester);

    final fire = tester.getCenter(find.text('PALI'));
    final shield = tester.getCenter(find.text('ŠTIT'));

    expect((fire.dx - shield.dx).abs(), lessThan(110));
    expect(shield.dx, greaterThan(450));
    expect(fire.dx, greaterThan(shield.dx));
  });

  testWidgets('držanje gumba PALI i povlačenje prstom ne ruši igru', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('IGRAJ 1 IGRAČA'));
    await pumpRoute(tester);

    final fire = tester.getCenter(find.text('PALI'));
    final shield = tester.getCenter(find.text('ŠTIT'));
    final first = await tester.startGesture(fire);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 150));
    await first.up();

    // Štit se aktivira dodirom.
    final second = await tester.startGesture(shield);
    await tester.pump(const Duration(milliseconds: 80));
    await second.up();
    await tester.pump(const Duration(milliseconds: 80));

    // Povlačenje trećim prstom po platnu pomiče brod.
    final canvas = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is GamePainter,
    );
    expect(canvas, findsOneWidget);
    final rect = tester.getRect(canvas);
    final drag = await tester.startGesture(rect.center);
    await drag.moveBy(const Offset(60, 0));
    await tester.pump(const Duration(milliseconds: 100));
    await drag.up();
    await tester.pump(const Duration(milliseconds: 80));

    expect(find.byType(GameScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
