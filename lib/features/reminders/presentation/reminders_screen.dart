import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/async_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../festivals/presentation/observance_names.dart';
import '../../festivals/presentation/observance_providers.dart';
import '../../festivals/presentation/observances_card.dart';
import '../../settings/presentation/settings_controller.dart';
import '../domain/reminder.dart';
import 'reminder_controllers.dart';

/// Daily nudges, and the notes for Ekadashi and festivals. Deliberately
/// plain: a list of times, each of which can be switched off without being
/// deleted.
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  static ReminderCopy copyFrom(AppL10n l10n) => ReminderCopy(
    jaapTitle: l10n.reminderNotificationTitle,
    jaapBody: l10n.reminderNotificationBody,
    streakTitle: l10n.streakNotificationTitle,
    streakBody: l10n.streakNotificationBody,
    goalTitle: l10n.goalNotificationTitle,
    goalBody: l10n.goalNotificationBody,
    observanceName: (o) => observanceName(l10n, o),
    observanceBody: l10n.festivalNotificationBody,
    observanceEveBody: l10n.festivalEveNotificationBody,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final reminders = ref.watch(remindersProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.jaapReminders)),
      body: AsyncView<List<Reminder>>(
        value: reminders,
        onRetry: () => ref.invalidate(remindersProvider),
        builder: (context, all) {
          final jaapReminders = all
              .where((r) => r.kind == ReminderKind.jaap)
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              Insets.page,
              Insets.sm,
              Insets.page,
              Insets.xxxl * 2,
            ),
            children: [
              _Header(l10n.everyDay),
              if (jaapReminders.isEmpty)
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.noRemindersTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: Insets.xs),
                      Text(
                        l10n.noRemindersBody,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: context.palette.secondaryText,
                        ),
                      ),
                    ],
                  ),
                )
              else
                AppCardGroup(
                  children: [
                    for (final reminder in jaapReminders)
                      _ReminderRow(reminder: reminder),
                  ],
                ),
              const SizedBox(height: Insets.xl),
              _Header(l10n.upcomingObservances),
              const _ObservanceReminders(),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addReminder(context, ref),
        icon: const Icon(Icons.add_alarm_rounded),
        label: Text(l10n.addReminder),
      ),
    );
  }

  Future<void> _addReminder(BuildContext context, WidgetRef ref) async {
    final l10n = AppL10n.of(context);
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 7, minute: 0),
      helpText: l10n.reminderTime,
    );
    if (picked == null) return;

    final controller = ref.read(remindersProvider.notifier);
    final granted = await controller.requestPermission();
    await controller.add(picked.hour * 60 + picked.minute);
    await controller.reschedule(copyFrom(l10n));

    if (!granted && context.mounted) _showBlocked(context);
  }
}

void _showBlocked(BuildContext context) => showAppSnack(
  context,
  AppL10n.of(context).notificationsBlocked,
  duration: const Duration(seconds: 4),
);

class _Header extends StatelessWidget {
  const _Header(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Insets.md, Insets.sm, 0, Insets.sm),
    child: Text(
      label.toUpperCase(),
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: context.palette.secondaryText,
        letterSpacing: 1,
      ),
    ),
  );
}

/// The switch for Ekadashi and festival notes, when they come, and the next
/// few days they will come on.
class _ObservanceReminders extends ConsumerWidget {
  const _ObservanceReminders();

  static const int _shown = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final palette = context.palette;
    final settings = ref.watch(settingsProvider);
    final upcoming = ref.watch(upcomingObservancesProvider).take(_shown);
    final controller = ref.read(remindersProvider.notifier);
    final on = settings.festivalReminders;
    final minutes = settings.observanceReminderMinutes;
    final time = TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);

    Future<void> reschedule() =>
        controller.reschedule(RemindersScreen.copyFrom(l10n));

    return AppCardGroup(
      children: [
        SwitchListTile(
          key: const ValueKey('observance-reminders'),
          secondary: Icon(Icons.nightlight_outlined, color: palette.saffron),
          title: Text(l10n.festivalReminders),
          subtitle: Text(l10n.festivalRemindersHint),
          value: on,
          onChanged: (enabled) async {
            final granted = await controller.setObservanceReminders(
              enabled,
              RemindersScreen.copyFrom(l10n),
            );
            if (!granted && context.mounted) _showBlocked(context);
          },
        ),
        if (on) ...[
          ListTile(
            key: const ValueKey('observance-time'),
            leading: Icon(Icons.wb_twilight_rounded, color: palette.saffron),
            title: Text(l10n.observanceReminderOnTheDay),
            trailing: Text(
              time.format(context),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: palette.saffron),
            ),
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: time,
                helpText: l10n.reminderTime,
              );
              if (picked == null) return;
              await ref
                  .read(settingsProvider.notifier)
                  .setObservanceReminderMinutes(
                    picked.hour * 60 + picked.minute,
                  );
              await reschedule();
            },
          ),
          SwitchListTile(
            key: const ValueKey('observance-eve'),
            secondary: Icon(Icons.bedtime_outlined, color: palette.saffron),
            title: Text(l10n.observanceEveReminder),
            subtitle: Text(l10n.observanceEveReminderHint),
            value: settings.observanceEveReminder,
            onChanged: (enabled) async {
              await ref
                  .read(settingsProvider.notifier)
                  .setObservanceEveReminder(enabled);
              await reschedule();
            },
          ),
        ],
        for (final observance in upcoming)
          ListTile(
            dense: true,
            leading: Icon(Icons.event_outlined, color: palette.tertiaryText),
            title: Text(observanceName(l10n, observance)),
            subtitle: Text(observanceDates(context, observance)),
          ),
      ],
    );
  }
}

class _ReminderRow extends ConsumerWidget {
  const _ReminderRow({required this.reminder});

  final Reminder reminder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final palette = context.palette;
    final theme = Theme.of(context);
    final time = TimeOfDay(hour: reminder.hour, minute: reminder.minute);
    final controller = ref.read(remindersProvider.notifier);

    return ListTile(
      title: Text(
        time.format(context),
        style: theme.textTheme.titleLarge?.copyWith(
          color: reminder.enabled ? palette.primaryText : palette.tertiaryText,
        ),
      ),
      subtitle: Text(l10n.everyDay),
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: time,
          helpText: l10n.reminderTime,
        );
        if (picked == null) return;
        await controller.setTime(reminder, picked.hour * 60 + picked.minute);
        await controller.reschedule(RemindersScreen.copyFrom(l10n));
      },
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Switch(
            value: reminder.enabled,
            onChanged: (enabled) async {
              if (enabled) await controller.requestPermission();
              await controller.setEnabled(reminder, enabled);
              await controller.reschedule(RemindersScreen.copyFrom(l10n));
            },
          ),
          IconButton(
            tooltip: l10n.delete,
            onPressed: () async {
              await controller.remove(reminder.id);
              await controller.reschedule(RemindersScreen.copyFrom(l10n));
            },
            icon: Icon(Icons.close_rounded, color: palette.tertiaryText),
          ),
        ],
      ),
    );
  }
}
