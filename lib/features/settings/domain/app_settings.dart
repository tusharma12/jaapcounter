import 'package:flutter/material.dart';

import '../../../app/theme/app_themes.dart';
import '../../../core/constants/app_constants.dart';
import 'counter_background.dart';
import 'mala_style.dart';

@immutable
class AppSettings {
  const AppSettings({
    this.themeId = AppThemeId.system,
    this.localeCode,
    this.hapticsEnabled = true,
    this.soundEnabled = false,
    this.onboardingComplete = false,
    this.activeMantraId,
    this.fallbackDailyGoal = AppConstants.defaultDailyGoal,
    this.keepScreenOnInMeditation = true,
    this.background = CounterBackground.none,
    this.backgroundPhotoPath,
    this.backgroundDim = defaultBackgroundDim,
    this.fallingMantra = false,
    this.malaStyle = MalaStyle.beads,
    this.hardwareKeyCounting = false,
    this.beadMarkerInterval = 0,
    this.graceDaysEnabled = true,
    this.dateReminders = false,
    this.festivalDateReminders = false,
    this.lockScreenCounter = false,
    this.usageStats = true,
  });

  /// Choices for [beadMarkerInterval]; 0 means off.
  static const List<int> beadMarkerIntervals = [0, 27, 54];

  static const double defaultBackgroundDim = 0.45;

  /// A date's notes: 7:00 PM the evening before, and 6:00 AM on the day.
  static const int observanceEveMinutes = 19 * 60;
  static const int observanceDayMinutes = 6 * 60;
  static const double minBackgroundDim = 0.0;
  static const double maxBackgroundDim = 0.85;

  final AppThemeId themeId;

  /// `null` follows the device language.
  final String? localeCode;

  final bool hapticsEnabled;
  final bool soundEnabled;
  final bool onboardingComplete;

  /// The mantra the counter opens on.
  final String? activeMantraId;

  /// Daily goal used when no Sadhana is active.
  final int fallbackDailyGoal;

  final bool keepScreenOnInMeditation;

  /// What is drawn behind the counter.
  final CounterBackground background;

  /// The copied photo, inside the app's own documents directory. Only
  /// meaningful when [background] is [CounterBackground.photo].
  final String? backgroundPhotoPath;

  /// How much of the theme's background colour is laid over the picture, so
  /// the mantra and count stay readable on a busy photo.
  final double backgroundDim;

  /// Each bead sends the mantra drifting down behind the counter.
  final bool fallingMantra;

  /// Beads or a plain ring, on the counter and in meditation.
  final MalaStyle malaStyle;

  /// Volume buttons, a headset button or a Bluetooth clicker count a bead,
  /// for chanting with eyes closed or the phone in a pocket.
  final bool hardwareKeyCounting;

  /// A distinct knock every this many beads within a mala, so the user can
  /// feel a quarter or half mala without looking. 0 is off.
  final int beadMarkerInterval;

  /// Whether held grace days can bridge a missed day in the streak.
  final bool graceDaysEnabled;

  /// Panchang reminders: a note the evening before and on the morning of
  /// Ekadashi and the monthly vrat days.
  final bool dateReminders;

  /// The same for festivals and sacred months.
  final bool festivalDateReminders;

  /// A +1 button on the lock screen, kept in step with the counter. A
  /// per-device choice, so it is not part of a backup.
  final bool lockScreenCounter;

  /// Anonymous usage analytics: which screens and features get used, never
  /// what is chanted. A per-device choice, so it is not part of a backup.
  final bool usageStats;

  Locale? get locale => localeCode == null ? null : Locale(localeCode!);

  /// Light or dark as far as the platform is concerned.
  ThemeMode get themeMode => switch (AppThemeSpec.of(themeId)?.brightness) {
    null => ThemeMode.system,
    Brightness.light => ThemeMode.light,
    Brightness.dark => ThemeMode.dark,
  };

  AppSettings copyWith({
    AppThemeId? themeId,
    Object? localeCode = _sentinel,
    bool? hapticsEnabled,
    bool? soundEnabled,
    bool? onboardingComplete,
    Object? activeMantraId = _sentinel,
    int? fallbackDailyGoal,
    bool? keepScreenOnInMeditation,
    CounterBackground? background,
    Object? backgroundPhotoPath = _sentinel,
    double? backgroundDim,
    bool? fallingMantra,
    MalaStyle? malaStyle,
    bool? hardwareKeyCounting,
    int? beadMarkerInterval,
    bool? graceDaysEnabled,
    bool? dateReminders,
    bool? festivalDateReminders,
    bool? lockScreenCounter,
    bool? usageStats,
  }) {
    return AppSettings(
      themeId: themeId ?? this.themeId,
      localeCode: localeCode == _sentinel
          ? this.localeCode
          : localeCode as String?,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      activeMantraId: activeMantraId == _sentinel
          ? this.activeMantraId
          : activeMantraId as String?,
      fallbackDailyGoal: fallbackDailyGoal ?? this.fallbackDailyGoal,
      keepScreenOnInMeditation:
          keepScreenOnInMeditation ?? this.keepScreenOnInMeditation,
      background: background ?? this.background,
      backgroundPhotoPath: backgroundPhotoPath == _sentinel
          ? this.backgroundPhotoPath
          : backgroundPhotoPath as String?,
      backgroundDim: backgroundDim ?? this.backgroundDim,
      fallingMantra: fallingMantra ?? this.fallingMantra,
      malaStyle: malaStyle ?? this.malaStyle,
      hardwareKeyCounting: hardwareKeyCounting ?? this.hardwareKeyCounting,
      beadMarkerInterval: beadMarkerInterval ?? this.beadMarkerInterval,
      graceDaysEnabled: graceDaysEnabled ?? this.graceDaysEnabled,
      dateReminders: dateReminders ?? this.dateReminders,
      festivalDateReminders:
          festivalDateReminders ?? this.festivalDateReminders,
      lockScreenCounter: lockScreenCounter ?? this.lockScreenCounter,
      usageStats: usageStats ?? this.usageStats,
    );
  }

  /// Maps the light/dark/system choice older versions stored onto a theme.
  static AppThemeId? themeIdFromLegacyMode(String? mode) => switch (mode) {
    'light' => AppThemeId.white,
    'dark' => AppThemeId.black,
    'system' => AppThemeId.system,
    _ => null,
  };

  /// Parses the `settings` section of a backup. Anything missing or of the
  /// wrong type falls back to [fallback], so an older backup still restores.
  ///
  /// The counter background is deliberately not part of a backup: a photo
  /// lives on this device only.
  factory AppSettings.fromJson(
    Map<String, Object?> json, {
    required AppSettings fallback,
  }) {
    T? read<T>(String key) {
      final value = json[key];
      return value is T ? value : null;
    }

    return fallback.copyWith(
      themeId:
          AppThemeId.tryParse(read<String>('themeId')) ??
          themeIdFromLegacyMode(read<String>('themeMode')),
      localeCode: json.containsKey('localeCode')
          ? read<String>('localeCode')
          : fallback.localeCode,
      hapticsEnabled: read<bool>('hapticsEnabled'),
      soundEnabled: read<bool>('soundEnabled'),
      activeMantraId: json.containsKey('activeMantraId')
          ? read<String>('activeMantraId')
          : fallback.activeMantraId,
      fallbackDailyGoal: read<int>('fallbackDailyGoal'),
      keepScreenOnInMeditation: read<bool>('keepScreenOnInMeditation'),
      fallingMantra: read<bool>('fallingMantra'),
      malaStyle: MalaStyle.tryParse(read<String>('malaStyle')),
      hardwareKeyCounting: read<bool>('hardwareKeyCounting'),
      beadMarkerInterval: _validInterval(read<int>('beadMarkerInterval')),
      graceDaysEnabled: read<bool>('graceDaysEnabled'),
      // Older backups had separate Ekadashi and festival switches.
      dateReminders:
          read<bool>('dateReminders') ??
          _anyTrue(
            read<bool>('ekadashiReminders'),
            read<bool>('festivalReminders'),
          ),
      // Before festivals had their own switch, the one switch covered them.
      festivalDateReminders:
          read<bool>('festivalDateReminders') ??
          read<bool>('dateReminders') ??
          read<bool>('festivalReminders'),
    );
  }

  Map<String, Object?> toJson() => {
    'themeId': themeId.name,
    // Still written so an older version restoring this backup keeps the
    // closest light/dark choice.
    'themeMode': themeMode.name,
    'localeCode': localeCode,
    'hapticsEnabled': hapticsEnabled,
    'soundEnabled': soundEnabled,
    'activeMantraId': activeMantraId,
    'fallbackDailyGoal': fallbackDailyGoal,
    'keepScreenOnInMeditation': keepScreenOnInMeditation,
    'fallingMantra': fallingMantra,
    'malaStyle': malaStyle.name,
    'hardwareKeyCounting': hardwareKeyCounting,
    'beadMarkerInterval': beadMarkerInterval,
    'graceDaysEnabled': graceDaysEnabled,
    'dateReminders': dateReminders,
    'festivalDateReminders': festivalDateReminders,
  };

  /// True if either is, null if both are unknown.
  static bool? _anyTrue(bool? a, bool? b) =>
      a == null && b == null ? null : (a ?? false) || (b ?? false);

  static int? _validInterval(int? value) =>
      beadMarkerIntervals.contains(value) ? value : null;

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.themeId == themeId &&
      other.localeCode == localeCode &&
      other.hapticsEnabled == hapticsEnabled &&
      other.soundEnabled == soundEnabled &&
      other.onboardingComplete == onboardingComplete &&
      other.activeMantraId == activeMantraId &&
      other.fallbackDailyGoal == fallbackDailyGoal &&
      other.keepScreenOnInMeditation == keepScreenOnInMeditation &&
      other.background == background &&
      other.backgroundPhotoPath == backgroundPhotoPath &&
      other.backgroundDim == backgroundDim &&
      other.fallingMantra == fallingMantra &&
      other.malaStyle == malaStyle &&
      other.hardwareKeyCounting == hardwareKeyCounting &&
      other.beadMarkerInterval == beadMarkerInterval &&
      other.graceDaysEnabled == graceDaysEnabled &&
      other.dateReminders == dateReminders &&
      other.festivalDateReminders == festivalDateReminders &&
      other.lockScreenCounter == lockScreenCounter &&
      other.usageStats == usageStats;

  @override
  int get hashCode => Object.hashAll([
    themeId,
    localeCode,
    hapticsEnabled,
    soundEnabled,
    onboardingComplete,
    activeMantraId,
    fallbackDailyGoal,
    keepScreenOnInMeditation,
    background,
    backgroundPhotoPath,
    backgroundDim,
    fallingMantra,
    malaStyle,
    hardwareKeyCounting,
    beadMarkerInterval,
    graceDaysEnabled,
    dateReminders,
    festivalDateReminders,
    lockScreenCounter,
    usageStats,
  ]);
}

const Object _sentinel = Object();
