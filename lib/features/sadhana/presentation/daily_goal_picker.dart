import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../../mantras/presentation/mantra_editor_sheet.dart';
import '../../settings/presentation/settings_controller.dart';
import 'sadhana_controllers.dart';

/// "11 malas a day · 1,188 Jaap", or "500 Jaap per day" when the goal is not
/// a whole number of malas.
String goalLabel(AppL10n l10n, int goal, int malaSize, String locale) {
  if (malaSize > 0 && goal > 0 && goal % malaSize == 0) {
    return l10n.goalMalasPerDay(goal ~/ malaSize, Fmt.count(goal, locale));
  }
  return l10n.jaapPerDay(goal);
}

enum _Unit { malas, jaap }

/// A daily goal chosen from four common vows, in malas or in Jaap, or set by
/// hand. Either way the value is Jaap (beads), so the rest of the app never
/// has to know how it was picked; malas are converted with the mantra's own
/// [malaSize].
class DailyGoalPicker extends StatefulWidget {
  const DailyGoalPicker({
    required this.value,
    required this.malaSize,
    required this.onChanged,
    super.key,
  });

  final int value;
  final int malaSize;
  final ValueChanged<int> onChanged;

  /// Common vows: 16 is the daily round count for the Hare Krishna
  /// Mahamantra, 11 a traditional count for most others.
  static const List<int> malaPresets = [1, 3, 11, 16];

  /// The same four steps counted in Jaap.
  static const List<int> jaapPresets = [54, 108, 324, 1008];

  @override
  State<DailyGoalPicker> createState() => _DailyGoalPickerState();
}

class _DailyGoalPickerState extends State<DailyGoalPicker> {
  // Opens in malas, unless the goal is not a whole number of them.
  late _Unit _unit = _wholeMalas ? _Unit.malas : _Unit.jaap;

  int get _size => widget.malaSize <= 0 ? 108 : widget.malaSize;
  bool get _wholeMalas => widget.value % _size == 0;

  /// The preset the goal matches, or null for a goal set by hand.
  int? get _preset {
    if (_unit == _Unit.jaap) {
      return DailyGoalPicker.jaapPresets.contains(widget.value)
          ? widget.value
          : null;
    }
    if (!_wholeMalas) return null;
    final malas = widget.value ~/ _size;
    return DailyGoalPicker.malaPresets.contains(malas) ? malas : null;
  }

  Future<void> _custom() async {
    final l10n = AppL10n.of(context);
    final malas = _unit == _Unit.malas;
    final value = await showNumberPrompt(
      context,
      title: malas ? l10n.malasPerDay : l10n.numberOfJaap,
      initialValue: malas
          ? (widget.value / _size).ceil().clamp(1, 1000)
          : widget.value,
      min: 1,
      max: malas ? 1000 : 100000,
      invalidMessage: malas ? l10n.malasPerDay : l10n.numberOfJaap,
    );
    if (value != null) widget.onChanged(malas ? value * _size : value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final malas = _unit == _Unit.malas;
    final preset = _preset;
    final presets = malas
        ? DailyGoalPicker.malaPresets
        : DailyGoalPicker.jaapPresets;
    final levels = [
      l10n.goalBeginner,
      l10n.goalSteady,
      l10n.goalTraditional,
      l10n.goalDevoted,
    ];

    Widget card(int i) {
      final v = presets[i];
      return Expanded(
        child: _GoalCard(
          title: malas
              ? l10n.malaCount(v)
              : '${Fmt.count(v, locale)} ${l10n.goalUnitJaap}',
          subtitle: levels[i],
          selected: preset == v,
          onTap: () => widget.onChanged(malas ? v * _size : v),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<_Unit>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: _Unit.malas, label: Text(l10n.goalUnitMalas)),
            ButtonSegment(value: _Unit.jaap, label: Text(l10n.goalUnitJaap)),
          ],
          selected: {_unit},
          onSelectionChanged: (selection) {
            final next = selection.first;
            setState(() => _unit = next);
            // Moving to malas rounds up to the next whole mala, so the goal
            // shown is always one the unit can express.
            if (next == _Unit.malas && !_wholeMalas) {
              widget.onChanged((widget.value / _size).ceil() * _size);
            }
          },
        ),
        const SizedBox(height: Insets.md),
        Row(
          children: [
            card(0),
            const SizedBox(width: Insets.sm),
            card(1),
          ],
        ),
        const SizedBox(height: Insets.sm),
        Row(
          children: [
            card(2),
            const SizedBox(width: Insets.sm),
            card(3),
          ],
        ),
        const SizedBox(height: Insets.sm),
        _GoalCard(
          key: const ValueKey('goal-custom'),
          title: l10n.customGoal,
          // A goal set by hand shows what it is; otherwise just the prompt.
          subtitle: preset == null
              ? goalLabel(l10n, widget.value, _size, locale)
              : null,
          selected: preset == null,
          icon: Icons.edit_outlined,
          onTap: _custom,
        ),
        if (preset != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: Insets.xs,
              top: Insets.sm,
            ),
            child: Text(
              goalLabel(l10n, widget.value, _size, locale),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: palette.secondaryText),
            ),
          ),
      ],
    );
  }
}

/// One choice in the goal picker: a bordered card, filled when chosen.
class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.icon,
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? palette.softSaffron : palette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          side: BorderSide(
            color: selected ? palette.saffron : palette.divider,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Insets.lg,
              vertical: Insets.md,
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: palette.saffron),
                  const SizedBox(width: Insets.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: selected
                                ? palette.primaryText
                                : palette.secondaryText,
                          ),
                        ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: palette.saffron,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the picker on the standing daily goal and saves the choice. An
/// active Sankalp follows it, so "today's goal" means the same everywhere.
Future<void> editDailyGoal(
  BuildContext context,
  WidgetRef ref, {
  required int malaSize,
}) async {
  final value = await showDailyGoalSheet(
    context,
    initial: ref.read(settingsProvider).fallbackDailyGoal,
    malaSize: malaSize,
  );
  if (value == null) return;
  await ref.read(settingsProvider.notifier).setFallbackDailyGoal(value);
  final sadhana = ref.read(activeSadhanaProvider).value;
  if (sadhana != null) {
    await ref
        .read(activeSadhanaProvider.notifier)
        .save(sadhana.copyWith(dailyGoal: value));
  }
}

/// The picker in a sheet with a Save button; returns the new goal in Jaap.
Future<int?> showDailyGoalSheet(
  BuildContext context, {
  required int initial,
  required int malaSize,
}) {
  return showAppSheet<int>(
    context,
    builder: (sheetContext) => _GoalSheet(initial: initial, malaSize: malaSize),
  );
}

class _GoalSheet extends StatefulWidget {
  const _GoalSheet({required this.initial, required this.malaSize});

  final int initial;
  final int malaSize;

  @override
  State<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<_GoalSheet> {
  late int _goal = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Insets.page,
          0,
          Insets.page,
          Insets.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.setDailyGoal,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: Insets.xl),
            DailyGoalPicker(
              value: _goal,
              malaSize: widget.malaSize,
              onChanged: (v) => setState(() => _goal = v),
            ),
            const SizedBox(height: Insets.xxl),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(_goal),
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}
