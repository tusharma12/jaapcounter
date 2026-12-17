import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/mantra_text.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_themes.dart';
import '../../../core/services/ambient_chant_service.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../jaap/presentation/counter_prefs.dart';
import '../../jaap/presentation/widgets/mala_ring.dart';
import '../../mantras/domain/mantra.dart';
import '../../mantras/presentation/mantra_controllers.dart';
import '../../meditation/presentation/music_controllers.dart';
import '../../meditation/presentation/music_playback.dart';
import '../../meditation/presentation/music_sheet.dart';
import '../../settings/presentation/appearance_sheets.dart';
import '../../mantras/presentation/mantra_editor_sheet.dart';
import '../../mantras/presentation/mantra_tile.dart';
import '../../sadhana/presentation/daily_goal_picker.dart';
import '../../settings/presentation/language_picker.dart';
import '../../settings/presentation/settings_controller.dart';
import '../../reminders/domain/reminder.dart';
import '../../reminders/presentation/reminder_controllers.dart';
import '../../reminders/presentation/reminders_screen.dart';
import '../../festivals/domain/observance.dart';
import '../../festivals/presentation/observance_names.dart';
import '../../festivals/presentation/observance_providers.dart';
import '../../festivals/presentation/observances_card.dart';
import '../../../core/constants/app_languages.dart';

/// One welcome, one tour of the features, then three that make the app the user's own:
/// which mantra they chant and how much each day. Then out of the way.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;
  int? _goal;
  bool _companionPrecached = false;

  /// The daily reminder set as onboarding finishes; null when switched off.
  TimeOfDay? _reminder = const TimeOfDay(
    hour: RemindersController.defaultMinutes ~/ 60,
    minute: RemindersController.defaultMinutes % 60,
  );

  /// Notes for Ekadashi and the monthly vrat days, and for festivals; both
  /// on unless switched off.
  TimeOfDay? _streakReminder = const TimeOfDay(
    hour: RemindersController.streakMinutes ~/ 60,
    minute: RemindersController.streakMinutes % 60,
  );

  /// Off to start with, so a new user is not sent three notes every evening.
  TimeOfDay? _goalReminder;
  bool _dateReminders = true;
  bool _festivalReminders = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Every page shows the companion, so it is loaded once up front rather
    // than popping in on whichever page happens to be first.
    if (!_companionPrecached) {
      _companionPrecached = true;
      precacheImage(const AssetImage(_companionAsset), context);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    // A goal the user set is kept; skipping keeps the default.
    final reminderCopy = RemindersScreen.copyFrom(AppL10n.of(context));
    final goal = _goal;
    if (goal != null) {
      await ref.read(settingsProvider.notifier).setFallbackDailyGoal(goal);
    }
    final reminder = _reminder;
    if (reminder != null) {
      await ref
          .read(remindersProvider.notifier)
          .setOnboardingReminder(
            reminder.hour * 60 + reminder.minute,
            reminderCopy,
          );
    }
    final reminders = ref.read(remindersProvider.notifier);
    for (final (kind, time) in [
      (ReminderKind.streak, _streakReminder),
      (ReminderKind.goal, _goalReminder),
    ]) {
      if (time != null) {
        await reminders.setOnboardingSingleton(
          kind,
          time.hour * 60 + time.minute,
          reminderCopy,
        );
      }
    }
    if (_dateReminders) {
      await reminders.setDateReminders(true, reminderCopy);
    }
    if (_festivalReminders) {
      await reminders.setFestivalDateReminders(true, reminderCopy);
    }
    await ref.read(settingsProvider.notifier).completeOnboarding();
    if (mounted) context.go('/jaap');
  }

  /// The first pages are only an introduction; the pages from here on make
  /// the app the user's own.
  static const int _firstPersonalPage = 2;

  /// Skipping the introduction lands on the personal steps, not out of
  /// onboarding, so a skipped tour does not also skip choosing a mantra.
  void _skip() {
    if (_page < _firstPersonalPage) {
      _goTo(_firstPersonalPage);
      return;
    }
    _finish();
  }

  /// Slides to [page], or jumps there when the system asks for less motion.
  void _goTo(int page) {
    if (Motion.reduced(context)) {
      _controller.jumpToPage(page);
      return;
    }
    _controller.animateToPage(
      page,
      duration: Motion.medium,
      curve: Curves.easeOutCubic,
    );
  }

  void _back() => _goTo(_page - 1);

  void _next(int total) {
    if (_page >= total - 1) {
      _finish();
      return;
    }
    _goTo(_page + 1);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;

    final mantra = ref.watch(activeMantraProvider);
    final pages = <Widget>[
      const _WelcomePage(),
      const _FeaturesPage(),
      const _LookPage(),
      const _MantraPage(),
      _GoalPage(
        goal: _goal ?? ref.watch(settingsProvider).fallbackDailyGoal,
        malaSize: mantra?.malaSize ?? AppConstants.defaultMalaSize,
        onChanged: (goal) => setState(() => _goal = goal),
      ),
      _RemindersPage(
        reminder: _reminder,
        onReminderChanged: (time) => setState(() => _reminder = time),
        streakReminder: _streakReminder,
        onStreakReminderChanged: (time) =>
            setState(() => _streakReminder = time),
        goalReminder: _goalReminder,
        onGoalReminderChanged: (time) => setState(() => _goalReminder = time),
        dateReminders: _dateReminders,
        onDateRemindersChanged: (on) => setState(() => _dateReminders = on),
        festivalReminders: _festivalReminders,
        onFestivalRemindersChanged: (on) =>
            setState(() => _festivalReminders = on),
      ),
    ];

    final isLast = _page == pages.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                // Keeps the Skip button where it is when Back is not shown.
                SizedBox(
                  width: 96,
                  child: _page > 0
                      ? Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            key: const ValueKey('onboarding-back'),
                            onPressed: _back,
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 16,
                            ),
                            label: Text(l10n.back),
                            style: TextButton.styleFrom(
                              foregroundColor: palette.secondaryText,
                            ),
                          ),
                        )
                      : null,
                ),
                const Spacer(),
                TextButton(
                  onPressed: _skip,
                  child: Text(
                    l10n.skip,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: palette.secondaryText,
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (page) => setState(() => _page = page),
                children: pages,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < pages.length; i++)
                  AnimatedContainer(
                    duration: Motion.fast,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 22 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == _page ? palette.saffron : palette.track,
                      borderRadius: BorderRadius.circular(Radii.pill),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(Insets.page),
              child: FilledButton(
                onPressed: () => _next(pages.length),
                child: Text(isLast ? l10n.startJap : l10n.next),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// JaapMitra's companion, a smiling elder with his mala, on every onboarding
/// page so the app introduces itself once and consistently.
class _Companion extends StatelessWidget {
  const _Companion({this.height = 96});

  final double height;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Image.asset(
        _companionAsset,
        height: height,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

const _companionAsset = 'assets/branding/companion.png';

/// The companion beside the app's own counter, counting up once, so the
/// first page says plainly that this is a jaap counter.
class _CompanionCounter extends StatelessWidget {
  const _CompanionCounter();

  static const double _height = 180;
  static const double _ring = 92;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ExcludeSemantics(
      child: SizedBox(
        width: 250,
        height: _height,
        child: Stack(
          children: [
            const Positioned(
              left: 0,
              bottom: 0,
              // The companion art is wider than tall; keep it clear of the ring.
              child: _Companion(height: _height * 0.82),
            ),
            Positioned(
              right: 0,
              top: 4,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: palette.card,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 27),
                  duration: Motion.of(
                    context,
                    const Duration(milliseconds: 1800),
                  ),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    final beads = value.round();
                    return MalaRing(
                      beads: beads,
                      malaSize: AppConstants.defaultMalaSize,
                      diameter: _ring,
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: MalaRingLabel(
                          beads: beads,
                          malaSize: AppConstants.defaultMalaSize,
                          compact: true,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One welcome page in place of three: what the app is, then the two things
/// it does for you.
class _WelcomePage extends StatelessWidget {
  const _WelcomePage();

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;

    Widget point(IconData icon, String title, String body) => Padding(
      padding: const EdgeInsets.only(top: Insets.xl),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: palette.saffron, size: 28),
            const SizedBox(width: Insets.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    body,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: palette.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: Insets.xxl),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const _CompanionCounter(),
              const SizedBox(height: Insets.xxl),
              Text(
                l10n.onb1Title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineLarge,
              ),
              const SizedBox(height: Insets.md),
              Text(
                l10n.onb1Body,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: palette.secondaryText,
                ),
              ),
              point(
                Icons.local_fire_department_outlined,
                l10n.onb2Title,
                l10n.onb2Body,
              ),
              point(
                Icons.self_improvement_rounded,
                l10n.onb3Title,
                l10n.onb3Body,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the app can do beyond counting, so a new user meets the features
/// they would otherwise only find by wandering through Settings.
class _FeaturesPage extends StatelessWidget {
  const _FeaturesPage();

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final features = <(IconData, String)>[
      (Icons.play_circle_outline_rounded, l10n.autoJaap),
      (Icons.library_music_outlined, l10n.ownMusicTitle),
      (Icons.music_note_outlined, l10n.soundsFeatureTitle),
      (Icons.local_fire_department_outlined, l10n.graceDays),
      (Icons.nightlight_outlined, l10n.navDates),
      if (Platform.isIOS)
        (Icons.phonelink_lock_outlined, l10n.lockScreenCounter),
      (Icons.widgets_outlined, l10n.homeScreenWidget),
    ];

    return ListView(
      padding: _pagePadding,
      children: [
        _StepHeader(title: l10n.onbFeaturesTitle, body: l10n.onbFeaturesBody),
        const SizedBox(height: Insets.xl),
        for (final (icon, title) in features)
          Padding(
            padding: const EdgeInsets.only(bottom: Insets.sm),
            child: Material(
              color: context.palette.card,
              borderRadius: BorderRadius.circular(Radii.md),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Insets.lg,
                  vertical: Insets.md,
                ),
                child: Row(
                  children: [
                    Icon(icon, color: context.palette.saffron, size: 24),
                    const SizedBox(width: Insets.lg),
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// How the counter looks and sounds, chosen up front so these are not
/// switches to hunt for later. Each is saved as it is picked.
class _LookPage extends ConsumerWidget {
  const _LookPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final settings = ref.watch(settingsProvider);
    final hideMantra = ref.watch(hideMantraProvider);
    final music = ref.watch(musicPlaybackProvider);
    final mine = ref.watch(userMusicProvider).value ?? const [];

    String musicName() {
      final id = music.selectedId;
      if (id == null) return l10n.off[0] + l10n.off.substring(1).toLowerCase();
      final bundled = AmbientChantService.byId(id);
      if (bundled != null) return bundled.label;
      for (final track in mine) {
        if ('$userTrackPrefix${track.id}' == id) return track.name;
      }
      return l10n.off[0] + l10n.off.substring(1).toLowerCase();
    }

    /// Picking music here is a preview: it plays while the list is open and
    /// stops when it closes, but the choice stays for everywhere else.
    Future<void> chooseMusic() async {
      final notifier = ref.read(musicPlaybackProvider.notifier);
      await showAppSheet<void>(
        context,
        builder: (_) => MusicSheet(
          selected: () => ref.read(musicPlaybackProvider).selectedId,
          playing: () => ref.read(musicPlaybackProvider).playing,
          onChoose: (id, {required play}) => notifier.choose(id, play: play),
        ),
      );
      if (ref.read(musicPlaybackProvider).playing) await notifier.stop();
    }

    return ListView(
      padding: _pagePadding,
      children: [
        _StepHeader(
          title: l10n.onbLookTitle,
          body: l10n.onbLookBody,
          showCompanion: false,
        ),
        const SizedBox(height: Insets.xl),
        const _LanguageRow(),
        const SizedBox(height: Insets.xl),
        _PickerRow(
          key: const ValueKey('onb-theme'),
          icon: Icons.palette_outlined,
          label: l10n.theme,
          value: themeName(l10n, settings.themeId),
          onTap: () => showThemePicker(context),
        ),
        const SizedBox(height: Insets.lg),
        SwitchListTile(
          key: const ValueKey('onb-show-mantra'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.showMantraOnCounter),
          value: !hideMantra,
          onChanged: (show) => ref.read(hideMantraProvider.notifier).set(!show),
        ),
        SwitchListTile(
          key: const ValueKey('onb-falling-mantra'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.fallingMantra),
          value: settings.fallingMantra,
          onChanged: ref.read(settingsProvider.notifier).setFallingMantra,
        ),
        ListTile(
          key: const ValueKey('onb-music'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.playMusicWhileChanting),
          subtitle: Text(musicName()),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: chooseMusic,
        ),
      ],
    );
  }
}

/// The same margins on every step, so the titles line up as the pages turn.
const _pagePadding = EdgeInsets.fromLTRB(
  Insets.page,
  Insets.lg,
  Insets.page,
  Insets.lg,
);

/// A title and a line of guidance above the personal steps.
class _StepHeader extends StatelessWidget {
  const _StepHeader({
    required this.title,
    required this.body,
    this.showCompanion = true,
  });

  final String title;
  final String body;

  /// Off where the page already has the companion elsewhere or needs the room.
  final bool showCompanion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        if (showCompanion) ...[
          const _Companion(height: 72),
          const SizedBox(height: Insets.md),
        ],
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: Insets.sm),
        Text(
          body,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: context.palette.secondaryText,
          ),
        ),
      ],
    );
  }
}

/// The app's language, and with it how the mantra names read. Chosen on the
/// step before the mantra list, so the list is legible the moment it appears.
/// A tap opens the full list in a sheet.
class _LanguageRow extends ConsumerWidget {
  const _LanguageRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(settingsProvider.select((s) => s.localeCode));
    // Shows the device's own language until the user picks one explicitly.
    final code = locale ?? Localizations.localeOf(context).languageCode;
    return _PickerRow(
      key: const ValueKey('onb-language'),
      icon: Icons.translate_rounded,
      label: AppL10n.of(context).language,
      value: AppLanguages.names[code] ?? AppLanguages.names['en']!,
      onTap: () => showLanguagePicker(context, ref, includeSystem: false),
    );
  }
}

/// A setting shown as its name and current value; a tap opens a sheet of the
/// choices. Used for the language and the theme, which have too many options
/// to list on the page.
class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(Radii.md),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(icon, color: palette.saffron),
        title: Text(label),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: palette.saffron),
            ),
            const SizedBox(width: Insets.xs),
            Icon(Icons.chevron_right_rounded, color: palette.tertiaryText),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

/// Which mantra the counter opens on. A tap chooses it at once, so even a
/// user who skips from here starts on the mantra they picked.
class _MantraPage extends ConsumerWidget {
  const _MantraPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final palette = context.palette;
    final mantras = customFirst(
      ref.watch(mantraListProvider).value ?? const [],
    );
    final active = ref.watch(activeMantraProvider);
    final controller = ref.read(mantraListProvider.notifier);

    // One scrolling list for the whole page. The header and the seven
    // language chips take real room on a phone; if only the mantras below them
    // scrolled, they would be left a thin strip to move in.
    return ListView(
      padding: _pagePadding,
      children: [
        _StepHeader(title: l10n.onbMantraTitle, body: l10n.onbMantraBody),
        const SizedBox(height: Insets.lg),
        AddOwnMantraTile(
          onTap: () async {
            final created = await showMantraEditor(context);
            if (created != null) await controller.setActive(created.id);
          },
        ),
        const SizedBox(height: Insets.sm),
        for (final mantra in mantras)
          Padding(
            padding: const EdgeInsets.only(bottom: Insets.sm),
            child: Material(
              color: mantra.id == active?.id
                  ? palette.softSaffron
                  : palette.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.md),
                side: BorderSide(
                  color: mantra.id == active?.id
                      ? palette.saffron
                      : palette.divider,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                title: MantraText(
                  mantra,
                  size: 19,
                  maxLines: 2,
                  align: TextAlign.start,
                  color: palette.primaryText,
                ),
                trailing: mantra.id == active?.id
                    ? Icon(Icons.check_circle_rounded, color: palette.saffron)
                    : null,
                onTap: () => controller.setActive(mantra.id),
              ),
            ),
          ),
      ],
    );
  }
}

/// How much to chant each day, in malas or in Jaap.
class _GoalPage extends StatelessWidget {
  const _GoalPage({
    required this.goal,
    required this.malaSize,
    required this.onChanged,
  });

  final int goal;
  final int malaSize;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return SingleChildScrollView(
      padding: _pagePadding,
      child: Column(
        children: [
          _StepHeader(
            title: l10n.onbGoalTitle,
            body: l10n.onbGoalBody,
            showCompanion: false,
          ),
          const SizedBox(height: Insets.xl),
          DailyGoalPicker(
            // The mantra chosen a page back sets what a mala is.
            key: ValueKey(malaSize),
            value: goal,
            malaSize: malaSize,
            onChanged: onChanged,
          ),
          const SizedBox(height: Insets.xl),
        ],
      ),
    );
  }
}

/// The daily Jaap reminder, and the notes before Panchang days and festivals.
class _RemindersPage extends ConsumerWidget {
  const _RemindersPage({
    required this.reminder,
    required this.onReminderChanged,
    required this.streakReminder,
    required this.onStreakReminderChanged,
    required this.goalReminder,
    required this.onGoalReminderChanged,
    required this.dateReminders,
    required this.onDateRemindersChanged,
    required this.festivalReminders,
    required this.onFestivalRemindersChanged,
  });

  /// The daily reminder time, or null when the switch is off.
  final TimeOfDay? reminder;
  final ValueChanged<TimeOfDay?> onReminderChanged;

  /// The streak and goal reminder times, or null when off.
  final TimeOfDay? streakReminder;
  final ValueChanged<TimeOfDay?> onStreakReminderChanged;
  final TimeOfDay? goalReminder;
  final ValueChanged<TimeOfDay?> onGoalReminderChanged;

  /// Whether the Panchang and festival reminders will be switched on.
  final bool dateReminders;
  final ValueChanged<bool> onDateRemindersChanged;
  final bool festivalReminders;
  final ValueChanged<bool> onFestivalRemindersChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final palette = context.palette;
    final coming = ref.watch(upcomingObservancesProvider);
    bool isFestival(Observance o) =>
        o.kind == ObservanceKind.festival || o.kind == ObservanceKind.period;
    final nextPanchang = coming.where((o) => !isFestival(o)).firstOrNull;
    final nextFestival = coming.where(isFestival).firstOrNull;

    /// A reminder at a time of day: a switch, and the time, which a tap on
    /// the row changes.
    Widget timeRow({
      required Key key,
      required IconData icon,
      required String title,
      required TimeOfDay? time,
      required int whenOn,
      required ValueChanged<TimeOfDay?> onChanged,
    }) => Padding(
      padding: const EdgeInsets.only(top: Insets.sm),
      child: Material(
        key: key,
        color: palette.card,
        borderRadius: BorderRadius.circular(Radii.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.md),
          onTap: time == null
              ? null
              : () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: time,
                    helpText: l10n.reminderTime,
                  );
                  if (picked != null) onChanged(picked);
                },
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(
              horizontal: Insets.lg,
              vertical: Insets.sm,
            ),
            child: Row(
              children: [
                Icon(icon, color: palette.saffron),
                const SizedBox(width: Insets.md),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(
                  time == null ? l10n.off : time.format(context),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: time == null
                        ? palette.secondaryText
                        : palette.saffron,
                  ),
                ),
                const SizedBox(width: Insets.sm),
                Switch(
                  value: time != null,
                  onChanged: (on) => onChanged(
                    on
                        ? TimeOfDay(hour: whenOn ~/ 60, minute: whenOn % 60)
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    /// A reminder row: what it covers, then the next date it will ring for.
    Widget reminderRow({
      required Key key,
      required IconData icon,
      required String title,
      required String hint,
      required Observance? next,
      required bool value,
      required ValueChanged<bool> onChanged,
    }) => Padding(
      padding: const EdgeInsets.only(top: Insets.sm),
      child: Material(
        key: key,
        color: palette.card,
        borderRadius: BorderRadius.circular(Radii.md),
        clipBehavior: Clip.antiAlias,
        child: SwitchListTile(
          secondary: Icon(icon, color: palette.saffron),
          title: Text(title, style: Theme.of(context).textTheme.titleMedium),
          subtitle: Text(
            next == null
                ? hint
                : '$hint\n'
                      '${l10n.nextObservance(observanceName(l10n, next), observanceDates(context, next))}',
          ),
          isThreeLine: true,
          value: value,
          onChanged: onChanged,
        ),
      ),
    );

    return SingleChildScrollView(
      padding: _pagePadding,
      child: Column(
        children: [
          _StepHeader(
            title: l10n.onbRemindersTitle,
            body: l10n.onbRemindersBody,
            showCompanion: false,
          ),
          const SizedBox(height: Insets.xl),
          timeRow(
            key: const ValueKey('onboarding-reminder'),
            icon: Icons.alarm_rounded,
            title: l10n.dailyJaapReminder,
            time: reminder,
            whenOn: RemindersController.defaultMinutes,
            onChanged: onReminderChanged,
          ),
          timeRow(
            key: const ValueKey('onboarding-streak-reminder'),
            icon: Icons.local_fire_department_outlined,
            title: l10n.streakReminder,
            time: streakReminder,
            whenOn: RemindersController.streakMinutes,
            onChanged: onStreakReminderChanged,
          ),
          timeRow(
            key: const ValueKey('onboarding-goal-reminder'),
            icon: Icons.flag_outlined,
            title: l10n.goalReminder,
            time: goalReminder,
            whenOn: RemindersController.goalMinutes,
            onChanged: onGoalReminderChanged,
          ),
          reminderRow(
            key: const ValueKey('onboarding-date-reminders'),
            icon: Icons.notifications_active_outlined,
            title: l10n.dateReminders,
            hint: l10n.dateRemindersHint,
            next: nextPanchang,
            value: dateReminders,
            onChanged: onDateRemindersChanged,
          ),
          reminderRow(
            key: const ValueKey('onboarding-festival-reminders'),
            icon: Icons.local_florist_outlined,
            title: l10n.festivalReminders,
            hint: l10n.festivalRemindersHint,
            next: nextFestival,
            value: festivalReminders,
            onChanged: onFestivalRemindersChanged,
          ),
          const SizedBox(height: Insets.xl),
        ],
      ),
    );
  }
}
