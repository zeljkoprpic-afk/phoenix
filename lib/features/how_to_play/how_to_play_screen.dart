import 'package:flutter/material.dart';

import '../../core/audio/audio_service.dart';
import '../../core/audio/sound_effect.dart';
import '../../core/i18n/strings.dart';
import '../../core/settings/app_settings.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/starfield_background.dart';

/// Upute za igru — cilj, kontrole, štit i životi, neprijatelji i bodovi, savjeti.
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key, required this.settings});

  final SettingsController settings;

  void _close(BuildContext context) {
    AudioService.instance.play(SoundEffect.uiClick);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StarfieldBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: AnimatedBuilder(
                animation: settings,
                builder: (context, _) {
                  final strings = settings.strings;
                  final cards = _buildCards(strings);
                  return Column(
                    children: [
                      _Header(
                        title: strings.howToTitle,
                        subtitle: strings.howToSubtitle,
                        tooltip: strings.back,
                        onBack: () => _close(context),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final wide = constraints.maxWidth >= 780;
                            if (wide) {
                              return SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  4,
                                  24,
                                  28,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        children: [
                                          cards[0],
                                          const SizedBox(height: 14),
                                          cards[1],
                                          const SizedBox(height: 14),
                                          cards[2],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        children: [
                                          cards[3],
                                          const SizedBox(height: 14),
                                          cards[4],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }
                            return SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                              child: Column(
                                children: [
                                  for (var i = 0; i < cards.length; i++) ...[
                                    cards[i],
                                    if (i < cards.length - 1)
                                      const SizedBox(height: 14),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCards(Strings strings) {
    final hr = strings.language == AppLanguage.hr;
    final pilotRange = hr ? '100–9.000' : '100–9,000';
    return [
      _InfoCard(
        icon: Icons.flag_rounded,
        accent: AppColors.cyan,
        title: strings.goalTitle,
        children: [
          _Paragraph(strings.goalText1),
          _Paragraph(strings.goalText2),
        ],
      ),
      _InfoCard(
        icon: Icons.gamepad_rounded,
        accent: AppColors.violet,
        title: strings.controlsTitle,
        children: [
          _Bullet(strings.controlTouch),
          _Bullet(strings.controlButtons),
          _Bullet(strings.controlKeyboard),
          _Bullet(strings.controlMouse),
        ],
      ),
      _InfoCard(
        icon: Icons.shield_rounded,
        accent: AppColors.green,
        title: strings.shieldTitle,
        children: [
          _Bullet(strings.shieldBullet1),
          _Bullet(strings.shieldBullet2),
          _Bullet(strings.shieldBullet3),
        ],
      ),
      _InfoCard(
        icon: Icons.stars_rounded,
        accent: AppColors.amber,
        title: strings.scoreTitle,
        children: [
          _ScoreLine(
            label: strings.scoreFormation,
            points: '20',
            color: AppColors.skyBlue,
          ),
          _ScoreLine(
            label: strings.scoreDiving,
            points: '40',
            color: AppColors.cyan,
          ),
          _ScoreLine(
            label: strings.scoreReturning,
            points: '200',
            color: AppColors.violet,
          ),
          _ScoreLine(
            label: strings.scoreEgg,
            points: '50',
            color: AppColors.pink,
          ),
          _ScoreLine(
            label: strings.scoreBigFolded,
            points: '100',
            color: AppColors.amber,
          ),
          _ScoreLine(
            label: strings.scoreBigOpen,
            points: '100–800',
            color: AppColors.orange,
          ),
          _ScoreLine(
            label: strings.scoreWing,
            points: '20',
            color: AppColors.red,
          ),
          _ScoreLine(
            label: strings.scorePilot,
            points: pilotRange,
            color: AppColors.green,
          ),
          _ScoreLine(
            label: strings.scoreCombo,
            points: strings.scoreComboValue,
            color: AppColors.cyan,
          ),
          _ScoreLine(
            label: strings.scoreTrio,
            points: strings.scoreTrioValue,
            color: AppColors.yellow,
          ),
        ],
      ),
      _InfoCard(
        icon: Icons.lightbulb_rounded,
        accent: AppColors.pink,
        title: strings.tipsTitle,
        children: [
          _Bullet(strings.tip1),
          _Bullet(strings.tip2),
          _Bullet(strings.tip3),
          _Bullet(strings.tip4),
        ],
      ),
    ];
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
                  textAlign: TextAlign.center,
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

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      accent: accent,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: accent.withValues(alpha: 0.35)),
                ),
                child: Icon(icon, color: accent, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Orbitron',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _Paragraph extends StatelessWidget {
  const _Paragraph(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          height: 1.4,
          color: AppColors.muted,
        ),
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 7, right: 10),
            child: Icon(Icons.circle, size: 5, color: AppColors.cyan),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                height: 1.38,
                color: AppColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreLine extends StatelessWidget {
  const _ScoreLine({
    required this.label,
    required this.points,
    required this.color,
  });

  final String label;
  final String points;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 8),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            points,
            style: TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
