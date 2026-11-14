import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme/app_themes.dart';
import '../../features/settings/domain/app_settings.dart';
import '../../features/settings/domain/counter_background.dart';
import '../../features/settings/domain/mala_style.dart';
import '../constants/app_constants.dart';

/// Key-value preferences. Anything that is a user choice rather than user
/// data lives here; Jaap itself is never stored in preferences.
class SettingsService {
  SettingsService(this._prefs);

  final SharedPreferences _prefs;

  /// Written by versions that only knew light, dark and system; read once
  /// so an upgrade keeps the user's choice.
  static const _kLegacyThemeMode = 'settings.themeMode';
  static const _kThemeId = 'settings.themeId';
  static const _kBackground = 'settings.background';
  static const _kBackgroundPhoto = 'settings.backgroundPhoto';
  static const _kBackgroundDim = 'settings.backgroundDim';
  static const _kFallingMantra = 'settings.fallingMantra';
  static const _kMalaStyle = 'settings.malaStyle';
  static const _kLocale = 'settings.locale';
  static const _kHaptics = 'settings.haptics';
  static const _kSound = 'settings.sound';
  static const _kOnboarding = 'settings.onboardingComplete';
  static const _kActiveMantra = 'settings.activeMantraId';
  static const _kDailyGoal = 'settings.fallbackDailyGoal';
  static const _kKeepAwake = 'settings.keepScreenOnInMeditation';
  static const _kHardwareKeys = 'settings.hardwareKeyCounting';
  static const _kBeadMarker = 'settings.beadMarkerInterval';
  static const _kGraceDays = 'settings.graceDays';
  static const _kDateReminders = 'settings.dateReminders';
  static const _kFestivalDateReminders = 'settings.festivalDateReminders';
  // Older versions' separate switches, read once so an upgrade keeps them.
  static const _kFestivalReminders = 'settings.festivalReminders';
  static const _kEkadashiReminders = 'settings.ekadashiReminders';
  static const _kLockScreenCounter = 'settings.lockScreenCounter';
  static const _kUsageStats = 'settings.usageStats';
  static const _kAutoJaap = 'autoJaap.config';
  static const _kMeditationChant = 'meditation.chant';
  static const _kMeditationChantOn = 'meditation.chantOn';
  static const _kUserMusic = 'meditation.userMusic';
  static const _kCounterHintSeen = 'counter.hintSeen';
  static const _kHideMantra = 'counter.hideMantra';

  AppSettings read() {
    // The Panchang switch, which before the split also covered festivals.
    final dateReminders =
        _prefs.getBool(_kDateReminders) ??
        (_prefs.getBool(_kEkadashiReminders) ?? false) ||
            (_prefs.getBool(_kFestivalReminders) ?? false);
    return AppSettings(
      themeId:
          AppThemeId.tryParse(_prefs.getString(_kThemeId)) ??
          AppSettings.themeIdFromLegacyMode(
            _prefs.getString(_kLegacyThemeMode),
          ) ??
          AppThemeId.system,
      localeCode: _prefs.getString(_kLocale),
      hapticsEnabled: _prefs.getBool(_kHaptics) ?? true,
      soundEnabled: _prefs.getBool(_kSound) ?? false,
      onboardingComplete: _prefs.getBool(_kOnboarding) ?? false,
      activeMantraId: _prefs.getString(_kActiveMantra),
      fallbackDailyGoal:
          _prefs.getInt(_kDailyGoal) ?? AppConstants.defaultDailyGoal,
      keepScreenOnInMeditation: _prefs.getBool(_kKeepAwake) ?? true,
      background:
          CounterBackground.tryParse(_prefs.getString(_kBackground)) ??
          CounterBackground.none,
      backgroundPhotoPath: _prefs.getString(_kBackgroundPhoto),
      backgroundDim:
          (_prefs.getDouble(_kBackgroundDim) ??
                  AppSettings.defaultBackgroundDim)
              .clamp(
                AppSettings.minBackgroundDim,
                AppSettings.maxBackgroundDim,
              ),
      fallingMantra: _prefs.getBool(_kFallingMantra) ?? false,
      malaStyle:
          MalaStyle.tryParse(_prefs.getString(_kMalaStyle)) ?? MalaStyle.beads,
      hardwareKeyCounting: _prefs.getBool(_kHardwareKeys) ?? false,
      beadMarkerInterval: switch (_prefs.getInt(_kBeadMarker)) {
        final v? when AppSettings.beadMarkerIntervals.contains(v) => v,
        _ => 0,
      },
      graceDaysEnabled: _prefs.getBool(_kGraceDays) ?? true,
      dateReminders: dateReminders,
      festivalDateReminders:
          _prefs.getBool(_kFestivalDateReminders) ?? dateReminders,
      lockScreenCounter: _prefs.getBool(_kLockScreenCounter) ?? false,
      usageStats: _prefs.getBool(_kUsageStats) ?? true,
    );
  }

  Future<void> write(AppSettings settings) async {
    await _prefs.setString(_kThemeId, settings.themeId.name);
    await _prefs.remove(_kLegacyThemeMode);
    if (settings.localeCode == null) {
      await _prefs.remove(_kLocale);
    } else {
      await _prefs.setString(_kLocale, settings.localeCode!);
    }
    await _prefs.setBool(_kHaptics, settings.hapticsEnabled);
    await _prefs.setBool(_kSound, settings.soundEnabled);
    await _prefs.setBool(_kOnboarding, settings.onboardingComplete);
    if (settings.activeMantraId == null) {
      await _prefs.remove(_kActiveMantra);
    } else {
      await _prefs.setString(_kActiveMantra, settings.activeMantraId!);
    }
    await _prefs.setInt(_kDailyGoal, settings.fallbackDailyGoal);
    await _prefs.setBool(_kKeepAwake, settings.keepScreenOnInMeditation);
    await _prefs.setString(_kBackground, settings.background.name);
    if (settings.backgroundPhotoPath == null) {
      await _prefs.remove(_kBackgroundPhoto);
    } else {
      await _prefs.setString(_kBackgroundPhoto, settings.backgroundPhotoPath!);
    }
    await _prefs.setDouble(_kBackgroundDim, settings.backgroundDim);
    await _prefs.setBool(_kFallingMantra, settings.fallingMantra);
    await _prefs.setString(_kMalaStyle, settings.malaStyle.name);
    await _prefs.setBool(_kHardwareKeys, settings.hardwareKeyCounting);
    await _prefs.setInt(_kBeadMarker, settings.beadMarkerInterval);
    await _prefs.setBool(_kGraceDays, settings.graceDaysEnabled);
    await _prefs.setBool(_kDateReminders, settings.dateReminders);
    await _prefs.setBool(
      _kFestivalDateReminders,
      settings.festivalDateReminders,
    );
    await _prefs.setBool(_kLockScreenCounter, settings.lockScreenCounter);
    await _prefs.setBool(_kUsageStats, settings.usageStats);
  }

  /// Automatic Jaap preferences, stored as `[intervalMs, _, stopAfter, ...]`.
  /// The user's own recordings and uploads, as JSON objects.
  List<String> userMusic() => _prefs.getStringList(_kUserMusic) ?? const [];

  Future<void> setUserMusic(List<String> tracks) =>
      _prefs.setStringList(_kUserMusic, tracks);

  /// Whether the chosen chant starts by itself when meditation opens: on
  /// until the user presses Stop.
  bool meditationChantOn() => _prefs.getBool(_kMeditationChantOn) ?? true;

  Future<void> setMeditationChantOn(bool on) =>
      _prefs.setBool(_kMeditationChantOn, on);

  /// The background chant last chosen for meditation, or null if none yet.
  String? meditationChant() => _prefs.getString(_kMeditationChant);

  Future<void> setMeditationChant(String? id) => id == null
      ? _prefs.remove(_kMeditationChant)
      : _prefs.setString(_kMeditationChant, id);

  List<String> autoJaapConfig() => _prefs.getStringList(_kAutoJaap) ?? const [];

  Future<void> setAutoJaapConfig(List<String> values) =>
      _prefs.setStringList(_kAutoJaap, values);

  /// Whether the "tap anywhere" hint has done its job and can stay hidden.
  bool counterHintSeen() => _prefs.getBool(_kCounterHintSeen) ?? false;

  Future<void> setCounterHintSeen() => _prefs.setBool(_kCounterHintSeen, true);

  bool hideMantra() => _prefs.getBool(_kHideMantra) ?? false;

  Future<void> setHideMantra(bool hidden) =>
      _prefs.setBool(_kHideMantra, hidden);
}
