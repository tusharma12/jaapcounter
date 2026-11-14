import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

import '../../../core/providers.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/day_key.dart';
import '../../festivals/domain/observance.dart';
import '../../festivals/presentation/observance_providers.dart';
import '../../settings/domain/app_settings.dart';
import '../../settings/presentation/settings_controller.dart';
import '../domain/reminder.dart';

/// Already-translated notification wording, handed in from the widget layer
/// because only it can reach the localisations.
@immutable
class ReminderCopy {
  const ReminderCopy({
    required this.jaapTitle,
    required this.jaapBody,
    required this.streakTitle,
    required this.streakBody,
    required this.goalTitle,
    required this.goalBody,
    this.observanceName,
    this.observanceBody,
    this.observanceEveBody,
  });

  /// An observance's name and its notification line, for Ekadashi and
  /// festival reminders. Absent, none are scheduled.
  final String Function(Observance)? observanceName;
  final String Function(String name)? observanceBody;

  /// The line for the note the evening before. Absent, none is scheduled.
  final String Function(String name)? observanceEveBody;

  final String jaapTitle;
  final String jaapBody;
  final String streakTitle;
  final String streakBody;
  final String goalTitle;
  final String goalBody;

  (String, String) forKind(ReminderKind kind) => switch (kind) {
    ReminderKind.jaap => (jaapTitle, jaapBody),
    ReminderKind.streak => (streakTitle, streakBody),
    ReminderKind.goal => (goalTitle, goalBody),
  };
}

final remindersProvider =
    AsyncNotifierProvider<RemindersController, List<Reminder>>(
      RemindersController.new,
    );

class RemindersController extends AsyncNotifier<List<Reminder>> {
  @override
  Future<List<Reminder>> build() => ref.watch(reminderRepositoryProvider).all();

  Future<Reminder> add(
    int minutes, {
    ReminderKind kind = ReminderKind.jaap,
  }) async {
    final reminder = await ref
        .read(reminderRepositoryProvider)
        .create(minutes: minutes, kind: kind);
    ref.invalidateSelf();
    return reminder;
  }

  Future<void> setEnabled(Reminder reminder, bool enabled) async {
    await ref
        .read(reminderRepositoryProvider)
        .update(reminder.copyWith(enabled: enabled));
    ref.invalidateSelf();
  }

  Future<void> setTime(Reminder reminder, int minutes) async {
    await ref
        .read(reminderRepositoryProvider)
        .update(reminder.copyWith(minutes: minutes));
    ref.invalidateSelf();
  }

  Future<void> remove(String id) async {
    await ref.read(reminderRepositoryProvider).delete(id);
    ref.invalidateSelf();
  }

  /// Creates or moves the one reminder of a kind - used for the streak and
  /// goal reminders, which are single switches in Settings.
  Future<void> setSingleton({
    required ReminderKind kind,
    required int minutes,
    required bool enabled,
  }) async {
    await ref
        .read(reminderRepositoryProvider)
        .upsertSingleton(kind: kind, minutes: minutes, enabled: enabled);
    ref.invalidateSelf();
  }

  /// First id for observance notifications; ordinary reminders stay below.
  static const int observanceIdBase = 0x10000000;

  /// First id for the notes the evening before an observance.
  static const int observanceEveIdBase = observanceIdBase + 0x1000;

  /// Ekadashi and festival days scheduled ahead. Even with a note the
  /// evening before each, this stays well under iOS's limit of 64 pending
  /// notifications, and it is topped up on every launch.
  static const int observancesAhead = 12;

  /// Rewrites the platform schedule from the stored reminders. Called after
  /// any change and whenever the app's language changes.
  Future<void> reschedule(ReminderCopy copy) async {
    final reminders = state.value ?? await future;
    final scheduled = [
      for (final reminder in reminders.where((r) => r.enabled))
        ScheduledReminder(
          id: reminder.notificationId,
          hour: reminder.hour,
          minute: reminder.minute,
          title: copy.forKind(reminder.kind).$1,
          body: copy.forKind(reminder.kind).$2,
        ),
      ..._observanceReminders(copy),
    ];
    await ref.read(notificationServiceProvider).sync(scheduled);
  }

  List<ScheduledReminder> _observanceReminders(ReminderCopy copy) {
    final name = copy.observanceName;
    final body = copy.observanceBody;
    if (name == null || body == null) return const [];
    final settings = ref.read(settingsProvider);
    if (!settings.festivalReminders) return const [];
    final upcoming = ref
        .read(observanceCalendarProvider)
        .upcoming(ref.read(clockProvider)(), withinDays: 120)
        .take(observancesAhead)
        .toList();
    final at = settings.observanceReminderMinutes;
    final eveBody = copy.observanceEveBody;
    const eve = AppSettings.observanceEveMinutes;
    return [
      for (final (i, observance) in upcoming.indexed) ...[
        if (settings.observanceEveReminder && eveBody != null)
          ScheduledReminder(
            id: observanceEveIdBase + i,
            hour: eve ~/ 60,
            minute: eve % 60,
            title: name(observance),
            body: eveBody(name(observance)),
            date: DayKeys.parse(DayKeys.addDays(observance.start, -1)),
          ),
        ScheduledReminder(
          id: observanceIdBase + i,
          hour: at ~/ 60,
          minute: at % 60,
          title: name(observance),
          body: body(name(observance)),
          date: DayKeys.parse(observance.start),
        ),
      ],
    ];
  }

  /// Turns the Ekadashi and festival notes on or off, asking for permission
  /// when they come on, and reschedules.
  Future<bool> setObservanceReminders(bool enabled, ReminderCopy copy) async {
    final granted = enabled ? await requestPermission() : true;
    await ref.read(settingsProvider.notifier).setFestivalReminders(enabled);
    await reschedule(copy);
    return granted;
  }

  /// True when the platform let us post notifications.
  Future<bool> requestPermission() =>
      ref.read(notificationServiceProvider).requestPermission();

  static const String _kLaunchSetupDone = 'reminders.launchSetupDone';

  /// The daily Jaap reminder time onboarding offers, 7:00 PM.
  static const int defaultMinutes = 19 * 60;

  /// Runs once, on the first launch after install (or after the update that
  /// added it): asks for notification permission. It never asks again.
  Future<void> setUpOnFirstLaunch() async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs.getBool(_kLaunchSetupDone) ?? false) return;
    await prefs.setBool(_kLaunchSetupDone, true);
    await requestPermission();
  }

  /// The reminder chosen in onboarding, set once as onboarding finishes. A
  /// Jaap reminder that already exists is left as it is.
  Future<void> setOnboardingReminder(int minutes, ReminderCopy copy) async {
    final existing = await future;
    if (existing.any((r) => r.kind == ReminderKind.jaap)) return;
    // No prompt if the launch prompt was already answered.
    await requestPermission();
    await add(minutes);
    await future;
    await reschedule(copy);
  }
}
