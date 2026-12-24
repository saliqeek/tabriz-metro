import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/providers.dart';
import '../../app/settings.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/time_format.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import '../automations/automation_controller.dart';

class ActiveTripView extends ConsumerStatefulWidget {
  const ActiveTripView({super.key});

  @override
  ConsumerState<ActiveTripView> createState() => _ActiveTripViewState();
}

class _ActiveTripViewState extends ConsumerState<ActiveTripView> {
  Timer? _timer;
  DateTime _now = tehranNow();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      // Tick only while a trip is active: no rebuilds on an idle screen.
      if (!mounted || ref.read(activeTripProvider) == null) return;
      setState(() => _now = tehranNow());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trip = ref.watch(activeTripProvider);
    if (trip == null) return const SizedBox.shrink();
    final plan = trip.plan;
    final l = AppLocalizations.of(context);
    final t = context.tokens;
    final fmt = ref.watch(formatProvider);
    final fa = ref.watch(
      settingsProvider.select((s) => s.languageCode == 'fa'),
    );

    final arrived = !_now.isBefore(plan.arrival);
    double progress;
    String phase;
    String? nextStopLabel;
    String? nextStopEta;
    Duration remaining;
    if (_now.isBefore(plan.arriveAtOrigin)) {
      phase = l.walkToStation(plan.origin.name(persian: fa));
      remaining = plan.arriveAtOrigin.difference(_now);
      progress = 0;
    } else if (_now.isBefore(plan.boardAt)) {
      phase = l.waitForTrain;
      remaining = plan.boardAt.difference(_now);
      progress = 0;
      nextStopLabel = l.departsAt(fmt.clock(plan.boardAt));
    } else if (_now.isBefore(plan.arrival)) {
      final terminal = plan.destination.name(persian: fa);
      phase = '${l.onBoardTrain} · ${l.towardStation(terminal)}';
      remaining = plan.arrival.difference(_now);
      final stops = plan.stops;
      int idx = 0;
      for (var i = 0; i < stops.length - 1; i++) {
        if (!_now.isBefore(stops[i + 1].time)) {
          idx = i + 1;
        } else {
          break;
        }
      }
      if (idx < stops.length - 1) {
        final nextStop = stops[idx + 1];
        nextStopLabel = l.notifDestTitle(nextStop.station.name(persian: fa));
        final secs = nextStop.time.difference(_now).inSeconds;
        nextStopEta = l.trainInfoEtaNext(fmt.digits(secs < 0 ? 0 : secs));
      }
      if (idx >= stops.length - 1) {
        progress = 1;
      } else {
        final a = stops[idx].time;
        final b = stops[idx + 1].time;
        final seg = b.difference(a).inMilliseconds;
        final done = _now.difference(a).inMilliseconds;
        final p = seg <= 0 ? 1.0 : (done / seg).clamp(0.0, 1.0);
        progress = (idx + p) / (stops.length - 1);
      }
    } else {
      phase = l.arrivedAtDestination;
      remaining = Duration.zero;
      progress = 1;
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [t.hero, t.heroB],
        ),
        borderRadius: BorderRadius.circular(AppRadii.card),
        boxShadow: softShadow(context),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadii.button),
                ),
                child: Icon(LucideIcons.navigation, color: t.onHero, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l.activeTrip,
                  style: TextStyle(
                    color: t.onHero,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              TextButton(
                onPressed: () =>
                    ref.read(automationControllerProvider).stopTrip(),
                style: TextButton.styleFrom(
                  foregroundColor: t.onHero,
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                ),
                child: Text(l.cancelTrip),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            phase,
            style: TextStyle(
              color: t.onHero.withValues(alpha: 0.9),
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          if (arrived)
            Row(
              children: [
                Icon(LucideIcons.checkCircle2, color: t.onHero, size: 26),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.arrivedAtDestination,
                    style: TextStyle(
                      color: t.onHero,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  fmt.digits((remaining.inSeconds / 60).ceil()),
                  style: TextStyle(
                    color: t.onHero,
                    fontSize: 40,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    _now.isBefore(plan.boardAt)
                        ? l.minutesUnit
                        : l.remainingToDestination,
                    style: TextStyle(
                      color: t.onHero.withValues(alpha: 0.85),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 14),
          SizedBox(
            height: 36,
            child: LayoutBuilder(
              builder: (context, c) {
                final w = c.maxWidth;
                return Stack(
                  alignment: AlignmentDirectional.centerStart,
                  children: [
                    Container(
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        height: 6,
                        width: 12 + (w - 24) * progress.clamp(0.0, 1.0),
                        decoration: BoxDecoration(
                          color: t.onHero,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    AnimatedPositionedDirectional(
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeInOut,
                      start: 12 + (w - 24 - 24) * progress.clamp(0.0, 1.0),
                      top: 6,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: t.onHero,
                          shape: BoxShape.circle,
                          border: Border.all(color: t.hero, width: 2),
                        ),
                        child: Icon(
                          LucideIcons.trainFront,
                          size: 12,
                          color: t.hero,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                plan.origin.name(persian: fa),
                style: TextStyle(
                  color: t.onHero,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                plan.destination.name(persian: fa),
                style: TextStyle(
                  color: t.onHero,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (nextStopLabel != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadii.cardSmall),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.mapPin, size: 16, color: t.onHero),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      nextStopLabel,
                      style: TextStyle(
                        color: t.onHero,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  if (nextStopEta != null)
                    Text(
                      nextStopEta,
                      style: TextStyle(
                        color: t.onHero.withValues(alpha: 0.85),
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                LucideIcons.bellRing,
                size: 14,
                color: t.onHero.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  trip.notificationsOk
                      ? l.tripStartedBody
                      : l.notificationsDenied,
                  style: TextStyle(
                    color: t.onHero.withValues(alpha: 0.8),
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
