import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_dimens.dart';
import '../../../core/constants/app_languages.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../../reminders/presentation/reminder_controllers.dart';
import '../../reminders/presentation/reminders_screen.dart';
import 'settings_controller.dart';

/// The app's languages in a sheet, each named in its own script. A pick
/// applies at once and rewrites the scheduled reminders in the new language.
///
/// [includeSystem] adds "follow the device" at the top, for Settings.
Future<void> showLanguagePicker(
  BuildContext context,
  WidgetRef ref, {
  bool includeSystem = true,
}) {
  final l10n = AppL10n.of(context);
  final current = ref.read(settingsProvider).localeCode;
  final options = <String?, String>{
    if (includeSystem) null: l10n.languageSystem,
    ...AppLanguages.names,
  };
  return showAppSheet<void>(
    context,
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Insets.page,
              0,
              Insets.page,
              Insets.sm,
            ),
            child: Text(
              l10n.language,
              style: Theme.of(sheetContext).textTheme.headlineSmall,
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final MapEntry(key: code, value: name) in options.entries)
                  ListTile(
                    title: Text(name),
                    trailing: code == current
                        ? const Icon(Icons.check_rounded)
                        : null,
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      await ref.read(settingsProvider.notifier).setLocale(code);
                      // Notification copy is baked in at schedule time, so a
                      // new language means rewriting what is scheduled.
                      if (context.mounted) {
                        await ref
                            .read(remindersProvider.notifier)
                            .reschedule(
                              RemindersScreen.copyFrom(AppL10n.of(context)),
                            );
                      }
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: Insets.lg),
        ],
      ),
    ),
  );
}
