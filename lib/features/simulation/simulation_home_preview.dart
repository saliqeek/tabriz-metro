import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/settings.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';
import '../../domain/schedule/schedule_engine.dart';
import '../../domain/simulation/simulated_train.dart';
import '../../domain/simulation/simulation_state.dart';
import '../../l10n/generated/app_localizations.dart';
import 'simulation_controller.dart';

/// Live position of the trains on the line for Home, fed by the shared
/// snapshot. Station names (including the middle stations) are written under
/// the rail and the trains move smoothly with the simulation clock.
class SimulationHomePreview extends ConsumerStatefulWidget {
  const SimulationHomePreview({super.key});

  @override
  ConsumerState<SimulationHomePreview> createState() =>
      _SimulationHomePreviewState();
}

class _SimulationHomePreviewState extends ConsumerState<SimulationHomePreview> {
  static const double _itemW = 64;
  static const double _padX = 28;
  static const double _railTop = 24;

  SimulationController? _controller;
  final _scroll = ScrollController();
  int? _centeredFor;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller = ref.read(simulationControllerProvider.notifier);
      _controller!.attach();
    });
  }

  @override
  void dispose() {
    // Saved in initState: `ref` is unsafe in dispose().
    _controller?.detach();
    _scroll.dispose();
    super.dispose();
  }

  void _centerOn(int index) {
    _centeredFor = index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final pos = _scroll.position;
      final target =
          (_padX + _itemW * (index + 0.5)) - pos.viewportDimension / 2;
      _scroll.jumpTo(target.clamp(0.0, pos.maxScrollExtent));
    });
  }

  ({SimulatedTrain? train, int eta, DateTime time})? _nearest(
    SimulationSnapshot snap,
    ScheduleEngine engine,
    int stationIndex,
    Direction d,
    DateTime now,
  ) {
    final dep = engine.nextDeparture(stationIndex, d, now);
    if (dep == null) return null;
    SimulatedTrain? match;
    for (final tr in snap.inDirection(d)) {
      if (tr.tripIndex == dep.tripIndex &&
          tr.scheduleType == dep.scheduleType) {
        match = tr;
        break;
      }
    }
    return (train: match, eta: dep.minutesFrom(now), time: dep.time);
  }

  String _position(
    AppLocalizations l,
    Fmt fmt,
    Timetable tt,
    SimulatedTrain tr,
    bool fa,
  ) {
    final from = tt.stations[tr.fromIndex].name(persian: fa);
    final to = tt.stations[tr.toIndex].name(persian: fa);
    if (tr.progress < 0.06) return l.simAtStation(from);
    if (tr.progress > 0.94) return l.simAtStation(to);
    return '${l.simBetween(from, to)} · '
        '${l.simProgressPercent(fmt.digits((tr.progress * 100).round()))}';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = context.tokens;
    final fmt = ref.watch(formatProvider);
    final tt = ref.watch(timetableProvider);
    final engine = ref.watch(engineProvider);
    final controller = ref.read(simulationControllerProvider.notifier);
    final station = ref.watch(selectedStationProvider);
    final fa = ref.watch(
      settingsProvider.select((s) => s.languageCode == 'fa'),
    );

    if (_centeredFor != station.index) _centerOn(station.index);

    return AppCard(
      onTap: () => context.push(Routes.map),
      child: ValueListenableBuilder<SimulationSnapshot>(
        valueListenable: controller.snapshot,
        builder: (context, snap, _) {
          final width = tt.stationCount * _itemW + _padX * 2;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.trainTrack, size: 18, color: t.line1),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.simLinesTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: t.success,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    fmt.clock(snap.time),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: t.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              Text(
                l.simPositionsNote,
                style: TextStyle(color: t.fgMuted, fontSize: 10.5),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 86,
                child: SingleChildScrollView(
                  controller: _scroll,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: SizedBox(
                    width: width,
                    height: 86,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: _padX + _itemW / 2,
                          right: _padX + _itemW / 2,
                          top: _railTop - 2,
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: t.line1.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            const SizedBox(width: _padX),
                            for (var i = 0; i < tt.stationCount; i++)
                              SizedBox(
                                width: _itemW,
                                child: Column(
                                  children: [
                                    const SizedBox(height: _railTop - 6),
                                    SizedBox(
                                      height: 12,
                                      child: Center(
                                        child: Container(
                                          width: i == station.index ? 14 : 9,
                                          height: i == station.index ? 14 : 9,
                                          decoration: BoxDecoration(
                                            color: i == station.index
                                                ? t.primary
                                                : t.surface,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: i == station.index
                                                  ? t.primary
                                                  : t.fgMuted.withValues(
                                                      alpha: 0.7,
                                                    ),
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      tt.stations[i].name(persian: fa),
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        height: 1.2,
                                        fontWeight: i == station.index
                                            ? FontWeight.w800
                                            : FontWeight.w500,
                                        color: i == station.index
                                            ? t.primary
                                            : t.fgMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        for (final train in snap.trains) _trainMarker(t, train),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (engine.isClosed(snap.time))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    l.serviceClosedToday,
                    style: TextStyle(
                      color: t.warning,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              for (final d in Direction.values) ...[
                _directionRow(l, t, fmt, tt, engine, snap, station, d, fa),
                if (d == Direction.towardNoor) const SizedBox(height: 6),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _trainMarker(AppTokens t, SimulatedTrain train) {
    final idx =
        train.fromIndex +
        (train.toIndex - train.fromIndex) * train.progress.clamp(0.0, 1.0);
    final x = _padX + _itemW / 2 + idx * _itemW;
    final color = train.direction == Direction.towardNoor
        ? t.primary
        : t.warning;
    final ink = color.computeLuminance() > 0.55 ? Colors.black87 : Colors.white;
    return Positioned(
      left: x - 11,
      top: _railTop - 11,
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: t.surface, width: 2),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.35),
              blurRadius: 6,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Icon(LucideIcons.trainFront, size: 11, color: ink),
      ),
    );
  }

  Widget _directionRow(
    AppLocalizations l,
    AppTokens t,
    Fmt fmt,
    Timetable tt,
    ScheduleEngine engine,
    SimulationSnapshot snap,
    Station station,
    Direction d,
    bool fa,
  ) {
    final terminal = tt.terminalOf(d).name(persian: fa);
    final endOfLine = tt.isEndOfLine(station.index, d);
    final best = endOfLine
        ? null
        : _nearest(snap, engine, station.index, d, snap.time);
    final color = d == Direction.towardNoor ? t.primary : t.warning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              d == Direction.towardNoor
                  ? LucideIcons.arrowUp
                  : LucideIcons.arrowDown,
              size: 14,
              color: color,
            ),
            const SizedBox(width: 6),
            Expanded(
              flex: 3,
              child: Text(
                l.towardStation(terminal),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              flex: 4,
              child: Text(
                endOfLine
                    ? l.endOfLineHere
                    : best == null
                    ? l.simNoTrainsNow
                    : best.eta == 0 && best.train != null
                    ? l.simAtYourStation
                    : l.simToYourStation(fmt.digits(best.eta)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: TextStyle(
                  color: best == null ? t.fgMuted : color,
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                ),
              ),
            ),
          ],
        ),
        if (best != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 20, top: 2),
            child: Text(
              best.train == null
                  ? l.notifTripWait(fmt.clock(best.time))
                  : _position(l, fmt, tt, best.train!, fa),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: t.fgMuted, fontSize: 11),
            ),
          ),
      ],
    );
  }
}
