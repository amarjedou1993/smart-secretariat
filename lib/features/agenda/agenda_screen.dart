import '../../core/office_text.dart';

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/phosphor.dart';

import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../core/theme/app_theme.dart' show serifFeatures;
import '../../core/theme/tokens.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';
import 'appointment_editor.dart';
import '../../core/widgets/modal.dart';
import '../../app/protocol.dart';
import '../protocol/protocol_ui.dart';

/// The minister's agenda: a week strip, the day as a timeline, and the
/// selected appointment in a side panel (a dialog on phones).
class AgendaScreen extends ConsumerStatefulWidget {
  const AgendaScreen({super.key});

  @override
  ConsumerState<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends ConsumerState<AgendaScreen> {
  DateTime? _day;
  String? _selectedId;
  bool _showCancelled = false;

  DateTime get _today =>
      ref.read(todayProvider).value ?? _dateOf(DateTime.now());
  static DateTime _dateOf(DateTime t) => DateTime(t.year, t.month, t.day);

  void _select(DateTime day) => setState(() {
    _day = day;
    _selectedId = null;
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final role = ref.watch(currentUserProvider).value?.role;
    final canEdit = role?.canManageAgenda ?? false;
    final today = ref.watch(todayProvider).value ?? _today;
    final day = _day ?? today;
    final weekStart = mondayOf(day);
    final weekAsync = ref.watch(weekAgendaProvider(weekStart));
    final loading = weekAsync.isLoading && !weekAsync.hasValue;
    final week = weekAsync.value ?? const [];
    // Cancelled appointments leave the day at once; they stay one tap away.
    final cancelledCount = week
        .where(
          (a) =>
              _dateOf(a.start) == day &&
              a.status == AppointmentStatus.cancelled,
        )
        .length;
    final dayItems = [
      for (final a in week)
        if (_dateOf(a.start) == day &&
            (_showCancelled || a.status != AppointmentStatus.cancelled))
          a,
    ];
    final selected = dayItems.where((a) => a.id == _selectedId).firstOrNull;

    Future<void> create() async {
      final now = ref.read(clockProvider)();
      var start = DateTime(
        day.year,
        day.month,
        day.day,
        math.max(9, now.hour + 1),
      );
      if (day != today) start = DateTime(day.year, day.month, day.day, 9);
      final a = await showAppointmentEditor(context, start: start);
      if (a != null) {
        setState(() {
          _day = _dateOf(a.start);
          _selectedId = a.id;
        });
      }
    }

    return AppShell(
      location: '/agenda',
      title: l.agendaTitle(headOf(l, ref.watch(officeProvider))),
      subtitle: l.agendaSubtitle,
      actions: [
        SizedBox(
          width: double.infinity,
          child: Row(
            children: [
              Expanded(
                child: _WeekNavigator(
                  weekStart: weekStart,
                  isCurrentWeek: weekStart == mondayOf(today),
                  onPrevious: () =>
                      _select(day.subtract(const Duration(days: 7))),
                  onNext: () => _select(day.add(const Duration(days: 7))),
                  onToday: () => _select(today),
                ),
              ),
              if (canEdit) ...[
                const SizedBox(width: Space.m),
                LayoutBuilder(
                  builder: (context, _) =>
                      MediaQuery.sizeOf(context).width < 700
                      ? RoundIconButton(
                          icon: PhosphorIconsLight.plus,
                          tooltip: l.newAppointment,
                          onPressed: create,
                        )
                      : PillButton(
                          label: l.newAppointment,
                          icon: const Icon(PhosphorIconsLight.plus, size: 20),
                          height: 44,
                          onPressed: create,
                        ),
                ),
              ],
            ],
          ),
        ),
      ],
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 920;
          final strip = _WeekStrip(
            weekStart: weekStart,
            selected: day,
            today: today,
            items: week,
            onSelect: _select,
          );
          if (!wide) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                strip,
                const SizedBox(height: Space.m),
                _ProtocolLine(day: day),
                Expanded(
                  child: _DayList(
                    prayer: ref.watch(prayerOfDayProvider(day)),
                    items: dayItems,
                    onOpen: (a) => _openDetails(context, a, canEdit),
                    cancelledCount: cancelledCount,
                    loading: loading,
                    showCancelled: _showCancelled,
                    onToggleCancelled: () =>
                        setState(() => _showCancelled = !_showCancelled),
                  ),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              strip,
              const SizedBox(height: Space.l),
              _ProtocolLine(day: day),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      // The card ends above the window's edge (or the tab
                      // bar), never cut by it.
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: pageEndPadding(context),
                        ),
                        child: _DayTimeline(
                          key: ValueKey(day),
                          day: day,
                          isToday: day == today,
                          items: dayItems,
                          selectedId: _selectedId,
                          onSelect: (a) => setState(() => _selectedId = a.id),
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.l),
                    SizedBox(
                      width: box.maxWidth >= 1200 ? 380 : 320,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        switchInCurve: Curves.easeOutCubic,
                        layoutBuilder: (current, previous) => Stack(
                          alignment: Alignment.topCenter,
                          children: [...previous, ?current],
                        ),
                        child: selected == null
                            ? SingleChildScrollView(
                                key: const ValueKey('summary'),
                                padding: EdgeInsets.only(
                                  bottom: pageEndPadding(context),
                                ),
                                child: _DaySummary(
                                  day: day,
                                  items: dayItems,
                                  onSelect: (a) =>
                                      setState(() => _selectedId = a.id),
                                ),
                              )
                            : SingleChildScrollView(
                                key: ValueKey(selected.id),
                                padding: EdgeInsets.only(
                                  bottom: pageEndPadding(context),
                                ),
                                child: AppointmentDetails(
                                  appointment: selected,
                                  canEdit: canEdit,
                                  onClose: () =>
                                      setState(() => _selectedId = null),
                                  onMoved: (a) => setState(() {
                                    _day = _dateOf(a);
                                  }),
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openDetails(BuildContext context, Appointment a, bool canEdit) =>
      showAppointmentDetails(
        context,
        a,
        canEdit: canEdit,
        onMoved: (d) => _select(_dateOf(d)),
        fromCard: true,
      );
}

/// One appointment's details over the current page (agenda, home, a
/// notice), so a tap on an appointment always opens that appointment.
Future<void> showAppointmentDetails(
  BuildContext context,
  Appointment a, {
  required bool canEdit,
  ValueChanged<DateTime>? onMoved,
  bool fromCard = false,
}) => fromCard
    ? showCardSheet<void>(
        context: context,
        tag: appointmentHeroTag(a),
        builder: (context, tag) => _detailsSheet(
          context,
          a,
          canEdit: canEdit,
          onMoved: onMoved,
          heroTag: tag,
        ),
      )
    : showAppDialog<void>(
        context: context,
        builder: (context) =>
            _detailsSheet(context, a, canEdit: canEdit, onMoved: onMoved),
      );

/// Tag shared by an appointment card and its details sheet.
String appointmentHeroTag(Appointment a) => 'appointment-${a.id}';

Widget _detailsSheet(
  BuildContext context,
  Appointment a, {
  required bool canEdit,
  ValueChanged<DateTime>? onMoved,
  Object? heroTag,
}) => SheetFrame(
  maxWidth: 440,
  decorate: false,
  heroTag: heroTag,
  child: SingleChildScrollView(
    child: AppointmentDetails(
      appointment: a,
      canEdit: canEdit,
      opaque: true,
      onClose: () => Navigator.of(context).pop(),
      onMoved: onMoved ?? (_) {},
    ),
  ),
);

class _WeekNavigator extends StatelessWidget {
  const _WeekNavigator({
    required this.weekStart,
    required this.isCurrentWeek,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final DateTime weekStart;
  final bool isCurrentWeek;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final end = weekStart.add(const Duration(days: 6));
    final compact = MediaQuery.sizeOf(context).width < 700;
    final String label;
    if (compact) {
      label =
          '${DateFormat.MMMd(locale).format(weekStart)} – '
          '${DateFormat.MMMd(locale).format(end)}';
    } else if (weekStart.month == end.month) {
      label = '${weekStart.day} – ${DateFormat.yMMMMd(locale).format(end)}';
    } else {
      label =
          '${DateFormat.MMMMd(locale).format(weekStart)} – '
          '${DateFormat.yMMMMd(locale).format(end)}';
    }
    // Arrows follow the reading direction: "previous" points back.
    final rtl = Localizations.localeOf(context).languageCode == 'ar';
    return Row(
      children: [
        RoundIconButton(
          icon: rtl
              ? PhosphorIconsLight.caretRight
              : PhosphorIconsLight.caretLeft,
          tooltip: l.previousWeek,
          onPressed: onPrevious,
        ),
        const SizedBox(width: Space.s),
        RoundIconButton(
          icon: rtl
              ? PhosphorIconsLight.caretLeft
              : PhosphorIconsLight.caretRight,
          tooltip: l.nextWeek,
          onPressed: onNext,
        ),
        const SizedBox(width: Space.m),
        Flexible(
          // The whole week always shows; it shrinks a little on phones.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              latinDigits(label),
              maxLines: 1,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        if (!isCurrentWeek) ...[
          const SizedBox(width: Space.m),
          PillButton(
            label: l.today,
            kind: PillKind.ghost,
            height: 40,
            onPressed: onToday,
          ),
        ],
      ],
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.weekStart,
    required this.selected,
    required this.today,
    required this.items,
    required this.onSelect,
  });

  final DateTime weekStart;
  final DateTime selected;
  final DateTime today;
  final List<Appointment> items;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final l = AppLocalizations.of(context);
    final days = [for (var i = 0; i < 7; i++) weekStart.add(Duration(days: i))];
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < 620;
        final gap = compact ? Space.s : Space.sm;
        Widget tile(int i) {
          final d = days[i];
          final isSel = d == selected;
          final isToday = d == today;
          final count = items
              .where(
                (a) =>
                    a.start.year == d.year &&
                    a.start.month == d.month &&
                    a.start.day == d.day &&
                    a.status != AppointmentStatus.cancelled,
              )
              .length;
          final weekday = DateFormat.E(locale).format(d);
          return Semantics(
            button: true,
            selected: isSel,
            label:
                '${DateFormat.MMMMEEEEd(locale).format(d)}, ${l.appointmentsCount(count)}',
            child: GestureDetector(
              onTap: () => onSelect(d),
              behavior: HitTestBehavior.opaque,
              // The gaps between days belong to the tap area: each day is
              // a full thumb wide on a phone even when drawn narrower.
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: i > 0 ? gap / 2 : 0,
                  end: i < 6 ? gap / 2 : 0,
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  height: compact ? 78 : 96,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(compact ? 16 : 20),
                    color: isSel ? Palette.selected : Palette.surface,
                    border: Border.all(
                      color: isSel ? Palette.gold : Palette.line,
                      width: isSel ? 1.4 : 1,
                    ),
                    boxShadow: isSel
                        ? const [
                            BoxShadow(
                              color: Color(0x33D4B25A),
                              blurRadius: 24,
                              spreadRadius: -6,
                            ),
                          ]
                        : null,
                  ),
                  // Scales down instead of overflowing with large text sizes.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          (isToday && !compact ? l.today : weekday)
                              .toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.fade,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: isToday ? Palette.gold : Palette.muted,
                                fontSize: compact ? 11 : null,
                              ),
                        ),
                        const SizedBox(height: Space.xs),
                        Text(
                          '${d.day}',
                          style: TextStyle(
                            fontFamily: Fonts.serif,
                            fontSize: compact ? 24 : 30,
                            height: 1.1,
                            color: isSel || isToday
                                ? Palette.text
                                : Palette.muted,
                            fontFeatures: const [FontFeature.liningFigures()],
                          ),
                        ),
                        SizedBox(height: compact ? Space.xs : Space.s),
                        _CountDots(count: count, highlight: isSel),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return Row(
          children: [for (var i = 0; i < 7; i++) Expanded(child: tile(i))],
        );
      },
    );
  }
}

class _CountDots extends StatelessWidget {
  const _CountDots({required this.count, required this.highlight});
  final int count;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final shown = math.min(count, 4);
    return SizedBox(
      height: 6,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < shown; i++)
            Container(
              width: 5,
              height: 5,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: highlight || i == 0
                    ? Palette.gold
                    : Palette.gold.withValues(alpha: .45),
              ),
            ),
        ],
      ),
    );
  }
}

const _firstHour = 7;
const _lastHour = 21;
const _hourHeight = 96.0;
const _gutter = 64.0;

/// The day as a vertical timeline from 7:00 to 21:00.
class _DayTimeline extends ConsumerStatefulWidget {
  const _DayTimeline({
    super.key,
    required this.day,
    required this.isToday,
    required this.items,
    required this.selectedId,
    required this.onSelect,
  });

  final DateTime day;
  final bool isToday;
  final List<Appointment> items;
  final String? selectedId;
  final ValueChanged<Appointment> onSelect;

  @override
  ConsumerState<_DayTimeline> createState() => _DayTimelineState();
}

class _DayTimelineState extends ConsumerState<_DayTimeline> {
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    // Open on the current hour while the working day is on, otherwise on
    // the first appointment of the day.
    final now = ref.read(clockProvider)();
    final first = widget.items.isEmpty ? 8 : widget.items.first.start.hour;
    final last = widget.items.isEmpty ? 18 : widget.items.last.end.hour;
    final firstHour = widget.isToday && now.hour >= first && now.hour < last
        ? now.hour - 1
        : first - 1;
    final offset = (firstHour - _firstHour).clamp(0, 24) * _hourHeight;
    _scroll = ScrollController(initialScrollOffset: offset.toDouble());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double _y(DateTime t) =>
      ((t.hour - _firstHour) * 60 + t.minute) * _hourHeight / 60;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final categories = ref.watch(visitorCategoryMapProvider);
    final now = ref.watch(minuteProvider);
    final total = (_lastHour - _firstHour) * _hourHeight;
    final lanes = _lanes(widget.items);
    final prayer = ref.watch(prayerOfDayProvider(widget.day));

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: Palette.line),
        color: Palette.surface,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Scrollbar(
            controller: _scroll,
            child: SingleChildScrollView(
              controller: _scroll,
              // The last hour's label sits on its line: room below it.
              padding: const EdgeInsets.only(
                top: Space.m,
                bottom: Space.xl + Space.s,
              ),
              child: SizedBox(
                height: total + 1,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final width = box.maxWidth - _gutter - Space.m;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: _HourGridPainter(
                                rtl:
                                    Directionality.of(context) ==
                                    TextDirection.rtl,
                              ),
                            ),
                          ),
                        ),
                        for (var h = _firstHour; h <= _lastHour; h++)
                          PositionedDirectional(
                            start: 0,
                            width: _gutter - 12,
                            top: (h - _firstHour) * _hourHeight - 9,
                            child: Text(
                              '${h.toString().padLeft(2, '0')}:00',
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Palette.muted,
                                fontFeatures: [
                                  FontFeature.tabularFigures(),
                                  FontFeature.liningFigures(),
                                ],
                              ),
                            ),
                          ),
                        if (prayer != null)
                          PositionedDirectional(
                            top: _y(prayer.start),
                            height: _y(prayer.end) - _y(prayer.start),
                            start: _gutter,
                            end: Space.m,
                            child: _PrayerBlock(
                              start: prayer.start,
                              end: prayer.end,
                            ),
                          ),
                        for (final a in widget.items)
                          if (a.start.hour >= _firstHour &&
                              a.start.hour < _lastHour)
                            PositionedDirectional(
                              key: ValueKey(a.id),
                              top: _y(a.start) + 2,
                              height: math.max(
                                a.minutes * _hourHeight / 60 - 4,
                                40,
                              ),
                              start:
                                  _gutter +
                                  width * lanes[a.id]!.$1 / lanes[a.id]!.$2,
                              width: width / lanes[a.id]!.$2 - 6,
                              child: Reveal(
                                index: widget.items.indexOf(a),
                                child: _AppointmentBlock(
                                  appointment: a,
                                  category: categories[a.categoryId],
                                  selected: a.id == widget.selectedId,
                                  past: a.end.isBefore(now),
                                  onTap: () => widget.onSelect(a),
                                ),
                              ),
                            ),
                        if (widget.isToday)
                          _NowLine(y: _y, gutter: _gutter - 6),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          if (widget.items.isEmpty)
            IgnorePointer(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.l,
                    vertical: Space.m,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xE60B2D23),
                    borderRadius: BorderRadius.circular(Radii.card),
                    border: Border.all(color: Palette.line),
                  ),
                  child: EmptyState(
                    icon: PhosphorIconsLight.calendarCheck,
                    message: l.noAppointments,
                    art: EmptyArt.dawn,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Side-by-side lanes for overlapping appointments: id → (lane, lanes).
  static Map<String, (int, int)> _lanes(List<Appointment> items) {
    final result = <String, (int, int)>{};
    final sorted = [...items]..sort((a, b) => a.start.compareTo(b.start));
    var group = <Appointment>[];
    var laneEnds = <DateTime>[];
    var groupEnd = DateTime(0);
    final laneOf = <String, int>{};
    void flush() {
      for (final a in group) {
        result[a.id] = (laneOf[a.id]!, laneEnds.length);
      }
      group = [];
      laneEnds = [];
    }

    for (final a in sorted) {
      if (group.isNotEmpty && !a.start.isBefore(groupEnd)) flush();
      var lane = laneEnds.indexWhere((e) => !a.start.isBefore(e));
      if (lane < 0) {
        lane = laneEnds.length;
        laneEnds.add(a.end);
      } else {
        laneEnds[lane] = a.end;
      }
      laneOf[a.id] = lane;
      group.add(a);
      if (a.end.isAfter(groupEnd) || group.length == 1) {
        groupEnd = a.end.isAfter(groupEnd) ? a.end : groupEnd;
      }
    }
    flush();
    return result;
  }
}

class _HourGridPainter extends CustomPainter {
  const _HourGridPainter({required this.rtl});
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final hour = Paint()
      ..color = const Color(0x26D4B25A)
      ..strokeWidth = 1;
    final half = Paint()
      ..color = const Color(0x0FD4B25A)
      ..strokeWidth = 1;
    for (var h = 0; h <= _lastHour - _firstHour; h++) {
      final y = h * _hourHeight + .5;
      double x(double fromStart) => rtl ? size.width - fromStart : fromStart;
      canvas.drawLine(
        Offset(x(_gutter - 4), y),
        Offset(x(size.width), y),
        hour,
      );
      if (h < _lastHour - _firstHour) {
        final y2 = y + _hourHeight / 2;
        canvas.drawLine(
          Offset(x(_gutter + 8), y2),
          Offset(x(size.width), y2),
          half,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_HourGridPainter old) => old.rtl != rtl;
}

/// Gold line at the current time, refreshed every minute only.
class _NowLine extends ConsumerWidget {
  const _NowLine({required this.y, required this.gutter});
  final double Function(DateTime) y;
  final double gutter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(minuteProvider);
    if (now.hour < _firstHour || now.hour >= _lastHour) {
      return const SizedBox.shrink();
    }
    return PositionedDirectional(
      top: y(now) - 5,
      start: gutter,
      end: 0,
      child: IgnorePointer(
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Palette.gold,
                boxShadow: [
                  BoxShadow(color: Color(0x99D4B25A), blurRadius: 10),
                ],
              ),
            ),
            Expanded(
              child: Container(
                height: 1.5,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Palette.gold, Color(0x22D4B25A)],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppointmentBlock extends StatefulWidget {
  const _AppointmentBlock({
    required this.appointment,
    required this.category,
    required this.selected,
    required this.onTap,
    this.past = false,
  });

  final Appointment appointment;
  final VisitorCategory? category;
  final bool selected;
  final bool past;
  final VoidCallback onTap;

  @override
  State<_AppointmentBlock> createState() => _AppointmentBlockState();
}

class _AppointmentBlockState extends State<_AppointmentBlock> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final a = widget.appointment;
    final color = categoryColor(widget.category);
    final cancelled = a.status == AppointmentStatus.cancelled;
    final done = a.status == AppointmentStatus.done;
    final active = widget.selected || _hover;
    final past = widget.past && !widget.selected;
    return Opacity(
      opacity: cancelled ? .42 : (done ? .62 : (past ? .72 : 1)),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  color.withValues(alpha: active ? .26 : .17),
                  color.withValues(alpha: active ? .10 : .05),
                ],
              ),
              border: Border.all(
                color: widget.selected
                    ? color
                    : color.withValues(alpha: _hover ? .7 : .4),
                width: widget.selected ? 1.5 : 1,
              ),
              boxShadow: widget.selected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: .25),
                        blurRadius: 22,
                        spreadRadius: -4,
                      ),
                    ]
                  : null,
            ),
            clipBehavior: Clip.antiAlias,
            child: LayoutBuilder(
              builder: (context, box) {
                final tall = box.maxHeight >= 60;
                final roomy = box.maxWidth >= 360;
                final name = NameText(
                  a.visitorName,
                  style: TextStyle(
                    fontFamily: isArabic(context) ? Fonts.arabic : Fonts.serif,
                    fontSize: tall ? 18 : 16,
                    height: 1.15,
                    color: Palette.text,
                    decoration: cancelled ? TextDecoration.lineThrough : null,
                    decorationColor: Palette.muted,
                  ),
                );
                final time = Text(
                  hmRange(context, a.start, a.end),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: color,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                );
                return Row(
                  children: [
                    Container(width: 4, color: color),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: tall
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Row(
                                    children: [
                                      time,
                                      if (a.rescheduledFrom != null) ...[
                                        const SizedBox(width: 8),
                                        Icon(
                                          PhosphorIconsLight.clockClockwise,
                                          size: 14,
                                          color: color,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  name,
                                  if (a.organisation != null &&
                                      box.maxHeight >= 84)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: NameText(
                                        a.organisation!,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ),
                                ],
                              )
                            : Row(
                                children: [
                                  time,
                                  const SizedBox(width: 12),
                                  Expanded(child: name),
                                ],
                              ),
                      ),
                    ),
                    if (roomy && tall)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 12),
                        child: done
                            ? const Icon(
                                PhosphorIconsFill.checkCircle,
                                color: Palette.gold,
                                size: 20,
                              )
                            : CategoryPill(category: widget.category),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Side panel when no appointment is selected: the day at a glance.
class _DaySummary extends ConsumerWidget {
  const _DaySummary({
    required this.day,
    required this.items,
    required this.onSelect,
  });

  final DateTime day;
  final List<Appointment> items;
  final ValueChanged<Appointment> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).languageCode;
    final now = ref.watch(minuteProvider);
    final active = items.where((a) => a.status != AppointmentStatus.cancelled);
    final next = active
        .where((a) => a.isActive && a.end.isAfter(now))
        .firstOrNull;
    final categories = ref.watch(visitorCategoryMapProvider);
    final date = latinDigits(DateFormat.MMMMEEEEd(locale).format(day));

    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            date[0].toUpperCase() + date.substring(1),
            style: text.labelSmall?.copyWith(color: Palette.gold),
          ),
          const SizedBox(height: Space.s),
          Text(l.appointmentsCount(active.length), style: text.headlineMedium),
          const SizedBox(height: Space.m),
          const OrnamentDivider(width: 120),
          if (next != null) ...[
            const SizedBox(height: Space.l),
            Text(
              l.nextAppointment.toUpperCase(),
              style: text.labelSmall?.copyWith(color: Palette.muted),
            ),
            const SizedBox(height: Space.s),
            _NextCard(
              appointment: next,
              category: categories[next.categoryId],
              now: now,
              onTap: () => onSelect(next),
            ),
          ],
          if (active.isNotEmpty) ...[
            const SizedBox(height: Space.l),
            for (final c in _byCategory(active, categories))
              Padding(
                padding: const EdgeInsets.only(bottom: Space.s),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: categoryColor(c.$1),
                      ),
                    ),
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: Text(
                        categoryName(context, c.$1),
                        style: text.bodyMedium,
                      ),
                    ),
                    Text(
                      '${c.$2}',
                      style: text.labelLarge?.copyWith(color: Palette.gold),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  static List<(VisitorCategory?, int)> _byCategory(
    Iterable<Appointment> items,
    Map<String, VisitorCategory> categories,
  ) {
    final counts = <String, int>{};
    for (final a in items) {
      counts[a.categoryId] = (counts[a.categoryId] ?? 0) + 1;
    }
    final list = [for (final e in counts.entries) (categories[e.key], e.value)]
      ..sort((a, b) => (b.$1?.priority ?? 0).compareTo(a.$1?.priority ?? 0));
    return list;
  }
}

class _NextCard extends StatelessWidget {
  const _NextCard({
    required this.appointment,
    required this.category,
    required this.now,
    required this.onTap,
  });

  final Appointment appointment;
  final VisitorCategory? category;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final a = appointment;
    final color = categoryColor(category);
    final started = !now.isBefore(a.start);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(Space.m),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: .5)),
            color: color.withValues(alpha: .08),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    hm(context, a.start),
                    style: text.headlineSmall?.copyWith(
                      color: color,
                      // Times stay in the serif's lining figures in
                      // both languages.
                      fontFamily: Fonts.serif,
                      fontWeight: FontWeight.w400,
                      fontFeatures: serifFeatures,
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  const Spacer(),
                  Flexible(
                    flex: 4,
                    child: Text(
                      started
                          ? l.statusNow
                          : l.inDuration(duration(l, a.start.difference(now))),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelMedium?.copyWith(color: color),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.xs),
              Text(isolate(a.visitorName), style: text.titleLarge),
              if (a.organisation != null)
                Text(isolate(a.organisation!), style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// Glass panel of the side column.
class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.opaque = false});
  final Widget child;
  final bool opaque;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(Radii.card),
      border: Border.all(color: Palette.cardBorder),
      color: opaque ? const Color(0xFF0B2D23) : null,
      gradient: opaque
          ? null
          : const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Palette.surface, Palette.surface],
            ),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 140,
          child: StarLattice(cell: 30, color: Color(0x10D4B25A)),
        ),
        Padding(padding: const EdgeInsets.all(Space.l), child: child),
      ],
    ),
  );
}

/// Everything about one appointment, with the actions allowed to the user.
class AppointmentDetails extends ConsumerWidget {
  const AppointmentDetails({
    super.key,
    required this.appointment,
    required this.canEdit,
    required this.onClose,
    required this.onMoved,
    this.opaque = false,
  });

  final Appointment appointment;
  final bool canEdit;
  final VoidCallback onClose;
  final ValueChanged<DateTime> onMoved;
  final bool opaque;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final a = appointment;
    final category = ref.watch(visitorCategoryMapProvider)[a.categoryId];
    final color = categoryColor(category);
    final now = ref.watch(minuteProvider);
    final service = ref.read(receptionProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final date = latinDigits(DateFormat.MMMMEEEEd(locale).format(a.start));

    Future<void> reschedule() async {
      final t = await pickDateTime(context, initial: a.start, first: now);
      if (t == null || !context.mounted) return;
      final clash = prayerClashText(ref, context, t, a.minutes);
      if (clash != null) {
        toast(context, clash, icon: PhosphorIconsLight.mosque);
        return;
      }
      await service.reschedule(a, t);
      onMoved(t);
      if (context.mounted) {
        toast(context, l.saved, icon: PhosphorIconsLight.clockClockwise);
      }
    }

    Future<void> cancel() async {
      final ok = await showAppDialog<bool>(
        context: context,
        builder: (context) => FormDialog(
          title: l.cancelAppointment,
          icon: PhosphorIconsLight.calendarX,
          maxWidth: 460,
          actions: [
            PillButton(
              label: l.back,
              kind: PillKind.ghost,
              height: 44,
              onPressed: () => Navigator.of(context).pop(false),
            ),
            PillButton(
              label: l.cancelAppointment,
              height: 44,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
          child: Text(l.cancelAppointmentConfirm(isolate(a.visitorName))),
        ),
      );
      if (!(ok ?? false) || !context.mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      // In a window (phones): close it, the list below shows the result.
      if (opaque) Navigator.of(context).pop();
      HapticFeedback.mediumImpact();
      await service.cancel(a);
      showActionToast(
        messenger,
        icon: PhosphorIconsFill.calendarX,
        color: Palette.alert,
        title: l.appointmentCancelledTitle,
        body: isolate(a.visitorName),
        action: l.undo,
        onAction: () => service.restore(a),
      );
    }

    return _Panel(
      opaque: opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(
                    spacing: Space.s,
                    runSpacing: 6,
                    children: [
                      CategoryPill(category: category),
                      Pill(
                        label: statusLabel(l, a, now),
                        color: a.status == AppointmentStatus.cancelled
                            ? Palette.alert
                            : Palette.muted,
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: l.close,
                onPressed: onClose,
                icon: const Icon(PhosphorIconsLight.x, color: Palette.muted),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          Text(
            hmRange(context, a.start, a.end),
            style: text.displaySmall?.copyWith(color: color, fontSize: 38),
          ),
          const SizedBox(height: 4),
          Text(
            date[0].toUpperCase() + date.substring(1),
            style: text.bodyMedium?.copyWith(color: Palette.muted),
          ),
          const SizedBox(height: Space.l),
          Text(isolate(a.visitorName), style: text.headlineSmall),
          if (a.organisation != null) ...[
            const SizedBox(height: 4),
            Text(
              isolate(a.organisation!),
              style: text.bodyMedium?.copyWith(color: Palette.gold),
            ),
          ],
          const SizedBox(height: Space.m),
          const Frieze(height: 8, opacity: .28),
          const SizedBox(height: Space.m),
          if (a.subject != null)
            _Fact(
              icon: PhosphorIconsLight.textAlignLeft,
              label: l.subjectLabel,
              value: a.subject!,
            ),
          if (a.location != null)
            _Fact(
              icon: PhosphorIconsLight.mapPin,
              label: l.locationLabel,
              value: a.location!,
            ),
          _Fact(
            icon: PhosphorIconsLight.timer,
            label: l.durationLabel,
            value: duration(l, Duration(minutes: a.minutes)),
          ),
          if (a.rescheduledFrom != null)
            Container(
              margin: const EdgeInsets.only(top: Space.s),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: const Color(0x14E3A774),
                border: Border.all(color: const Color(0x55E3A774)),
              ),
              child: Row(
                children: [
                  const Icon(
                    PhosphorIconsLight.clockClockwise,
                    size: 18,
                    color: Color(0xFFE3A774),
                  ),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: Text(
                      l.rescheduledFrom(
                        dayAndTime(context, a.rescheduledFrom!),
                      ),
                      style: text.bodySmall?.copyWith(color: Palette.text),
                    ),
                  ),
                ],
              ),
            ),
          if (canEdit && a.isActive) ...[
            const SizedBox(height: Space.l),
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                PillButton(
                  label: l.reschedule,
                  icon: const Icon(PhosphorIconsLight.clockClockwise, size: 18),
                  height: 44,
                  onPressed: reschedule,
                ),
                PillButton(
                  label: l.edit,
                  kind: PillKind.ghost,
                  height: 44,
                  onPressed: () => showAppointmentEditor(context, existing: a),
                ),
                PillButton(
                  label: l.markDone,
                  kind: PillKind.outline,
                  height: 44,
                  onPressed: () => ref
                      .read(agendaRepositoryProvider)
                      .setStatus(a.id, AppointmentStatus.done),
                ),
                TextButton.icon(
                  onPressed: cancel,
                  style: TextButton.styleFrom(
                    foregroundColor: Palette.alert,
                    minimumSize: const Size(0, 44),
                  ),
                  icon: const Icon(PhosphorIconsLight.calendarX, size: 18),
                  label: Text(l.cancelAppointment),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.m),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Palette.gold),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: text.bodySmall),
                const SizedBox(height: 4),
                Text(value, style: text.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Phone layout: the day as a list of cards.
class _DayList extends ConsumerWidget {
  const _DayList({
    this.prayer,
    required this.items,
    required this.onOpen,
    this.cancelledCount = 0,
    this.showCancelled = false,
    this.onToggleCancelled,
    this.loading = false,
  });
  final bool loading;

  /// The Friday prayer, shown in its place among the appointments.
  final ({DateTime start, DateTime end})? prayer;
  final List<Appointment> items;
  final ValueChanged<Appointment> onOpen;
  final int cancelledCount;
  final bool showCancelled;
  final VoidCallback? onToggleCancelled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final categories = ref.watch(visitorCategoryMapProvider);
    final text = Theme.of(context).textTheme;
    if (loading) return const SkeletonList(count: 5, height: 88);
    if (items.isEmpty) {
      return Align(
        alignment: Alignment.topCenter,
        child: EmptyState(
          icon: PhosphorIconsLight.calendarCheck,
          message: l.noAppointments,
          art: EmptyArt.dawn,
        ),
      );
    }
    // Appointments by time, with the prayer (null) at its hour.
    final p = prayer;
    final at = p == null
        ? -1
        : items.where((a) => a.start.isBefore(p.start)).length;
    final entries = <Appointment?>[
      for (var k = 0; k <= items.length; k++) ...[
        if (k == at) null,
        if (k < items.length) items[k],
      ],
    ];
    return ListView.separated(
      padding: EdgeInsets.only(bottom: pageEndPadding(context)),
      itemCount: entries.length + (cancelledCount > 0 ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: Space.s),
      itemBuilder: (context, i) {
        if (i < entries.length && entries[i] == null) {
          return SizedBox(
            height: 64,
            child: _PrayerBlock(start: prayer!.start, end: prayer!.end),
          );
        }
        if (i == entries.length) {
          return Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: Center(
              child: PillButton(
                label: showCancelled
                    ? l.hideCancelled
                    : l.showCancelled(cancelledCount),
                kind: PillKind.ghost,
                height: 40,
                icon: Icon(
                  showCancelled
                      ? PhosphorIconsLight.eyeSlash
                      : PhosphorIconsLight.calendarX,
                  size: 18,
                ),
                onPressed: onToggleCancelled,
              ),
            ),
          );
        }
        final a = entries[i]!;
        final c = categories[a.categoryId];
        final color = categoryColor(c);
        final faded = a.status != AppointmentStatus.scheduled;
        return Reveal(
          index: i,
          child: Opacity(
            opacity: faded ? .55 : 1,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => onOpen(a),
                child: cardHero(
                  tag: appointmentHeroTag(a),
                  radius: 18,
                  child: Container(
                    padding: const EdgeInsets.all(Space.m),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: color.withValues(alpha: .4)),
                      // Solid, so the card lifts off the page pattern.
                      color: Color.alphaBlend(
                        color.withValues(alpha: .07),
                        Palette.surface,
                      ),
                      boxShadow: Elevation.card,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 58,
                          child: Column(
                            children: [
                              Text(
                                hm(context, a.start),
                                style: text.titleLarge?.copyWith(
                                  color: color,
                                  // Times stay in the serif's lining figures in
                                  // both languages.
                                  fontFamily: Fonts.serif,
                                  fontWeight: FontWeight.w400,
                                  fontFeatures: serifFeatures,
                                ),
                              ),
                              Text(
                                duration(l, Duration(minutes: a.minutes)),
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 44,
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                          color: color.withValues(alpha: .4),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              NameText(
                                a.visitorName,
                                maxLines: 2,
                                style: text.titleLarge?.copyWith(
                                  fontSize: 18,
                                  height: 1.2,
                                  decoration:
                                      a.status == AppointmentStatus.cancelled
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: CategoryPill(category: c),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Localizations.localeOf(context).languageCode == 'ar'
                              ? PhosphorIconsLight.caretLeft
                              : PhosphorIconsLight.caretRight,
                          color: Palette.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Hijri date, holidays and national days of the agenda's day (protocol
/// module); nothing when it is off.
class _ProtocolLine extends ConsumerWidget {
  const _ProtocolLine({required this.day});
  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(hijriOfDayProvider(day)) == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.m),
      child: ProtocolDayStrip(day: day),
    );
  }
}

/// The Friday prayer in the day: a quiet hatched band nobody books over.
class _PrayerBlock extends StatelessWidget {
  const _PrayerBlock({required this.start, required this.end});
  final DateTime start;
  final DateTime end;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      label: '${l.fridayPrayer}, ${hm(context, start)} – ${hm(context, end)}',
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Palette.gold.withValues(alpha: .28)),
          color: Palette.gold.withValues(alpha: .05),
        ),
        clipBehavior: Clip.antiAlias,
        child: CustomPaint(
          painter: const _HatchPainter(),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.m,
              vertical: Space.s,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  PhosphorIconsLight.mosque,
                  size: 18,
                  color: Palette.gold,
                ),
                const SizedBox(width: Space.s),
                Expanded(
                  child: Text(
                    '${l.fridayPrayer} · ${hm(context, start)} – ${hm(context, end)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Palette.gold,
                      fontWeight: FontWeight.w600,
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

class _HatchPainter extends CustomPainter {
  const _HatchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Palette.gold.withValues(alpha: .07)
      ..strokeWidth = 1;
    for (var x = -size.height; x < size.width; x += 12) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_HatchPainter old) => false;
}
