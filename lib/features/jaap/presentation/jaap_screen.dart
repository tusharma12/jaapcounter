import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../core/providers.dart';
import '../../../core/services/app_logger.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/mantra_text.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../l10n/app_localizations.dart';
import '../../mantras/presentation/mantra_editor_sheet.dart';
import '../../mantras/domain/mantra_names.dart';
import '../../mantras/presentation/mantras_screen.dart';
import '../../sadhana/presentation/daily_goal_picker.dart';
import '../../sadhana/presentation/sadhana_controllers.dart';
import '../../settings/domain/mala_style.dart';
import '../../settings/presentation/appearance_sheets.dart';
import '../../settings/presentation/settings_controller.dart';
import '../../meditation/presentation/music_playback.dart';
import '../../meditation/presentation/music_sheet.dart';
import 'auto_jaap_actions.dart';
import 'auto_jaap_controller.dart';
import 'counter_prefs.dart';
import 'jaap_controller.dart';
import 'jaap_state.dart';
import 'widgets/auto_jaap_sheet.dart';
import 'widgets/falling_mantra.dart';
import 'widgets/mala_complete_overlay.dart';
import 'widgets/mala_ring.dart';
import 'widgets/session_pill.dart';
import 'widgets/hardware_count_keys.dart';
import '../../progress/presentation/milestone_labels.dart';
import '../../share/presentation/share_card.dart';

/// The counter. This is the screen the app exists for, so it opens straight
/// into a countable state and everything else is one tap away.
class JaapScreen extends ConsumerStatefulWidget {
  const JaapScreen({super.key});

  @override
  ConsumerState<JaapScreen> createState() => _JaapScreenState();
}

class _JaapScreenState extends ConsumerState<JaapScreen> {
  int? _seenMalaCompletions;
  int? _seenMilestones;
  bool _celebrating = false;
  Timer? _celebrationTimer;
  bool _awakeForMusic = false;

  @override
  void dispose() {
    _celebrationTimer?.cancel();
    super.dispose();
  }

  /// Spoken by VoiceOver or TalkBack, and only while one is running: the
  /// counter is used with eyes closed, so the count has to be heard.
  void _announce(String message) {
    if (!mounted || !MediaQuery.accessibleNavigationOf(context)) return;
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        message,
        Directionality.of(context),
      ),
    );
  }

  /// Each counted or undone bead is read out as its number alone, short
  /// enough to keep up with steady chanting. A finished mala has its own
  /// announcement, and Auto Jaap counts by itself, so neither is read.
  void _announceCount(JaapState? before, JaapState after) {
    if (before == null || ref.read(autoJaapProvider).running) return;
    if (after.malaCompletions != before.malaCompletions) return;
    final beads = after.position.beadsInCurrentMala;
    if (beads == before.position.beadsInCurrentMala) return;
    final locale = Localizations.localeOf(context).toLanguageTag();
    _announce(Fmt.count(beads, locale));
  }

  void _onMalaCompleted() {
    final l10n = AppL10n.of(context);
    final position = ref.read(jaapControllerProvider).value?.position;
    if (position != null) {
      _announce(
        '${l10n.malaComplete}. ${l10n.malasCompleted(position.completedMalas)}',
      );
    }
    unawaited(
      ref
          .read(analyticsProvider)
          .malaCompleted(autoJaap: ref.read(autoJaapProvider).running),
    );
    _celebrationTimer?.cancel();
    setState(() => _celebrating = true);
    _celebrationTimer = Timer(Motion.celebration, () {
      if (!mounted) return;
      setState(() => _celebrating = false);
      // A finished mala is the happiest moment to ask for a rating - once
      // the celebration has had its moment, and never over Auto Jaap, where
      // the user may be chanting with eyes closed. A skipped ask is not
      // counted, so the next mala tries again.
      if (!ref.read(autoJaapProvider).running) {
        unawaited(ref.read(reviewPromptProvider).maybeAsk());
      }
    });
  }

  /// A lifetime milestone is marked without stopping the count: a snackbar,
  /// not a dialog, so a tap with eyes closed still lands on the counter.
  void _onMilestone(int threshold) {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            l10n.milestoneReached(jaapMilestoneLabel(l10n, threshold)),
          ),
          duration: const Duration(seconds: 6),
          margin: const EdgeInsets.all(Insets.lg),
          action: SnackBarAction(
            label: l10n.share,
            onPressed: () => showShareCardSheet(context),
          ),
        ),
      );
  }

  /// Silent: the count on screen changing is the answer, and a message
  /// would only cover it. The button is disabled when there is nothing to
  /// undo, so there is no "nothing to undo" to report either.
  Future<void> _undo() async {
    await ref.read(jaapControllerProvider.notifier).undo();
  }

  Future<void> _toggleSession(JaapState state) async {
    final controller = ref.read(jaapControllerProvider.notifier);
    if (!state.sessionRunning) {
      await controller.startSession();
      return;
    }
    final l10n = AppL10n.of(context);
    final session = await controller.endSession();
    if (!mounted || session == null) return;
    showAppSnack(
      context,
      l10n.sessionSummary(
        session.count,
        session.elapsedAt(DateTime.now()).inMinutes,
      ),
    );
  }

  void _toggleAutoJaap() {
    final auto = ref.read(autoJaapProvider.notifier);
    if (ref.read(autoJaapProvider).running) {
      auto.stop();
    } else {
      showAutoJaapSheet(context);
    }
  }

  /// iOS stops audio when the phone locks, so while music plays and the
  /// counter is what the user is looking at, the screen stays on.
  Future<void> _setAwake(bool enable) async {
    try {
      await WakelockPlus.toggle(enable: enable);
    } on Object catch (error, stack) {
      AppLogger.e('Could not change the screen wakelock', error, stack);
    }
  }

  Future<void> _addManualCount(JaapState state) async {
    final l10n = AppL10n.of(context);
    final amount = await showNumberPrompt(
      context,
      title: l10n.addCount,
      initialValue: state.mantra.malaSize,
      min: 1,
      max: 100000,
      invalidMessage: l10n.numberOfJaap,
      helperText: l10n.numberOfJaap,
    );
    if (amount == null) return;
    await ref.read(jaapControllerProvider.notifier).addManualCount(amount);
  }

  /// The music list: the bundled sounds and the user's own. A pick plays at
  /// once, so the Music pill then stops and starts it.
  Future<void> _chooseMusic() {
    final notifier = ref.read(musicPlaybackProvider.notifier);
    return showAppSheet<void>(
      context,
      builder: (_) => MusicSheet(
        selected: () => ref.read(musicPlaybackProvider).selectedId,
        playing: () => ref.read(musicPlaybackProvider).playing,
        onChoose: (id, {required play}) => notifier.choose(id, play: play),
      ),
    );
  }

  Future<void> _resetMala() async {
    final l10n = AppL10n.of(context);
    final confirmed = await confirm(
      context,
      title: l10n.resetCurrentMala,
      message: l10n.resetCurrentMalaBody,
      confirmLabel: l10n.resetToday,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
    if (!confirmed) return;
    await ref.read(jaapControllerProvider.notifier).resetCurrentMala();
  }

  /// The whole counter area is one target: a tap counts, or, while Auto Jaap
  /// runs, stops it.
  void _onTapArea(bool autoRunning) {
    if (autoRunning) {
      ref.read(autoJaapProvider.notifier).stop();
      return;
    }
    ref.read(jaapControllerProvider.notifier).count();
    ref.read(counterHintSeenProvider.notifier).markSeen();
  }

  Future<void> _onMenu(_MenuAction action, JaapState state) async {
    switch (action) {
      case _MenuAction.undo:
        await _undo();
      case _MenuAction.autoJaap:
        _toggleAutoJaap();
      case _MenuAction.music:
        await ref.read(musicPlaybackProvider.notifier).toggle();
      case _MenuAction.sadhana:
        await context.push('/sadhana');
      case _MenuAction.session:
        await _toggleSession(state);
      case _MenuAction.meditation:
        await context.push('/meditation');
      case _MenuAction.blackout:
        await context.push('/blackout');
      case _MenuAction.addCount:
        await _addManualCount(state);
      case _MenuAction.chooseMusic:
        await _chooseMusic();
      case _MenuAction.dailyGoal:
        await editDailyGoal(context, ref, malaSize: state.mantra.malaSize);
      case _MenuAction.resetMala:
        await _resetMala();
      case _MenuAction.mantras:
        await context.push('/mantras');
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(jaapControllerProvider);
    ref.listen(jaapControllerProvider, (before, after) {
      final next = after.value;
      if (next != null) _announceCount(before?.value, next);
    });
    final autoRunning = ref.watch(autoJaapProvider.select((s) => s.running));

    final visible =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    final wantAwake =
        ref.watch(musicPlaybackProvider.select((m) => m.playing)) && visible;
    if (wantAwake != _awakeForMusic) {
      _awakeForMusic = wantAwake;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _setAwake(wantAwake || ref.read(autoJaapProvider).running);
        }
      });
    }
    // Auto Jaap releases the wakelock as it stops; music still needs it.
    reapplyWakelockWhenAutoStops(
      ref,
      mounted: () => mounted,
      reapply: () => _setAwake(_awakeForMusic),
    );

    // A finished mala is acknowledged once, from the state's own counter, so
    // the animation cannot be triggered twice by an unrelated rebuild.
    final completions = async.value?.malaCompletions;
    if (completions != null && completions != _seenMalaCompletions) {
      final isFirstBuild = _seenMalaCompletions == null;
      _seenMalaCompletions = completions;
      if (!isFirstBuild) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _onMalaCompleted());
      }
    }

    final milestones = async.value?.milestoneCount;
    if (milestones != null && milestones != _seenMilestones) {
      final isFirstBuild = _seenMilestones == null;
      _seenMilestones = milestones;
      final reached = async.value?.milestone;
      if (!isFirstBuild && reached != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _onMilestone(reached);
        });
      }
    }

    return HardwareCountKeys(
      onCount: () => _onTapArea(autoRunning),
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(child: CounterBackdrop()),
            SafeArea(
              child: AsyncView<JaapState>(
                value: async,
                onRetry: () => ref.invalidate(jaapControllerProvider),
                builder: (context, state) => _CounterBody(
                  state: state,
                  celebrating: _celebrating,
                  autoRunning: autoRunning,
                  hideMantra: ref.watch(hideMantraProvider),
                  fallingMantra: ref.watch(
                    settingsProvider.select((s) => s.fallingMantra),
                  ),
                  malaStyle: ref.watch(
                    settingsProvider.select((s) => s.malaStyle),
                  ),
                  showHint: !ref.watch(counterHintSeenProvider),
                  onTap: () => _onTapArea(autoRunning),
                  onMenu: (action) => _onMenu(action, state),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _MenuAction {
  undo,
  autoJaap,
  music,
  session,
  meditation,
  blackout,
  addCount,
  chooseMusic,
  dailyGoal,
  resetMala,
  mantras,
  sadhana,
}

class _CounterBody extends StatelessWidget {
  const _CounterBody({
    required this.state,
    required this.celebrating,
    required this.autoRunning,
    required this.hideMantra,
    required this.fallingMantra,
    required this.malaStyle,
    required this.showHint,
    required this.onTap,
    required this.onMenu,
  });

  final JaapState state;
  final bool celebrating;
  final bool autoRunning;
  final bool hideMantra;
  final bool fallingMantra;
  final MalaStyle malaStyle;
  final bool showHint;
  final VoidCallback onTap;
  final ValueChanged<_MenuAction> onMenu;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final position = state.position;

    final hint = autoRunning
        ? l10n.autoJaapTapToStop
        : (showHint ? l10n.tapAnywhere : null);

    return Stack(
      children: [
        // Behind everything. Its own switch alone decides, so the mantra can
        // fall even while the large text is hidden.
        if (fallingMantra && !Motion.reduced(context))
          Positioned.fill(
            child: FallingMantra(mantra: state.mantra, count: state.lifetime),
          ),
        Column(
          children: [
            _TopBar(state: state, onMenu: onMenu),
            _ActionPills(autoRunning: autoRunning, onMenu: onMenu),
            Expanded(
              child: Semantics(
                button: true,
                label: l10n.semanticCounter(
                  position.beadsInCurrentMala,
                  position.malaSize,
                ),
                onTapHint: autoRunning
                    ? l10n.autoJaapStopAction
                    : l10n.tapToCount,
                // The children are excluded, the gesture detector's own tap
                // action with them, so a screen reader's double tap is
                // wired here.
                onTap: onTap,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // Everything between the top bar and the tab bar counts, so
                  // the thumb can land anywhere without looking.
                  onTapDown: (_) => onTap(),
                  child: LayoutBuilder(
                    builder: (context, constraints) => Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: constraints.maxWidth,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!hideMantra) ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: Insets.page,
                                  ),
                                  child: MantraText(
                                    state.mantra,
                                    size: _mantraSize(
                                      state.mantra.displayName(context),
                                    ),
                                    weight: FontWeight.w700,
                                    maxLines: 4,
                                    color: palette.primaryText,
                                  ),
                                ),
                                const SizedBox(height: Insets.xxl),
                              ],
                              MalaRing(
                                beads: position.beadsInCurrentMala,
                                malaSize: position.malaSize,
                                diameter: _ringDiameter(constraints),
                                style: malaStyle,
                                child: MalaRingLabel(
                                  beads: position.beadsInCurrentMala,
                                  malaSize: position.malaSize,
                                ),
                              ),
                              const SizedBox(height: Insets.xxl),
                              Text(
                                l10n.todaysJaap,
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: Insets.xs),
                              Text(
                                '${l10n.counterCount(Fmt.count(state.todayTotal, locale))}'
                                '   |   '
                                '${l10n.counterMalas(Fmt.count(state.todayMalas, locale))}',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: Insets.sm),
                              Text(
                                l10n.counterTotal(
                                  Fmt.count(state.lifetime, locale),
                                ),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: palette.tertiaryText,
                                ),
                              ),
                              const SizedBox(height: Insets.lg),
                              _GoalBar(state: state),
                              const SizedBox(height: Insets.lg),
                              // Reserved even when empty so the layout does not
                              // jump the moment the hint goes away.
                              SizedBox(
                                height: 20,
                                child: AnimatedOpacity(
                                  opacity: hint == null ? 0 : 1,
                                  duration: Motion.medium,
                                  child: Text(
                                    hint ?? '',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: autoRunning
                                          ? palette.saffron
                                          : palette.tertiaryText,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Outside the counting area, so pressing it never counts a bead.
            Padding(
              padding: const EdgeInsets.only(bottom: Insets.sm),
              child: TextButton.icon(
                key: const ValueKey('counter-undo'),
                onPressed: state.undoAvailable
                    ? () => onMenu(_MenuAction.undo)
                    : null,
                icon: const Icon(Icons.undo_rounded),
                label: Text(l10n.undo),
                style: TextButton.styleFrom(
                  foregroundColor: palette.secondaryText,
                  minimumSize: const Size(48, 48),
                ),
              ),
            ),
          ],
        ),
        Positioned(
          top: Insets.xxxl * 2,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: MalaCompleteOverlay(
              visible: celebrating,
              malasCompleted: position.completedMalas,
              malaSize: position.malaSize,
              todayTotal: state.todayTotal,
            ),
          ),
        ),
      ],
    );
  }

  /// A single name is set large; a verse steps down so it still fits.
  static double _mantraSize(String text) {
    if (text.contains('\n') || text.length > 24) return 24;
    if (text.length > 10) return 36;
    return 64;
  }

  static double _ringDiameter(BoxConstraints constraints) {
    final byWidth = constraints.maxWidth - Insets.xxxl * 2;
    final byHeight = constraints.maxHeight * 0.4;
    final diameter = byWidth < byHeight ? byWidth : byHeight;
    return diameter.clamp(160.0, 280.0);
  }
}

/// The counter's main actions as labelled pills under the top bar, so a new
/// user can read what each one does instead of guessing at an icon. The row
/// scrolls sideways if the phone is too narrow for all of them.
class _ActionPills extends ConsumerWidget {
  const _ActionPills({required this.autoRunning, required this.onMenu});

  final bool autoRunning;
  final ValueChanged<_MenuAction> onMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final musicPlaying = ref.watch(
      musicPlaybackProvider.select((m) => m.playing),
    );

    final pills = [
      _ActionPill(
        key: const ValueKey('counter-auto-jaap'),
        icon: autoRunning
            ? Icons.pause_circle_outline_rounded
            : Icons.play_circle_outline_rounded,
        label: l10n.autoJaap,
        tooltip: autoRunning ? l10n.autoJaapStopAction : l10n.autoJaap,
        active: autoRunning,
        onTap: () => onMenu(_MenuAction.autoJaap),
      ),
      _ActionPill(
        key: const ValueKey('counter-music'),
        icon: musicPlaying
            ? Icons.music_note_rounded
            : Icons.music_off_outlined,
        label: l10n.music,
        tooltip: musicPlaying ? l10n.stopMusic : l10n.playMusic,
        active: musicPlaying,
        onTap: () => onMenu(_MenuAction.music),
      ),
      _ActionPill(
        key: const ValueKey('counter-blackout'),
        icon: Icons.dark_mode_outlined,
        label: l10n.blackout,
        tooltip: l10n.blackoutMode,
        onTap: () => onMenu(_MenuAction.blackout),
      ),
      _ActionPill(
        key: const ValueKey('counter-meditation'),
        icon: Icons.self_improvement_rounded,
        label: l10n.meditate,
        tooltip: l10n.meditationMode,
        onTap: () => onMenu(_MenuAction.meditation),
      ),
    ];

    // Four equal pills share the row, so none is ever hidden off the edge.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Insets.page),
      child: Row(
        children: [
          for (var i = 0; i < pills.length; i++) ...[
            if (i > 0) const SizedBox(width: Insets.xs),
            Expanded(child: pills[i]),
          ],
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.tooltip,
    this.active = false,
    this.iconOnly = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final String? tooltip;

  /// Shows only the icon; the label stays as the tooltip and for screen
  /// readers. For tight spots such as large text.
  final bool iconOnly;

  /// Lit in saffron while the action is running (auto Jaap, music).
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Tooltip(
      message: tooltip ?? label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          // The pill is drawn 32 high but the touch area is the full 48.
          child: SizedBox(
            height: 48,
            width: iconOnly ? 48 : null,
            child: Center(
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: Insets.sm),
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: active ? palette.softSaffron : palette.card,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: active ? palette.saffron : palette.divider,
                    ),
                  ),
                ),
                // A long word in a small language shrinks to fit its pill.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 14,
                        color: active ? palette.saffron : palette.primaryText,
                      ),
                      if (!iconOnly) ...[
                        const SizedBox(width: 4),
                        Text(
                          label,
                          maxLines: 1,
                          softWrap: false,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: palette.primaryText,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.state, required this.onMenu});

  final JaapState state;
  final ValueChanged<_MenuAction> onMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final palette = context.palette;
    final streak = ref.watch(streakProvider).value?.current ?? 0;

    return Padding(
      // No padding above or below: the buttons are already a full touch
      // target tall, which is all the room the bar needs.
      padding: const EdgeInsets.only(left: Insets.sm, right: Insets.xs),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: _MantraChip(state: state),
            ),
          ),
          _StreakChip(days: streak),
          const SizedBox(width: Insets.xs),
          IntrinsicWidth(
            child: _ActionPill(
              key: const ValueKey('counter-add-count'),
              icon: Icons.add_rounded,
              label: l10n.addCount,
              // With large text there is no room for the word.
              iconOnly: MediaQuery.textScalerOf(context).scale(1) > 1.3,
              tooltip: l10n.addCountManually,
              onTap: () => onMenu(_MenuAction.addCount),
            ),
          ),
          IconButton(
            tooltip: l10n.menu,
            icon: Icon(Icons.menu_rounded, color: palette.primaryText),
            onPressed: () => _openMenu(context),
          ),
        ],
      ),
    );
  }

  /// What the pills do not cover, as an action sheet.
  Future<void> _openMenu(BuildContext context) {
    final l10n = AppL10n.of(context);
    return showAppSheet<void>(
      context,
      builder: (sheetContext) {
        Widget tile(IconData icon, String label, _MenuAction action) {
          return ListTile(
            leading: Icon(icon),
            title: Text(label),
            onTap: () {
              Navigator.of(sheetContext).pop();
              onMenu(action);
            },
          );
        }

        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              tile(
                state.sessionRunning
                    ? Icons.stop_circle_outlined
                    : Icons.timer_outlined,
                state.sessionRunning ? l10n.endSession : l10n.startSession,
                _MenuAction.session,
              ),
              tile(
                Icons.library_music_outlined,
                l10n.chooseMusic,
                _MenuAction.chooseMusic,
              ),
              tile(
                Icons.flag_outlined,
                l10n.setDailyGoal,
                _MenuAction.dailyGoal,
              ),
              tile(
                Icons.refresh_rounded,
                l10n.resetCurrentMala,
                _MenuAction.resetMala,
              ),
              const Divider(height: 1),
              tile(
                Icons.format_list_bulleted_rounded,
                l10n.myMantras,
                _MenuAction.mantras,
              ),
              tile(
                Icons.auto_awesome_outlined,
                l10n.mySadhana,
                _MenuAction.sadhana,
              ),
              const SizedBox(height: Insets.lg),
            ],
          ),
        );
      },
    );
  }
}

class _StreakChip extends ConsumerWidget {
  const _StreakChip({required this.days});

  final int days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final countedToday = ref.watch(streakProvider).value?.countedToday ?? false;
    return Semantics(
      label: AppL10n.of(context).streakDays(days),
      excludeSemantics: true,
      child: StreakBadge(label: '$days', dimmed: !countedToday),
    );
  }
}

class _MantraChip extends ConsumerWidget {
  const _MantraChip({required this.state});

  final JaapState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;

    if (state.sessionRunning && state.sessionStartedAt != null) {
      return SessionPill(
        startedAt: state.sessionStartedAt!,
        count: state.sessionCount,
        onEnd: () => ref.read(jaapControllerProvider.notifier).endSession(),
      );
    }

    // The top bar names the mantra on one line and opens the picker; the
    // hero text below carries it in full, and stands in when it is hidden.
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: InkWell(
        onTap: () => showMantraPicker(context),
        borderRadius: BorderRadius.circular(Radii.pill),
        // Tall enough to be an easy tap target, without widening the chip.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Insets.md,
              vertical: Insets.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // The full mantra is shown large below; the chip caps its
                // growth so it stays readable beside the top bar's buttons.
                Flexible(
                  child: Text(
                    state.mantra.displayName(context),
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: 1.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.primaryText,
                    ),
                  ),
                ),
                const SizedBox(width: Insets.xs),
                Icon(
                  Icons.expand_more_rounded,
                  size: 20,
                  color: palette.tertiaryText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A slim line under the totals: how much of today's goal is done.
class _GoalBar extends StatelessWidget {
  const _GoalBar({required this.state});

  final JaapState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    if (state.dailyGoal <= 0) return const SizedBox.shrink();

    return SizedBox(
      width: 180,
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.pill),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: state.goalFraction, end: state.goalFraction),
              duration: Motion.medium,
              curve: Curves.easeOut,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 5,
                backgroundColor: palette.track,
                color: state.goalReached ? palette.success : palette.saffron,
              ),
            ),
          ),
          const SizedBox(height: Insets.sm),
          Text(
            state.goalReached
                ? l10n.goalReached
                : l10n.goalRemaining(state.goalRemaining),
            style: theme.textTheme.bodySmall?.copyWith(
              color: state.goalReached ? palette.success : palette.tertiaryText,
            ),
          ),
        ],
      ),
    );
  }
}
