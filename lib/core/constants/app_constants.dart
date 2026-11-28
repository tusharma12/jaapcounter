/// Values that shape behaviour rather than looks.
abstract final class AppConstants {
  /// Mala sizes offered as presets. Anything else is entered as "Custom".
  static const List<int> malaSizePresets = [27, 54, 108];
  static const int defaultMalaSize = 108;
  static const int minMalaSize = 1;
  static const int maxMalaSize = 10000;

  /// Daily goal presets, in Jaap.
  static const List<int> dailyGoalPresets = [27, 54, 108, 216, 324, 1008];
  static const int defaultDailyGoal = 108;

  /// Sankalp duration presets, in days.
  static const List<int> sankalpDurationPresets = [21, 40, 108];
  static const int maxSankalpDays = 1008;

  /// Consecutive taps land in one ledger row while they fall inside this
  /// window, which keeps the database small without losing a single bead:
  /// each tap still writes through, it just increments an existing row.
  static const Duration ledgerCoalesceWindow = Duration(minutes: 2);

  static const int backupSchemaVersion = 1;
  static const String backupFilePrefix = 'japmala-backup';

  static const String supportEmail = 'codivolabs@gmail.com';
  static const String privacyPolicyUrl =
      'https://jaapmitra.codivolabs.com/privacy';
  static const String termsUrl = 'https://jaapmitra.codivolabs.com/terms';

  /// Where to follow the app and its developer.
  static const String instagramUrl = 'https://www.instagram.com/jaapmitra.app/';
  static const String instagramHandle = '@jaapmitra.app';
  static const String facebookUrl = 'https://www.facebook.com/jaapmitra.app';
  static const String facebookHandle = 'jaapmitra.app';
  static const String websiteUrl = 'https://jaapmitra.codivolabs.com/';
  static const String websiteHandle = 'jaapmitra.codivolabs.com';
  static const String developerUrl = 'https://codivolabs.com/';
  static const String developerHandle = 'codivolabs.com';
  static const String androidStoreUrl =
      'https://play.google.com/store/apps/details?id=com.naamjapcounter.smaran';
  /// No country or name in the path: Apple opens each user's own store.
  static const String iosStoreUrl = 'https://apps.apple.com/app/id6816732989';

  /// Opens the App Store's review box directly.
  static const String iosReviewUrl = '$iosStoreUrl?action=write-review';
}
