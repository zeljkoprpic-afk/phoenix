import 'package:flutter/material.dart';

import '../../core/audio/audio_service.dart';
import '../../core/audio/sound_effect.dart';
import '../../core/i18n/strings.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/storage/app_storage.dart';
import '../../core/storage/score_entry.dart';
import '../../core/theme/app_theme.dart';
import '../../game/game_config.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/starfield_background.dart';

/// Povijest rezultata — najviše 20 najboljih, poredanih od najvećeg.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.storage,
    required this.settings,
  });

  final AppStorage storage;
  final SettingsController settings;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final Future<List<ScoreEntry>> _scores = widget.storage.loadScores();

  @override
  void initState() {
    super.initState();
    widget.settings.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    widget.settings.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  void _close() {
    AudioService.instance.play(SoundEffect.uiClick);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.settings.strings;
    return Scaffold(
      body: StarfieldBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                children: [
                  _Header(
                    title: strings.historyTitle,
                    subtitle: strings.historySubtitle,
                    tooltip: strings.back,
                    onBack: _close,
                  ),
                  Expanded(
                    child: FutureBuilder<List<ScoreEntry>>(
                      future: _scores,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.cyan,
                            ),
                          );
                        }
                        final scores = snapshot.data ?? const <ScoreEntry>[];
                        if (scores.isEmpty) {
                          return _EmptyHistory(strings: strings);
                        }
                        return LayoutBuilder(
                          builder: (context, constraints) {
                            final columns = constraints.maxWidth >= 820 ? 2 : 1;
                            return GridView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    crossAxisSpacing: 14,
                                    mainAxisSpacing: 10,
                                    mainAxisExtent: 78,
                                  ),
                              itemCount: scores.length,
                              itemBuilder: (context, index) => _ScoreRow(
                                rank: index + 1,
                                entry: scores[index],
                                strings: strings,
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.subtitle,
    required this.tooltip,
    required this.onBack,
  });

  final String title;
  final String subtitle;
  final String tooltip;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: tooltip,
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Orbitron',
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.4,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Rajdhani',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    required this.rank,
    required this.entry,
    required this.strings,
  });

  final int rank;
  final ScoreEntry entry;
  final Strings strings;

  Color get _accent => switch (rank) {
    1 => AppColors.amber,
    2 => const Color(0xFFCBD5E1),
    3 => const Color(0xFFFB923C),
    _ => AppColors.cyan,
  };

  String get _stageLabel {
    if (!entry.hasStage) return strings.legacyRecord;
    final loop = entry.loop > 0 ? entry.loop : 1;
    return '${strings.stageLabel} ${entry.stage}/${GameConfig.stageCount}'
        '  ·  ${strings.loopLabel} $loop';
  }

  String get _dateLabel {
    if (!entry.hasDate) return '—';
    final d = entry.date;
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day.$month.${d.year}.';
  }

  String get _timeLabel {
    if (!entry.hasDate) return '';
    final d = entry.date;
    final hour = d.hour.toString().padLeft(2, '0');
    final minute = d.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accent;
    final isTopThree = rank <= 3;
    final modeColor = entry.players == 2 ? AppColors.pink : AppColors.cyan;
    final modeLabel = entry.players == 2 ? strings.mode2p : strings.mode1p;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accent.withValues(alpha: isTopThree ? 0.45 : 0.14),
        ),
        boxShadow: isTopThree
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.10),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isTopThree ? 0.16 : 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: accent.withValues(alpha: isTopThree ? 0.55 : 0.2),
              ),
            ),
            child: Text(
              '$rank',
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: isTopThree ? accent : AppColors.muted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.score.toString().padLeft(6, '0'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Orbitron',
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.6,
                          color: isTopThree ? Colors.white : AppColors.text,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          shadows: isTopThree
                              ? [Shadow(color: accent, blurRadius: 14)]
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: modeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: modeColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        modeLabel,
                        style: TextStyle(
                          fontFamily: 'Orbitron',
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: modeColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _stageLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Rajdhani',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.4,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _dateLabel,
                style: const TextStyle(
                  fontFamily: 'Rajdhani',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
              if (_timeLabel.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  _timeLabel,
                  style: TextStyle(
                    fontFamily: 'Rajdhani',
                    fontSize: 12,
                    letterSpacing: 1,
                    color: AppColors.muted.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({required this.strings});

  final Strings strings;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: GlassCard(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.cyan.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.cyan.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Icon(
                    Icons.history_rounded,
                    color: AppColors.cyan,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  strings.noScoresTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Orbitron',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  strings.noScoresText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
