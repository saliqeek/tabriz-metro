import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/settings.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/links.dart';
import '../../l10n/generated/app_localizations.dart';

/// Shows the "rate in Bazaar" dialog when the user has used the app long
/// enough. Call it from startup; it does nothing when it is not due.
Future<void> maybeShowRatingPrompt(BuildContext context, WidgetRef ref) async {
  final notifier = ref.read(settingsProvider.notifier);
  notifier.registerLaunch();
  if (!ref.read(settingsProvider).shouldAskRating) return;
  notifier.ratingShown();
  await showDialog<void>(
    context: context,
    builder: (_) => const RatingDialog(),
  );
}

class RatingDialog extends ConsumerStatefulWidget {
  const RatingDialog({super.key});

  @override
  ConsumerState<RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends ConsumerState<RatingDialog> {
  int _stars = 5;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = context.tokens;
    final notifier = ref.read(settingsProvider.notifier);

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      title: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: t.warningSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(LucideIcons.star, color: t.warning, size: 32),
          ),
          const SizedBox(height: 14),
          Text(
            l.ratingTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l.ratingBody,
            textAlign: TextAlign.center,
            style: TextStyle(color: t.fgMuted, fontSize: 13.5, height: 1.6),
          ),
          const SizedBox(height: 12),
          Text(
            l.ratingStarsHint,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: t.fgMuted,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: '$i',
                  onPressed: () => setState(() => _stars = i),
                  icon: Icon(
                    LucideIcons.star,
                    size: 26,
                    color: i <= _stars
                        ? t.warning
                        : t.fgMuted.withValues(alpha: 0.35),
                  ),
                ),
            ],
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  notifier.ratingFinished();
                  Navigator.of(context).pop();
                  openBazaarReview();
                },
                icon: const Icon(LucideIcons.store, size: 18),
                label: Text(l.ratingRateNow),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l.ratingLater),
                ),
                TextButton(
                  onPressed: () {
                    notifier.ratingFinished();
                    Navigator.of(context).pop();
                  },
                  child: Text(l.ratingNever),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
