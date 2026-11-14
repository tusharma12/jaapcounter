// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppL10nEn extends AppL10n {
  AppL10nEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Naam Jaap Counter: JaapMitra';

  @override
  String get tagline => 'Bhakti Ka Sathi, Har Din';

  @override
  String get brandName => 'JaapMitra';

  @override
  String get brandTagline => 'Bhakti Ka Sathi';

  @override
  String get navJaap => 'Jaap';

  @override
  String get navProgress => 'Progress';

  @override
  String get navStories => 'Stories';

  @override
  String get navDates => 'Festival Dates';

  @override
  String get navSettings => 'Settings';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get close => 'Close';

  @override
  String get next => 'Next';

  @override
  String get skip => 'Skip';

  @override
  String get back => 'Back';

  @override
  String get retry => 'Retry';

  @override
  String get custom => 'Custom';

  @override
  String get active => 'Active';

  @override
  String get off => 'OFF';

  @override
  String get somethingWentWrong => 'Something went wrong';

  @override
  String get tapToCount => 'TAP TO COUNT';

  @override
  String get todaysJaap => 'Today\'s Jaap';

  @override
  String get undo => 'Undo';

  @override
  String get malaComplete => 'Mala Complete';

  @override
  String malasCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Malas completed',
      one: '1 Mala completed',
    );
    return '$_temp0';
  }

  @override
  String jaapCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString Jaap';
  }

  @override
  String get resetCurrentMala => 'Reset today\'s mala';

  @override
  String get resetCurrentMalaBody =>
      'The beads counted in this mala will be removed. Completed malas are kept.';

  @override
  String get addCountManually => 'Add count manually';

  @override
  String get addCount => 'Add count';

  @override
  String get numberOfJaap => 'Number of Jaap';

  @override
  String get meditationMode => 'Meditation mode';

  @override
  String get startSession => 'Start session';

  @override
  String get endSession => 'End session';

  @override
  String sessionSummary(int jaap, int minutes) {
    return '$jaap Jaap in $minutes min';
  }

  @override
  String get myMantras => 'My Mantras';

  @override
  String get addMantra => 'Add Mantra';

  @override
  String get editMantra => 'Edit Mantra';

  @override
  String get malaSize => 'Mala Size';

  @override
  String beads(int count) {
    return '$count beads';
  }

  @override
  String get malaSizeInvalid => 'Mala size must be between 1 and 10,000';

  @override
  String get deleteMantraTitle => 'Delete mantra?';

  @override
  String deleteMantraBody(String name) {
    return '\"$name\" will be removed. Your recorded Jaap history is kept.';
  }

  @override
  String get optional => 'optional';

  @override
  String get mySadhana => 'My Sadhana';

  @override
  String get todaysGoal => 'Today\'s Goal';

  @override
  String get complete => 'Complete';

  @override
  String dayStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Day Streak',
      one: '1 Day Streak',
    );
    return '$_temp0';
  }

  @override
  String get bestStreak => 'Best streak';

  @override
  String sankalpDays(int days) {
    return '$days DAY SANKALP';
  }

  @override
  String dayXofY(int current, int total) {
    return 'Day $current / $total';
  }

  @override
  String daysCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days completed',
      one: '1 day completed',
    );
    return '$_temp0';
  }

  @override
  String startedOn(String date) {
    return 'Started $date';
  }

  @override
  String get createNewSankalp => 'Create New Sankalp';

  @override
  String get createSankalp => 'Create Sankalp';

  @override
  String get chooseMantra => 'Choose Mantra';

  @override
  String get dailyGoal => 'Daily Goal';

  @override
  String get duration => 'Duration';

  @override
  String durationDays(int days) {
    return '$days days';
  }

  @override
  String get reminder => 'Reminder';

  @override
  String get beginSadhana => 'Begin Sadhana';

  @override
  String get noSankalpTitle => 'Begin a Sankalp';

  @override
  String get noSankalpBody =>
      'A Sankalp is a vow to chant a set number of Jaap every day for a chosen number of days.';

  @override
  String get endSankalp => 'End Sankalp';

  @override
  String get endSankalpBody =>
      'Your progress will be kept, but the Sankalp will no longer be active.';

  @override
  String jaapPerDay(int count) {
    return '$count Jaap per day';
  }

  @override
  String goalRemaining(int count) {
    return '$count to go';
  }

  @override
  String get goalReached => 'Daily goal reached';

  @override
  String get goalReachedAutoBody =>
      'Auto Jaap is paused. Keep going or stop here?';

  @override
  String get keepGoing => 'Continue';

  @override
  String get setDailyGoal => 'Set daily goal';

  @override
  String get sadhanaGoals => 'Sadhana Goals';

  @override
  String get progress => 'Progress';

  @override
  String get filterDaily => 'Daily';

  @override
  String get filterWeekly => 'Weekly';

  @override
  String get filterMonthly => 'Monthly';

  @override
  String get filterYearly => 'Yearly';

  @override
  String get totalJaap => 'Total Jaap';

  @override
  String get totalMalas => 'Total Malas';

  @override
  String get weeklyJaap => 'Weekly Jaap';

  @override
  String get monthlyJaap => 'Monthly Jaap';

  @override
  String get yearlyJaap => 'Yearly Jaap';

  @override
  String ofGoal(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '/ $countString Goal';
  }

  @override
  String get noJaapYet => 'No Jaap recorded yet';

  @override
  String get noJaapYetBody =>
      'Your first bead is the beginning of the journey.';

  @override
  String get dailyAverage => 'Daily average';

  @override
  String get activeDays => 'Active days';

  @override
  String get perMantra => 'By mantra';

  @override
  String get stories => 'Stories';

  @override
  String get storiesSubtitle => 'Short stories for reflection';

  @override
  String get popular => 'Popular';

  @override
  String get read => 'Read';

  @override
  String get listen => 'Listen';

  @override
  String get stopListening => 'Stop';

  @override
  String get textSize => 'Text Size';

  @override
  String get favorite => 'Favorite';

  @override
  String get favorites => 'Favorites';

  @override
  String get share => 'Share';

  @override
  String get all => 'All';

  @override
  String minRead(int minutes) {
    return '$minutes min read';
  }

  @override
  String get noFavoritesTitle => 'No favourites yet';

  @override
  String get noFavoritesBody => 'Tap the heart on a story to keep it here.';

  @override
  String get noStoriesFound => 'No stories found';

  @override
  String get settings => 'Settings';

  @override
  String get sectionJaap => 'JAAP';

  @override
  String get sectionReminders => 'REMINDERS';

  @override
  String get sectionAppearance => 'APPEARANCE';

  @override
  String get sectionBackup => 'BACKUP';

  @override
  String get sectionSupport => 'SUPPORT';

  @override
  String get sectionAbout => 'ABOUT';

  @override
  String get resetCounts => 'Reset Counts';

  @override
  String get jaapReminders => 'Jaap Reminders';

  @override
  String get streakReminder => 'Streak Reminder';

  @override
  String get goalReminder => 'Goal Reminder';

  @override
  String get theme => 'Theme';

  @override
  String get haptics => 'Haptics';

  @override
  String get sound => 'Sound';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System default';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get backupRestore => 'Backup & Restore';

  @override
  String get exportMyData => 'Export My Data';

  @override
  String get rateApp => 'Rate JaapMitra';

  @override
  String get shareApp => 'Invite Family and Friends';

  @override
  String get feedback => 'Feedback';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get usageStats => 'Share anonymous usage stats';

  @override
  String get usageStatsHint =>
      'Which screens and features get used. Never your mantras or counts.';

  @override
  String get terms => 'Terms';

  @override
  String get aboutApp => 'About JaapMitra';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get resetTodayTitle => 'Reset today\'s Jaap?';

  @override
  String get resetTodayBody =>
      'All Jaap recorded today will be removed. This cannot be undone.';

  @override
  String get resetAllTitle => 'Reset all Jaap?';

  @override
  String get resetAllBody =>
      'Your entire Jaap history, malas and streaks will be permanently deleted. This cannot be undone.';

  @override
  String get resetToday => 'Reset today';

  @override
  String get resetEverything => 'Reset everything';

  @override
  String get resetDone => 'Counts reset';

  @override
  String get aboutBody =>
      'JaapMitra is a quiet, private space for your daily Naam Jap. Everything you chant is stored only on this device.';

  @override
  String get madeWith => 'Made with devotion';

  @override
  String get addReminder => 'Add reminder';

  @override
  String get reminderTime => 'Time';

  @override
  String get everyDay => 'Every day';

  @override
  String get noRemindersTitle => 'No reminders yet';

  @override
  String get noRemindersBody =>
      'A gentle nudge at the same time each day makes the practice a habit.';

  @override
  String get notificationsBlocked =>
      'Notifications are turned off for JaapMitra. Enable them in your device settings.';

  @override
  String get reminderNotificationTitle => 'Time for your Jaap';

  @override
  String get reminderNotificationBody =>
      'A few quiet minutes with your mala 🙏';

  @override
  String get streakNotificationTitle => 'Keep your streak alive';

  @override
  String get streakNotificationBody =>
      'You haven\'t chanted today. One mala keeps it going.';

  @override
  String get goalNotificationTitle => 'Almost there';

  @override
  String get goalNotificationBody =>
      'Finish today\'s goal to complete your Sadhana for the day.';

  @override
  String get createBackup => 'Create backup';

  @override
  String get createBackupBody =>
      'Save a JSON file with all your mantras, Jaap history, goals and settings.';

  @override
  String get restoreBackup => 'Restore from backup';

  @override
  String get restoreBackupBody => 'Choose a JaapMitra backup file to restore.';

  @override
  String get backupCreated => 'Backup created';

  @override
  String get restoreWarningTitle => 'Replace all data?';

  @override
  String get restoreWarningBody =>
      'Restoring will replace everything currently in JaapMitra with the contents of the backup file.';

  @override
  String get restore => 'Restore';

  @override
  String restoreSuccess(int count) {
    return 'Restored $count Jaap entries';
  }

  @override
  String get importInvalid => 'This file is not a valid JaapMitra backup';

  @override
  String get exportShareText => 'My JaapMitra backup';

  @override
  String get onb1Title => 'Your Digital Jap Mala';

  @override
  String get onb1Body => 'A peaceful way to count every Naam Jap.';

  @override
  String get onb2Title => 'Make Your Sadhana a Habit';

  @override
  String get onb2Body => 'Set a daily goal and build your chanting streak.';

  @override
  String get onb3Title => 'Chant Without Distractions';

  @override
  String get onb3Body =>
      'Enter meditation mode with a clean, peaceful counter.';

  @override
  String get onbLookTitle => 'Customizations make it easy';

  @override
  String get onbLookBody =>
      'Choose how the counter looks and sounds. Theme, mantra display, falling mantra and music can all be changed any time in Settings.';

  @override
  String get onbFeaturesTitle => 'Everything in your hands';

  @override
  String get onbFeaturesBody => 'A few things worth knowing before you begin.';

  @override
  String get soundsFeatureTitle => 'Calming sounds';

  @override
  String get soundsFeatureBody =>
      'Play a soft background chant during meditation, for as long as you sit.';

  @override
  String get startJap => 'Start Jap';

  @override
  String get blackout => 'Blackout';

  @override
  String get meditate => 'Meditate';

  @override
  String get timer => 'Timer';

  @override
  String get exitMeditation => 'Exit meditation mode';

  @override
  String get tapAnywhere => 'Tap anywhere to count';

  @override
  String semanticCounter(int count, int total) {
    return 'Jaap counter. $count of $total beads. Double tap to count one.';
  }

  @override
  String get autoJaap => 'Auto Jaap';

  @override
  String get autoJaapBody =>
      'The app counts for you at a steady pace, so you can chant along hands-free.';

  @override
  String get autoJaapPace => 'Pace';

  @override
  String autoJaapSeconds(int seconds) {
    return '${seconds}s';
  }

  @override
  String get autoJaapStopAfter => 'Stop after';

  @override
  String get autoJaapStopMala => 'One mala';

  @override
  String get autoJaapStopGoal => 'Daily goal';

  @override
  String get autoJaapStopNever => 'Don\'t stop';

  @override
  String get autoJaapStart => 'Start Auto Jaap';

  @override
  String get autoJaapStopAction => 'Stop Auto Jaap';

  @override
  String get chantPlay => 'Play';

  @override
  String get chantStop => 'Stop';

  @override
  String get music => 'Music';

  @override
  String get chooseMusic => 'Choose music';

  @override
  String get playMusic => 'Play music';

  @override
  String get stopMusic => 'Stop music';

  @override
  String get chooseSound => 'Choose sound';

  @override
  String get musicRecord => 'Record';

  @override
  String get musicUpload => 'Upload';

  @override
  String get musicYours => 'My music';

  @override
  String musicRecordingName(int n) {
    return 'Recording $n';
  }

  @override
  String get musicNameTitle => 'Name your recording';

  @override
  String get musicRemove => 'Remove';

  @override
  String get musicAddFailed => 'That file couldn\'t be added';

  @override
  String get ownMusicTitle => 'Bring your own music';

  @override
  String get ownMusicBody =>
      'Record your own chant or upload a meditation sound, and it plays for your whole sitting.';

  @override
  String counterCount(String count) {
    return 'Count: $count';
  }

  @override
  String counterMalas(String count) {
    return 'Malas: $count';
  }

  @override
  String counterTotal(String count) {
    return 'Total: $count';
  }

  @override
  String get autoJaapTapToStop => 'Auto Jaap running · tap anywhere to stop';

  @override
  String get hideMantra => 'Hide mantra';

  @override
  String get showMantra => 'Show mantra';

  @override
  String get changeTheme => 'Change theme';

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count day streak',
      one: '1 day streak',
    );
    return '$_temp0';
  }

  @override
  String get menu => 'Menu';

  @override
  String get chooseTheme => 'Choose Theme';

  @override
  String get seeMore => 'See more';

  @override
  String get themeAuto => 'Auto';

  @override
  String get themeWhite => 'White';

  @override
  String get themeBlack => 'Black';

  @override
  String get themePastelPink => 'Pastel Pink';

  @override
  String get themeSpiritual => 'Spiritual';

  @override
  String get themeSaffron => 'Saffron';

  @override
  String get themePeaceful => 'Peaceful';

  @override
  String get themeTerracotta => 'Terracotta';

  @override
  String get themeMeditative => 'Meditative';

  @override
  String get themeNature => 'Nature';

  @override
  String get themeRoseGold => 'Rose Gold';

  @override
  String get themeOcean => 'Ocean';

  @override
  String get themeLavender => 'Lavender';

  @override
  String get themeCharcoal => 'Charcoal';

  @override
  String get counterBackground => 'Counter background';

  @override
  String get counterBackgroundBody =>
      'Shown behind the mantra and beads on the counter.';

  @override
  String get backgroundNone => 'None';

  @override
  String get backgroundDawn => 'Dawn';

  @override
  String get backgroundDusk => 'Dusk';

  @override
  String get backgroundLotus => 'Lotus';

  @override
  String get backgroundForest => 'Forest';

  @override
  String get backgroundOcean => 'Ocean';

  @override
  String get backgroundCosmos => 'Cosmos';

  @override
  String get backgroundPhoto => 'My photo';

  @override
  String get backgroundChoosePhoto => 'Choose a photo';

  @override
  String get backgroundChangePhoto => 'Change photo';

  @override
  String get backgroundRemovePhoto => 'Remove photo';

  @override
  String get backgroundDim => 'Dim background';

  @override
  String get backgroundDimHint => 'More dimming keeps the mantra easy to read.';

  @override
  String get addOwnMantra => 'Add your own mantra';

  @override
  String get addOwnMantraHint =>
      'Any name or mantra, in any script, with your own mala size';

  @override
  String get legendLess => 'Less';

  @override
  String get legendMore => 'More';

  @override
  String get allMantras => 'All mantras';

  @override
  String get previousPeriod => 'Previous';

  @override
  String get nextPeriod => 'Next';

  @override
  String get showStatsFor => 'Show statistics for';

  @override
  String selectionSummary(String label, String count, String malas) {
    return '$label · $count Jaap · $malas malas';
  }

  @override
  String get dailyJaap => 'Daily Jaap';

  @override
  String get mantraText => 'Mantra';

  @override
  String get mantraTextHint => 'e.g. राम or Om Namah Shivaya';

  @override
  String get mantraRequired => 'Please enter the mantra';

  @override
  String get mantraDescription => 'Description';

  @override
  String get mantraDescriptionHint =>
      'A meaning, a source, or a note to yourself';

  @override
  String get dictationStart => 'Enter the mantra by speaking it';

  @override
  String get dictationListening => 'Listening… tap to stop';

  @override
  String get dictationUnavailable =>
      'Speech input isn\'t available on this device';

  @override
  String get dictationOfflineUnavailable =>
      'Offline speech input isn\'t available for this language on this phone. Your voice never leaves the device, so please type it instead.';

  @override
  String get micPermissionDenied => 'Microphone access is needed for this';

  @override
  String get fallingMantra => 'Falling mantra';

  @override
  String get stopFallingMantra => 'Stop falling mantra';

  @override
  String get malaStyle => 'Mala style';

  @override
  String get malaStyleBeads => 'Beads';

  @override
  String get malaStyleRing => 'Progress ring';

  @override
  String get sectionCounter => 'COUNTER';

  @override
  String get showMantraOnCounter => 'Show mantra on counter';

  @override
  String get goalUnitMalas => 'Malas';

  @override
  String get goalUnitJaap => 'Jaap';

  @override
  String malaCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count malas',
      one: '1 mala',
    );
    return '$_temp0';
  }

  @override
  String get malasPerDay => 'Malas a day';

  @override
  String get goalBeginner => 'Beginner';

  @override
  String get goalSteady => 'Steady';

  @override
  String get goalTraditional => 'Traditional';

  @override
  String get goalDevoted => 'Devoted';

  @override
  String get customGoal => 'Custom goal';

  @override
  String get setJaapCount => 'Set a Jaap count instead';

  @override
  String goalMalasPerDay(int malas, String jaap) {
    String _temp0 = intl.Intl.pluralLogic(
      malas,
      locale: localeName,
      other: '$malas malas',
      one: '1 mala',
    );
    return '$_temp0 a day · $jaap Jaap';
  }

  @override
  String get onbMantraTitle => 'Which mantra do you chant?';

  @override
  String get onbMantraBody =>
      'Pick one to begin. You can add more at any time.';

  @override
  String get onbGoalTitle => 'Your daily goal';

  @override
  String get onbGoalBody =>
      'Start small: a steady practice matters more than a big number. You can change it any time.';

  @override
  String get onbRemindersTitle => 'Reminders';

  @override
  String get onbRemindersBody =>
      'A gentle nudge to chant each day, and a note before Ekadashi and festivals.';

  @override
  String get shareProgress => 'Share my progress';

  @override
  String get shareStreakLabel => 'day streak';

  @override
  String shareCardText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0 of Naam Jap in a row, with JaapMitra 🙏';
  }

  @override
  String get blackoutMode => 'Blackout mode';

  @override
  String get exitBlackout => 'Exit blackout';

  @override
  String get feedbackEmailSubject => 'JaapMitra feedback';

  @override
  String get homeScreenWidget => 'Home screen widget';

  @override
  String get homeScreenWidgetBody =>
      'See today\'s Jaap and your streak on your Home Screen, without opening the app.';

  @override
  String get homeScreenWidgetStepsAndroid =>
      'Long-press an empty spot on your Home Screen, tap Widgets, then find JaapMitra.';

  @override
  String get homeScreenWidgetStepsIOS =>
      'Long-press an empty spot on your Home Screen, tap the + in the corner, search for JaapMitra, then choose a size and tap Add Widget.';

  @override
  String get addToHomeScreen => 'Add to Home Screen';

  @override
  String get countWithButtons => 'Count with buttons';

  @override
  String get countWithButtonsHintAndroid =>
      'Volume buttons, a headset button or a Bluetooth clicker count a bead';

  @override
  String get countWithButtonsHintIOS =>
      'A Bluetooth clicker or keyboard counts a bead. iPhone volume buttons can\'t be used by apps.';

  @override
  String get lockScreenCounter => 'Lock screen counter';

  @override
  String get lockScreenCounterHint =>
      'A +1 button on your lock screen and Dynamic Island. Taps are added to your Jaap when you next open the app.';

  @override
  String get markerBead => 'Marker bead';

  @override
  String get markerBeadHint =>
      'One firm knock partway through the mala, so you can feel where you are with eyes closed';

  @override
  String markerBeadEvery(int count) {
    return 'Every $count';
  }

  @override
  String get markerBeadOff => 'Off';

  @override
  String get graceDays => 'Grace days';

  @override
  String get graceDaysHint =>
      'Every 7 days in a row earns a grace day (up to 2). A missed day uses one instead of breaking your streak.';

  @override
  String graceDaysHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count grace days held',
      one: '1 grace day held',
      zero: 'No grace days held',
    );
    return '$_temp0';
  }

  @override
  String get graceDayUsed => 'Covered by a grace day';

  @override
  String milestoneLakh(int count) {
    return '$count lakh Jaap';
  }

  @override
  String get milestoneSavaLakh => 'Sava lakh Jaap';

  @override
  String get milestoneCrore => '1 crore Jaap';

  @override
  String milestoneStreak(int days) {
    return '$days-day streak';
  }

  @override
  String milestoneReached(String milestone) {
    return '$milestone reached. A milestone in your practice.';
  }

  @override
  String get milestones => 'Milestones';

  @override
  String milestoneNext(String milestone) {
    return 'Next: $milestone';
  }

  @override
  String milestoneToGo(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString to go';
  }

  @override
  String get milestoneAllReached => 'Every milestone reached';

  @override
  String get yearInReview => 'Year in review';

  @override
  String yearInReviewTitle(int year) {
    return 'Your $year in Jaap';
  }

  @override
  String yearNoJaap(int year) {
    return 'No Jaap recorded in $year';
  }

  @override
  String get yearActiveDays => 'Days chanted';

  @override
  String get yearLongestRun => 'Longest run';

  @override
  String yearLongestRunValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get yearBestDay => 'Best day';

  @override
  String get yearTopMantra => 'Most chanted';

  @override
  String get yearByMonth => 'By month';

  @override
  String get yearMilestones => 'Milestones this year';

  @override
  String yearShareText(int year, String count) {
    return 'My $year in Naam Jap: $count Jaap';
  }

  @override
  String get previousYear => 'Previous year';

  @override
  String get nextYear => 'Next year';

  @override
  String ekadashiName(String name) {
    String _temp0 = intl.Intl.selectLogic(name, {
      'indira': 'Indira Ekadashi',
      'papankusha': 'Papankusha Ekadashi',
      'rama': 'Rama Ekadashi',
      'devutthana': 'Devutthana Ekadashi',
      'utpanna': 'Utpanna Ekadashi',
      'mokshada': 'Mokshada Ekadashi',
      'saphala': 'Saphala Ekadashi',
      'paushaPutrada': 'Pausha Putrada Ekadashi',
      'shattila': 'Shattila Ekadashi',
      'jaya': 'Jaya Ekadashi',
      'vijaya': 'Vijaya Ekadashi',
      'amalaki': 'Amalaki Ekadashi',
      'papamochani': 'Papamochani Ekadashi',
      'kamada': 'Kamada Ekadashi',
      'varuthini': 'Varuthini Ekadashi',
      'mohini': 'Mohini Ekadashi',
      'apara': 'Apara Ekadashi',
      'nirjala': 'Nirjala Ekadashi',
      'yogini': 'Yogini Ekadashi',
      'devshayani': 'Devshayani Ekadashi',
      'kamika': 'Kamika Ekadashi',
      'shravanaPutrada': 'Shravana Putrada Ekadashi',
      'aja': 'Aja Ekadashi',
      'parsva': 'Parsva Ekadashi',
      'other': 'Ekadashi',
    });
    return '$_temp0';
  }

  @override
  String festivalName(String name) {
    String _temp0 = intl.Intl.selectLogic(name, {
      'sharadNavratri': 'Sharad Navratri',
      'chaitraNavratri': 'Chaitra Navratri',
      'dussehra': 'Dussehra',
      'diwali': 'Diwali',
      'kartikMonth': 'Kartik month',
      'kartikPurnima': 'Kartik Purnima',
      'guruNanakJayanti': 'Guru Nanak Jayanti',
      'makarSankranti': 'Makar Sankranti',
      'vasantPanchami': 'Vasant Panchami',
      'mahaShivaratri': 'Maha Shivaratri',
      'holi': 'Holi',
      'ramNavami': 'Ram Navami',
      'mahavirJayanti': 'Mahavir Jayanti',
      'hanumanJayanti': 'Hanuman Jayanti',
      'guruPurnima': 'Guru Purnima',
      'shravanMonth': 'Shravan month',
      'rakshaBandhan': 'Raksha Bandhan',
      'krishnaJanmashtami': 'Krishna Janmashtami',
      'ganeshChaturthi': 'Ganesh Chaturthi',
      'karvaChauth': 'Karva Chauth',
      'ahoiAshtami': 'Ahoi Ashtami',
      'dhanteras': 'Dhanteras',
      'narakChaturdashi': 'Chhoti Diwali',
      'govardhanPuja': 'Govardhan Puja',
      'bhaiDooj': 'Bhai Dooj',
      'chhathPuja': 'Chhath Puja',
      'sharadPurnima': 'Sharad Purnima',
      'durgaAshtami': 'Durga Ashtami',
      'devDiwali': 'Dev Diwali',
      'gitaJayanti': 'Gita Jayanti',
      'dattatreyaJayanti': 'Dattatreya Jayanti',
      'lohri': 'Lohri',
      'pongal': 'Pongal',
      'maghBihu': 'Magh Bihu',
      'guruGobindSinghJayanti': 'Guru Gobind Singh Jayanti',
      'guruRavidasJayanti': 'Guru Ravidas Jayanti',
      'holikaDahan': 'Holika Dahan',
      'ugadi': 'Ugadi / Gudi Padwa',
      'baisakhi': 'Baisakhi',
      'vishu': 'Vishu',
      'akshayaTritiya': 'Akshaya Tritiya',
      'parashuramaJayanti': 'Parashurama Jayanti',
      'sitaNavami': 'Sita Navami',
      'narasimhaJayanti': 'Narasimha Jayanti',
      'buddhaPurnima': 'Buddha Purnima',
      'vatSavitri': 'Vat Savitri',
      'gangaDussehra': 'Ganga Dussehra',
      'rathYatra': 'Rath Yatra',
      'hariyaliTeej': 'Hariyali Teej',
      'nagPanchami': 'Nag Panchami',
      'hartalikaTeej': 'Hartalika Teej',
      'radhaAshtami': 'Radha Ashtami',
      'anantChaturdashi': 'Anant Chaturdashi',
      'onam': 'Onam',
      'pitruAmavasya': 'Sarva Pitru Amavasya',
      'christmas': 'Christmas',
      'goodFriday': 'Good Friday',
      'easter': 'Easter',
      'eidAlFitr': 'Eid al-Fitr',
      'eidAlAdha': 'Eid al-Adha',
      'muharram': 'Muharram',
      'miladUnNabi': 'Milad un-Nabi',
      'parsiNewYear': 'Parsi New Year',
      'republicDay': 'Republic Day',
      'independenceDay': 'Independence Day',
      'gandhiJayanti': 'Gandhi Jayanti',
      'other': 'Festival',
    });
    return '$_temp0';
  }

  @override
  String sankalpBegins(String date) {
    return 'Begins $date';
  }

  @override
  String get upcomingObservances => 'Ekadashi and festivals';

  @override
  String get observanceToday => 'Today';

  @override
  String observanceInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count days',
      one: 'Tomorrow',
    );
    return '$_temp0';
  }

  @override
  String observanceDateRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String observanceSankalpTitle(String name) {
    return 'Sankalp for $name';
  }

  @override
  String get observanceTakeSankalp => 'Take a Sankalp';

  @override
  String observanceVaishnava(String date) {
    return 'Vaishnava (ISKCON) observance: $date';
  }

  @override
  String get observanceSourceNote =>
      'Dates follow Drik Panchang for New Delhi. Your local temple or tradition may observe a day apart.';

  @override
  String get observancesNone => 'Nothing in the next few weeks';

  @override
  String get festivalReminders => 'Festival reminder';

  @override
  String get festivalRemindersHint =>
      'Diwali, Navratri and other festivals: the evening before and on the morning';

  @override
  String get vratPurnima => 'Purnima';

  @override
  String get vratAmavasya => 'Amavasya';

  @override
  String get vratPradosh => 'Pradosh Vrat';

  @override
  String get vratSankashti => 'Sankashti Chaturthi';

  @override
  String get vratShivaratri => 'Masik Shivaratri';

  @override
  String get filterAll => 'All';

  @override
  String get filterLabel => 'Show';

  @override
  String get filterEkadashi => 'Ekadashi';

  @override
  String get filterFestivals => 'Festivals';

  @override
  String get dateReminders => 'Panchang reminders';

  @override
  String get dateRemindersHint =>
      'Panchang is the Hindu calendar. A note the evening before and on the morning of Ekadashi, Purnima, Amavasya, Pradosh and more.';

  @override
  String get ekadashiReminders => 'Ekadashi reminder';

  @override
  String get ekadashiRemindersHint => 'A note on each Ekadashi, twice a month';

  @override
  String get dailyJaapReminder => 'Daily Jaap reminder';

  @override
  String get playMusicWhileChanting => 'Play music while chanting';

  @override
  String festivalNotificationBody(String name) {
    return 'Today is $name. A blessed day for Naam Jap.';
  }

  @override
  String get observanceReminderOnTheDay => 'On the day';

  @override
  String get observanceEveReminder => 'Also the evening before';

  @override
  String get observanceEveReminderHint => 'At 7 pm, to prepare for the fast';

  @override
  String festivalEveNotificationBody(String name) {
    return 'Tomorrow is $name. Prepare for a day of Naam Jap.';
  }

  @override
  String nextObservance(String name, String date) {
    return 'Next: $name, $date';
  }

  @override
  String get sendDiagnostics => 'Send diagnostics';

  @override
  String get diagnosticsExplain =>
      'This report helps fix a problem. It has the app and phone versions, your settings and the app\'s error log. It has no mantras, counts or notes. Nothing is sent until you choose how below.';

  @override
  String get diagnosticsEmail => 'Email it';

  @override
  String get diagnosticsShare => 'Share as a file';

  @override
  String get diagnosticsEmailSubject => 'JaapMitra diagnostics';

  @override
  String get diagnosticsNoMail =>
      'No mail app found. Try sharing it as a file.';

  @override
  String get supportTitle => 'Support the developer';

  @override
  String get supportRowHint => 'Keep JaapMitra free for everyone';

  @override
  String get supportThankYou => 'Thank you ♥';

  @override
  String get supportHeroTitle => 'Keep JaapMitra free';

  @override
  String get supportHeroBody =>
      'JaapMitra is made by one independent developer. There are no ads and nothing is locked. If it helps your practice, you can help keep it that way.';

  @override
  String get supportThanksBody => 'It genuinely makes a difference.';

  @override
  String get supportTiersTitle => 'Become a supporter';

  @override
  String get supportTiersSubtitle =>
      'Helps pay for long-term development and new features.';

  @override
  String get supportTierSmall => 'Supporter';

  @override
  String get supportTierLarge => 'Big supporter';

  @override
  String get supportTierLifetime => 'Lifetime supporter';

  @override
  String get supportWeeklyNote => 'Weekly · cancel anytime';

  @override
  String get supportMonthlyNote => 'Monthly · cancel anytime';

  @override
  String get supportLifetimeNote => 'One-time payment';

  @override
  String get supportBestValue => 'BEST VALUE';

  @override
  String supportPerWeek(String price) {
    return '$price / week';
  }

  @override
  String supportPerMonth(String price) {
    return '$price / month';
  }

  @override
  String supportCtaWeekly(String price) {
    return 'Support for $price / week';
  }

  @override
  String supportCtaMonthly(String price) {
    return 'Support for $price / month';
  }

  @override
  String supportCtaLifetime(String price) {
    return 'Support for $price, once';
  }

  @override
  String get supportTipsTitle => 'Leave a tip';

  @override
  String get supportTipsSubtitle =>
      'A one-time thank-you. Give as often as you like.';

  @override
  String get supportTipCoffee => 'Coffee tip';

  @override
  String get supportTipGift => 'Gift tip';

  @override
  String get supportTipGenerous => 'Generous tip';

  @override
  String get supportUnlocksNothing =>
      'Support is entirely optional and unlocks nothing. Every feature stays free for everyone.';

  @override
  String get supportRenewalTermsApple =>
      'Weekly and monthly support renew automatically until cancelled. Payment is charged to your Apple ID at confirmation. Cancel at least 24 hours before renewal in your App Store account settings.';

  @override
  String get supportRenewalTermsGoogle =>
      'Weekly and monthly support renew automatically until cancelled. Payment is charged to your Google Play account at confirmation. Cancel at least 24 hours before renewal in Google Play subscriptions.';

  @override
  String get supportRestored => 'Your support has been restored ♥';

  @override
  String get supportNothingToRestore => 'No purchases to restore';

  @override
  String get supportManage => 'Manage support';

  @override
  String get supportThanksToast => 'Thank you for supporting JaapMitra ♥';

  @override
  String get supportPendingToast => 'Your purchase is waiting for approval';

  @override
  String get supportFailedToast =>
      'The purchase could not be completed. Please try again.';

  @override
  String get supportUnavailable =>
      'Purchases are not available right now. Check your connection and try again.';

  @override
  String get supportRestore => 'Restore purchases';

  @override
  String get followUs => 'Follow us';

  @override
  String get socialWebsite => 'Website';

  @override
  String get socialDeveloper => 'Developer';
}
