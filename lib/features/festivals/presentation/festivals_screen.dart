import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../core/utils/day_key.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../../reminders/presentation/reminder_controllers.dart';
import '../../reminders/presentation/reminders_screen.dart';
import '../../settings/presentation/settings_controller.dart';
import '../domain/observance.dart';
import 'observance_providers.dart';
import 'observances_card.dart';

/// What the Dates list can be narrowed to. Festivals include the sacred
/// months.
enum DateFilter {
  all,
  ekadashi,
  festivals,
  purnima,
  amavasya,
  pradosh,
  sankashti,
  shivaratri;

  bool matches(ObservanceKind kind) => switch (this) {
    all => true,
    ekadashi => kind == ObservanceKind.ekadashi,
    festivals =>
      kind == ObservanceKind.festival || kind == ObservanceKind.period,
    purnima => kind == ObservanceKind.purnima,
    amavasya => kind == ObservanceKind.amavasya,
    pradosh => kind == ObservanceKind.pradosh,
    sankashti => kind == ObservanceKind.sankashti,
    shivaratri => kind == ObservanceKind.shivaratri,
  };

  String label(AppL10n l10n) => switch (this) {
    all => l10n.filterAll,
    ekadashi => l10n.filterEkadashi,
    festivals => l10n.filterFestivals,
    purnima => l10n.vratPurnima,
    amavasya => l10n.vratAmavasya,
    pradosh => l10n.vratPradosh,
    sankashti => l10n.vratSankashti,
    shivaratri => l10n.vratShivaratri,
  };
}

/// Ekadashi, festivals and the monthly vrat days for the coming year, month
/// by month, with one switch for reminders. A tab of its own, and also
/// opened from Settings.
class FestivalsScreen extends ConsumerStatefulWidget {
  const FestivalsScreen({super.key});

  @override
  ConsumerState<FestivalsScreen> createState() => _FestivalsScreenState();
}

class _FestivalsScreenState extends ConsumerState<FestivalsScreen> {
  DateFilter _filter = DateFilter.all;

  /// Runs a reminder switch's change, warning if notifications are blocked.
  Future<void> _toggle(Future<bool> change) async {
    final l10n = AppL10n.of(context);
    final granted = await change;
    if (!granted && mounted) {
      showAppSnack(
        context,
        l10n.notificationsBlocked,
        duration: const Duration(seconds: 4),
      );
    }
  }

  /// The kinds of day to show, as an action sheet.
  Future<void> _pickFilter() {
    final l10n = AppL10n.of(context);
    return showAppSheet<void>(
      context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final filter in DateFilter.values)
                ListTile(
                  key: ValueKey('date-filter-${filter.name}'),
                  title: Text(filter.label(l10n)),
                  trailing: filter == _filter
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    setState(() => _filter = filter);
                  },
                ),
              const SizedBox(height: Insets.lg),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(remindersProvider.notifier);

    final byMonth = <DateTime, List<Observance>>{};
    for (final o in ref.watch(yearOfObservancesProvider)) {
      if (!_filter.matches(o.kind)) continue;
      final start = DayKeys.parse(o.start);
      byMonth.putIfAbsent(DateTime(start.year, start.month), () => []).add(o);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navDates)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, Insets.sm, 0, Insets.xxxl),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Insets.page),
            child: AppCardGroup(
              children: [
                SwitchListTile(
                  key: const ValueKey('date-reminders'),
                  secondary: Icon(
                    Icons.notifications_active_outlined,
                    color: palette.saffron,
                  ),
                  title: Text(l10n.dateReminders),
                  subtitle: Text(l10n.dateRemindersHint),
                  isThreeLine: true,
                  value: settings.dateReminders,
                  onChanged: (on) => _toggle(
                    controller.setDateReminders(
                      on,
                      RemindersScreen.copyFrom(l10n),
                    ),
                  ),
                ),
                SwitchListTile(
                  key: const ValueKey('festival-reminders'),
                  secondary: Icon(
                    Icons.local_florist_outlined,
                    color: palette.saffron,
                  ),
                  title: Text(l10n.festivalReminders),
                  subtitle: Text(l10n.festivalRemindersHint),
                  value: settings.festivalDateReminders,
                  onChanged: (on) => _toggle(
                    controller.setFestivalDateReminders(
                      on,
                      RemindersScreen.copyFrom(l10n),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Insets.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Insets.page),
            child: Material(
              key: const ValueKey('date-filter'),
              color: palette.saffron.withValues(alpha: 0.14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.md),
                side: BorderSide(color: palette.saffron),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                onTap: _pickFilter,
                leading: Icon(
                  Icons.filter_list_rounded,
                  color: palette.saffron,
                ),
                title: Text(
                  l10n.filterLabel,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        _filter.label(l10n),
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: palette.saffron,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    Icon(Icons.expand_more_rounded, color: palette.saffron),
                  ],
                ),
              ),
            ),
          ),
          if (byMonth.isEmpty)
            Padding(
              padding: const EdgeInsets.all(Insets.page),
              child: Text(
                l10n.observancesNone,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: palette.secondaryText),
              ),
            ),
          // The coming year, a card per month.
          for (final MapEntry(key: month, value: days) in byMonth.entries)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Insets.page,
                Insets.xl,
                Insets.page,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Insets.md,
                      0,
                      0,
                      Insets.sm,
                    ),
                    child: Text(
                      Fmt.monthLabel(month, locale).toUpperCase(),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: palette.secondaryText,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  ObservancesCard(observances: days, limit: days.length),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
