import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:japmala/core/providers.dart';
import 'package:japmala/core/services/notification_service.dart';
import 'package:japmala/features/reminders/domain/reminder.dart';
import 'package:japmala/features/reminders/presentation/reminder_controllers.dart';

import '../../support/test_harness.dart';

class _FakeNotifications extends NotificationService {
  List<ScheduledReminder> synced = const [];

  @override
  Future<void> sync(List<ScheduledReminder> reminders) async {
    synced = reminders;
  }

  @override
  Future<bool> requestPermission() async => true;
}

const _copy = ReminderCopy(
  jaapTitle: 'Jaap',
  jaapBody: 'Jaap body',
  streakTitle: 'Streak',
  streakBody: 'Streak body',
  goalTitle: 'Goal',
  goalBody: 'Goal body',
);

void main() {
  late _FakeNotifications notifications;
  late ProviderContainer container;
  late TestClock clock;

  setUp(() async {
    notifications = _FakeNotifications();
    clock = TestClock(DateTime(2026, 9, 3, 9));
    container = await createTestContainer(
      clock: clock,
      overrides: [notificationServiceProvider.overrideWithValue(notifications)],
    );
    final reminders = container.read(remindersProvider.notifier);
    await reminders.setSingleton(
      kind: ReminderKind.streak,
      minutes: 20 * 60,
      enabled: true,
    );
    await reminders.setSingleton(
      kind: ReminderKind.goal,
      minutes: 21 * 60,
      enabled: true,
    );
  });

  List<DateTime?> datesOf(String title) => notifications.synced
      .where((r) => r.title == title)
      .map((r) => r.date)
      .toList();

  test('with no Jaap today both reminders start today', () async {
    await container.read(remindersProvider.notifier).reschedule(_copy);

    expect(
      datesOf('Streak'),
      hasLength(RemindersController.conditionalDaysAhead),
    );
    expect(datesOf('Streak').first, DateTime(2026, 9, 3));
    expect(datesOf('Goal').first, DateTime(2026, 9, 3));
  });

  test('Jaap today drops today\'s streak reminder, not tomorrow\'s', () async {
    await container
        .read(jaapRepositoryProvider)
        .addBeads(mantraId: 'builtin.radha', delta: 5, at: clock());

    await container.read(remindersProvider.notifier).reschedule(_copy);

    expect(datesOf('Streak').first, DateTime(2026, 9, 4));
    expect(datesOf('Streak'), isNot(contains(DateTime(2026, 9, 3))));
    expect(
      datesOf('Goal').first,
      DateTime(2026, 9, 3),
      reason: 'five beads do not meet the goal',
    );
  });
}
