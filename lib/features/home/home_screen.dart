import 'package:flutter/material.dart';

import '../../core/app_info.dart';
import '../../core/i18n/strings.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/storage/app_storage.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/neon_button.dart';
import '../../widgets/starfield_background.dart';
import '../game/game_screen.dart';
import '../history/history_screen.dart';
import '../how_to_play/how_to_play_screen.dart';
import '../settings/settings_screen.dart';

/// Početni izbornik: naslov, rekordi (1P i 2P) i ulaz u igru i ostale ekrane.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.storage, required this.settings});

  final AppStorage storage;
  final SettingsController settings;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _highScore1p = 0;
  int _highScore2p = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    widget.settings.addListener(_onSettingsChanged);
    _loadHighScores();
  }

  @override
  void dispose() {
    widget.settings.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadHighScores() async {
    final one = await widget.storage.loadHighScore(players: 1);
    final two = await widget.storage.loadHighScore(players: 2);
    if (!mounted) return;
    setState(() {
      _highScore1p = one;
      _highScore2p = two;
      _loading = false;
    });
  }

  Future<void> _openGame(int players) async {
    final highScore = players == 2 ? _highScore2p : _highScore1p;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          storage: widget.storage,
          settings: widget.settings,
          highScore: highScore,
          players: players,
        ),
      ),
    );
    if (!mounted) return;
    await _loadHighScores();
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          controller: widget.settings,
          storage: widget.storage,
        ),
      ),
    );
  }

  void _openHistory() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            HistoryScreen(storage: widget.storage, settings: widget.settings),
      ),
    );
  }

  void _openHowTo() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HowToPlayScreen(settings: widget.settings),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.settings.strings;
    return Scaffold(
      body: StarfieldBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildBrand(strings),
                    const SizedBox(height: 20),
                    _buildMenu(strings),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrand(Strings strings) {
    final best = _highScore1p > _highScore2p ? _highScore1p : _highScore2p;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _Logo(),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white,
                AppColors.amber,
                AppColors.pink,
                AppColors.violet,
              ],
            ).createShader(bounds),
            child: const Text(
              'PHOENIX',
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 52,
                fontWeight: FontWeight.w900,
                letterSpacing: 6,
                color: Colors.white,
                shadows: [
                  Shadow(color: AppColors.amber, blurRadius: 26),
                  Shadow(color: AppColors.pink, blurRadius: 48),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          strings.tagline,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Rajdhani',
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 3.4,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 14),
        GlassCard(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.emoji_events_rounded,
                    color: AppColors.amber,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      strings.highScoreLabel,
                      style: const TextStyle(
                        fontFamily: 'Rajdhani',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  Text(
                    _loading ? '------' : best.toString().padLeft(6, '0'),
                    style: const TextStyle(
                      fontFamily: 'Orbitron',
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                      color: AppColors.amber,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _HighScoreTile(
                      label: '${strings.mode1p} · ${strings.player1}',
                      value: _loading
                          ? '------'
                          : _highScore1p.toString().padLeft(6, '0'),
                      accent: AppColors.cyan,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 34,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    color: AppColors.surfaceHigh,
                  ),
                  Expanded(
                    child: _HighScoreTile(
                      label: '${strings.mode2p} · ${strings.player2}',
                      value: _loading
                          ? '------'
                          : _highScore2p.toString().padLeft(6, '0'),
                      accent: AppColors.pink,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMenu(Strings strings) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        NeonButton(
          label: strings.start1p,
          icon: Icons.play_arrow_rounded,
          onPressed: () => _openGame(1),
          expand: true,
        ),
        const SizedBox(height: 10),
        NeonButton(
          label: strings.start2p,
          icon: Icons.people_alt_rounded,
          onPressed: () => _openGame(2),
          accent: AppColors.pink,
          expand: true,
        ),
        const SizedBox(height: 18),
        NeonButton(
          label: strings.history,
          icon: Icons.leaderboard_rounded,
          onPressed: _openHistory,
          filled: false,
          accent: AppColors.amber,
          expand: true,
        ),
        const SizedBox(height: 10),
        NeonButton(
          label: strings.howTo,
          icon: Icons.help_outline_rounded,
          onPressed: _openHowTo,
          filled: false,
          accent: AppColors.violet,
          expand: true,
        ),
        const SizedBox(height: 10),
        NeonButton(
          label: strings.settings,
          icon: Icons.tune_rounded,
          onPressed: _openSettings,
          filled: false,
          expand: true,
        ),
        const SizedBox(height: 22),
        Text(
          strings.homeHint,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Rajdhani',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 2.6,
            color: AppColors.muted.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'v${AppInfo.version}',
          style: TextStyle(
            fontFamily: 'Rajdhani',
            fontSize: 12,
            letterSpacing: 1.5,
            color: AppColors.muted.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}

class _HighScoreTile extends StatelessWidget {
  const _HighScoreTile({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Rajdhani',
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
            color: accent.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Orbitron',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: AppColors.text,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 92,
      height: 92,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A1A0C), Color(0xFF1B1233)],
        ),
        border: Border.all(
          color: AppColors.amber.withValues(alpha: 0.45),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.amber.withValues(alpha: 0.16),
            blurRadius: 34,
            spreadRadius: 4,
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Image.asset(
        'assets/icon/icon_foreground.png',
        errorBuilder: (_, _, _) => const Icon(
          Icons.local_fire_department_rounded,
          color: AppColors.amber,
          size: 44,
        ),
      ),
    );
  }
}
