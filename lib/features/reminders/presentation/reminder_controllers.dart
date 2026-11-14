import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

import '../../../core/providers.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/day_key.dart';
import '../../festivals/domain/observance.dart';
import '../../festivals/presentation/observance_providers.dart';
import '../../jaap/presentation/jaap_controller.dart';
import '../../jaap/presentation/jaap_state.dart';
import '../../sadhana/presentation/sadhana_controllers.dart';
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

  /// Days with an observance scheduled ahead. Two notes each keeps this at
  /// 30, well under iOS's limit of 64 pending notifications, and it is
  /// topped up on every launch.
  static const int observancesAhead = 15;

  /// Rewrites the platform schedule from the stored reminders. Called after
  /// any change and whenever the app's language changes.
  Future<void> reschedule(ReminderCopy copy) async {
    // Always the latest list: a change invalidates it, and `state` can still
    // hold the one before.
    final reminders = await future;
    final today = await _today();
    final scheduled = [
      // The daily nudge repeats; streak and goal notes are only for days
      // when there is still something to do, so they are laid out day by day.
      for (final reminder in reminders.where(
        (r) => r.enabled && r.kind == ReminderKind.jaap,
      ))
        ScheduledReminder(
          id: reminder.notificationId,
          hour: reminder.hour,
          minute: reminder.minute,
          title: copy.forKind(reminder.kind).$1,
          body: copy.forKind(reminder.kind).$2,
        ),
      for (final reminder in reminders.where(
        (r) => r.enabled && r.kind != ReminderKind.jaap,
      ))
        ..._conditionalReminders(reminder, copy, today),
      ..._observanceReminders(copy),
    ];
    await ref.read(notificationServiceProvider).sync(scheduled);
  }

  /// First id for the streak and goal notes, one per day ahead.
  static const int conditionalIdBase = observanceIdBase + 0x2000;

  /// Days of streak and goal notes laid out ahead; opening the app tops it
  /// up, and today's is left out once there is nothing left to nudge about.
  static const int conditionalDaysAhead = 7;

  /// Whether today already has Jaap, and whether its goal is met.
  Future<({bool chanted, bool goalMet})> _today() async {
    final day = DayKeys.of(ref.read(clockProvider)());
    JaapState? live;
    if (ref.exists(jaapControllerProvider)) {
      // Beads on screen may still be on their way to the database.
      final controller = ref.read(jaapControllerProvider.notifier);
      await controller.flushPendingWrites();
      live = ref.read(jaapControllerProvider).value;
    }
    final stored = await ref.read(jaapRepositoryProvider).dayTotal(day);
    final chanted = stored > 0 || (live != null && live.todayTotal > 0);
    final goalMet = live != null
        ? live.dailyGoal > 0 && live.todayTotal >= live.dailyGoal
        : stored >= ref.read(dailyGoalProvider);
    return (chanted: chanted, goalMet: goalMet);
  }

  /// The streak reminder is for a day with no Jaap yet, and the goal
  /// reminder for a day whose goal is not met. Today's is dropped once it no
  /// longer applies; the days after it are always laid out.
  List<ScheduledReminder> _conditionalReminders(
    Reminder reminder,
    ReminderCopy copy,
    ({bool chanted, bool goalMet}) today,
  ) {
    final done = reminder.kind == ReminderKind.streak
        ? today.chanted
        : today.goalMet;
    final base =
        conditionalIdBase + (reminder.kind == ReminderKind.streak ? 0 : 0x100);
    final first = DayKeys.dateOnly(ref.read(clockProvider)());
    final (title, body) = copy.forKind(reminder.kind);
    return [
      for (var i = done ? 1 : 0; i < conditionalDaysAhead; i++)
        ScheduledReminder(
          id: base + i,
          hour: reminder.hour,
          minute: reminder.minute,
          title: title,
          body: body,
          date: DayKeys.parse(DayKeys.addDays(DayKeys.of(first), i)),
        ),
    ];
  }

  List<ScheduledReminder> _observanceReminders(ReminderCopy copy) {
    final name = copy.observanceName;
    final body = copy.observanceBody;
    final eveBody = copy.observanceEveBody;
    if (name == null || body == null || eveBody == null) return const [];
    final settings = ref.read(settingsProvider);
    if (!settings.dateReminders && !settings.festivalDateReminders) {
      return const [];
    }

    // One note per day, naming everything that falls on it, so Pradosh and
    // Shivaratri on the same evening do not ring twice.
    final byDay = <String, List<String>>{};
    for (final o
        in ref
            .read(observanceCalendarProvider)
            .upcoming(ref.read(clockProvider)(), withinDays: 120)) {
      final festival =
          o.kind == ObservanceKind.festival || o.kind == ObservanceKind.period;
      if (!(festival
          ? settings.festivalDateReminders
          : settings.dateReminders)) {
        continue;
      }
      byDay.putIfAbsent(o.start, () => []).add(name(o));
    }
    final days = byDay.entries.take(observancesAhead).toList();

    const eve = AppSettings.observanceEveMinutes;
    const morning = AppSettings.observanceDayMinutes;
    return [
      for (final (i, MapEntry(key: day, value: names)) in days.indexed) ...[
        ScheduledReminder(
          id: observanceEveIdBase + i,
          hour: eve ~/ 60,
          minute: eve % 60,
          title: names.join(' · '),
          body: eveBody(names.join(', ')),
          date: DayKeys.parse(DayKeys.addDays(day, -1)),
        ),
        ScheduledReminder(
          id: observanceIdBase + i,
          hour: morning ~/ 60,
          minute: morning % 60,
          title: names.join(' · '),
          body: body(names.join(', ')),
          date: DayKeys.parse(day),
        ),
      ],
    ];
  }

  /// Turns the festival reminders on or off, as [setDateReminders] does.
  Future<bool> setFestivalDateReminders(bool enabled, ReminderCopy copy) async {
    final granted = enabled ? await requestPermission() : true;
    await ref.read(settingsProvider.notifier).setFestivalDateReminders(enabled);
    await reschedule(copy);
    return granted;
  }

  /// Turns the Panchang reminders on or off, asking for permission when they
  /// come on, and reschedules. Returns false if notifications are blocked.
  Future<bool> setDateReminders(bool enabled, ReminderCopy copy) async {
    final granted = enabled ? await requestPermission() : true;
    await ref.read(settingsProvider.notifier).setDateReminders(enabled);
    await reschedule(copy);
    return granted;
  }

  /// True when the platform let us post notifications.
  Future<bool> requestPermission() =>
      ref.read(notificationServiceProvider).requestPermission();

  static const String _kLaunchSetupDone = 'reminders.launchSetupDone';

  /// The daily Jaap reminder time onboarding offers, 7:00 PM.
  static const int defaultMinutes = 19 * 60;

  /// Default times for the streak and goal reminders: after the daily one,
  /// so the evening's notes do not arrive together.
  static const int streakMinutes = 20 * 60;
  static const int goalMinutes = 21 * 60;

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
  /// Turns on the streak or goal reminder chosen in onboarding, unless one
  /// is already set up.
  Future<void> setOnboardingSingleton(
    ReminderKind kind,
    int minutes,
    ReminderCopy copy,
  ) async {
    final existing = await future;
    if (existing.any((r) => r.kind == kind)) return;
    await requestPermission();
    await setSingleton(kind: kind, minutes: minutes, enabled: true);
    await future;
    await reschedule(copy);
  }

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
