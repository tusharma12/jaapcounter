import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/open_link.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../data/support_products.dart';
import 'social_links_row.dart';
import 'support_controller.dart';

/// Settings → Support the developer. Two subscriptions and a one-time
/// purchase, then one-off tips. None of it unlocks anything, and the screen
/// says so: a purchase that looks as if it should unlock something and does
/// not is a refund request and a bad review.
class SupportScreen extends ConsumerStatefulWidget {
  const SupportScreen({super.key});

  @override
  ConsumerState<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends ConsumerState<SupportScreen> {
  String _selected = SupportProducts.weekly;

  static const _manageUrls = {
    TargetPlatform.iOS: 'https://apps.apple.com/account/subscriptions',
    TargetPlatform.android:
        'https://play.google.com/store/account/subscriptions'
        '?package=com.naamjapcounter.smaran',
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final support = ref.watch(supportProvider);
    final supporter = ref.watch(supporterProvider);
    final controller = ref.read(supportProvider.notifier);

    ref.listen(supportProvider.select((s) => s.outcomeCount), (_, _) {
      final message = switch (ref.read(supportProvider).outcome) {
        SupportOutcome.thanks => l10n.supportThanksToast,
        SupportOutcome.pending => l10n.supportPendingToast,
        SupportOutcome.failed => l10n.supportFailedToast,
        SupportOutcome.restored => l10n.supportRestored,
        SupportOutcome.nothingToRestore => l10n.supportNothingToRestore,
        SupportOutcome.none => null,
      };
      if (message != null) {
        showAppSnack(context, message, duration: const Duration(seconds: 4));
      }
    });

    // The selected tier must be one the store offered.
    final tiers = support.tiers;
    final selected = tiers.where((t) => t.id == _selected).firstOrNull;
    final chosen = selected ?? tiers.firstOrNull;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.supportTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Insets.page,
          Insets.sm,
          Insets.page,
          Insets.xxxl,
        ),
        children: [
          _Hero(supporter: supporter),
          const SizedBox(height: Insets.lg),
          if (support.loading && !support.available)
            const Padding(
              padding: EdgeInsets.all(Insets.xxl),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (!support.available)
            _Unavailable(onRetry: controller.loadProducts)
          else ...[
            if (supporter)
              _ManageRow(
                label: l10n.supportManage,
                onTap: () => openLink(
                  _manageUrls[defaultTargetPlatform] ??
                      _manageUrls[TargetPlatform.android]!,
                ),
              )
            else if (support.hasTiers) ...[
              _SectionTitle(l10n.supportTiersTitle, l10n.supportTiersSubtitle),
              const SizedBox(height: Insets.sm),
              for (final tier in tiers)
                Padding(
                  padding: const EdgeInsets.only(bottom: Insets.sm),
                  child: _TierCard(
                    product: tier,
                    selected: chosen?.id == tier.id,
                    onTap: () => setState(() => _selected = tier.id),
                  ),
                ),
            ],
            if (support.hasTips) ...[
              const SizedBox(height: Insets.lg),
              _SectionTitle(l10n.supportTipsTitle, l10n.supportTipsSubtitle),
              const SizedBox(height: Insets.sm),
              Row(
                children: [
                  for (final (i, tip) in support.tips.indexed) ...[
                    if (i > 0) const SizedBox(width: Insets.sm),
                    Expanded(child: _TipCard(product: tip)),
                  ],
                ],
              ),
            ],
          ],
          const SizedBox(height: Insets.xl),
          Text(
            l10n.supportUnlocksNothing,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.palette.secondaryText,
            ),
          ),
          const SizedBox(height: Insets.xxl),
          _SectionTitle(l10n.followUs, null),
          const SizedBox(height: Insets.sm),
          const SocialLinksRow(),
          const SizedBox(height: Insets.xxl),
          const _Legal(),
        ],
      ),
      // The tier chosen above is bought from here, so it stays on screen.
      bottomNavigationBar: !supporter && chosen != null
          ? _BuyBar(product: chosen)
          : null,
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.supporter});

  final bool supporter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    return AppCard(
      accented: true,
      padding: const EdgeInsets.all(Insets.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The heart beside the title, so the card is not a line taller.
          Row(
            children: [
              Icon(
                supporter
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: 28,
                color: palette.saffronDeep,
              ),
              const SizedBox(width: Insets.md),
              Expanded(
                child: Text(
                  supporter ? l10n.supportThankYou : l10n.supportHeroTitle,
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: Insets.sm),
          Text(
            supporter ? l10n.supportThanksBody : l10n.supportHeroBody,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: palette.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, this.subtitle);

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          if (subtitle != null)
            Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.palette.secondaryText,
              ),
            ),
        ],
      ),
    );
  }
}

/// One of the three ways to support, picked like a radio button.
class _TierCard extends StatelessWidget {
  const _TierCard({
    required this.product,
    required this.selected,
    required this.onTap,
  });

  final ProductDetails product;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final price = product.price;

    final (title, note, trailing) = switch (product.id) {
      SupportProducts.weekly => (
        l10n.supportTierSmall,
        l10n.supportWeeklyNote,
        l10n.supportPerWeek(price),
      ),
      SupportProducts.monthly => (
        l10n.supportTierLarge,
        l10n.supportMonthlyNote,
        l10n.supportPerMonth(price),
      ),
      _ => (l10n.supportTierLifetime, l10n.supportLifetimeNote, price),
    };

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        key: ValueKey('support-tier-${product.id.split('.').last}'),
        borderRadius: BorderRadius.circular(Radii.lg),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(
            horizontal: Insets.lg,
            vertical: Insets.md,
          ),
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(Radii.lg),
            border: Border.all(
              color: selected ? palette.saffron : palette.divider,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? palette.saffron : palette.tertiaryText,
              ),
              const SizedBox(width: Insets.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: Insets.sm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(title, style: theme.textTheme.titleMedium),
                        if (product.id == SupportProducts.lifetime)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Insets.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: palette.saffron,
                              borderRadius: BorderRadius.circular(Radii.pill),
                            ),
                            child: Text(
                              l10n.supportBestValue,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.black,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    Text(
                      note,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Insets.sm),
              Flexible(
                child: Text(
                  trailing,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A one-off tip: an emoji and a price, one tap, with the store's own sheet
/// as the only confirmation.
class _TipCard extends ConsumerWidget {
  const _TipCard({required this.product});

  final ProductDetails product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final palette = context.palette;
    final support = ref.watch(supportProvider);
    final busy = support.purchasingId == product.id;

    final (emoji, name) = switch (product.id) {
      SupportProducts.tipCoffee => ('☕️', l10n.supportTipCoffee),
      SupportProducts.tipGift => ('🎁', l10n.supportTipGift),
      _ => ('🧡', l10n.supportTipGenerous),
    };

    return Semantics(
      button: true,
      label: name,
      value: busy ? null : product.price,
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('support-tip-${product.id.split('.').last}'),
        borderRadius: BorderRadius.circular(Radii.lg),
        onTap: support.purchasing
            ? null
            : () => ref.read(supportProvider.notifier).buy(product.id),
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: Insets.md,
            horizontal: Insets.xs,
          ),
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(Radii.lg),
            border: Border.all(color: palette.divider),
          ),
          child: Column(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.saffron.withValues(alpha: 0.14),
                ),
                child: Text(emoji, style: const TextStyle(fontSize: 24)),
              ),
              const SizedBox(height: Insets.sm),
              SizedBox(
                height: 24,
                child: busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          product.price,
                          maxLines: 1,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ManageRow extends StatelessWidget {
  const _ManageRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.titleMedium),
          ),
          Icon(
            Icons.open_in_new_rounded,
            size: 20,
            color: context.palette.secondaryText,
          ),
        ],
      ),
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return AppCard(
      child: Column(
        children: [
          Text(
            l10n.supportUnavailable,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: Insets.md),
          OutlinedButton(onPressed: onRetry, child: Text(l10n.retry)),
        ],
      ),
    );
  }
}

/// The button that buys the chosen tier, always on screen.
class _BuyBar extends ConsumerWidget {
  const _BuyBar({required this.product});

  final ProductDetails product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final support = ref.watch(supportProvider);
    final busy = support.purchasingId == product.id;
    final label = switch (product.id) {
      SupportProducts.weekly => l10n.supportCtaWeekly(product.price),
      SupportProducts.monthly => l10n.supportCtaMonthly(product.price),
      _ => l10n.supportCtaLifetime(product.price),
    };

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Insets.page,
          Insets.sm,
          Insets.page,
          Insets.md,
        ),
        child: FilledButton(
          key: const ValueKey('support-buy'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          onPressed: support.purchasing
              ? null
              : () => ref.read(supportProvider.notifier).buy(product.id),
          child: busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(label, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

/// Terms, Privacy and Restore: the store requires the first two beside any
/// auto-renewing purchase.
class _Legal extends ConsumerWidget {
  const _Legal();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final theme = Theme.of(context);
    final restoring = ref.watch(supportProvider.select((s) => s.restoring));
    return Column(
      children: [
        // Each store's own words: an iOS app may not mention Google Play.
        Text(
          defaultTargetPlatform == TargetPlatform.iOS
              ? l10n.supportRenewalTermsApple
              : l10n.supportRenewalTermsGoogle,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: context.palette.tertiaryText,
          ),
        ),
        const SizedBox(height: Insets.sm),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton(
              onPressed: () => openLink(AppConstants.termsUrl),
              child: Text(l10n.terms),
            ),
            TextButton(
              onPressed: () => openLink(AppConstants.privacyPolicyUrl),
              child: Text(l10n.privacyPolicy),
            ),
            TextButton(
              key: const ValueKey('support-restore'),
              onPressed: restoring
                  ? null
                  : () => ref.read(supportProvider.notifier).restore(),
              child: restoring
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.supportRestore),
            ),
          ],
        ),
      ],
    );
  }
}
