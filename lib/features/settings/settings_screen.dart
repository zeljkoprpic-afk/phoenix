import 'package:flutter/material.dart';

import '../../core/app_info.dart';
import '../../core/audio/audio_service.dart';
import '../../core/audio/sound_effect.dart';
import '../../core/i18n/strings.dart';
import '../../core/settings/app_settings.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/storage/app_storage.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/starfield_background.dart';

/// Postavke: zvuk, glazba, vibracija, izgled (klasični/neonski + CRT), jezik,
/// upute za upravljanje, brisanje rekorda i podaci o igri.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.storage,
  });

  final SettingsController controller;
  final AppStorage storage;

  Future<void> _confirmReset(BuildContext context, Strings strings) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          strings.resetConfirmTitle,
          style: const TextStyle(
            fontFamily: 'Orbitron',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
        content: Text(
          strings.resetConfirmText,
          style: const TextStyle(fontSize: 15, color: AppColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.red,
              foregroundColor: AppColors.background,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await storage.clearScores();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(strings.resetDone)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StarfieldBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: AnimatedBuilder(
                animation: controller,
                builder: (context, _) {
                  final strings = controller.strings;
                  return Column(
                    children: [
                      _Header(
                        title: strings.settingsTitle,
                        tooltip: strings.back,
                        onBack: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                          children: [
                            _SectionLabel(strings.sectionGame),
                            GlassCard(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                children: [
                                  _ToggleRow(
                                    icon: Icons.volume_up_rounded,
                                    title: strings.sound,
                                    subtitle: strings.soundSub,
                                    value: controller.sound,
                                    onChanged: (value) {
                                      controller.setSound(value);
                                      if (value) {
                                        AudioService.instance.play(
                                          SoundEffect.uiClick,
                                        );
                                      }
                                    },
                                  ),
                                  const _Divider(),
                                  _ToggleRow(
                                    icon: Icons.music_note_rounded,
                                    title: strings.music,
                                    subtitle: strings.musicSub,
                                    value: controller.music,
                                    onChanged: (value) {
                                      controller.setMusic(value);
                                      if (value) {
                                        AudioService.instance.play(
                                          SoundEffect.uiClick,
                                        );
                                      }
                                    },
                                  ),
                                  const _Divider(),
                                  _VolumeRow(
                                    title: strings.volume,
                                    subtitle: strings.volumeSub,
                                    value: controller.volume,
                                    onChanged: controller.setVolume,
                                  ),
                                  const _Divider(),
                                  _ToggleRow(
                                    icon: Icons.vibration_rounded,
                                    title: strings.haptics,
                                    subtitle: strings.hapticsSub,
                                    value: controller.haptics,
                                    onChanged: controller.setHaptics,
                                  ),
                                  const _Divider(),
                                  _ToggleRow(
                                    icon: Icons.videogame_asset_rounded,
                                    title: strings.classicLook,
                                    subtitle: strings.classicLookSub,
                                    value: controller.classicLook,
                                    onChanged: controller.setClassicLook,
                                  ),
                                  const _Divider(),
                                  _ToggleRow(
                                    icon: Icons.tv_rounded,
                                    title: strings.crtEffect,
                                    subtitle: strings.crtEffectSub,
                                    value: controller.crtEffect,
                                    onChanged: (value) {
                                      controller.setCrtEffect(value);
                                      if (value) {
                                        AudioService.instance.play(
                                          SoundEffect.uiClick,
                                        );
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            _SectionLabel(strings.sectionLanguage),
                            GlassCard(
                              child: SegmentedButton<AppLanguage>(
                                segments: [
                                  ButtonSegment<AppLanguage>(
                                    value: AppLanguage.hr,
                                    label: Text(strings.languageHr),
                                    icon: const Text('HR'),
                                  ),
                                  ButtonSegment<AppLanguage>(
                                    value: AppLanguage.en,
                                    label: Text(strings.languageEn),
                                    icon: const Text('EN'),
                                  ),
                                ],
                                selected: {controller.language},
                                showSelectedIcon: false,
                                onSelectionChanged: (selection) {
                                  if (selection.isEmpty) return;
                                  controller.setLanguage(selection.first);
                                  AudioService.instance.play(
                                    SoundEffect.uiClick,
                                  );
                                },
                                style: ButtonStyle(
                                  textStyle: WidgetStateProperty.all(
                                    const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            _SectionLabel(strings.sectionControls),
                            GlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.swap_horiz_rounded,
                                        color: AppColors.cyan,
                                        size: 22,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              strings.controlsSide,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.text,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              strings.controlsSideSub,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                height: 1.3,
                                                color: AppColors.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: SegmentedButton<AppControlsSide>(
                                      segments: [
                                        ButtonSegment<AppControlsSide>(
                                          value: AppControlsSide.left,
                                          label: Text(strings.controlsSideLeft),
                                          icon: const Icon(
                                            Icons.align_horizontal_left_rounded,
                                          ),
                                        ),
                                        ButtonSegment<AppControlsSide>(
                                          value: AppControlsSide.right,
                                          label: Text(
                                            strings.controlsSideRight,
                                          ),
                                          icon: const Icon(
                                            Icons
                                                .align_horizontal_right_rounded,
                                          ),
                                        ),
                                      ],
                                      selected: {controller.controlsSide},
                                      showSelectedIcon: false,
                                      onSelectionChanged: (selection) {
                                        if (selection.isEmpty) return;
                                        controller.setControlsSide(
                                          selection.first,
                                        );
                                        AudioService.instance.play(
                                          SoundEffect.uiClick,
                                        );
                                      },
                                      style: ButtonStyle(
                                        textStyle: WidgetStateProperty.all(
                                          const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: AppColors.surfaceHigh.withValues(
                                      alpha: 0.8,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  _ControlLine(
                                    icon: Icons.touch_app_rounded,
                                    text: strings.controlTouch,
                                  ),
                                  const SizedBox(height: 12),
                                  _ControlLine(
                                    icon: Icons.track_changes_rounded,
                                    text: strings.controlButtons,
                                  ),
                                  const SizedBox(height: 12),
                                  _ControlLine(
                                    icon: Icons.keyboard_rounded,
                                    text: strings.controlKeyboard,
                                  ),
                                  const SizedBox(height: 12),
                                  _ControlLine(
                                    icon: Icons.mouse_rounded,
                                    text: strings.controlMouse,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            _SectionLabel(strings.sectionRecords),
                            GlassCard(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                12,
                                12,
                                12,
                              ),
                              accent: AppColors.red,
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.delete_sweep_rounded,
                                    color: AppColors.red,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          strings.resetScores,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.text,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          strings.resetScoresSub,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            height: 1.3,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton(
                                    onPressed: () =>
                                        _confirmReset(context, strings),
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.red,
                                    ),
                                    child: Text(
                                      strings.delete,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            _SectionLabel(strings.sectionAbout),
                            GlassCard(
                              accent: AppColors.violet,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    '${AppInfo.name}  •  v${AppInfo.version}',
                                    style: TextStyle(
                                      fontFamily: 'Orbitron',
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.4,
                                      color: AppColors.text,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    strings.aboutText,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.4,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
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
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.tooltip,
    required this.onBack,
  });

  final String title;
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
            child: Text(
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
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Rajdhani',
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 3,
          color: AppColors.muted,
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
      child: Row(
        children: [
          Icon(icon, color: AppColors.cyan, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.3,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _VolumeRow extends StatelessWidget {
  const _VolumeRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.graphic_eq_rounded,
                color: AppColors.cyan,
                size: 22,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.3,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${(value * 100).round()}%',
                style: const TextStyle(
                  fontFamily: 'Orbitron',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.cyan,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Row(
            children: [
              const Icon(
                Icons.volume_off_rounded,
                size: 18,
                color: AppColors.muted,
              ),
              Expanded(
                child: Slider(
                  value: value.clamp(0.0, 1.0),
                  divisions: 20,
                  onChanged: onChanged,
                ),
              ),
              const Icon(
                Icons.volume_up_rounded,
                size: 18,
                color: AppColors.muted,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ControlLine extends StatelessWidget {
  const _ControlLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: AppColors.violet),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              height: 1.35,
              color: AppColors.muted,
            ),
          ),
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 52,
      endIndent: 12,
      color: AppColors.surfaceHigh.withValues(alpha: 0.8),
    );
  }
}
