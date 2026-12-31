import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../settings/app_settings.dart';
import 'score_entry.dart';

/// Pohrana postavki, najboljeg rezultata (1P i 2P) i top 20 povijesti.
class AppStorage {
  AppStorage({SharedPreferences? preferences}) {
    _preferences = preferences;
  }

  static const String settingsKey = 'phoenix.settings.v1';
  static const String highScore1pKey = 'phoenix.highScore1p.v1';
  static const String highScore2pKey = 'phoenix.highScore2p.v1';
  static const String highScoreKey = 'phoenix.highScore.v1';
  static const String scoresKey = 'phoenix.scores.v1';

  /// Koliko najboljih rezultata čuvamo u povijesti.
  static const int maxScores = 20;

  SharedPreferences? _preferences;

  /// Serijalizira dodavanje rezultata da se zapisi ne bi pregazili.
  Future<void> _scoreQueue = Future<void>.value();

  Future<SharedPreferences> get _prefs async =>
      _preferences ??= await SharedPreferences.getInstance();

  static String _highScoreKeyFor(int players) =>
      players == 2 ? highScore2pKey : highScore1pKey;

  Future<AppSettings> loadSettings() async {
    try {
      final raw = (await _prefs).getString(settingsKey);
      if (raw == null) return const AppSettings();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppSettings.fromJson(decoded);
      }
    } on Object {
      return const AppSettings();
    }
    return const AppSettings();
  }

  Future<void> saveSettings(AppSettings settings) async {
    try {
      await (await _prefs).setString(
        settingsKey,
        jsonEncode(settings.toJson()),
      );
    } on Object {
      // Pohrana nije kritična — postavke ostaju u memoriji do kraja sesije.
    }
  }

  /// Najbolji rezultat za [players] igrača (1 ili 2).
  ///
  /// Za [players] = 0 vraća najveći rezultat bez obzira na mod.
  Future<int> loadHighScore({int players = 1}) async {
    try {
      final prefs = await _prefs;
      if (players == 0) {
        return math.max(
          await loadHighScore(players: 1),
          await loadHighScore(players: 2),
        );
      }
      final key = _highScoreKeyFor(players);
      var stored = prefs.getInt(key) ?? 0;
      if (players == 1) {
        // Migracija sa starijeg zajedničkog ključa.
        stored = math.max(stored, prefs.getInt(highScoreKey) ?? 0);
      }
      final entries = await loadScores();
      var fromHistory = 0;
      for (final entry in entries) {
        if (entry.players == players && entry.score > fromHistory) {
          fromHistory = entry.score;
        }
      }
      return math.max(stored, fromHistory);
    } on Object {
      return 0;
    }
  }

  /// Vraća najboljih [maxScores] rezultata, sortirano od najvećeg.
  Future<List<ScoreEntry>> loadScores() async {
    await _scoreQueue.catchError((Object _) {});
    try {
      return await _readScores();
    } on Object {
      return const [];
    }
  }

  /// Upisuje rezultat partije [runId] u povijest, zadržava samo top
  /// [maxScores] i vraća novu listu. Ponovni upis iste partije ažurira
  /// postojeći zapis umjesto da stvori duplikat.
  Future<List<ScoreEntry>> recordScore({
    required int runId,
    required int score,
    required int stage,
    required int loop,
    int players = 1,
    DateTime? date,
  }) {
    final result = _scoreQueue.then(
      (_) => _recordScoreNow(
        runId: runId,
        score: score,
        stage: stage,
        loop: loop,
        players: players,
        date: date ?? DateTime.now(),
      ),
    );
    _scoreQueue = result.then<void>((_) {}, onError: (Object _) {});
    return result.catchError((Object _) => const <ScoreEntry>[]);
  }

  Future<List<ScoreEntry>> _recordScoreNow({
    required int runId,
    required int score,
    required int stage,
    required int loop,
    required int players,
    required DateTime date,
  }) async {
    if (score <= 0) return _readScores();
    final normalisedPlayers = players >= 2 ? 2 : 1;
    final entries = [...await _readScores()];
    final existingIndex = runId == 0
        ? -1
        : entries.indexWhere((entry) => entry.runId == runId);
    if (existingIndex >= 0) {
      final existing = entries[existingIndex];
      if (existing.score == score &&
          existing.stage == stage &&
          existing.loop == loop &&
          existing.players == normalisedPlayers) {
        return entries;
      }
      entries[existingIndex] = ScoreEntry(
        score: score,
        stage: stage,
        loop: loop,
        date: existing.date,
        runId: runId,
        players: normalisedPlayers,
      );
    } else {
      entries.add(
        ScoreEntry(
          score: score,
          stage: stage,
          loop: loop,
          date: date,
          runId: runId,
          players: normalisedPlayers,
        ),
      );
    }
    entries.sort(_compareScores);
    final top = entries.take(maxScores).toList(growable: false);
    final prefs = await _prefs;
    await prefs.setString(
      scoresKey,
      jsonEncode([for (final entry in top) entry.toJson()]),
    );
    final key = _highScoreKeyFor(normalisedPlayers);
    final storedHigh = prefs.getInt(key) ?? 0;
    if (score > storedHigh) {
      await prefs.setInt(key, score);
    }
    return top;
  }

  Future<List<ScoreEntry>> _readScores() async {
    final prefs = await _prefs;
    final raw = prefs.getString(scoresKey);
    if (raw != null) {
      Object? decoded;
      try {
        decoded = jsonDecode(raw);
      } on FormatException {
        decoded = null;
      }
      if (decoded is List) {
        final entries = <ScoreEntry>[];
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            final entry = ScoreEntry.tryParse(item);
            if (entry != null) entries.add(entry);
          }
        }
        entries.sort(_compareScores);
        return entries.take(maxScores).toList(growable: false);
      }
    }
    // Migracija: starije verzije čuvale su samo jedan najbolji rezultat.
    final legacy = prefs.getInt(highScoreKey) ?? 0;
    if (legacy > 0) {
      return [
        ScoreEntry(score: legacy, date: DateTime.fromMillisecondsSinceEpoch(0)),
      ];
    }
    return const [];
  }

  /// Briše povijest rezultata i sve rekorde.
  Future<void> clearScores() async {
    await _scoreQueue.catchError((Object _) {});
    try {
      final prefs = await _prefs;
      await prefs.remove(scoresKey);
      await prefs.remove(highScoreKey);
      await prefs.remove(highScore1pKey);
      await prefs.remove(highScore2pKey);
    } on Object {
      // Ako brisanje ne uspije, sučelje i dalje radi.
    }
  }

  /// Veći rezultat ide naprijed; kod istog rezultata veći krug, pa veća faza,
  /// pa noviji datum.
  static int _compareScores(ScoreEntry a, ScoreEntry b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final byLoop = b.loop.compareTo(a.loop);
    if (byLoop != 0) return byLoop;
    final byStage = b.stage.compareTo(a.stage);
    if (byStage != 0) return byStage;
    return b.date.compareTo(a.date);
  }
}
