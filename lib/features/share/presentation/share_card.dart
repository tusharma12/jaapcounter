import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../core/providers.dart';
import '../../../core/services/app_logger.dart';
import '../../../core/utils/day_key.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/mantra_text.dart';
import '../../../l10n/app_localizations.dart';
import '../../jaap/domain/mala_math.dart';
import '../../mantras/domain/mantra.dart';
import '../../mantras/presentation/mantra_controllers.dart';
import '../../sadhana/domain/sadhana.dart';
import '../../sadhana/presentation/sadhana_controllers.dart';

/// Everything the card shows, gathered once.
class ShareCardData {
  const ShareCardData({
    required this.streak,
    required this.lifetimeJaap,
    required this.lifetimeMalas,
    required this.today,
    this.mantra,
    this.sadhana,
    this.sankalpCompletedDays = 0,
  });

  final int streak;
  final int lifetimeJaap;
  final int lifetimeMalas;
  final DateTime today;
  final Mantra? mantra;
  final Sadhana? sadhana;
  final int sankalpCompletedDays;
}

final shareCardDataProvider = FutureProvider.autoDispose<ShareCardData>((
  ref,
) async {
  ref.watch(ledgerRevisionProvider);
  final repo = ref.watch(jaapRepositoryProvider);
  final mantras = await ref.watch(mantraListProvider.future);
  final byId = {for (final m in mantras) m.id: m};
  final totals = await repo.totalsByMantra();
  var malas = 0;
  for (final entry in totals.entries) {
    malas += MalaMath.malasIn(entry.value, byId[entry.key]?.malaSize ?? 108);
  }
  final streak = await ref.watch(streakProvider.future);
  final sadhana = await ref.watch(activeSadhanaProvider.future);
  return ShareCardData(
    streak: streak.current,
    lifetimeJaap: totals.values.fold(0, (a, b) => a + b),
    lifetimeMalas: malas,
    today: ref.watch(clockProvider)(),
    mantra: ref.watch(activeMantraProvider),
    sadhana: sadhana,
    sankalpCompletedDays: sadhana == null
        ? 0
        : await ref.watch(sankalpProgressProvider.future),
  );
});

/// The card's look. Fixed colours rather than the app's theme, so the card
/// reads the same wherever it is sent and its text always stands out.
enum ShareCardStyle {
  saffron(
    top: Color(0xFFFFDCA8),
    bottom: Color(0xFFFFF6E6),
    primary: Color(0xFF3B2410),
    secondary: Color(0xFF7A5A3A),
    accent: Color(0xFFD86F00),
    line: Color(0x33D86F00),
    swatch: Color(0xFFF5A623),
  ),
  white(
    top: Color(0xFFFFFFFF),
    bottom: Color(0xFFFBF7F1),
    primary: Color(0xFF1E1A16),
    secondary: Color(0xFF6B645C),
    accent: Color(0xFFD86F00),
    line: Color(0xFFECE4D8),
    swatch: Color(0xFFFFFFFF),
  ),
  black(
    top: Color(0xFF241C14),
    bottom: Color(0xFF0E0B08),
    primary: Color(0xFFFFF6E8),
    secondary: Color(0xFFCDBFAE),
    accent: Color(0xFFF5A623),
    line: Color(0xFF3A3128),
    swatch: Color(0xFF111111),
  );

  const ShareCardStyle({
    required this.top,
    required this.bottom,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.line,
    required this.swatch,
  });

  final Color top;
  final Color bottom;
  final Color primary;
  final Color secondary;
  final Color accent;
  final Color line;

  /// The colour of its chip in the picker.
  final Color swatch;

  String label(AppL10n l10n) => switch (this) {
    saffron => l10n.themeSaffron,
    white => l10n.themeWhite,
    black => l10n.themeBlack,
  };
}

/// A preview of the card, a choice of look, and a button to send it on.
Future<void> showShareCardSheet(BuildContext context) {
  return showAppSheet<void>(
    context,
    expand: true,
    builder: (_) => const _ShareSheet(),
  );
}

class _ShareSheet extends ConsumerStatefulWidget {
  const _ShareSheet();

  @override
  ConsumerState<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends ConsumerState<_ShareSheet> {
  final _cardKey = GlobalKey();
  final _buttonKey = GlobalKey();
  bool _sharing = false;
  ShareCardStyle _style = ShareCardStyle.saffron;

  Future<void> _share(ShareCardData data) async {
    final l10n = AppL10n.of(context);
    setState(() => _sharing = true);
    try {
      final boundary =
          _cardKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      // The card is laid out at 360×450, so this is 1080×1350 (4:5), a size
      // every messaging and social app shows whole.
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, 'jaapmitra-progress.png'));
      await file.writeAsBytes(bytes!.buffer.asUint8List(), flush: true);

      // iPad anchors its share popover to the button.
      final box = _buttonKey.currentContext?.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: l10n.shareCardText(data.streak),
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } on Object catch (error, stack) {
      AppLogger.e('Could not share progress card', error, stack);
      if (mounted) showAppSnack(context, l10n.somethingWentWrong);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final palette = context.palette;
    final data = ref.watch(shareCardDataProvider);

    return SafeArea(
      top: false,
      child: AsyncView<ShareCardData>(
        value: data,
        onRetry: () => ref.invalidate(shareCardDataProvider),
        builder: (context, data) => Padding(
          padding: const EdgeInsets.fromLTRB(
            Insets.page,
            0,
            Insets.page,
            Insets.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.shareProgress,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: Insets.lg),
              Expanded(
                child: Center(
                  child: FittedBox(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Radii.xl),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(Radii.xl),
                        child: RepaintBoundary(
                          key: _cardKey,
                          child: ShareCard(data: data, style: _style),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: Insets.lg),
              // The look, as three swatches.
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final style in ShareCardStyle.values)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Insets.sm,
                      ),
                      child: Semantics(
                        button: true,
                        selected: style == _style,
                        label: style.label(l10n),
                        child: InkWell(
                          key: ValueKey('share-style-${style.name}'),
                          customBorder: const CircleBorder(),
                          onTap: () => setState(() => _style = style),
                          child: SizedBox.square(
                            dimension: 48,
                            child: Center(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: style.swatch,
                                  border: Border.all(
                                    color: style == _style
                                        ? palette.saffron
                                        : palette.divider,
                                    width: style == _style ? 3 : 1,
                                  ),
                                ),
                                child: style == _style
                                    ? Icon(
                                        Icons.check_rounded,
                                        size: 18,
                                        color: style.primary,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Insets.lg),
              FilledButton.icon(
                key: _buttonKey,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: _sharing ? null : () => _share(data),
                icon: _sharing
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.ios_share_rounded),
                label: Text(l10n.share),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The card itself: 360×450 logical pixels.
class ShareCard extends StatelessWidget {
  const ShareCard({
    required this.data,
    this.style = ShareCardStyle.saffron,
    super.key,
  });

  final ShareCardData data;
  final ShareCardStyle style;

  static const Size size = Size(360, 450);

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final sadhana = data.sadhana;
    final total = sadhana?.durationDays;

    Widget stat(String value, String label) => Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: style.primary,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: style.secondary),
          ),
        ],
      ),
    );

    return Container(
      width: size.width,
      height: size.height,
      // Square: rounded corners would export as transparency, which chat
      // apps show as black. The preview rounds it instead.
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [style.top, style.bottom],
        ),
      ),
      child: Column(
        children: [
          // Whatever the mantra's length and whether a Sankalp is running,
          // the middle shrinks to fit rather than pushing the rest off.
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Insets.xxl,
                Insets.xxl,
                Insets.xxl,
                0,
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    children: [
                      if (data.mantra != null) ...[
                        SizedBox(
                          // A fixed width, so a long verse wraps instead of
                          // making the whole middle one line wide and tiny.
                          width: size.width - Insets.xxl * 2,
                          child: MantraText(
                            data.mantra!,
                            size: 24,
                            maxLines: 2,
                            weight: FontWeight.w700,
                            color: style.accent,
                          ),
                        ),
                        const SizedBox(height: Insets.xl),
                      ],
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 64,
                            color: style.accent,
                          ),
                          const SizedBox(width: Insets.xs),
                          Text(
                            Fmt.count(data.streak, locale),
                            style: theme.textTheme.displayLarge?.copyWith(
                              color: style.primary,
                              fontWeight: FontWeight.w700,
                              height: 1,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Insets.xs),
                      Text(
                        l10n.shareStreakLabel,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: style.secondary,
                        ),
                      ),
                      if (sadhana != null && total != null) ...[
                        const SizedBox(height: Insets.md),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Insets.md,
                            vertical: Insets.xs,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: style.accent),
                            borderRadius: BorderRadius.circular(Radii.pill),
                          ),
                          child: Text(
                            '${l10n.sankalpDays(total)} · '
                            '${sadhana.dayNumber(data.today) == 0 ? l10n.sankalpBegins(Fmt.dayLabel(DayKeys.parse(sadhana.startDay), locale)) : l10n.dayXofY(sadhana.dayNumber(data.today), total)}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: style.accent,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Insets.xxl,
              vertical: Insets.lg,
            ),
            child: Row(
              children: [
                stat(Fmt.count(data.lifetimeJaap, locale), l10n.totalJaap),
                Container(width: 1, height: 36, color: style.line),
                stat(Fmt.count(data.lifetimeMalas, locale), l10n.totalMalas),
              ],
            ),
          ),
          // Who it is from: the companion, the name and what it is for, so
          // a card passed along a chat still says where it came from.
          Container(
            padding: const EdgeInsets.fromLTRB(
              Insets.xl,
              Insets.md,
              Insets.xl,
              Insets.md,
            ),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: style.line)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/branding/companion.png',
                  height: 48,
                  filterQuality: FilterQuality.medium,
                ),
                const SizedBox(width: Insets.md),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.brandName,
                        maxLines: 1,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: style.primary,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        l10n.brandTagline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: style.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
