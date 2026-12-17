import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../core/utils/day_key.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/pill_tabs.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../l10n/app_localizations.dart';
import '../../mantras/domain/mantra.dart';
import '../../mantras/domain/mantra_names.dart';
import '../../mantras/presentation/mantra_controllers.dart';
import '../../sadhana/domain/streak.dart';
import '../../share/presentation/share_card.dart';
import '../../sadhana/presentation/sadhana_controllers.dart';
import '../../settings/presentation/settings_controller.dart';
import '../domain/progress_models.dart';
import 'progress_providers.dart';
import 'widgets/jaap_bar_chart.dart';
import 'widgets/milestones_card.dart';

/// "Am I becoming more consistent?" - that is the only question this screen
/// is built to answer, so it leads with the streak and milestones, then one
/// chart for the chosen period. Today's count is on the counter itself.
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final summary = ref.watch(progressSummaryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.progress),
        actions: [
          IconButton(
            tooltip: l10n.shareProgress,
            onPressed: () => showShareCardSheet(context),
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
      body: AsyncView<ProgressSummary>(
        value: summary,
        onRetry: () => ref.invalidate(progressSummaryProvider),
        builder: (context, data) => data.totalsByMantra.isEmpty
            ? EmptyState(
                glyph: '📿',
                title: l10n.noJaapYet,
                body: l10n.noJaapYetBody,
              )
            : _ProgressBody(data: data),
      ),
    );
  }
}

class _ProgressBody extends ConsumerWidget {
  const _ProgressBody({required this.data});

  final ProgressSummary data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final streak = ref.watch(streakProvider).value ?? StreakInfo.empty;
    final period = ref.watch(progressPeriodProvider);
    final mantras = ref.watch(mantraListProvider).value ?? const <Mantra>[];
    final graceDays = ref.watch(
      settingsProvider.select((s) => s.graceDaysEnabled),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Insets.page,
        Insets.sm,
        Insets.page,
        Insets.xxxl,
      ),
      children: [
        Center(
          child: StreakBadge(
            label: l10n.dayStreak(streak.current),
            dimmed: !streak.countedToday,
            large: true,
          ),
        ),
        if (graceDays && streak.current > 0) ...[
          const SizedBox(height: Insets.sm),
          Center(
            child: Text(
              l10n.graceDaysHeld(streak.graceDaysHeld),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.palette.secondaryText,
              ),
            ),
          ),
        ],
        const SizedBox(height: Insets.xl),

        // What has been achieved, all time.
        ScreenSectionTitle(l10n.milestones),
        MilestonesCard(streak: streak),
        const SizedBox(height: Insets.md),
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: l10n.totalJaap,
                value: Fmt.count(data.lifetimeTotal, locale),
              ),
            ),
            const SizedBox(width: Insets.md),
            Expanded(
              child: StatTile(
                label: l10n.totalMalas,
                value: Fmt.count(data.lifetimeMalas, locale),
              ),
            ),
          ],
        ),
        const SizedBox(height: Insets.xxl),

        // The chosen period: the chart and the figures that follow it.
        PillTabs<ProgressPeriod>(
          items: ProgressPeriod.values,
          selected: period,
          onSelected: ref.read(progressPeriodProvider.notifier).select,
          labelOf: (value) => switch (value) {
            ProgressPeriod.daily => l10n.filterDaily,
            ProgressPeriod.weekly => l10n.filterWeekly,
            ProgressPeriod.monthly => l10n.filterMonthly,
            ProgressPeriod.yearly => l10n.filterYearly,
          },
        ),
        const SizedBox(height: Insets.md),

        _PeriodBar(data: data, mantras: mantras),
        const SizedBox(height: Insets.md),

        _ChartCard(data: data, bridgedDays: streak.bridgedDays),
        const SizedBox(height: Insets.md),
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: l10n.dailyAverage,
                value: Fmt.count(data.dailyAverage.round(), locale),
              ),
            ),
            const SizedBox(width: Insets.md),
            Expanded(
              child: StatTile(
                label: l10n.activeDays,
                value: Fmt.count(data.activeDaysInRange, locale),
              ),
            ),
          ],
        ),

        if (data.mantraId == null && data.totalsByMantra.length > 1) ...[
          const SizedBox(height: Insets.xxl),
          ScreenSectionTitle(l10n.perMantra),
          AppCard(
            child: Column(
              children: [
                for (final entry in _sortedMantraTotals(context, mantras))
                  Padding(
                    padding: const EdgeInsets.only(bottom: Insets.md),
                    child: _MantraTotalRow(
                      name: entry.$1,
                      total: entry.$2,
                      fraction: data.lifetimeTotal == 0
                          ? 0
                          : entry.$2 / data.lifetimeTotal,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  List<(String, int)> _sortedMantraTotals(
    BuildContext context,
    List<Mantra> mantras,
  ) {
    final byId = {for (final mantra in mantras) mantra.id: mantra};
    final rows = <(String, int)>[
      for (final entry in data.totalsByMantra.entries)
        (byId[entry.key]?.displayName(context) ?? entry.key, entry.value),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return rows;
  }
}

/// "‹ 31 Aug – 6 Sep ›" and which mantra the figures are for.
class _PeriodBar extends ConsumerWidget {
  const _PeriodBar({required this.data, required this.mantras});

  final ProgressSummary data;
  final List<Mantra> mantras;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final anchor = ref.read(progressAnchorProvider.notifier);

    final label = switch (data.period) {
      ProgressPeriod.daily => DateFormat.MMMEd(locale).format(data.anchor),
      ProgressPeriod.weekly =>
        '${DateFormat.MMMd(locale).format(data.rangeStart)} – '
            '${DateFormat.MMMd(locale).format(data.rangeEnd)}',
      ProgressPeriod.monthly => Fmt.monthLabel(data.anchor, locale),
      ProgressPeriod.yearly => DateFormat.y(locale).format(data.anchor),
    };

    final byId = {for (final m in mantras) m.id: m};
    final filterName = data.mantraId == null
        ? l10n.allMantras
        : (byId[data.mantraId]?.displayName(context) ?? l10n.allMantras);

    return Row(
      children: [
        IconButton(
          tooltip: l10n.previousPeriod,
          onPressed: () => anchor.shift(-1),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: theme.textTheme.titleMedium),
          ),
        ),
        IconButton(
          tooltip: l10n.nextPeriod,
          onPressed: data.canGoForward ? () => anchor.shift(1) : null,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
        const SizedBox(width: Insets.sm),
        // Only worth offering once more than one mantra has been chanted.
        if (data.totalsByMantra.length > 1)
          Flexible(
            child: ActionChip(
              avatar: Icon(
                Icons.filter_list_rounded,
                size: 18,
                color: palette.secondaryText,
              ),
              label: Text(
                filterName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              // Compact, so "All mantras" fits beside the date range.
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: Insets.xs),
              labelPadding: const EdgeInsets.only(left: 2, right: Insets.xs),
              shape: const StadiumBorder(),
              side: BorderSide(
                color: data.mantraId == null
                    ? palette.divider
                    : palette.saffron,
              ),
              onPressed: () => _pickMantra(context, ref),
            ),
          ),
      ],
    );
  }

  Future<void> _pickMantra(BuildContext context, WidgetRef ref) async {
    final l10n = AppL10n.of(context);
    final byId = {for (final m in mantras) m.id: m};
    final chanted = [
      for (final id in data.totalsByMantra.keys)
        if (byId[id] != null) byId[id]!,
    ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final filter = ref.read(progressMantraFilterProvider.notifier);

    await showAppSheet<void>(
      context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Insets.page,
                  0,
                  Insets.page,
                  Insets.sm,
                ),
                child: Text(
                  l10n.showStatsFor,
                  style: Theme.of(sheetContext).textTheme.headlineSmall,
                ),
              ),
              for (final entry in <(String?, String)>[
                (null, l10n.allMantras),
                for (final m in chanted) (m.id, m.displayName(context)),
              ])
                ListTile(
                  title: Text(entry.$2),
                  trailing: entry.$1 == data.mantraId
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () {
                    filter.select(entry.$1);
                    Navigator.of(sheetContext).pop();
                  },
                ),
              const SizedBox(height: Insets.lg),
            ],
          ),
        ),
      ),
    );
  }
}

/// The period's bar chart and a line under it saying what the selected day or month holds.
class _ChartCard extends StatefulWidget {
  const _ChartCard({required this.data, required this.bridgedDays});

  final ProgressSummary data;
  final Set<String> bridgedDays;

  @override
  State<_ChartCard> createState() => _ChartCardState();
}

class _ChartCardState extends State<_ChartCard> {
  DateTime? _selected;

  @override
  void didUpdateWidget(_ChartCard old) {
    super.didUpdateWidget(old);
    // A different period, range or mantra starts from its own focus again.
    final a = old.data;
    final b = widget.data;
    if (a.period != b.period ||
        a.rangeStart != b.rangeStart ||
        a.mantraId != b.mantraId) {
      _selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final l10n = AppL10n.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context).toLanguageTag();

    final focus =
        data.buckets[data.focusIndex.clamp(0, data.buckets.length - 1)];
    final selected = _selected ?? focus.start;
    final selectedIndex = data.buckets.indexWhere((b) => b.start == selected);

    // What the selection line describes: a day, or a month on Yearly.
    String summaryFor(DateTime when, int index) {
      final (String label, int count) = switch (data.period) {
        ProgressPeriod.yearly when index >= 0 => (
          Fmt.monthLabel(when, locale),
          data.buckets[index].value,
        ),
        _ => (
          DateFormat.MMMEd(locale).format(when),
          data.totalsByDay[DayKeys.of(when)] ?? 0,
        ),
      };
      final malas = NumberFormat('0.#', locale).format(data.malasFor(count));
      return l10n.selectionSummary(label, Fmt.count(count, locale), malas);
    }

    final summary = summaryFor(selected, selectedIndex);
    final title = switch (data.period) {
      ProgressPeriod.daily => l10n.dailyJaap,
      ProgressPeriod.weekly => l10n.weeklyJaap,
      ProgressPeriod.monthly => l10n.monthlyJaap,
      ProgressPeriod.yearly => l10n.yearlyJaap,
    };
    // Days still to come hold nothing to read, so they are not stepped to.
    bool canSelect(int i) =>
        i >= 0 && i < data.buckets.length && !data.buckets[i].isFuture;
    void select(int i) => setState(() => _selected = data.buckets[i].start);
    String summaryAt(int i) => summaryFor(data.buckets[i].start, i);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              Text(
                Fmt.count(data.rangeTotal, locale),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: palette.secondaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: Insets.lg),
          // To a screen reader the chart is one adjustable control: swipe
          // up or down to move between days (months on Yearly), and it reads
          // the same line as the one shown under the bars.
          Semantics(
            label: title,
            value: summary,
            increasedValue: canSelect(selectedIndex + 1)
                ? summaryAt(selectedIndex + 1)
                : null,
            decreasedValue: canSelect(selectedIndex - 1)
                ? summaryAt(selectedIndex - 1)
                : null,
            onIncrease: canSelect(selectedIndex + 1)
                ? () => select(selectedIndex + 1)
                : null,
            onDecrease: canSelect(selectedIndex - 1)
                ? () => select(selectedIndex - 1)
                : null,
            excludeSemantics: true,
            child: JaapBarChart(
              buckets: data.buckets,
              selectedIndex: selectedIndex,
              onSelect: select,
            ),
          ),
          const SizedBox(height: Insets.md),
          // Already read as the chart's value.
          ExcludeSemantics(
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: Insets.lg,
                  vertical: Insets.sm,
                ),
                decoration: BoxDecoration(
                  color: palette.softSaffron,
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
                child: Text(
                  summary,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: palette.primaryText,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MantraTotalRow extends StatelessWidget {
  const _MantraTotalRow({
    required this.name,
    required this.total,
    required this.fraction,
  });

  final String name;
  final int total;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall,
              ),
            ),
            Text(Fmt.count(total, locale), style: theme.textTheme.bodyMedium),
          ],
        ),
        const SizedBox(height: Insets.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(Radii.pill),
          child: LinearProgressIndicator(
            value: fraction.clamp(0.0, 1.0),
            minHeight: 5,
            backgroundColor: palette.track,
            color: palette.saffron.withValues(alpha: 0.75),
          ),
        ),
      ],
    );
  }
}
