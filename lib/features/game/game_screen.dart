import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/audio/audio_service.dart';
import '../../core/audio/sound_effect.dart';
import '../../core/i18n/strings.dart';
import '../../core/settings/app_settings.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/storage/app_storage.dart';
import '../../core/theme/app_theme.dart';
import '../../game/game_config.dart';
import '../../game/game_engine.dart';
import '../../game/game_models.dart';
import '../../game/game_painter.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/neon_button.dart';

/// Ekran igre: platno 224×256 (fiksnih 60 Hz), HUD, tipkovnica, povlačenje
/// prstom/mišem, tipke PALI/ŠTIT, pauza i game over.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.storage,
    required this.settings,
    required this.highScore,
    this.players = 1,
  });

  final AppStorage storage;
  final SettingsController settings;
  final int highScore;

  /// 1 = jedan igrač, 2 = naizmjenično dvoje igrača.
  final int players;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final GameEngine _engine;
  late final GamePainter _painter;
  late final Ticker _ticker;
  final FocusNode _focusNode = FocusNode(debugLabel: 'phoenix_game');
  final Set<LogicalKeyboardKey> _pressedKeys = {};
  Duration _lastElapsed = Duration.zero;
  late GamePhase _lastPhase;
  late List<int> _runIds;
  late List<int> _runStage;
  late List<int> _runLoop;
  int _runSeed = 0;
  int? _dragPointer;
  Offset _dragLast = Offset.zero;
  bool _padFire = false;
  bool _exiting = false;

  @override
  void initState() {
    super.initState();
    _runIds = [for (var i = 0; i < widget.players; i++) _nextRunId()];
    _runStage = [1, 1];
    _runLoop = [1, 1];
    _engine = GameEngine(
      settings: widget.settings.settings,
      highScore: widget.highScore,
      players: widget.players,
    );
    _painter = GamePainter(_engine);
    _wireAudio();
    // Pokreni prvu partiju odmah, prije nego što se postave početni
    // pokazatelji faze i zvuka.
    _engine.startNewGame();
    _lastPhase = _engine.phase;
    widget.settings.addListener(_onSettingsChanged);
    WidgetsBinding.instance.addObserver(this);
    unawaited(_enableWakelock());
    unawaited(_enterImmersive());
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _persistAll();
    AudioService.instance.stopAll();
    _ticker.dispose();
    widget.settings.removeListener(_onSettingsChanged);
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_disableWakelock());
    _focusNode.dispose();
    _engine.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Zvuk i vibracija
  // ---------------------------------------------------------------------------

  void _wireAudio() {
    final audio = AudioService.instance;
    _engine.onPlayerShot = () => audio.play(SoundEffect.playerShot);
    _engine.onEnemyHit = () => audio.play(SoundEffect.enemyHit);
    _engine.onEnemyExplode = () => audio.play(SoundEffect.explosionSmall);
    _engine.onPlayerHit = () {
      audio.play(SoundEffect.playerHit);
      _haptic(HapticFeedback.heavyImpact);
    };
    _engine.onShieldOn = () => audio.play(SoundEffect.shieldOn);
    _engine.onShieldHit = () {
      audio.play(SoundEffect.shieldHit);
      _haptic(HapticFeedback.selectionClick);
    };
    _engine.onShieldOff = () => audio.play(SoundEffect.shieldEnd);
    _engine.onWingHit = () => audio.play(SoundEffect.wingHit);
    _engine.onEggHatch = () => audio.play(SoundEffect.eggHatch);
    _engine.onMothershipHit = () => audio.play(SoundEffect.mothershipHit);
    _engine.onMothershipExplode = () {
      audio.play(SoundEffect.mothershipExplode);
      audio.play(SoundEffect.explosionBig);
      _haptic(HapticFeedback.heavyImpact);
    };
    _engine.onExtraLife = () => audio.play(SoundEffect.extraLife);
    _engine.onGameOver = () => audio.play(SoundEffect.gameOver);
    _engine.onStageStart = () => audio.play(SoundEffect.stageStart);
    _engine.onPlayerSwitch = _onPlayerSwitch;
    _engine.onRomanceMusic = () =>
        unawaited(audio.playMusic(MusicTrack.romance));
    _engine.onFurEliseMusic = () =>
        unawaited(audio.playMusic(MusicTrack.furElise));
  }

  void _haptic(Future<void> Function() feedback) {
    if (!widget.settings.haptics) return;
    unawaited(feedback().catchError((Object _) {}));
  }

  Future<void> _enableWakelock() async {
    try {
      await WakelockPlus.enable();
    } on Object {
      // Nije dostupno na svim platformama; igra radi i bez toga.
    }
  }

  Future<void> _disableWakelock() async {
    try {
      await WakelockPlus.disable();
    } on Object {
      // Ignoriraj — nema utjecaja na igru.
    }
  }

  Future<void> _enterImmersive() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } on Object {
      // Ne podržava svaki test/uređaj; nije kritično.
    }
  }

  // ---------------------------------------------------------------------------
  // Životni ciklus
  // ---------------------------------------------------------------------------

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _engine.pause();
      _afterPhaseChange();
    }
  }

  void _onSettingsChanged() {
    _engine.applySettings(widget.settings.settings);
    if (mounted) setState(() {});
  }

  void _onPlayerSwitch() {
    // Prvi igrač je završio — spremi njegov rezultat prije nego engine
    // prijeđe na drugog igrača (currentPlayer je još 0).
    _persistAll();
    _resetInputState();
    if (mounted) setState(() {});
  }

  // ---------------------------------------------------------------------------
  // Spremanje rezultata
  // ---------------------------------------------------------------------------

  int _nextRunId() {
    final now = DateTime.now().microsecondsSinceEpoch;
    _runSeed = now > _runSeed ? now : _runSeed + 1;
    return _runSeed;
  }

  void _syncProgress() {
    final p = _engine.currentPlayer.clamp(0, 1);
    _runStage[p] = _engine.stageIndex + 1;
    _runLoop[p] = _engine.loop;
  }

  void _persistAll() {
    _syncProgress();
    for (var i = 0; i < widget.players; i++) {
      final score = _engine.scores[i];
      if (score <= 0) continue;
      unawaited(
        widget.storage.recordScore(
          runId: _runIds[i],
          score: score,
          stage: _runStage[i],
          loop: _runLoop[i],
          players: widget.players,
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Petlja igre (fiksni korak 1/60 s)
  // ---------------------------------------------------------------------------

  void _onTick(Duration elapsed) {
    if (_lastElapsed == Duration.zero) {
      _lastElapsed = elapsed;
      return;
    }
    final dt = ((elapsed - _lastElapsed).inMicroseconds / 1000000).clamp(
      0.0,
      0.05,
    );
    _lastElapsed = elapsed;
    _engine.advance(dt);
    _afterPhaseChange();
  }

  void _afterPhaseChange() {
    final phase = _engine.phase;
    if (phase == _lastPhase) return;
    _lastPhase = phase;
    final audio = AudioService.instance;
    if (phase == GamePhase.paused) {
      _persistAll();
      audio.stopAll();
    } else if (phase == GamePhase.gameOver) {
      _persistAll();
      _resetInputState();
      audio.stopMusic();
      unawaited(_disableWakelock());
    } else if (phase == GamePhase.playing) {
      _syncInput();
      unawaited(_enableWakelock());
      if (!_focusNode.hasFocus) _focusNode.requestFocus();
    }
    if (mounted) setState(() {});
  }

  void _togglePause() {
    switch (_engine.phase) {
      case GamePhase.playing:
      case GamePhase.intro:
        _engine.pause();
      case GamePhase.paused:
        _engine.resume();
      case GamePhase.playerDying:
      case GamePhase.stageClear:
      case GamePhase.mothershipExploding:
      case GamePhase.mothershipBonus:
      case GamePhase.gameOver:
      case GamePhase.attract:
        return;
    }
    _afterPhaseChange();
  }

  void _togglePauseFromButton() {
    AudioService.instance.play(SoundEffect.uiClick);
    _togglePause();
  }

  void _resume() {
    _engine.resume();
    _afterPhaseChange();
  }

  void _restart() {
    _persistAll();
    _runIds = [for (var i = 0; i < widget.players; i++) _nextRunId()];
    _runStage = [1, 1];
    _runLoop = [1, 1];
    _resetInputState();
    AudioService.instance.stopAll();
    _engine.startNewGame();
    _lastPhase = _engine.phase;
    _syncInput();
    unawaited(_enableWakelock());
    _focusNode.requestFocus();
    if (mounted) setState(() {});
  }

  void _goHome() {
    _persistAll();
    if (_exiting) return;
    // PopScope s canPop: false blokira izravni pop, pa prvo dopustimo pop pa
    // ga izvedemo u sljedećem frameu.
    setState(() => _exiting = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  // ---------------------------------------------------------------------------
  // Tipkovnica
  // ---------------------------------------------------------------------------

  bool _isLeft(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA;

  bool _isRight(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.arrowRight || key == LogicalKeyboardKey.keyD;

  bool _isFire(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.keyZ;

  bool _isShield(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.shiftLeft ||
      key == LogicalKeyboardKey.shiftRight ||
      key == LogicalKeyboardKey.keyX;

  bool _isPause(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.keyP || key == LogicalKeyboardKey.escape;

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (event is KeyDownEvent) {
      if (_isLeft(key) || _isRight(key) || _isFire(key)) {
        if (_pressedKeys.add(key)) _syncInput();
        return KeyEventResult.handled;
      }
      if (_isShield(key)) {
        _engine.pressShield();
        return KeyEventResult.handled;
      }
      if (_isPause(key)) {
        _togglePause();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.numpadEnter) {
        if (_engine.phase == GamePhase.paused) {
          _resume();
          return KeyEventResult.handled;
        }
        if (_engine.phase == GamePhase.gameOver) {
          _restart();
          return KeyEventResult.handled;
        }
      }
    } else if (event is KeyUpEvent) {
      if (_isLeft(key) || _isRight(key) || _isFire(key)) {
        if (_pressedKeys.remove(key)) _syncInput();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _syncInput() {
    final left = _pressedKeys.any(_isLeft);
    final right = _pressedKeys.any(_isRight);
    _engine.setMoveDirection((right ? 1 : 0) - (left ? 1 : 0) + 0.0);
    _engine.setFireHeld(_padFire || _pressedKeys.any(_isFire));
  }

  void _setPadFire(bool down) {
    _padFire = down;
    _syncInput();
  }

  void _resetInputState() {
    _pressedKeys.clear();
    _padFire = false;
    _dragPointer = null;
  }

  // ---------------------------------------------------------------------------
  // Povlačenje prstom / mišem (samo lijevo-desno)
  // ---------------------------------------------------------------------------

  void _onDragDown(PointerDownEvent event) {
    if (_dragPointer != null) return;
    _dragPointer = event.pointer;
    _dragLast = event.localPosition;
  }

  void _onDragMove(PointerMoveEvent event, Size size) {
    if (event.pointer != _dragPointer || size.isEmpty || size.width <= 0) {
      return;
    }
    final dx =
        (event.localPosition.dx - _dragLast.dx) * GameConfig.width / size.width;
    _dragLast = event.localPosition;
    if (dx != 0) _engine.dragShip(dx);
  }

  void _onDragEnd(PointerEvent event) {
    if (event.pointer == _dragPointer) _dragPointer = null;
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final strings = widget.settings.strings;
    return PopScope(
      canPop: _exiting,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_engine.phase == GamePhase.playing ||
            _engine.phase == GamePhase.intro) {
          _engine.pause();
          _afterPhaseChange();
        } else {
          _goHome();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Focus(
            focusNode: _focusNode,
            autofocus: true,
            onKeyEvent: _onKeyEvent,
            child: Stack(
              children: [
                Positioned.fill(child: _buildPlayfield(strings)),
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _engine,
                    builder: (context, _) {
                      final phase = _engine.phase;
                      if (phase == GamePhase.paused) {
                        return _PauseOverlay(
                          strings: strings,
                          onResume: _resume,
                          onRestart: _restart,
                          onHome: _goHome,
                        );
                      }
                      if (phase == GamePhase.gameOver) {
                        return _GameOverOverlay(
                          engine: _engine,
                          strings: strings,
                          players: widget.players,
                          onRestart: _restart,
                          onHome: _goHome,
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayfield(Strings strings) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            child: Center(
              child: AspectRatio(
                aspectRatio: GameConfig.width / GameConfig.height,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final size = constraints.biggest;
                    return ClipRect(
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: _onDragDown,
                        onPointerMove: (event) => _onDragMove(event, size),
                        onPointerUp: _onDragEnd,
                        onPointerCancel: _onDragEnd,
                        child: RepaintBoundary(
                          child: CustomPaint(painter: _painter),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        _buildControlBar(strings),
      ],
    );
  }

  Widget _buildControlBar(Strings strings) {
    final twoPlayers = widget.players == 2;
    final currentLabel = twoPlayers
        ? (_engine.currentPlayer == 0 ? strings.player1 : strings.player2)
        : strings.mode1p;
    final currentColor = twoPlayers && _engine.currentPlayer == 1
        ? AppColors.pink
        : AppColors.muted;

    // Jedna ruka upravlja brodom (povlačenjem po igralištu), a druga je za
    // PALI i ŠTIT — zato su ta dva gumba zbijena jedan uz drugi na strani
    // koju korisnik odabere u postavkama (zadano lijevo).
    final pauseColumn = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _CircleIconButton(
          icon: Icons.pause_rounded,
          tooltip: strings.pauseTooltip,
          onTap: _togglePauseFromButton,
        ),
        const SizedBox(height: 5),
        Text(
          currentLabel,
          style: TextStyle(
            fontFamily: 'Orbitron',
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: currentColor,
          ),
        ),
      ],
    );
    final shieldButton = _ShieldButton(
      engine: _engine,
      label: strings.shield,
      onPressed: _engine.pressShield,
    );
    final fireButton = _HoldButton(
      label: strings.fire,
      icon: Icons.bolt_rounded,
      accent: AppColors.cyan,
      size: 80,
      onChanged: _setPadFire,
    );
    final controlsOnLeft = widget.settings.controlsSide == AppControlsSide.left;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: SizedBox(
        height: 92,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: controlsOnLeft
              ? [
                  shieldButton,
                  const SizedBox(width: 16),
                  fireButton,
                  const Spacer(),
                  pauseColumn,
                ]
              : [
                  pauseColumn,
                  const Spacer(),
                  shieldButton,
                  const SizedBox(width: 16),
                  fireButton,
                ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kontrole
// ---------------------------------------------------------------------------

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface.withValues(alpha: 0.78),
        shape: CircleBorder(
          side: BorderSide(color: AppColors.cyan.withValues(alpha: 0.4)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: AppColors.cyan, size: 22),
          ),
        ),
      ),
    );
  }
}

/// Gumb ŠTIT — tap aktivira štit; boja i traka pokazuju stanje (spreman,
/// aktivan, punjenje).
class _ShieldButton extends StatelessWidget {
  const _ShieldButton({
    required this.engine,
    required this.label,
    required this.onPressed,
  });

  final GameEngine engine;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: engine,
      builder: (context, _) {
        final state = engine.shieldState;
        final accent = switch (state) {
          ShieldState.ready => AppColors.cyan,
          ShieldState.active => AppColors.green,
          ShieldState.recharging => AppColors.amber,
        };
        final usable = state != ShieldState.recharging;
        final active = state == ShieldState.active;
        final progress = engine.shieldProgress.clamp(0.0, 1.0);
        return Semantics(
          button: true,
          label: label,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (_) => onPressed(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: active ? 0.24 : 0.1),
                    border: Border.all(
                      color: accent.withValues(alpha: usable ? 0.85 : 0.35),
                      width: active ? 2.4 : 1.6,
                    ),
                    boxShadow: [
                      if (usable)
                        BoxShadow(
                          color: accent.withValues(alpha: active ? 0.42 : 0.2),
                          blurRadius: active ? 20 : 12,
                          spreadRadius: active ? 2 : 0,
                        ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shield_rounded,
                        color: accent.withValues(alpha: usable ? 1 : 0.55),
                        size: 26,
                      ),
                      const SizedBox(height: 1),
                      Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.fade,
                        style: TextStyle(
                          fontFamily: 'Orbitron',
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: Colors.white.withValues(
                            alpha: usable ? 0.95 : 0.55,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                SizedBox(
                  width: 72,
                  height: 4,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: ColoredBox(
                      color: AppColors.surfaceHigh,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: progress,
                          heightFactor: 1,
                          child: ColoredBox(color: accent),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Gumb koji reagira na držanje (više prstiju odjednom) — PALI.
class _HoldButton extends StatefulWidget {
  const _HoldButton({
    required this.label,
    required this.icon,
    required this.accent,
    required this.size,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final double size;
  final ValueChanged<bool> onChanged;

  @override
  State<_HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<_HoldButton> {
  int? _pointer;

  void _down(PointerDownEvent event) {
    if (_pointer != null) return;
    setState(() => _pointer = event.pointer);
    widget.onChanged(true);
  }

  void _up(PointerEvent event) {
    if (_pointer != event.pointer) return;
    setState(() => _pointer = null);
    widget.onChanged(false);
  }

  @override
  Widget build(BuildContext context) {
    final active = _pointer != null;
    final size = widget.size;
    return Semantics(
      button: true,
      label: widget.label,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerUp: _up,
        onPointerCancel: _up,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.accent.withValues(alpha: active ? 0.34 : 0.13),
            border: Border.all(
              color: widget.accent.withValues(alpha: active ? 0.95 : 0.55),
              width: active ? 2.4 : 1.6,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.accent.withValues(alpha: active ? 0.5 : 0.18),
                blurRadius: active ? 22 : 10,
                spreadRadius: active ? 2 : 0,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, color: widget.accent, size: size * 0.36),
              const SizedBox(height: 1),
              Text(
                widget.label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontFamily: 'Orbitron',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: Colors.white.withValues(alpha: 0.95),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Overlayi: pauza i game over
// ---------------------------------------------------------------------------

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({
    required this.strings,
    required this.onResume,
    required this.onRestart,
    required this.onHome,
  });

  final Strings strings;
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return _OverlayScaffold(
      maxWidth: 380,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            strings.pause,
            style: const TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: 6,
              color: AppColors.cyan,
              shadows: [Shadow(color: AppColors.cyan, blurRadius: 22)],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            strings.pausedSub,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              letterSpacing: 0.5,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              NeonButton(
                label: strings.resume,
                icon: Icons.play_arrow_rounded,
                onPressed: onResume,
              ),
              NeonButton(
                label: strings.restart,
                icon: Icons.replay_rounded,
                onPressed: onRestart,
                filled: false,
              ),
              NeonButton(
                label: strings.home,
                icon: Icons.home_rounded,
                onPressed: onHome,
                filled: false,
                accent: AppColors.violet,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GameOverOverlay extends StatelessWidget {
  const _GameOverOverlay({
    required this.engine,
    required this.strings,
    required this.players,
    required this.onRestart,
    required this.onHome,
  });

  final GameEngine engine;
  final Strings strings;
  final int players;
  final VoidCallback onRestart;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final stage = engine.stageIndex + 1;
    final loop = engine.loop;
    final best = engine.highScore.toString().padLeft(6, '0');
    return _OverlayScaffold(
      maxWidth: 400,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            strings.gameOver,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: 3,
              color: AppColors.pink,
              shadows: [Shadow(color: AppColors.pink, blurRadius: 22)],
            ),
          ),
          if (engine.newRecord) ...[
            const SizedBox(height: 8),
            _RecordBadge(label: strings.newRecord),
          ],
          const SizedBox(height: 14),
          if (players == 2)
            _buildTwoPlayerResult()
          else
            _buildOnePlayerResult(stage, loop, best),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              NeonButton(
                label: strings.playAgain,
                icon: Icons.refresh_rounded,
                onPressed: onRestart,
              ),
              NeonButton(
                label: strings.home,
                icon: Icons.home_rounded,
                onPressed: onHome,
                filled: false,
                accent: AppColors.violet,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOnePlayerResult(int stage, int loop, String best) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          strings.score,
          style: const TextStyle(
            fontFamily: 'Rajdhani',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 3,
            color: AppColors.muted,
          ),
        ),
        Text(
          engine.score.toString().padLeft(6, '0'),
          style: const TextStyle(
            fontFamily: 'Orbitron',
            fontSize: 40,
            fontWeight: FontWeight.w800,
            letterSpacing: 3,
            color: Colors.white,
            shadows: [Shadow(color: AppColors.cyan, blurRadius: 24)],
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${strings.stageLabel} $stage/${GameConfig.stageCount}  •  '
          '${strings.loopLabel} $loop  •  ${strings.best} $best',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Rajdhani',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.4,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }

  Widget _buildTwoPlayerResult() {
    final s1 = engine.scores[0];
    final s2 = engine.scores[1];
    final p1Wins = s1 > s2;
    final p2Wins = s2 > s1;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PlayerScoreRow(
          name: strings.player1,
          value: s1,
          accent: AppColors.cyan,
          highlight: p1Wins,
        ),
        const SizedBox(height: 8),
        _PlayerScoreRow(
          name: strings.player2,
          value: s2,
          accent: AppColors.pink,
          highlight: p2Wins,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.amber.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.amber.withValues(alpha: 0.55)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                p1Wins || p2Wins
                    ? Icons.emoji_events_rounded
                    : Icons.handshake_rounded,
                color: AppColors.amber,
                size: 15,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  p1Wins
                      ? '${strings.winner}: ${strings.player1}'
                      : p2Wins
                      ? '${strings.winner}: ${strings.player2}'
                      : strings.draw,
                  style: const TextStyle(
                    fontFamily: 'Orbitron',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: AppColors.amber,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RecordBadge extends StatelessWidget {
  const _RecordBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.amber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.6)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Orbitron',
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 2,
          color: AppColors.amber,
        ),
      ),
    );
  }
}

class _PlayerScoreRow extends StatelessWidget {
  const _PlayerScoreRow({
    required this.name,
    required this.value,
    required this.accent,
    required this.highlight,
  });

  final String name;
  final int value;
  final Color accent;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: highlight ? 0.14 : 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withValues(alpha: highlight ? 0.7 : 0.22),
        ),
      ),
      child: Row(
        children: [
          Text(
            name,
            style: TextStyle(
              fontFamily: 'Rajdhani',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
              color: accent,
            ),
          ),
          const Spacer(),
          Text(
            value.toString().padLeft(6, '0'),
            style: const TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
              color: Colors.white,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlayScaffold extends StatelessWidget {
  const _OverlayScaffold({required this.child, this.maxWidth = 400});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.68),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: GlassCard(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
