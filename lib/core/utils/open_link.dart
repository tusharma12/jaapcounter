import 'package:url_launcher/url_launcher.dart';

import '../services/app_logger.dart';

/// Opens [url] in the browser or the app that handles it. Returns whether
/// something opened; a failure is logged and never thrown.
Future<bool> openLink(String url) async {
  try {
    return await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } on Object catch (error, stack) {
    AppLogger.e('Could not open $url', error, stack);
    return false;
  }
}
