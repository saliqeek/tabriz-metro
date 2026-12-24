import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/providers.dart';
import '../../app/settings.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/time_format.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';
import '../../domain/simulation/simulation_speed.dart';
import '../../domain/simulation/simulation_state.dart';
import '../../l10n/generated/app_localizations.dart';
import 'simulation_controller.dart';

/// Attribution chip: positions come from a timetable simulation, never live GPS.
class SimulationSourceBadge extends StatelessWidget {
  const SimulationSourceBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = context.tokens;
    return Pill(
      icon: LucideIcons.calculator,
      label: l.simPositionsNote,
      background: t.surface2,
      foreground: t.fgMuted,
    );
  }
}

String _directionLabel(AppLocalizations l, Direction d) =>
    d == Direction.towardNoor ? l.simDirectionNoor : l.simDirectionEylGoli;

String _dateLabel(BuildContext context, DateTime time) {
  final fa = Localizations.localeOf(context).languageCode == 'fa';
  if (fa) {
    final j = JalaliDate.fromGregorian(time);
    return '${j.day} ${j.monthNameFa} ${j.year}';
  }
  return '${time.year}/${time.month}/${time.day}';
}

// ---------------------------------------------------------------------------
// Train info sheet
// ---------------------------------------------------------------------------

/// Opens the details of one simulated run. A plain function so every renderer
/// (schematic, map, home preview) opens the same sheet.
Future<void> showTrainInfoSheet(BuildContext context, String trainId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _TrainInfoSheet(trainId: trainId),
  );
}

class _TrainInfoSheet extends ConsumerWidget {
  const _TrainInfoSheet({required this.trainId});

  final String trainId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = context.tokens;
    final fmt = ref.watch(formatProvider);
    final fa = ref.watch(
      settingsProvider.select((s) => s.languageCode == 'fa'),
    );
    final tt = ref.watch(timetableProvider);
    final controller = ref.read(simulationControllerProvider.notifier);
    final state = ref.watch(
      simulationControllerProvider.select(
        (s) =>
            (followed: s.followedTrainId, directionFilter: s.directionFilter),
      ),
    );

    return ValueListenableBuilder<SimulationSnapshot>(
      valueListenable: controller.snapshot,
      builder: (context, snap, _) {
        final train = snap.byId(trainId);
        if (train == null) {
          return _SheetShell(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.simCompleted, style: TextStyle(color: t.fgMuted)),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l.close),
                ),
              ],
            ),
          );
        }
        final from = tt.stations[train.fromIndex].name(persian: fa);
        final to = tt.stations[train.toIndex].name(persian: fa);
        final following = state.followed == train.id;
        final minutesOfDay = train.toMinutes.toDouble();
        return _SheetShell(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: t.primarySoft,
                      borderRadius: BorderRadius.circular(AppRadii.button),
                    ),
                    child: Icon(
                      LucideIcons.trainFront,
                      color: t.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.trainInfoTitle,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${l.trainInfoId}: ${train.id}',
                          style: TextStyle(color: t.fgMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(LucideIcons.x),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Pill(
                    icon: LucideIcons.arrowRight,
                    label: _directionLabel(l, train.direction),
                    background: t.surface2,
                  ),
                  Pill(
                    icon: LucideIcons.percent,
                    label: l.trainInfoProgress(
                      fmt.digits((train.progress * 100).round()),
                    ),
                  ),
                  Pill(
                    icon: LucideIcons.mapPin,
                    label: l.trainInfoRemaining(
                      fmt.digits(train.stopsRemaining),
                    ),
                  ),
                  Pill(
                    icon: LucideIcons.clock,
                    label: l.trainInfoEtaNext(
                      fmt.digits(
                        train.secondsToNextStation(minutesOfDay).round(),
                      ),
                    ),
                  ),
                  Pill(
                    icon: LucideIcons.play,
                    label: l.trainInfoOrigin(
                      fmt.minutes(train.originDepartureMinutes),
                    ),
                  ),
                  Pill(
                    icon: LucideIcons.flag,
                    label: l.trainInfoEtaDestination(
                      fmt.minutes(train.destinationArrivalMinutes),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _InfoRow(l.trainInfoFrom, from),
              _InfoRow(l.trainInfoTo, to),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: t.surface2,
                  borderRadius: BorderRadius.circular(AppRadii.cardSmall),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.trainInfoSource,
                      style: TextStyle(
                        color: t.fgMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l.trainInfoSourceSimulated,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l.trainInfoFreshness(fmt.clock(snap.time)),
                      style: TextStyle(color: t.fgMuted, fontSize: 12),
                    ),
                    if (!train.hasGeometry) ...[
                      const SizedBox(height: 6),
                      Text(
                        l.trainInfoNoGeometry,
                        style: TextStyle(color: t.warning, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: following
                    ? OutlinedButton.icon(
                        onPressed: () => controller.followTrain(null),
                        icon: const Icon(LucideIcons.circleStop, size: 18),
                        label: Text(l.simUnfollow),
                      )
                    : FilledButton.icon(
                        onPressed: () {
                          controller.followTrain(train.id);
                          if (state.directionFilter != null &&
                              state.directionFilter != train.direction) {
                            controller.setDirectionFilter(null);
                          }
                          Navigator.of(context).pop();
                        },
                        icon: const Icon(LucideIcons.crosshair, size: 18),
                        label: Text(l.simFollow),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SheetShell extends StatelessWidget {
  const _SheetShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: t.border),
      ),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: SingleChildScrollView(child: child),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: t.fgMuted, fontSize: 13),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Control bar
// ---------------------------------------------------------------------------

/// Compact playback bar shown under the maps. Attaches to the shared controller
/// so the ticker runs while a map is visible.
class SimulationControlBar extends ConsumerStatefulWidget {
  const SimulationControlBar({super.key});

  @override
  ConsumerState<SimulationControlBar> createState() =>
      _SimulationControlBarState();
}

class _SimulationControlBarState extends ConsumerState<SimulationControlBar> {
  SimulationController? _controller;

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
    super.dispose();
  }

  Future<void> _openDeck() async {
    final id = await showSimulationDeckSheet(context);
    if (id != null && mounted) await showTrainInfoSheet(context, id);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = context.tokens;
    final fmt = ref.watch(formatProvider);
    final state = ref.watch(simulationControllerProvider);
    final controller = ref.read(simulationControllerProvider.notifier);

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: t.border),
        boxShadow: softShadow(context),
      ),
      child: Row(
        children: [
          IconButton.filled(
            tooltip: state.playing ? l.simPause : l.simPlay,
            onPressed: controller.togglePlay,
            icon: Icon(
              state.playing ? LucideIcons.pause : LucideIcons.play,
              size: 20,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: ValueListenableBuilder<SimulationSnapshot>(
              valueListenable: controller.snapshot,
              builder: (context, snap, _) {
                final shown = state.playing ? snap.time : state.time;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          fmt.clock(shown),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Pill(
                            label: state.speed.label,
                            background: t.primarySoft,
                            foreground: t.primary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${_dateLabel(context, shown)} · '
                      '${l.simActiveTrains(fmt.digits(snap.trains.length))}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.fgMuted, fontSize: 11.5),
                    ),
                  ],
                );
              },
            ),
          ),
          IconButton(
            tooltip: l.simTime,
            onPressed: _openDeck,
            icon: Icon(LucideIcons.slidersHorizontal, color: t.fg),
          ),
          IconButton(
            tooltip: l.simResetNow,
            onPressed: controller.resetToRealTime,
            icon: Icon(LucideIcons.rotateCcw, color: t.fg),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Deck (time, date, speed, direction, train list)
// ---------------------------------------------------------------------------

/// Opens the simulation deck. Returns the id of a train the user picked.
Future<String?> showSimulationDeckSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _SimulationDeckSheet(),
  );
}

class _SimulationDeckSheet extends ConsumerWidget {
  const _SimulationDeckSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final t = context.tokens;
    final fmt = ref.watch(formatProvider);
    final fa = ref.watch(
      settingsProvider.select((s) => s.languageCode == 'fa'),
    );
    final tt = ref.watch(timetableProvider);
    final state = ref.watch(simulationControllerProvider);
    final controller = ref.read(simulationControllerProvider.notifier);

    return _SheetShell(
      child: ValueListenableBuilder<SimulationSnapshot>(
        valueListenable: controller.snapshot,
        builder: (context, snap, _) {
          final shown = state.playing ? snap.time : state.time;
          final minutes = shown.hour * 60 + shown.minute;
          final filtered = state.directionFilter == null
              ? snap.trains
              : snap.inDirection(state.directionFilter!);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.simTime,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(LucideIcons.x),
                  ),
                ],
              ),
              Text(
                l.simPositionsNote,
                style: TextStyle(color: t.fgMuted, fontSize: 12),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(LucideIcons.calendarDays, size: 18, color: t.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _dateLabel(context, shown),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: shown,
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2100),
                        helpText: l.simChooseDate,
                      );
                      if (picked != null) controller.selectDate(picked);
                    },
                    icon: const Icon(LucideIcons.calendarSearch, size: 16),
                    label: Text(l.simChooseDate),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                fmt.clock(shown),
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              Slider(
                min: 0,
                max: 1439,
                divisions: 1439,
                value: minutes.toDouble().clamp(0, 1439),
                label: fmt.minutes(minutes),
                onChanged: (v) =>
                    controller.selectTime(v ~/ 60, v.round() % 60),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _RoundAction(
                    tooltip: l.simStepBack,
                    icon: LucideIcons.undo2,
                    onPressed: () =>
                        controller.step(const Duration(minutes: -1)),
                  ),
                  IconButton.filled(
                    tooltip: state.playing ? l.simPause : l.simPlay,
                    onPressed: controller.togglePlay,
                    icon: Icon(
                      state.playing ? LucideIcons.pause : LucideIcons.play,
                    ),
                  ),
                  _RoundAction(
                    tooltip: l.simStepForward,
                    icon: LucideIcons.redo2,
                    onPressed: () =>
                        controller.step(const Duration(minutes: 1)),
                  ),
                  _RoundAction(
                    tooltip: l.simResetNow,
                    icon: LucideIcons.rotateCcw,
                    onPressed: controller.resetToRealTime,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                l.simSpeed,
                style: TextStyle(
                  color: t.fgMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in SimulationSpeed.values)
                    ChoiceChip(
                      label: Text(s.label),
                      selected: state.speed == s,
                      onSelected: (_) => controller.setSpeed(s),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                l.direction,
                style: TextStyle(
                  color: t.fgMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: Text(l.simDirectionAll),
                    selected: state.directionFilter == null,
                    onSelected: (_) => controller.setDirectionFilter(null),
                  ),
                  for (final d in Direction.values)
                    ChoiceChip(
                      label: Text(_directionLabel(l, d)),
                      selected: state.directionFilter == d,
                      onSelected: (_) => controller.setDirectionFilter(d),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              SectionTitle(
                l.simTrains,
                trailing: Text(
                  l.simActiveTrains(fmt.digits(filtered.length)),
                  style: TextStyle(color: t.fgMuted, fontSize: 12),
                ),
              ),
              if (filtered.isEmpty)
                Text(l.simNoTrains, style: TextStyle(color: t.fgMuted))
              else
                for (final train in filtered)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: t.surface2,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.cardSmall),
                      side: BorderSide(color: t.border),
                    ),
                    child: ListTile(
                      onTap: () => Navigator.of(context).pop(train.id),
                      leading: Icon(LucideIcons.trainFront, color: t.line1),
                      title: Text(
                        '${tt.stations[train.fromIndex].name(persian: fa)} → '
                        '${tt.stations[train.toIndex].name(persian: fa)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        '${train.id} · ${l.trainInfoRemaining(fmt.digits(train.stopsRemaining))}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: Icon(
                        LucideIcons.chevronLeft,
                        size: 18,
                        color: t.fgMuted,
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: t.surface2,
        side: BorderSide(color: t.border),
      ),
      icon: Icon(icon, size: 18, color: t.fg),
    );
  }
}
