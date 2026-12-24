import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/providers.dart';
import '../../app/settings.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';
import '../../domain/schedule/schedule_engine.dart';
import '../../l10n/generated/app_localizations.dart';
import '../stations/station_picker.dart';

enum _ChipState { past, next, future }

class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key, this.stationId, this.standalone = false});

  /// Station to show; defaults to the selected station.
  final String? stationId;

  /// Pushed on top of the shell (shows a back button).
  final bool standalone;

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  ScheduleType? _type;
  Direction? _direction;
  String? _stationId;
  final _scroll = ScrollController();
  final _nextKey = GlobalKey();
  bool _scrolled = false;

  @override
  void initState() {
    super.initState();
    _stationId = widget.stationId;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToNow() {
    final ctx = _nextKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.35,
        duration: const Duration(milliseconds: 300),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = context.tokens;
    final tt = ref.watch(timetableProvider);
    final engine = ref.watch(engineProvider);
    final now = ref.watch(nowProvider);
    final fmt = ref.watch(formatProvider);
    final settings = ref.watch(settingsProvider);
    final fa = settings.languageCode == 'fa';
    final station =
        tt.stationById(_stationId ?? '') ??
        ref.watch<Station>(selectedStationProvider);
    final todayType = engine.scheduleTypeFor(now);
    final type = _type ?? todayType;
    final available = Direction.values
        .where((d) => !tt.isEndOfLine(station.index, d))
        .toList();
    // Both directions stay selectable; an end-of-line direction shows a note
    // instead of silently falling back to the other direction.
    final direction = _direction ?? available.first;
    final directionAtEnd = tt.isEndOfLine(station.index, direction);
    final schedule = tt[type];
    final window = engine.serviceWindow(station.index, direction, type);
    final departures = engine.dayDepartures(
      station.index,
      direction,
      now,
      type: type,
    );
    final closed = engine.isClosed(now);
    final isToday = type == todayType;
    final nowMinute = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    );
    Departure? nextDep;
    if (isToday) {
      for (final d in departures) {
        if (!d.time.isBefore(nowMinute)) {
          nextDep = d;
          break;
        }
      }
    }

    // Group by hour.
    final byHour = <int, List<Departure>>{};
    for (final d in departures) {
      byHour.putIfAbsent(d.time.hour, () => []).add(d);
    }

    if (!_scrolled && nextDep != null) {
      _scrolled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToNow());
    }

    final fav = settings.isFavorite(station.id);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.standalone,
        leading: widget.standalone
            ? IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                icon: const Icon(LucideIcons.arrowLeft),
                onPressed: () => context.pop(),
              )
            : null,
        title: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.button),
          onTap: () async {
            final s = await showStationPicker(context, selectedId: station.id);
            if (s != null) {
              setState(() {
                _stationId = s.id;
                _scrolled = false;
              });
              if (!widget.standalone) {
                ref.read(settingsProvider.notifier).selectStation(s.id);
              }
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Text(station.name(persian: fa))),
                const SizedBox(width: 4),
                const Icon(LucideIcons.chevronDown, size: 18),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: fav ? l.unfavorite : l.favorite,
            onPressed: () =>
                ref.read(settingsProvider.notifier).toggleFavorite(station.id),
            icon: Icon(LucideIcons.star, color: fav ? t.warning : t.fgMuted),
          ),
        ],
      ),
      body: ListView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(
          AppSizes.gutter,
          4,
          AppSizes.gutter,
          24,
        ),
        children: [
          _HeroCard(
            station: station,
            fa: fa,
            direction: direction,
            available: available,
            next: directionAtEnd ? null : nextDep,
            isToday: isToday,
            closed: closed,
            window: window,
            fmt: fmt,
            now: now,
            onDirection: (d) => setState(() {
              _direction = d;
              _scrolled = false;
            }),
          ),
          const SizedBox(height: 12),
          PillToggle<ScheduleType>(
            options: [
              (ScheduleType.weekday, l.weekday, LucideIcons.briefcase),
              (ScheduleType.holiday, l.holiday, LucideIcons.sun),
            ],
            value: type,
            onChanged: (v) => setState(() {
              _type = v;
              _scrolled = false;
            }),
          ),
          const SizedBox(height: 12),
          if (closed) ...[
            InfoBanner(
              warning: true,
              icon: LucideIcons.circleAlert,
              child: Text(
                '${l.serviceClosedToday} — ${engine.closureOn(now)?.name(persian: fa) ?? ''}',
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (directionAtEnd) ...[
            InfoBanner(
              icon: LucideIcons.flag,
              child: Text(l.noDirectionService),
            ),
            const SizedBox(height: 10),
          ],
          AppCard(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _StatLine(
                  icon: LucideIcons.timer,
                  text:
                      '${l.headway}: ${l.headwayEvery(fmt.digits(schedule.headwayMinutes))}',
                ),
                if (window != null) ...[
                  _StatLine(
                    icon: LucideIcons.play,
                    text: '${l.firstTrain}: ${fmt.minutes(window.first)}',
                  ),
                  _StatLine(
                    icon: LucideIcons.flag,
                    text: '${l.lastTrain}: ${fmt.minutes(window.last)}',
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          SectionTitle(l.schedule),
          if (byHour.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Icon(LucideIcons.calendarOff, size: 32, color: t.fgMuted),
                  const SizedBox(height: 8),
                  Text(
                    directionAtEnd
                        ? l.noDirectionService
                        : isToday
                        ? l.noMoreTrainsToday
                        : l.simNoTrainsNow,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: t.fgMuted),
                  ),
                ],
              ),
            ),
          for (final entry in byHour.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 16, 0, 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: t.primarySoft,
                      borderRadius: BorderRadius.circular(AppRadii.chip),
                    ),
                    child: Text(
                      l.hourLabel(
                        fmt.digits(entry.key.toString().padLeft(2, '0')),
                      ),
                      style: TextStyle(
                        color: t.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Divider(color: t.border, height: 1)),
                ],
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in entry.value)
                  _TimeChip(
                    key: identical(d, nextDep) ? _nextKey : null,
                    label: fmt.clock(d.time),
                    state: !isToday
                        ? _ChipState.future
                        : identical(d, nextDep)
                        ? _ChipState.next
                        : d.time.isBefore(nowMinute)
                        ? _ChipState.past
                        : _ChipState.future,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          Text(
            l.estimatedNote,
            style: TextStyle(color: t.fgMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.station,
    required this.fa,
    required this.direction,
    required this.available,
    required this.next,
    required this.isToday,
    required this.closed,
    required this.window,
    required this.fmt,
    required this.now,
    required this.onDirection,
  });

  final Station station;
  final bool fa;
  final Direction direction;
  final List<Direction> available;
  final Departure? next;
  final bool isToday;
  final bool closed;
  final ServiceWindow? window;
  final Fmt fmt;
  final DateTime now;
  final ValueChanged<Direction> onDirection;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = context.tokens;
    final tt = ProviderScope.containerOf(context).read(timetableProvider);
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.yourStation,
                      style: TextStyle(
                        color: t.onHero.withValues(alpha: 0.7),
                        fontSize: 11.5,
                      ),
                    ),
                    Text(
                      station.name(persian: fa),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.onHero,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              if (isToday)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadii.chip),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.clock,
                        size: 14,
                        color: t.onHero.withValues(alpha: 0.9),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        fmt.clock(now),
                        style: TextStyle(
                          color: t.onHero,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          // Direction switch: both directions are always tappable.
          Row(
            children: [
              for (final d in Direction.values) ...[
                if (d != Direction.values.first) const SizedBox(width: 8),
                Expanded(
                  child: _DirectionButton(
                    label: l.towardStation(tt.terminalOf(d).name(persian: fa)),
                    icon: d == Direction.towardNoor
                        ? LucideIcons.arrowUp
                        : LucideIcons.arrowDown,
                    selected: d == direction,
                    enabled: available.contains(d),
                    onTap: () => onDirection(d),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          if (next != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          fmt.digits(next!.minutesFrom(now)),
                          style: TextStyle(
                            color: t.onHero,
                            fontSize: 46,
                            height: 1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            l.minutesUnit,
                            style: TextStyle(
                              color: t.onHero.withValues(alpha: 0.8),
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: t.onHero.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(AppRadii.chip),
                        ),
                        child: Text(
                          l.nextBadge,
                          style: TextStyle(
                            color: t.onHero,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l.departsAt(fmt.clock(next!.time)),
                        style: TextStyle(
                          color: t.onHero,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else
            Text(
              closed
                  ? l.serviceClosedToday
                  : !isToday
                  ? window == null
                        ? l.simNoTrainsNow
                        : l.firstTrainNextDay(fmt.minutes(window!.first))
                  : l.noMoreTrainsToday,
              style: TextStyle(
                color: t.onHero.withValues(alpha: 0.9),
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }
}

class _DirectionButton extends StatelessWidget {
  const _DirectionButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ink = t.onHero;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? ink.withValues(alpha: 0.2) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: ink.withValues(alpha: selected ? 0.85 : 0.25),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 15, color: ink.withValues(alpha: 0.9)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ink.withValues(alpha: enabled ? 1 : 0.55),
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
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

class _StatLine extends StatelessWidget {
  const _StatLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: t.primary),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({super.key, required this.label, required this.state});

  final String label;
  final _ChipState state;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = context.tokens;
    final isNext = state == _ChipState.next;
    final isPast = state == _ChipState.past;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      constraints: const BoxConstraints(minWidth: 68, minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isNext
            ? t.primary
            : isPast
            ? t.surface2
            : t.surface,
        border: Border.all(
          color: isNext
              ? t.primary
              : isPast
              ? t.surface2
              : t.border,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: isNext ? softShadow(context) : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isNext
                  ? t.onPrimary
                  : isPast
                  ? t.fgMuted
                  : t.fg,
              fontWeight: isNext ? FontWeight.w800 : FontWeight.w600,
              fontSize: 14,
              decoration: isPast ? TextDecoration.lineThrough : null,
              decorationColor: t.fgMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (isNext)
            Text(
              l.nextBadge,
              style: TextStyle(
                color: t.onPrimary.withValues(alpha: 0.9),
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }
}
