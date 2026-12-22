import '../../core/office_text.dart';

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/phosphor.dart';

import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../core/theme/app_theme.dart' show serifFeatures;
import '../../core/theme/tokens.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../core/widgets/urgency.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';
import '../speeches/speeches_ui.dart' show SpeechBox;
import 'appointment_editor.dart';
import 'month_view.dart';
import '../brief/weekly_pdf.dart' show showPdfViewer, buildDaySheetPdf;
import '../../app/admin.dart' show settingsProvider;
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

/// Day or week view of the wide agenda, kept on the device.
abstract final class AgendaPref {
  static const _key = 'agenda_view';

  /// 'day', 'week' or 'month'.
  static String view = 'day';
  static bool _loaded = false;

  static Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final p = await SharedPreferences.getInstance();
      view =
          p.getString(_key) ??
          ((p.getBool('agenda_week_view') ?? false) ? 'week' : 'day');
    } on Object {
      view = 'day'; // No storage (tests).
    }
  }

  static void set(String v) {
    view = v;
    SharedPreferences.getInstance()
        .then((p) => p.setString(_key, v))
        .catchError((_) => true);
  }
}

class _AgendaScreenState extends ConsumerState<AgendaScreen> {
  DateTime? _day;
  String? _selectedId;
  bool _showCancelled = false;
  String _view = AgendaPref.view;
  bool get _week => _view == 'week';
  bool get _month => _view == 'month';

  /// +1 when the day moved forward, -1 back: the phone list slides that way.
  int _direction = 0;

  void _setView(String v) {
    HapticFeedback.selectionClick();
    AgendaPref.set(v);
    setState(() {
      _view = v;
      _selectedId = null;
    });
  }

  void _step(int days) => setState(() {
    _direction = days.sign;
    final d = _day ?? _today;
    // The month view turns whole months.
    _day = _month
        ? DateTime(d.year, d.month + days.sign, 1)
        : d.add(Duration(days: days));
    _selectedId = null;
  });

  DateTime get _today =>
      ref.read(todayProvider).value ?? _dateOf(DateTime.now());
  static DateTime _dateOf(DateTime t) => DateTime(t.year, t.month, t.day);

  /// Categories hidden by the filter (this visit only).
  Set<String> _hidden = const {};

  void _select(DateTime day) => setState(() {
    final from = _day ?? _today;
    _direction = day.compareTo(from).sign;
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
    final gridStart = monthGridStart(day);
    final monthItems = _month
        ? (ref.watch(monthAgendaProvider(gridStart)).value ??
                  const <Appointment>[])
              .where((a) => !_hidden.contains(a.categoryId))
              .toList()
        : const <Appointment>[];
    final loading = weekAsync.isLoading && !weekAsync.hasValue;
    bool shown(Appointment a) => !_hidden.contains(a.categoryId);
    final week = (weekAsync.value ?? const <Appointment>[])
        .where(shown)
        .toList();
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

    // Dragging a block (day or week view): the editor's « Reporter » and
    // duration chips stay the way to do it without dragging (WCAG 2.5.7).
    Future<void> moveTo(Appointment a, DateTime t) async {
      await ref.read(receptionProvider).reschedule(a, t);
      if (context.mounted) {
        toast(
          context,
          l.appointmentMovedTo(hm(context, t)),
          icon: PhosphorIconsBold.clockClockwise,
        );
      }
    }

    Future<void> resizeTo(Appointment a, int minutes) async {
      await ref
          .read(receptionProvider)
          .saveAppointment(a.copyWith(minutes: minutes));
      if (context.mounted) {
        toast(
          context,
          l.appointmentResized(duration(l, Duration(minutes: minutes))),
          icon: PhosphorIconsBold.arrowsVertical,
        );
      }
    }

    // The day on paper: what the filter shows, cancelled ones left out.
    void printDay(DateTime d, List<Appointment> items) {
      final office = ref.read(officeProvider);
      showPdfViewer(
        context,
        title: (l) => l.daySheetTitle,
        shortTitle: (l) => l.daySheetTitle,
        fileName: (l, _) =>
            '${l.daySheetFile}-${DateFormat('yyyy-MM-dd').format(d)}.pdf',
        make: (ref) {
          final settings = ref.read(settingsProvider);
          final fr = lookupAppLocalizations(const Locale('fr'));
          final ar = lookupAppLocalizations(const Locale('ar'));
          return buildDaySheetPdf(
            day: d,
            items: items,
            officeFr: headOf(fr, office),
            officeAr: headOf(ar, office),
            ministryFr: settings.ministry(false),
            ministryAr: settings.ministry(true),
            categories: ref.read(visitorCategoryMapProvider),
            printedAt: ref.read(clockProvider)(),
          );
        },
      );
    }

    void setHidden(Set<String> h) => setState(() {
      _hidden = h;
      _selectedId = null;
    });
    final filter = _CategoryFilter(hidden: _hidden, onChanged: setHidden);
    final filterWithPrint = _CategoryFilter(
      hidden: _hidden,
      onChanged: setHidden,
      onPrint: () => printDay(day, dayItems),
    );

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
          // Same width as the page below: on the wide day view the arrows
          // turn days (the mini calendar jumps further), elsewhere weeks.
          child: LayoutBuilder(
            builder: (context, box) {
              final byDay =
                  !_month &&
                  box.maxWidth >= 920 &&
                  !(_week && box.maxWidth >= _weekMin);
              final step = byDay ? 1 : 7;
              final locale = Localizations.localeOf(context).languageCode;
              final monthName = DateFormat.yMMMM(locale).format(day);
              return Row(
                children: [
                  Expanded(
                    child: _WeekNavigator(
                      weekStart: weekStart,
                      day: byDay ? day : null,
                      monthLabel: _month
                          ? monthName[0].toUpperCase() + monthName.substring(1)
                          : null,
                      isCurrentWeek: _month
                          ? day.year == today.year && day.month == today.month
                          : byDay
                          ? day == today
                          : weekStart == mondayOf(today),
                      onPrevious: () => _step(-step),
                      onNext: () => _step(step),
                      onToday: () => _select(today),
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  // Phones keep the filter beside the day's title instead.
                  // Narrower windows find « Imprimer » in the filter's menu.
                  if (box.maxWidth >= 900) ...[
                    RoundIconButton(
                      icon: PhosphorIconsBold.printer,
                      tooltip: l.daySheetPrint,
                      onPressed: () => printDay(day, dayItems),
                    ),
                    const SizedBox(width: Space.s),
                  ],
                  if (box.maxWidth >= 600) ...[
                    box.maxWidth >= 900 ? filter : filterWithPrint,
                    const SizedBox(width: Space.s),
                  ],
                  // Phones: one round button flips day ⇄ month, so the
                  // week's dates keep their room.
                  if (box.maxWidth < 600)
                    RoundIconButton(
                      icon: _month
                          ? PhosphorIconsBold.rows
                          : PhosphorIconsBold.calendarDots,
                      tooltip: _month ? l.agendaViewDay : l.agendaViewMonth,
                      onPressed: () => _setView(_month ? 'day' : 'month'),
                    )
                  else
                    _ViewSwitch(
                      view: _view,
                      withWeek: box.maxWidth >= _weekMin,
                      iconsOnly: box.maxWidth < 1000,
                      onChanged: _setView,
                    ),
                  if (canEdit) ...[
                    const SizedBox(width: Space.m),
                    LayoutBuilder(
                      builder: (context, _) => box.maxWidth < 900
                          ? RoundIconButton(
                              icon: PhosphorIconsBold.plus,
                              tooltip: l.newAppointment,
                              onPressed: create,
                            )
                          : PillButton(
                              label: l.newAppointment,
                              icon: const Icon(
                                PhosphorIconsBold.plus,
                                size: 20,
                              ),
                              height: 44,
                              onPressed: create,
                            ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 920;
          if (_month) {
            return Padding(
              padding: EdgeInsets.only(bottom: pageEndPadding(context)),
              child: MonthGrid(
                key: ValueKey(gridStart),
                month: day,
                today: today,
                selected: day,
                items: monthItems,
                onOpenDay: (d) {
                  _select(d);
                  _setView('day');
                },
              ),
            );
          }
          if (_week && box.maxWidth >= _weekMin) {
            return Padding(
              padding: EdgeInsets.only(bottom: pageEndPadding(context)),
              child: _WeekGrid(
                key: ValueKey(weekStart),
                weekStart: weekStart,
                today: today,
                items: [
                  for (final a in week)
                    if (a.status != AppointmentStatus.cancelled) a,
                ],
                onOpenDay: (d) {
                  _select(d);
                  _setView('day');
                },
                onOpen: (a) => showAppointmentDetails(
                  context,
                  a,
                  canEdit: canEdit,
                  onMoved: (d) => _select(_dateOf(d)),
                ),
                onMove: canEdit ? moveTo : null,
                onResize: canEdit ? resizeTo : null,
              ),
            );
          }
          final strip = _WeekStrip(
            weekStart: weekStart,
            selected: day,
            today: today,
            items: week,
            onSelect: _select,
          );
          final short = MediaQuery.sizeOf(context).height < 520;
          final dayBody = GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragEnd: (e) {
              final v = e.primaryVelocity ?? 0;
              if (v.abs() < 300) return;
              final rtl = Directionality.of(context) == TextDirection.rtl;
              _step((v < 0) != rtl ? 1 : -1);
            },
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.topCenter,
                children: [...previous, ?current],
              ),
              transitionBuilder: (child, a) {
                final incoming = child.key == ValueKey(day);
                final dx = .08 * _direction * (incoming ? 1 : -1);
                return FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    textDirection: Directionality.of(context),
                    position: Tween(
                      begin: Offset(dx, 0),
                      end: Offset.zero,
                    ).animate(a),
                    child: child,
                  ),
                );
              },
              child: _DayList(
                key: ValueKey(day),
                prayer: ref.watch(prayerOfDayProvider(day)),
                items: dayItems,
                isToday: day == today,
                onOpen: (a) => _openDetails(context, a, canEdit),
                cancelledCount: cancelledCount,
                loading: loading,
                onRetry: failedEmpty(weekAsync)
                    ? () => ref.invalidate(weekAgendaProvider(weekStart))
                    : null,
                showCancelled: _showCancelled,
                onToggleCancelled: () =>
                    setState(() => _showCancelled = !_showCancelled),
              ),
            ),
          );
          if (!wide && short) {
            // A phone on its side: the days scroll away with the list, so
            // the appointments get the whole height.
            return NestedScrollView(
              headerSliverBuilder: (context, _) => [
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      strip,
                      const SizedBox(height: Space.s),
                      _ProtocolLine(day: day),
                    ],
                  ),
                ),
              ],
              body: dayBody,
            );
          }
          if (!wide) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                strip,
                SizedBox(
                  height: MediaQuery.sizeOf(context).height < 520
                      ? Space.s
                      : Space.m,
                ),
                _ProtocolLine(day: day),
                // Phones turned sideways keep the room for the list.
                if (MediaQuery.sizeOf(context).height >= 560) ...[
                  _DayHeading(
                    day: day,
                    items: dayItems,
                    // Only where the header has no filter of its own.
                    trailing: MediaQuery.sizeOf(context).width < 600
                        ? filterWithPrint
                        : null,
                  ),
                  const SizedBox(height: Space.sm),
                ],
                Expanded(child: dayBody),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                          onMove: canEdit ? moveTo : null,
                          onResize: canEdit ? resizeTo : null,
                          onCreateAt: canEdit
                              ? (t) async {
                                  final a = await showAppointmentEditor(
                                    context,
                                    start: t,
                                  );
                                  if (a != null) {
                                    setState(() => _selectedId = a.id);
                                  }
                                }
                              : null,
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
                                child: Column(
                                  children: [
                                    _Panel(
                                      padding: Space.card,
                                      child: _MiniMonth(
                                        selected: day,
                                        today: today,
                                        busy: {
                                          for (final a in week)
                                            if (a.status !=
                                                AppointmentStatus.cancelled)
                                              _dateOf(a.start),
                                        },
                                        onSelect: _select,
                                      ),
                                    ),
                                    const SizedBox(height: Space.m),
                                    _DaySummary(
                                      day: day,
                                      items: dayItems,
                                      onSelect: (a) =>
                                          setState(() => _selectedId = a.id),
                                    ),
                                  ],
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
    this.day,
    this.monthLabel,
    required this.isCurrentWeek,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final DateTime weekStart;

  /// Set when the arrows turn days: the label is that day.
  final DateTime? day;

  /// Set in the month view: « Décembre 2026 ».
  final String? monthLabel;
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
    final d = day;
    if (monthLabel != null) {
      label = monthLabel!;
    } else if (d != null) {
      final full = DateFormat.yMMMMEEEEd(locale).format(d);
      label = full[0].toUpperCase() + full.substring(1);
    } else if (compact && weekStart.month == end.month) {
      // Short enough to keep its size beside the round buttons.
      label = '${weekStart.day} – ${DateFormat.MMMd(locale).format(end)}';
    } else if (compact) {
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
    return LayoutBuilder(
      builder: (context, box) => Row(
        children: [
          RoundIconButton(
            icon: rtl
                ? PhosphorIconsBold.caretRight
                : PhosphorIconsBold.caretLeft,
            tooltip: monthLabel != null
                ? l.previousMonth
                : (day != null ? l.previousDay : l.previousWeek),
            onPressed: onPrevious,
          ),
          const SizedBox(width: Space.s),
          RoundIconButton(
            icon: rtl
                ? PhosphorIconsBold.caretLeft
                : PhosphorIconsBold.caretRight,
            tooltip: monthLabel != null
                ? l.nextMonth
                : (day != null ? l.nextDay : l.nextWeek),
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
            const SizedBox(width: Space.s),
            // Tight headers keep « Aujourd'hui » as a round button.
            if (box.maxWidth < 400)
              RoundIconButton(
                icon: PhosphorIconsBold.calendarCheck,
                tooltip: l.today,
                onPressed: onToday,
              )
            else
              PillButton(
                label: l.today,
                kind: PillKind.ghost,
                height: 40,
                onPressed: onToday,
              ),
          ],
        ],
      ),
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
        // A phone on its side: slimmer days, the list keeps the room.
        final short = MediaQuery.sizeOf(context).height < 520;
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
                  height: short ? 56 : (compact ? 78 : 84),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(compact ? 16 : 20),
                    color: isSel ? Palette.ink : Palette.card,
                    border: Border.all(
                      color: isSel ? Palette.ink : Palette.border,
                    ),
                    boxShadow: isSel ? Elevation.card : null,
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
                                color: isSel
                                    ? Palette.onInk
                                    : (isToday
                                          ? Palette.accent
                                          : Palette.muted),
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
                            color: isSel
                                ? Palette.onInk
                                : (isToday ? Palette.text : Palette.muted),
                            fontFeatures: const [FontFeature.liningFigures()],
                          ),
                        ),
                        SizedBox(height: compact ? Space.xs : Space.s),
                        _CountDots(count: count, onInk: isSel),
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
  const _CountDots({required this.count, required this.onInk});
  final int count;
  final bool onInk;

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
                color: onInk ? Palette.onInk : Palette.muted,
              ),
            ),
        ],
      ),
    );
  }
}

/// Narrowest page that offers the week view.
const _weekMin = 720.0;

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
    this.onCreateAt,
    this.onMove,
    this.onResize,
  });

  /// Drag a block up or down to move it (by quarter hours). The editor's
  /// « Reporter » stays the way to move without dragging.
  final void Function(Appointment, DateTime)? onMove;

  /// Drag a block's lower edge to change its length (quarter hours).
  final void Function(Appointment, int)? onResize;

  final DateTime day;
  final bool isToday;
  final List<Appointment> items;
  final String? selectedId;

  /// Tap on a free slot: a new appointment starting there (people who
  /// manage the agenda only).
  final ValueChanged<DateTime>? onCreateAt;
  final ValueChanged<Appointment> onSelect;

  @override
  ConsumerState<_DayTimeline> createState() => _DayTimelineState();
}

class _DayTimelineState extends ConsumerState<_DayTimeline> {
  late final ScrollController _scroll;

  /// The quarter hour under the mouse, shown as a ghost « + 10:30 » slot.
  DateTime? _hover;

  /// The block being dragged and how far, in pixels.
  String? _dragId;
  double _dragDy = 0;

  /// The drag snapped to quarter hours.
  int get _dragMinutes => ((_dragDy / _hourHeight * 60) / 15).round() * 15;

  /// The block whose lower edge is being dragged, and its new length.
  String? _sizeId;
  double _sizeDy = 0;
  int _sizedMinutes(Appointment a) => math.max(
    15,
    ((a.minutes + _sizeDy / _hourHeight * 60) / 15).round() * 15,
  );

  DateTime _slotAt(double dy) {
    final minutes = (dy / _hourHeight * 60).clamp(
      0,
      (_lastHour - _firstHour) * 60 - 30,
    );
    final q = (minutes / 15).floor() * 15;
    final d = widget.day;
    return DateTime(
      d.year,
      d.month,
      d.day,
      _firstHour,
    ).add(Duration(minutes: q.toInt()));
  }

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
                        // Free slots: hover shows « + 10:30 », a tap opens
                        // a new appointment there (Apple Calendar style).
                        if (widget.onCreateAt != null)
                          PositionedDirectional(
                            start: _gutter,
                            end: Space.m,
                            top: 0,
                            bottom: 0,
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              onHover: (e) {
                                final t = _slotAt(e.localPosition.dy);
                                if (t != _hover) setState(() => _hover = t);
                              },
                              onExit: (_) => setState(() => _hover = null),
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                // « Nouveau rendez-vous » is the named way;
                                // this is the pointer shortcut.
                                excludeFromSemantics: true,
                                onTapUp: (e) => widget.onCreateAt!(
                                  _slotAt(e.localPosition.dy),
                                ),
                              ),
                            ),
                          ),
                        if (widget.onCreateAt != null && _hover != null)
                          PositionedDirectional(
                            start: _gutter,
                            end: Space.m,
                            top: _y(_hover!) + 2,
                            height: _hourHeight / 2 - 4,
                            child: IgnorePointer(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: Space.sm,
                                ),
                                alignment: AlignmentDirectional.centerStart,
                                decoration: BoxDecoration(
                                  color: Palette.inner,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Palette.border),
                                ),
                                child: Text(
                                  '+ ${hm(context, _hover!)}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Palette.muted,
                                  ),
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
                              style: TextStyle(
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
                              top:
                                  _y(a.start) +
                                  2 +
                                  (a.id == _dragId
                                      ? _dragMinutes * _hourHeight / 60
                                      : 0),
                              height: math.max(
                                (a.id == _sizeId
                                            ? _sizedMinutes(a)
                                            : a.minutes) *
                                        _hourHeight /
                                        60 -
                                    4,
                                40,
                              ),
                              start:
                                  _gutter +
                                  width * lanes[a.id]!.$1 / lanes[a.id]!.$2,
                              width: width / lanes[a.id]!.$2 - 6,
                              child: GestureDetector(
                                onVerticalDragStart:
                                    widget.onMove == null ||
                                        a.status != AppointmentStatus.scheduled
                                    ? null
                                    : (_) => setState(() {
                                        _dragId = a.id;
                                        _dragDy = 0;
                                      }),
                                onVerticalDragUpdate: widget.onMove == null
                                    ? null
                                    : (e) =>
                                          setState(() => _dragDy += e.delta.dy),
                                onVerticalDragEnd: widget.onMove == null
                                    ? null
                                    : (_) {
                                        final m = _dragMinutes;
                                        setState(() {
                                          _dragId = null;
                                          _dragDy = 0;
                                        });
                                        if (m != 0) {
                                          HapticFeedback.mediumImpact();
                                          widget.onMove!(
                                            a,
                                            a.start.add(Duration(minutes: m)),
                                          );
                                        }
                                      },
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Positioned.fill(
                                      child: Reveal(
                                        index: widget.items.indexOf(a),
                                        child: _AppointmentBlock(
                                          appointment: a,
                                          category: categories[a.categoryId],
                                          selected:
                                              a.id == widget.selectedId ||
                                              a.id == _dragId,
                                          past: a.end.isBefore(now),
                                          onTap: () => widget.onSelect(a),
                                        ),
                                      ),
                                    ),
                                    if (widget.onResize != null &&
                                        a.status == AppointmentStatus.scheduled)
                                      _ResizeHandle(
                                        onStart: () => setState(() {
                                          _sizeId = a.id;
                                          _sizeDy = 0;
                                        }),
                                        onUpdate: (dy) =>
                                            setState(() => _sizeDy += dy),
                                        onEnd: () {
                                          final m = _sizedMinutes(a);
                                          setState(() => _sizeId = null);
                                          if (m != a.minutes) {
                                            HapticFeedback.mediumImpact();
                                            widget.onResize!(a, m);
                                          }
                                        },
                                        label: a.id == _sizeId
                                            ? hm(
                                                context,
                                                a.start.add(
                                                  Duration(
                                                    minutes: _sizedMinutes(a),
                                                  ),
                                                ),
                                              )
                                            : null,
                                      ),
                                    // The new time while dragging.
                                    if (a.id == _dragId)
                                      PositionedDirectional(
                                        end: Space.s,
                                        top: -14,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: Space.s,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Palette.ink,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Text(
                                            hm(
                                              context,
                                              a.start.add(
                                                Duration(minutes: _dragMinutes),
                                              ),
                                            ),
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: Palette.onInk,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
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
                    color: Palette.card.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(Radii.card),
                    border: Border.all(color: Palette.line),
                  ),
                  child: EmptyState(
                    icon: PhosphorIconsBold.calendarCheck,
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
      ..color = Palette.accent.withValues(alpha: 0.15)
      ..strokeWidth = 1;
    final half = Paint()
      ..color = Palette.accent.withValues(alpha: 0.06)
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
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Palette.gold,
                boxShadow: [
                  BoxShadow(
                    color: Palette.accent.withValues(alpha: 0.6),
                    blurRadius: 10,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                height: 1.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Palette.gold,
                      Palette.accent.withValues(alpha: 0.13),
                    ],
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
    final color = appointmentColor(widget.appointment, widget.category);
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
              color: Color.alphaBlend(
                color.withValues(alpha: active ? .16 : .10),
                Palette.card,
              ),
              border: widget.selected
                  ? Border.all(color: color, width: 1.5)
                  : null,
              boxShadow: widget.selected ? Elevation.card : null,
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
                                      if (a.urgent) ...[
                                        const SizedBox(width: 8),
                                        const _UrgentMark(),
                                      ],
                                      if (a.rescheduledFrom != null) ...[
                                        const SizedBox(width: 8),
                                        Icon(
                                          PhosphorIconsBold.clockClockwise,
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
                                  // Many at once: the name, since the place
                                  // on the page already tells the hour.
                                  if (box.maxWidth >= 170) ...[
                                    time,
                                    const SizedBox(width: 12),
                                  ],
                                  if (a.urgent) ...[
                                    const _UrgentMark(),
                                    const SizedBox(width: 8),
                                  ],
                                  Expanded(child: name),
                                ],
                              ),
                      ),
                    ),
                    if (roomy && tall)
                      Padding(
                        padding: EdgeInsetsDirectional.only(end: 12),
                        child: done
                            ? Icon(
                                PhosphorIconsFill.checkCircle,
                                color: Palette.ok,
                                size: 20,
                              )
                            : AppointmentPill(
                                appointment: a,
                                category: widget.category,
                              ),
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
/// The red mark of what cannot wait, where a pill has no room.
class _UrgentMark extends StatelessWidget {
  const _UrgentMark();

  @override
  Widget build(BuildContext context) => Icon(
    PhosphorIconsFill.warningCircle,
    size: 14,
    color: Palette.urgent,
    semanticLabel: AppLocalizations.of(context).urgentPill,
  );
}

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
          SizedBox(height: Space.s),
          Text(l.appointmentsCount(active.length), style: text.headlineMedium),
          SizedBox(height: Space.m),
          OrnamentDivider(width: 120),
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
            for (final c in _byType(context, active, categories))
              Padding(
                padding: const EdgeInsets.only(bottom: Space.s),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c.$2,
                      ),
                    ),
                    const SizedBox(width: Space.s),
                    Expanded(child: Text(c.$1, style: text.bodyMedium)),
                    Text(
                      '${c.$3}',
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

  /// How many of each visitor category, the highest priority first, then of
  /// each kind of event.
  static List<(String, Color, int)> _byType(
    BuildContext context,
    Iterable<Appointment> items,
    Map<String, VisitorCategory> categories,
  ) {
    final groups = <String, List<Appointment>>{};
    for (final a in items) {
      groups
          .putIfAbsent(a.kind.isVisit ? a.categoryId : a.kind.name, () => [])
          .add(a);
    }
    int priority(Appointment a) => a.kind.isVisit
        ? categories[a.categoryId]?.priority ?? 0
        : -1 - a.kind.index;
    final list = groups.values.toList()
      ..sort((a, b) => priority(b.first).compareTo(priority(a.first)));
    return [
      for (final g in list)
        (
          g.first.kind.isVisit
              ? categoryName(context, categories[g.first.categoryId])
              : eventKindName(AppLocalizations.of(context), g.first.kind),
          appointmentColor(g.first, categories[g.first.categoryId]),
          g.length,
        ),
    ];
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
            border: Border.all(color: Palette.accent, width: 1.5),
            color: Palette.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    hm(context, a.start),
                    style: text.headlineSmall?.copyWith(
                      color: Palette.accent,
                      // Times stay in the serif's lining figures in
                      // both languages.
                      fontFamily: Fonts.serif,
                      fontWeight: FontWeight.w600,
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
                      style: text.labelMedium?.copyWith(color: Palette.muted),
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
  const _Panel({
    required this.child,
    this.opaque = false,
    this.padding = Space.l,
  });
  final Widget child;
  final bool opaque;
  final double padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(Radii.card),
      border: Border.all(color: Palette.cardBorder),
      color: opaque ? Palette.card : null,
      gradient: opaque
          ? null
          : LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Palette.surface, Palette.surface],
            ),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 140,
          child: StarLattice(
            cell: 30,
            color: Palette.accent.withValues(alpha: 0.06),
          ),
        ),
        Padding(padding: EdgeInsets.all(padding), child: child),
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
    final color = appointmentColor(a, category);
    final now = ref.watch(minuteProvider);
    final service = ref.read(receptionProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final date = latinDigits(DateFormat.MMMMEEEEd(locale).format(a.start));

    Future<void> reschedule() async {
      final t = await pickDateTime(context, initial: a.start, first: now);
      if (t == null || !context.mounted) return;
      final clash = prayerClashText(ref, context, t, a.minutes);
      if (clash != null) {
        toast(context, clash, icon: PhosphorIconsBold.mosque);
        return;
      }
      await service.reschedule(a, t);
      onMoved(t);
      if (context.mounted) {
        toast(context, l.saved, icon: PhosphorIconsBold.clockClockwise);
      }
    }

    Future<void> cancel() async {
      // 'one', or 'all' (this one and the later ones of its series).
      final choice = await showAppDialog<String>(
        context: context,
        builder: (context) => FormDialog(
          title: l.cancelAppointment,
          icon: PhosphorIconsBold.calendarX,
          maxWidth: 520,
          actions: [
            PillButton(
              label: l.back,
              kind: PillKind.ghost,
              height: 44,
              onPressed: () => Navigator.of(context).pop(),
            ),
            if (a.seriesId != null)
              PillButton(
                label: l.seriesCancelAll,
                kind: PillKind.ghost,
                height: 44,
                onPressed: () => Navigator.of(context).pop('all'),
              ),
            PillButton(
              label: a.seriesId != null
                  ? l.seriesCancelOne
                  : l.cancelAppointment,
              height: 44,
              onPressed: () => Navigator.of(context).pop('one'),
            ),
          ],
          child: Text(l.cancelAppointmentConfirm(isolate(a.visitorName))),
        ),
      );
      if (choice == null || !context.mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      // In a window (phones): close it, the list below shows the result.
      if (opaque) Navigator.of(context).pop();
      HapticFeedback.mediumImpact();
      final cancelled = choice == 'all'
          ? await service.cancelSeries(a, await service.seriesOf(a))
          : [a];
      if (choice == 'one') await service.cancel(a);
      showActionToast(
        messenger,
        icon: PhosphorIconsFill.calendarX,
        color: Palette.alert,
        title: cancelled.length > 1
            ? l.seriesCancelled(cancelled.length)
            : l.appointmentCancelledTitle,
        body: isolate(a.visitorName),
        action: l.undo,
        onAction: () async {
          for (final c in cancelled) {
            await service.restore(c);
          }
        },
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
                  padding: EdgeInsets.only(top: 8),
                  child: Wrap(
                    spacing: Space.s,
                    runSpacing: 6,
                    children: [
                      AppointmentPill(appointment: a, category: category),
                      if (a.urgent) const UrgentPill(),
                      if (a.seriesId != null)
                        Pill(
                          label: l.seriesBadge,
                          icon: PhosphorIconsBold.repeat,
                          color: Palette.muted,
                        ),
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
                icon: Icon(PhosphorIconsBold.x, color: Palette.muted),
              ),
            ],
          ),
          SizedBox(height: Space.m),
          Text(
            hmRange(context, a.start, a.end),
            style: text.displaySmall?.copyWith(color: color, fontSize: 38),
          ),
          SizedBox(height: 4),
          Text(
            date[0].toUpperCase() + date.substring(1),
            style: text.bodyMedium?.copyWith(color: Palette.muted),
          ),
          SizedBox(height: Space.l),
          Text(isolate(a.visitorName), style: text.headlineSmall),
          if (a.organisation != null) ...[
            SizedBox(height: 4),
            Text(
              isolate(a.organisation!),
              style: text.bodyMedium?.copyWith(color: Palette.gold),
            ),
          ],
          SizedBox(height: Space.m),
          Frieze(height: 8, opacity: .28),
          const SizedBox(height: Space.m),
          if (a.subject != null)
            _Fact(
              icon: PhosphorIconsBold.textAlignLeft,
              label: l.subjectLabel,
              value: a.subject!,
            ),
          if (a.location != null)
            _Fact(
              icon: PhosphorIconsBold.mapPin,
              label: l.locationLabel,
              value: a.location!,
            ),
          _Fact(
            icon: PhosphorIconsBold.timer,
            label: l.durationLabel,
            value: duration(l, Duration(minutes: a.minutes)),
          ),
          if (a.notes != null)
            _Fact(
              icon: PhosphorIconsBold.note,
              label: l.eventNotes,
              value: a.notes!,
            ),
          SpeechBox(event: SharedEvent.ofAppointment(a), top: Space.m),
          if (a.rescheduledFrom != null)
            Container(
              margin: const EdgeInsets.only(top: Space.s),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Palette.accent.withValues(alpha: 0.08),
                border: Border.all(
                  color: Palette.accent.withValues(alpha: 0.33),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsBold.clockClockwise,
                    size: 18,
                    color: Palette.accent,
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
                  icon: const Icon(PhosphorIconsBold.clockClockwise, size: 18),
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
                  icon: const Icon(PhosphorIconsBold.calendarX, size: 18),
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

/// Phone layout: the day as a list of cards, with the free time between
/// appointments and, today, where "now" falls.
class _DayList extends ConsumerWidget {
  const _DayList({
    super.key,
    this.prayer,
    required this.items,
    required this.onOpen,
    this.isToday = false,
    this.cancelledCount = 0,
    this.showCancelled = false,
    this.onToggleCancelled,
    this.loading = false,
    this.onRetry,
  });
  final bool loading;

  /// Set when the week could not be read: shows the retry card.
  final VoidCallback? onRetry;
  final bool isToday;

  /// The Friday prayer, shown in its place among the appointments.
  final ({DateTime start, DateTime end})? prayer;
  final List<Appointment> items;
  final ValueChanged<Appointment> onOpen;
  final int cancelledCount;
  final bool showCancelled;
  final VoidCallback? onToggleCancelled;

  /// Shortest free time worth a line between two appointments.
  static const _minGap = Duration(minutes: 45);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final categories = ref.watch(visitorCategoryMapProvider);
    final now = ref.watch(minuteProvider);
    if (onRetry case final retry?) {
      return Align(
        alignment: Alignment.topCenter,
        child: LoadError(onRetry: retry),
      );
    }
    if (loading) return const SkeletonList(count: 5, height: 88);
    if (items.isEmpty) {
      return Align(
        alignment: Alignment.topCenter,
        child: EmptyState(
          icon: PhosphorIconsBold.calendarCheck,
          message: l.noAppointments,
          art: EmptyArt.dawn,
        ),
      );
    }
    final entries = _entries(now);
    return PageListView.separated(
      padding: EdgeInsets.only(bottom: pageEndPadding(context)),
      itemCount: entries.length + (cancelledCount > 0 ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: Space.s),
      itemBuilder: (context, i) {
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
                      ? PhosphorIconsBold.eyeSlash
                      : PhosphorIconsBold.calendarX,
                  size: 18,
                ),
                onPressed: onToggleCancelled,
              ),
            ),
          );
        }
        return switch (entries[i]) {
          _PrayerEntry() => SizedBox(
            height: 64,
            child: _PrayerBlock(start: prayer!.start, end: prayer!.end),
          ),
          _GapEntry(:final gap) => _GapLine(gap: gap),
          _NowEntry() => _NowMarker(now: now),
          _ApptEntry(:final a) => Reveal(
            index: i,
            child: _DayCard(
              appointment: a,
              category: categories[a.categoryId],
              now: now,
              onTap: () => onOpen(a),
            ),
          ),
        };
      },
    );
  }

  List<_Entry> _entries(DateTime now) {
    final p = prayer;
    final out = <_Entry>[];
    var nowPlaced = !isToday;
    var prayerPlaced = p == null;
    DateTime? lastEnd;
    for (final a in items) {
      final live = a.status != AppointmentStatus.cancelled;
      if (!prayerPlaced && !a.start.isBefore(p!.start)) {
        out.add(const _PrayerEntry());
        prayerPlaced = true;
        lastEnd = p.end;
      }
      if (!nowPlaced && live && a.start.isAfter(now)) {
        // Inside a running appointment, its own card says so.
        final running = items.any(
          (b) =>
              b.status != AppointmentStatus.cancelled &&
              !b.start.isAfter(now) &&
              b.end.isAfter(now),
        );
        if (!running) out.add(const _NowEntry());
        nowPlaced = true;
      }
      if (live) {
        if (lastEnd != null && a.start.difference(lastEnd) >= _minGap) {
          // Today, the free time left counts from now.
          final from = isToday && now.isAfter(lastEnd) ? now : lastEnd;
          if (a.start.difference(from) >= const Duration(minutes: 15)) {
            out.add(_GapEntry(a.start.difference(from)));
          }
        }
        if (lastEnd == null || a.end.isAfter(lastEnd)) lastEnd = a.end;
      }
      out.add(_ApptEntry(a));
    }
    if (!prayerPlaced) out.add(const _PrayerEntry());
    if (!nowPlaced &&
        items.any((a) => a.status != AppointmentStatus.cancelled) &&
        items.every((a) => !a.end.isAfter(now))) {
      out.add(const _NowEntry());
    }
    return out;
  }
}

sealed class _Entry {
  const _Entry();
}

class _ApptEntry extends _Entry {
  const _ApptEntry(this.a);
  final Appointment a;
}

class _PrayerEntry extends _Entry {
  const _PrayerEntry();
}

class _GapEntry extends _Entry {
  const _GapEntry(this.gap);
  final Duration gap;
}

class _NowEntry extends _Entry {
  const _NowEntry();
}

/// One appointment of the phone day: a colour bar for its category, the
/// time, the visitor, and its state (over, in progress).
class _DayCard extends StatelessWidget {
  const _DayCard({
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
    final cancelled = a.status == AppointmentStatus.cancelled;
    final over =
        a.status == AppointmentStatus.done ||
        (a.status == AppointmentStatus.scheduled && !a.end.isAfter(now));
    final live =
        a.status == AppointmentStatus.scheduled &&
        !a.start.isAfter(now) &&
        a.end.isAfter(now);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Opacity(
      opacity: cancelled ? .5 : (over ? .62 : 1),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: cardHero(
            tag: appointmentHeroTag(a),
            radius: 18,
            child: Container(
              // Calm like the mockup: a white card, the appointment going
              // on now framed in amber; the category says itself in the pill.
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: Palette.card,
                border: Border.all(
                  color: live ? Palette.accent : Palette.border,
                  width: live ? 1.5 : 1,
                ),
                boxShadow: Elevation.card,
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      Space.card,
                      Space.m,
                      Space.sm,
                      Space.m,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 64,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hm(context, a.start),
                                style: text.titleLarge?.copyWith(
                                  color: over ? Palette.muted : Palette.text,
                                  // Times stay in the serif's lining
                                  // figures in both languages.
                                  fontFamily: Fonts.serif,
                                  fontWeight: FontWeight.w500,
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
                        const SizedBox(width: Space.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              NameText(
                                a.visitorName,
                                maxLines: 2,
                                style: text.titleLarge?.copyWith(
                                  fontSize: isPhoneWidth(context) ? 15 : 18,
                                  height: 1.2,
                                  decoration: cancelled
                                      ? TextDecoration.lineThrough
                                      : null,
                                  decorationColor: Palette.muted,
                                ),
                              ),
                              if (a.organisation != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: NameText(
                                    a.organisation!,
                                    style: text.bodySmall,
                                  ),
                                ),
                              const SizedBox(height: Space.s),
                              Row(
                                children: [
                                  Flexible(
                                    child: AppointmentPill(
                                      appointment: a,
                                      category: category,
                                    ),
                                  ),
                                  if (a.urgent && !over) ...[
                                    const SizedBox(width: Space.s),
                                    const UrgentPill(),
                                  ],
                                  if (live) ...[
                                    const SizedBox(width: Space.s),
                                    _LiveTag(label: l.statusNow),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          over && !cancelled
                              ? PhosphorIconsFill.checkCircle
                              : (rtl
                                    ? PhosphorIconsBold.caretLeft
                                    : PhosphorIconsBold.caretRight),
                          size: over ? 20 : 24,
                          color: over ? Palette.ok : Palette.muted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveTag extends StatelessWidget {
  const _LiveTag({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 2),
    decoration: BoxDecoration(
      color: Palette.soft(Palette.accent),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Palette.accent,
          ),
        ),
        const SizedBox(width: Space.xs),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Palette.accent,
          ),
        ),
      ],
    ),
  );
}

/// Free time between two appointments: a quiet dashed line.
class _GapLine extends StatelessWidget {
  const _GapLine({required this.gap});
  final Duration gap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: Space.card),
      child: Row(
        children: [
          Icon(PhosphorIconsBold.coffee, size: 16, color: Palette.muted),
          const SizedBox(width: Space.s),
          Text(
            l.agendaFree(duration(l, gap)),
            style: TextStyle(fontSize: 13, color: Palette.muted),
          ),
          const SizedBox(width: Space.sm),
          const Expanded(child: _Dashes()),
        ],
      ),
    );
  }
}

class _Dashes extends StatelessWidget {
  const _Dashes();

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: 1, child: CustomPaint(painter: _DashPainter()));
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Palette.muted.withValues(alpha: .35)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(math.min(x + 4, size.width), 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => false;
}

/// Where the current time falls in today's list.
class _NowMarker extends StatelessWidget {
  const _NowMarker({required this.now});
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Palette.gold,
            boxShadow: [
              BoxShadow(
                color: Palette.accent.withValues(alpha: 0.6),
                blurRadius: 10,
              ),
            ],
          ),
        ),
        const SizedBox(width: Space.s),
        Text(
          '${l.now} · ${hm(context, now)}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Palette.gold,
          ),
        ),
        const SizedBox(width: Space.s),
        Expanded(
          child: Container(
            height: 1.5,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [Palette.gold, Palette.accent.withValues(alpha: 0.13)],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The phone day's date and how many appointments it holds.
class _DayHeading extends StatelessWidget {
  const _DayHeading({required this.day, required this.items, this.trailing});
  final DateTime day;
  final List<Appointment> items;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).languageCode;
    final date = latinDigits(DateFormat.MMMMEEEEd(locale).format(day));
    final count = items
        .where((a) => a.status != AppointmentStatus.cancelled)
        .length;
    return Row(
      crossAxisAlignment: trailing == null
          ? CrossAxisAlignment.baseline
          : CrossAxisAlignment.center,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              date[0].toUpperCase() + date.substring(1),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.titleLarge?.copyWith(
                fontSize: boxTitleSize(context),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(width: Space.s),
        Text(
          l.appointmentsCount(count),
          style: text.bodySmall?.copyWith(color: Palette.gold),
        ),
        if (trailing != null) ...[const SizedBox(width: Space.s), trailing!],
      ],
    );
  }
}

/// Jour | Semaine, on wide windows.
class _ViewSwitch extends StatelessWidget {
  const _ViewSwitch({
    required this.view,
    required this.withWeek,
    required this.iconsOnly,
    required this.onChanged,
  });
  final String view;
  final bool withWeek;
  final bool iconsOnly;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // The week grid needs a wide page; there the phone keeps day + month.
    final value = !withWeek && view == 'week' ? 'day' : view;
    final n = withWeek ? 3 : 2;
    // Segmented fills its width: give it one.
    return SizedBox(
      width: n * (iconsOnly ? 52.0 : 112.0),
      child: Segmented<String>(
        value: value,
        iconsOnly: iconsOnly,
        onChanged: onChanged,
        segments: [
          Segment('day', l.agendaViewDay, icon: PhosphorIconsBold.rows),
          if (withWeek)
            Segment('week', l.agendaViewWeek, icon: PhosphorIconsBold.columns),
          Segment(
            'month',
            l.agendaViewMonth,
            icon: PhosphorIconsBold.calendarDots,
          ),
        ],
      ),
    );
  }
}

/// A month at a glance in the side column: jump to any day.
class _MiniMonth extends StatefulWidget {
  const _MiniMonth({
    required this.selected,
    required this.today,
    required this.busy,
    required this.onSelect,
  });
  final DateTime selected;
  final DateTime today;

  /// Days known to hold appointments (the shown week).
  final Set<DateTime> busy;
  final ValueChanged<DateTime> onSelect;

  @override
  State<_MiniMonth> createState() => _MiniMonthState();
}

class _MiniMonthState extends State<_MiniMonth> {
  late DateTime _month = DateTime(widget.selected.year, widget.selected.month);

  @override
  void didUpdateWidget(_MiniMonth old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) {
      _month = DateTime(widget.selected.year, widget.selected.month);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final first = mondayOf(_month);
    final weekOf = mondayOf(widget.selected);
    final title = latinDigits(DateFormat.yMMMM(locale).format(_month));
    final weekdays = [
      for (var i = 0; i < 7; i++)
        DateFormat('ccccc', locale).format(first.add(Duration(days: i))),
    ];
    Widget arrow(bool back) => IconButton(
      visualDensity: VisualDensity.compact,
      tooltip: back ? l.agendaPreviousMonth : l.agendaNextMonth,
      onPressed: () => setState(
        () => _month = DateTime(_month.year, _month.month + (back ? -1 : 1)),
      ),
      icon: Icon(
        back != rtl
            ? PhosphorIconsBold.caretLeft
            : PhosphorIconsBold.caretRight,
        size: 18,
        color: Palette.muted,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: Space.xs),
                child: Text(
                  title[0].toUpperCase() + title.substring(1),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            arrow(true),
            arrow(false),
          ],
        ),
        const SizedBox(height: Space.s),
        Row(
          children: [
            for (final w in weekdays)
              Expanded(
                child: Text(
                  w.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Palette.placeholder,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.xs),
        for (var w = 0; w < 6; w++)
          if (first
              .add(Duration(days: w * 7))
              .isBefore(DateTime(_month.year, _month.month + 1)))
            _weekRow(first.add(Duration(days: w * 7)), weekOf),
      ],
    );
  }

  Widget _weekRow(DateTime start, DateTime selectedWeek) {
    final inWeek = start == selectedWeek;
    final locale = Localizations.localeOf(context).languageCode;
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: inWeek ? Palette.gold.withValues(alpha: .07) : null,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(child: _cell(start.add(Duration(days: i)), locale)),
        ],
      ),
    );
  }

  Widget _cell(DateTime d, String locale) {
    final outside = d.month != _month.month;
    final sel = d == widget.selected;
    final today = d == widget.today;
    final busy = widget.busy.contains(d);
    return Semantics(
      button: true,
      selected: sel,
      label: DateFormat.MMMMEEEEd(locale).format(d),
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => widget.onSelect(d),
        child: SizedBox(
          height: 40,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: sel ? Palette.gold : null,
                  border: today && !sel
                      ? Border.all(color: Palette.gold, width: 1.2)
                      : null,
                ),
                child: Text(
                  '${d.day}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: sel || today
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: sel
                        ? Palette.night
                        : (outside
                              ? Palette.placeholder
                              : (today ? Palette.gold : Palette.text)),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Container(
                width: 4,
                height: 4,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: busy && !sel
                      ? Palette.gold.withValues(alpha: .7)
                      : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _weekHour = 64.0;

/// The whole week as a time grid: one column a day, appointments in
/// their category colour, the current time on today's column.
class _WeekGrid extends ConsumerStatefulWidget {
  const _WeekGrid({
    super.key,
    required this.weekStart,
    required this.today,
    required this.items,
    required this.onOpenDay,
    required this.onOpen,
    this.onMove,
    this.onResize,
  });
  final DateTime weekStart;
  final DateTime today;
  final List<Appointment> items;
  final ValueChanged<DateTime> onOpenDay;
  final ValueChanged<Appointment> onOpen;

  /// Drag a block to another time or day; drag its lower edge to resize.
  final void Function(Appointment, DateTime)? onMove;
  final void Function(Appointment, int)? onResize;

  @override
  ConsumerState<_WeekGrid> createState() => _WeekGridState();
}

class _WeekGridState extends ConsumerState<_WeekGrid> {
  late final ScrollController _scroll;

  // The block being moved (both axes) or resized, and by how much.
  String? _dragId;
  Offset _drag = Offset.zero;
  String? _sizeId;
  double _sizeDy = 0;

  int _snap(double dy) => ((dy / _weekHour * 60) / 15).round() * 15;
  int _days(double dx, double col, bool rtl) =>
      (dx / col).round() * (rtl ? -1 : 1);
  int _sized(Appointment a) =>
      math.max(15, ((a.minutes + _sizeDy / _weekHour * 60) / 15).round() * 15);

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider)();
    final thisWeek = mondayOf(widget.today) == widget.weekStart;
    var hour = widget.items.isEmpty
        ? 8
        : widget.items.map((a) => a.start.hour).reduce(math.min);
    if (thisWeek && now.hour > hour && now.hour < _lastHour) {
      hour = math.min(hour, now.hour - 1);
    }
    final offset = (hour - 1 - _firstHour).clamp(0, 24) * _weekHour;
    _scroll = ScrollController(initialScrollOffset: offset.toDouble());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double _y(DateTime t) =>
      ((t.hour - _firstHour) * 60 + t.minute) * _weekHour / 60;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final categories = ref.watch(visitorCategoryMapProvider);
    final now = ref.watch(minuteProvider);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final days = [
      for (var i = 0; i < 7; i++) widget.weekStart.add(Duration(days: i)),
    ];
    final todayIndex = days.indexOf(widget.today);
    List<Appointment> of(DateTime d) => [
      for (final a in widget.items)
        if (a.start.year == d.year &&
            a.start.month == d.month &&
            a.start.day == d.day)
          a,
    ];
    final total = (_lastHour - _firstHour) * _weekHour;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: Palette.line),
        color: Palette.surface,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Day heads: tap one to open that day.
          Padding(
            padding: const EdgeInsetsDirectional.only(end: Space.sm),
            child: Row(
              children: [
                const SizedBox(width: _gutter),
                for (final d in days)
                  Expanded(
                    child: _WeekHead(
                      day: d,
                      today: d == widget.today,
                      count: of(d).length,
                      label: DateFormat.E(locale).format(d),
                      semantics:
                          '${DateFormat.MMMMEEEEd(locale).format(d)}, '
                          '${l.appointmentsCount(of(d).length)}',
                      onTap: () => widget.onOpenDay(d),
                    ),
                  ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: Palette.line),
          Expanded(
            child: RawScrollbar(
              controller: _scroll,
              thickness: 4,
              thumbColor: Palette.gold.withValues(alpha: .35),
              radius: const Radius.circular(2),
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.only(top: Space.sm, bottom: Space.l),
                child: SizedBox(
                  height: total + 1,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final col = (box.maxWidth - _gutter - Space.sm) / 7;
                      double startOf(int i) => _gutter + col * i;
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          if (todayIndex >= 0)
                            PositionedDirectional(
                              start: startOf(todayIndex),
                              width: col,
                              top: -Space.sm,
                              bottom: 0,
                              child: ColoredBox(
                                color: Palette.gold.withValues(alpha: .045),
                              ),
                            ),
                          Positioned.fill(
                            child: RepaintBoundary(
                              child: CustomPaint(
                                painter: _WeekGridPainter(rtl: rtl, col: col),
                              ),
                            ),
                          ),
                          for (var h = _firstHour; h <= _lastHour; h++)
                            PositionedDirectional(
                              start: 0,
                              width: _gutter - 12,
                              top: (h - _firstHour) * _weekHour - 9,
                              child: Text(
                                '${h.toString().padLeft(2, '0')}:00',
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Palette.muted,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          for (var i = 0; i < 7; i++) ...[
                            if (ref.watch(prayerOfDayProvider(days[i]))
                                case final p?)
                              PositionedDirectional(
                                start: startOf(i) + 3,
                                width: col - 6,
                                top: _y(p.start),
                                height: _y(p.end) - _y(p.start),
                                child: Semantics(
                                  label: l.fridayPrayer,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: Palette.gold.withValues(
                                          alpha: .25,
                                        ),
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: CustomPaint(
                                      painter: const _HatchPainter(),
                                      child: Center(
                                        child: Icon(
                                          PhosphorIconsBold.mosque,
                                          size: 16,
                                          color: Palette.gold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ..._blocks(
                              of(days[i]),
                              startOf(i),
                              col,
                              categories,
                              now,
                              rtl,
                            ),
                          ],
                          if (todayIndex >= 0 &&
                              now.hour >= _firstHour &&
                              now.hour < _lastHour)
                            PositionedDirectional(
                              top: _y(now) - 5,
                              start: startOf(todayIndex) - 5,
                              width: col + 5,
                              child: IgnorePointer(
                                child: Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Palette.gold,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Palette.accent.withValues(
                                              alpha: 0.6,
                                            ),
                                            blurRadius: 10,
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        height: 1.5,
                                        color: Palette.gold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _blocks(
    List<Appointment> items,
    double start,
    double col,
    Map<String, VisitorCategory> categories,
    DateTime now,
    bool rtl,
  ) {
    final lanes = _DayTimelineState._lanes(items);
    final inner = col - 6;
    final l = AppLocalizations.of(context);
    return [
      for (final a in items)
        if (a.start.hour >= _firstHour && a.start.hour < _lastHour)
          () {
            final moving = a.id == _dragId;
            final editable =
                widget.onMove != null &&
                a.status == AppointmentStatus.scheduled;
            final minutes = moving ? _snap(_drag.dy) : 0;
            final days = moving ? _days(_drag.dx, col, rtl) : 0;
            final shownMinutes = a.id == _sizeId ? _sized(a) : a.minutes;
            final lane = lanes[a.id]!;
            return PositionedDirectional(
              key: ValueKey('w-${a.id}'),
              top: _y(a.start) + 1 + minutes * _weekHour / 60,
              height: math.max(shownMinutes * _weekHour / 60 - 2, 26),
              start:
                  start + 3 + (moving ? days * col : inner * lane.$1 / lane.$2),
              width: moving ? inner : inner / lane.$2 - (lane.$2 > 1 ? 2 : 0),
              child: GestureDetector(
                onPanStart: editable
                    ? (_) => setState(() {
                        _dragId = a.id;
                        _drag = Offset.zero;
                      })
                    : null,
                onPanUpdate: editable
                    ? (e) => setState(() => _drag += e.delta)
                    : null,
                onPanEnd: editable
                    ? (_) {
                        final t = a.start.add(
                          Duration(
                            days: _days(_drag.dx, col, rtl),
                            minutes: _snap(_drag.dy),
                          ),
                        );
                        setState(() => _dragId = null);
                        if (t != a.start) {
                          HapticFeedback.mediumImpact();
                          widget.onMove!(a, t);
                        }
                      }
                    : null,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: AnimatedScale(
                        duration: const Duration(milliseconds: 160),
                        scale: moving ? 1.03 : 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: moving ? Elevation.lifted : null,
                          ),
                          child: _WeekBlock(
                            appointment: a,
                            category: categories[a.categoryId],
                            past: !a.end.isAfter(now),
                            onTap: () => widget.onOpen(a),
                          ),
                        ),
                      ),
                    ),
                    if (widget.onResize != null &&
                        a.status == AppointmentStatus.scheduled)
                      _ResizeHandle(
                        onStart: () => setState(() {
                          _sizeId = a.id;
                          _sizeDy = 0;
                        }),
                        onUpdate: (dy) => setState(() => _sizeDy += dy),
                        onEnd: () {
                          final m = _sized(a);
                          setState(() => _sizeId = null);
                          if (m != a.minutes) {
                            HapticFeedback.mediumImpact();
                            widget.onResize!(a, m);
                          }
                        },
                        label: a.id == _sizeId
                            ? hm(
                                context,
                                a.start.add(Duration(minutes: _sized(a))),
                              )
                            : null,
                      ),
                    if (moving)
                      PositionedDirectional(
                        end: 4,
                        top: -16,
                        child: _DragTag(
                          text:
                              '${DateFormat.E(Localizations.localeOf(context).languageCode).format(a.start.add(Duration(days: days)))} '
                              '${hm(context, a.start.add(Duration(days: days, minutes: minutes)))}',
                          semantics: l.appointmentMovedTo(''),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }(),
    ];
  }
}

/// The new day and time shown above a block while it is dragged.
class _DragTag extends StatelessWidget {
  const _DragTag({required this.text, required this.semantics});
  final String text;
  final String semantics;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 2),
      decoration: BoxDecoration(
        color: Palette.ink,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        latinDigits(text),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Palette.onInk,
        ),
      ),
    ),
  );
}

/// A grip on a block's lower edge: drag it to change the length by
/// quarter hours. The editor's duration chips do the same without
/// dragging.
class _ResizeHandle extends StatefulWidget {
  const _ResizeHandle({
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
    this.label,
  });
  final VoidCallback onStart;
  final ValueChanged<double> onUpdate;
  final VoidCallback onEnd;

  /// The new end time while resizing.
  final String? label;

  @override
  State<_ResizeHandle> createState() => _ResizeHandleState();
}

class _ResizeHandleState extends State<_ResizeHandle> {
  /// The grip stays faint until the pointer is on it (or it is dragged).
  bool _hover = false;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    bottom: -6,
    height: 14,
    child: ExcludeSemantics(
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeUpDown,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: (_) => widget.onStart(),
          onVerticalDragUpdate: (e) => widget.onUpdate(e.delta.dy),
          onVerticalDragEnd: (_) => widget.onEnd(),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                width: 28,
                height: 4,
                decoration: BoxDecoration(
                  color: Palette.muted.withValues(
                    alpha: _hover || widget.label != null ? .6 : .18,
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              if (widget.label != null)
                Positioned(
                  top: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.s,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Palette.ink,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      widget.label!,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Palette.onInk,
                      ),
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

class _WeekHead extends StatelessWidget {
  const _WeekHead({
    required this.day,
    required this.today,
    required this.count,
    required this.label,
    required this.semantics,
    required this.onTap,
  });
  final DateTime day;
  final bool today;
  final int count;
  final String label;
  final String semantics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semantics,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Column(
          children: [
            Text(
              label.toUpperCase(),
              maxLines: 1,
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1,
                fontWeight: FontWeight.w600,
                color: today ? Palette.gold : Palette.muted,
              ),
            ),
            const SizedBox(height: Space.xs),
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: today ? Palette.gold : null,
              ),
              child: Text(
                '${day.day}',
                style: TextStyle(
                  fontFamily: Fonts.serif,
                  fontSize: 21,
                  height: 1,
                  color: today ? Palette.night : Palette.text,
                  fontFeatures: const [FontFeature.liningFigures()],
                ),
              ),
            ),
            const SizedBox(height: Space.xs),
            _CountDots(count: count, onInk: false),
          ],
        ),
      ),
    ),
  );
}

class _WeekGridPainter extends CustomPainter {
  const _WeekGridPainter({required this.rtl, required this.col});
  final bool rtl;
  final double col;

  @override
  void paint(Canvas canvas, Size size) {
    final hour = Paint()
      ..color = Palette.accent.withValues(alpha: 0.13)
      ..strokeWidth = 1;
    final day = Paint()
      ..color = Palette.text.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    double x(double fromStart) => rtl ? size.width - fromStart : fromStart;
    for (var h = 0; h <= _lastHour - _firstHour; h++) {
      final y = h * _weekHour + .5;
      canvas.drawLine(
        Offset(x(_gutter - 4), y),
        Offset(x(_gutter + col * 7), y),
        hour,
      );
    }
    for (var i = 0; i <= 7; i++) {
      final dx = x(_gutter + col * i) + .5;
      canvas.drawLine(Offset(dx, -Space.sm), Offset(dx, size.height), day);
    }
  }

  @override
  bool shouldRepaint(_WeekGridPainter old) => old.rtl != rtl || old.col != col;
}

class _WeekBlock extends StatefulWidget {
  const _WeekBlock({
    required this.appointment,
    required this.category,
    required this.past,
    required this.onTap,
  });
  final Appointment appointment;
  final VisitorCategory? category;
  final bool past;
  final VoidCallback onTap;

  @override
  State<_WeekBlock> createState() => _WeekBlockState();
}

class _WeekBlockState extends State<_WeekBlock> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final a = widget.appointment;
    final color = appointmentColor(widget.appointment, widget.category);
    final range = hmRange(context, a.start, a.end);
    return Semantics(
      button: true,
      label: '$range, ${a.visitorName}',
      excludeSemantics: true,
      child: Tooltip(
        message: '$range · ${a.visitorName}',
        waitDuration: const Duration(milliseconds: 400),
        child: Opacity(
          opacity: widget.past ? .6 : 1,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hover = true),
            onExit: (_) => setState(() => _hover = false),
            child: GestureDetector(
              onTap: widget.onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: Color.alphaBlend(
                    color.withValues(alpha: _hover ? .18 : .11),
                    Palette.card,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 3, color: color),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.s,
                          vertical: Space.xs,
                        ),
                        child: LayoutBuilder(
                          builder: (context, box) {
                            final lines = ((box.maxHeight - 15) / 17)
                                .floor()
                                .clamp(1, 3);
                            // Short blocks: time and name on one line.
                            if (box.maxHeight < 30) {
                              return Align(
                                child: SizedBox(
                                  width: double.infinity,
                                  child: Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                          text: '${hm(context, a.start)}  ',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: color,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                        TextSpan(text: a.visitorName),
                                      ],
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    // The name's own direction, so a Latin
                                    // name is cut at its end in Arabic too.
                                    textDirection:
                                        RegExp(r'[\u0600-\u06FF]')
                                            .hasMatch(a.visitorName)
                                        ? TextDirection.rtl
                                        : TextDirection.ltr,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Palette.text,
                                    ),
                                  ),
                                ),
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  hm(context, a.start),
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 1.2,
                                    fontWeight: FontWeight.w700,
                                    color: color,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                if (box.maxHeight >= 30)
                                  Flexible(
                                    child: NameText(
                                      a.visitorName,
                                      maxLines: lines,
                                      style: TextStyle(
                                        fontSize: 13,
                                        height: 1.25,
                                        fontWeight: FontWeight.w600,
                                        color: Palette.text,
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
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
      label: '${l.fridayPrayer}, ${hmRange(context, start, end)}',
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Palette.border),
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
                Icon(PhosphorIconsBold.mosque, size: 18, color: Palette.gold),
                const SizedBox(width: Space.s),
                Expanded(
                  child: Text(
                    '${l.fridayPrayer} · ${hmRange(context, start, end)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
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

/// Shows or hides appointments by category (VIP, diplomats, citizens…).
/// The badge counts the hidden categories, so a filtered day never looks
/// emptier than it is without saying so.
class _CategoryFilter extends ConsumerWidget {
  const _CategoryFilter({
    required this.hidden,
    required this.onChanged,
    this.onPrint,
  });

  final Set<String> hidden;
  final ValueChanged<Set<String>> onChanged;

  /// Where the header has no room for its own print button.
  final VoidCallback? onPrint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final categories =
        ref.watch(visitorCategoriesProvider).value ?? const <VisitorCategory>[];
    ButtonStyle rowStyle() => ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(240, 48)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
    return MenuAnchor(
      alignmentOffset: const Offset(0, Space.s),
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(Palette.card),
        side: WidgetStatePropertyAll(BorderSide(color: Palette.border)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.inner),
          ),
        ),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(Space.xs)),
      ),
      menuChildren: [
        for (final c in categories)
          MenuItemButton(
            closeOnActivate: false,
            style: rowStyle(),
            onPressed: () {
              HapticFeedback.selectionClick();
              final next = {...hidden};
              if (!next.remove(c.id)) next.add(c.id);
              onChanged(next);
            },
            leadingIcon: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: categoryColor(c),
                shape: BoxShape.circle,
              ),
            ),
            trailingIcon: Icon(
              hidden.contains(c.id)
                  ? PhosphorIconsBold.eyeSlash
                  : PhosphorIconsBold.check,
              size: 18,
              color: hidden.contains(c.id) ? Palette.muted : Palette.accent,
            ),
            child: Text(
              categoryName(context, c),
              style: TextStyle(
                fontSize: 15,
                color: hidden.contains(c.id) ? Palette.muted : Palette.text,
                decoration: hidden.contains(c.id)
                    ? TextDecoration.lineThrough
                    : null,
              ),
            ),
          ),
        if (hidden.isNotEmpty) ...[
          Divider(height: Space.s, color: Palette.border),
          MenuItemButton(
            style: rowStyle(),
            onPressed: () => onChanged(const {}),
            leadingIcon: Icon(
              PhosphorIconsBold.eye,
              size: 18,
              color: Palette.text,
            ),
            child: Text(
              l.agendaFilterAll,
              style: TextStyle(fontSize: 15, color: Palette.text),
            ),
          ),
        ],
        if (onPrint != null) ...[
          Divider(height: Space.s, color: Palette.border),
          MenuItemButton(
            style: rowStyle(),
            onPressed: onPrint,
            leadingIcon: Icon(
              PhosphorIconsBold.printer,
              size: 18,
              color: Palette.text,
            ),
            child: Text(
              l.daySheetPrint,
              style: TextStyle(fontSize: 15, color: Palette.text),
            ),
          ),
        ],
      ],
      builder: (context, menu, _) => RoundIconButton(
        icon: PhosphorIconsBold.funnelSimple,
        tooltip: l.agendaFilter,
        badge: hidden.length,
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}
