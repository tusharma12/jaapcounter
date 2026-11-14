import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/open_link.dart';
import '../../../l10n/app_localizations.dart';

/// The app's pages and the developer's, in one line: an icon each, with its
/// name under it. Shown on the Support and About screens.
class SocialLinksRow extends StatelessWidget {
  const SocialLinksRow({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SocialLink(
          key: const ValueKey('social-instagram'),
          icon: FontAwesomeIcons.instagram,
          label: 'Instagram',
          detail: AppConstants.instagramHandle,
          url: AppConstants.instagramUrl,
        ),
        _SocialLink(
          key: const ValueKey('social-facebook'),
          icon: FontAwesomeIcons.facebookF,
          label: 'Facebook',
          detail: AppConstants.facebookHandle,
          url: AppConstants.facebookUrl,
        ),
        _SocialLink(
          key: const ValueKey('social-website'),
          icon: FontAwesomeIcons.globe,
          label: l10n.socialWebsite,
          detail: AppConstants.websiteHandle,
          url: AppConstants.websiteUrl,
        ),
        _SocialLink(
          key: const ValueKey('social-developer'),
          icon: FontAwesomeIcons.code,
          label: l10n.socialDeveloper,
          detail: AppConstants.developerHandle,
          url: AppConstants.developerUrl,
        ),
      ],
    );
  }
}

class _SocialLink extends StatelessWidget {
  const _SocialLink({
    required this.icon,
    required this.label,
    required this.detail,
    required this.url,
    super.key,
  });

  final FaIconData icon;
  final String label;

  /// The handle or address, read out by a screen reader after the name.
  final String detail;
  final String url;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Expanded(
      child: Semantics(
        button: true,
        link: true,
        label: '$label, $detail',
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.md),
          onTap: () => openLink(url),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Insets.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.saffron.withValues(alpha: 0.14),
                  ),
                  child: Center(
                    child: FaIcon(icon, size: 22, color: palette.saffron),
                  ),
                ),
                const SizedBox(height: Insets.xs),
                // Scales down at large text sizes rather than being cut off.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: palette.primaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
