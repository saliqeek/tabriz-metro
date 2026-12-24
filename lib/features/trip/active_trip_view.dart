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
    Duration remaining;
    if (_now.isBefore(plan.arriveAtOrigin)) {
      phase = l.walkToStation(plan.origin.name(persian: fa));
      remaining = plan.arriveAtOrigin.difference(_now);
      progress = 0;
    } else if (_now.isBefore(plan.boardAt)) {
      phase = l.waitForTrain;
      remaining = plan.boardAt.difference(_now);
      progress = 0;
    } else if (_now.isBefore(plan.arrival)) {
      phase =
          '${l.rideTrain} · ${l.towardStation(plan.destination.name(persian: fa))}';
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

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.navigation, color: t.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.activeTrip,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => ref.read(activeTripProvider.notifier).clear(),
                child: Text(l.cancelTrip),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(phase, style: TextStyle(color: t.fgMuted, fontSize: 13)),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: LayoutBuilder(
              builder: (context, c) {
                final w = c.maxWidth;
                return Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Container(
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: t.border,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeInOut,
                      left: 12 + (w - 24 - 24) * progress.clamp(0.0, 1.0),
                      top: 8,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: t.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: t.surface, width: 2),
                        ),
                        child: Icon(
                          LucideIcons.trainFront,
                          size: 12,
                          color: t.onPrimary,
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
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                plan.destination.name(persian: fa),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (arrived)
            Text(
              l.arrivedAtDestination,
              style: TextStyle(color: t.success, fontWeight: FontWeight.w800),
            )
          else
            Text(
              '${fmt.digits((remaining.inSeconds / 60).ceil())} '
              '${l.remainingToDestination}',
              style: TextStyle(color: t.primary, fontWeight: FontWeight.w800),
            ),
        ],
      ),
    );
  }
}
