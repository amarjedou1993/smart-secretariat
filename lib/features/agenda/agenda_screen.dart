import '../../core/office_text.dart';

import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_icons.dart';

import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../core/theme/app_theme.dart' show AppScrollBehavior;
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_menu.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ui.dart';
import '../../core/widgets/urgency.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../spoken/button.dart' show spokenButtonProvider, spokenSpotProvider;
import '../reception/reception_ui.dart';
import '../speeches/speeches_ui.dart' show SpeechBox;
import '../staff/staff_ui.dart' show suggestedStart, when;
import 'appointment_editor.dart';
import 'month_view.dart';
import '../brief/weekly_pdf.dart' show showPdfViewer, buildDaySheetPdf;
import '../../app/admin.dart' show settingsProvider;
import '../../core/widgets/modal.dart';
import '../../core/refusal.dart';
import '../../app/protocol.dart';
import '../protocol/protocol_ui.dart';

/// The minister's agenda: a week strip, the day as a timeline, and the
/// selected appointment in a side panel (a dialog on phones).
class AgendaScreen extends ConsumerStatefulWidget {
  const AgendaScreen({super.key, this.day});

  /// The day asked for, when one was.
  final DateTime? day;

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
  late DateTime? _day = widget.day;
  bool _showCancelled = false;
  late String _view = widget.day == null ? AgendaPref.view : 'day';

  @override
  void didUpdateWidget(AgendaScreen old) {
    super.didUpdateWidget(old);
    if (widget.day == null || widget.day == old.day) return;
    _day = widget.day;
    _view = 'day';
  }

  bool get _week => _view == 'week';
  bool get _month => _view == 'month';

  /// Twelve small months, as when Apple's Calendar steps back.
  bool get _year => _view == 'year';

  /// +1 when the day moved forward, -1 back: the phone list slides that way.
  int _direction = 0;

  void _setView(String v) {
    HapticFeedback.selectionClick();
    // The year is a way to jump, not a page to come back to.
    if (v != 'year') AgendaPref.set(v);
    setState(() {
      _view = v;
    });
  }

  void _step(int days) => setState(() {
    _direction = days.sign;
    final d = _day ?? _today;
    // The month view turns whole months.
    _day = _year
        ? DateTime(d.year + days.sign, d.month, 1)
        : _month
        ? DateTime(d.year, d.month + days.sign, 1)
        : d.add(Duration(days: days));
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
    // The small month beside the day marks its busy days too.
    final monthItems = _month || MediaQuery.sizeOf(context).width >= 1280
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

    // Dragging a block (day or week view): the editor's « Reporter » and
    // duration chips stay the way to do it without dragging (WCAG 2.5.7).
    Future<void> moveTo(Appointment a, DateTime t) async {
      await ref.read(receptionProvider).reschedule(a, t);
      if (context.mounted) {
        toast(
          context,
          l.appointmentMovedTo(hm(context, t)),
          icon: AppIcons.clockClockwise,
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
          icon: AppIcons.arrowsVertical,
        );
      }
    }

    // The whole day on paper, whatever the filter hides.
    void printDay(DateTime d) {
      final items = [
        for (final a in weekAsync.value ?? const <Appointment>[])
          if (_dateOf(a.start) == d) a,
      ];
      final office = ref.read(officeProvider);
      showPdfViewer(
        context,
        title: (l) => l.daySheetTitle,
        fileName: (l, _) =>
            '${l.daySheetFile}-${DateFormat('yyyy-MM-dd').format(d)}.pdf',
        make: (ref) {
          final settings = ref.read(settingsProvider);
          return buildDaySheetPdf(
            day: d,
            items: items,
            office: office,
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
    });
    final filter = _CategoryFilter(hidden: _hidden, onChanged: setHidden);

    Future<void> create() async {
      final now = ref.read(clockProvider)();
      final start = day == today
          ? suggestedStart(now)
          : DateTime(day.year, day.month, day.day, 9);
      final a = await showAppointmentEditor(context, start: start);
      if (a != null) {
        setState(() {
          _day = _dateOf(a.start);
        });
      }
    }

    void createAt(DateTime t) => showAppointmentEditor(context, start: t);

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
              final low = isLowScreen(context);
              final byDay =
                  !_month &&
                  !_year &&
                  box.maxWidth >= 600 &&
                  !low &&
                  !(_week && box.maxWidth >= _weekMin);
              final step = byDay ? 1 : 7;
              final locale = Localizations.localeOf(context).languageCode;
              final monthName = DateFormat.yMMMM(locale).format(day);
              final monthTitle =
                  monthName[0].toUpperCase() + monthName.substring(1);
              if (box.maxWidth < 600 || low) {
                return Bleed(
                  vertical: low ? 0 : 2,
                  child: _PhoneBar(
                    title: _year ? '${day.year}' : latinDigits(monthTitle),
                    onTitle: _year ? null : () => _setView('year'),
                    // The week needs the width of a phone on its side.
                    withWeek: low,
                    trailing: low ? filter : null,
                    view: _view == 'week' && !low ? 'day' : _view,
                    onView: _setView,
                    onPrevious: () => _step(-7),
                    onNext: () => _step(7),
                    month: _month,
                    onPrint: () => printDay(day),
                    onCreate: canEdit ? create : null,
                  ),
                );
              }
              final title = _WeekNavigator(
                weekStart: weekStart,
                day: byDay ? day : null,
                year: _year,
                monthLabel: _year
                    ? '${day.year}'
                    : _month
                    ? monthName[0].toUpperCase() + monthName.substring(1)
                    : null,
                onPrevious: () => _step(-step),
                onNext: () => _step(step),
              );
              final views = _ViewSwitch(
                view: _view,
                withWeek: box.maxWidth >= _weekMin,
                iconsOnly: false,
                onChanged: _setView,
              );
              final add = PillButton(
                label: l.newAppointment,
                icon: const Icon(AppIcons.plus, size: 20),
                height: 48,
                onPressed: create,
              );
              final tools = [
                RoundIconButton(
                  icon: AppIcons.printer,
                  tooltip: l.daySheetPrint,
                  onPressed: () => printDay(day),
                ),
                const SizedBox(width: Space.s),
                filter,
              ];
              // One line while everything fits, then the new appointment
              // under it, then the views too.
              final roomy = isRoomyScreen(context);
              final ar = locale == 'ar';
              final views0 = roomy
                  ? (ar ? 598.0 : 642.0)
                  : (ar ? 568.0 : 608.0);
              final add0 = roomy ? (ar ? 163.0 : 254.0) : (ar ? 154.0 : 236.0);
              final left = box.maxWidth - title.width(context) - views0;
              if (left >= (canEdit ? add0 : 0)) {
                return Bleed(
                  vertical: roomy ? 2 : 0,
                  child: Row(
                    children: [
                      Expanded(child: title),
                      ...tools,
                      const Padding(
                        padding: EdgeInsetsDirectional.only(end: 10),
                      ),
                      views,
                      if (canEdit) ...[
                        const Padding(
                          padding: EdgeInsetsDirectional.only(end: 10),
                        ),
                        add,
                      ],
                    ],
                  ),
                );
              }
              if (left >= 0) {
                // The new appointment goes under the day.
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: title),
                        ...tools,
                        const Padding(
                          padding: EdgeInsetsDirectional.only(end: 10),
                        ),
                        Transform.translate(
                          offset: Offset(0, roomy ? -2 : 0),
                          child: views,
                        ),
                      ],
                    ),
                    if (canEdit)
                      Padding(
                        padding: EdgeInsetsDirectional.only(
                          start: 4,
                          top: roomy ? 0 : 4,
                        ),
                        child: add,
                      ),
                  ],
                );
              }
              // Narrower: the day and its tools, then the views.
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: title),
                      const SizedBox(width: Space.s),
                      ...tools,
                    ],
                  ),
                  Row(
                    children: [
                      if (MediaQuery.sizeOf(context).width >= 1100)
                        const Padding(
                          padding: EdgeInsetsDirectional.only(start: 4),
                        ),
                      Flexible(child: views),
                      if (canEdit) ...[
                        const Padding(
                          padding: EdgeInsetsDirectional.only(end: 10),
                        ),
                        add,
                      ],
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ],
      child: _TodayOver(
        label: l.today,
        onTap: (_year ? day.year == today.year : day == today)
            ? null
            : () {
                if (_year) _setView('month');
                _select(today);
              },
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 920;
            final phone = box.maxWidth < 600;
            if (_year) {
              return YearGrid(
                year: day.year,
                today: today,
                onOpenMonth: (m) {
                  _select(
                    m.year == today.year && m.month == today.month ? today : m,
                  );
                  _setView('month');
                },
              );
            }
            if (_month && phone) {
              return PageListView(
                padding: EdgeInsets.only(bottom: pageEndPadding(context)),
                children: [
                  GestureDetector(
                    onHorizontalDragEnd: (e) {
                      final v = e.primaryVelocity ?? 0;
                      if (v.abs() < 300) return;
                      final rtl =
                          Directionality.of(context) == TextDirection.rtl;
                      _step((v < 0) != rtl ? 1 : -1);
                    },
                    child: MonthGrid(
                      key: ValueKey(gridStart),
                      month: day,
                      today: today,
                      selected: day,
                      items: monthItems,
                      onOpenDay: _select,
                    ),
                  ),
                  const SizedBox(height: Space.m),
                  _DayHeading(day: day, items: dayItems, trailing: filter),
                  const Padding(padding: EdgeInsets.only(top: 10)),
                  _ProtocolLine(day: day, date: false),
                  _DayList(
                    flat: true,
                    prayer: ref.watch(prayerOfDayProvider(day)),
                    items: dayItems,
                    onOpen: (a) => _openDetails(context, a, canEdit),
                    loading: loading,
                  ),
                ],
              );
            }
            if (_month) {
              final grid = MonthGrid(
                key: ValueKey(gridStart),
                month: day,
                today: today,
                selected: day,
                items: monthItems,
                onOpenDay: (d) {
                  _select(d);
                  _setView('day');
                },
                onOpen: (a) => _openDetails(context, a, canEdit),
              );
              return isLowScreen(context)
                  ? _LowMonth(
                      // The week of the chosen day first.
                      key: ValueKey(gridStart),
                      week: day.difference(gridStart).inDays ~/ 7,
                      child: grid,
                    )
                  : PageListView(
                      padding: EdgeInsets.only(bottom: pageEndPadding(context)),
                      children: [grid],
                    );
            }
            if (_week && box.maxWidth >= _weekMin) {
              final grid = _WeekGrid(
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
                onCreateAt: canEdit ? createAt : null,
              );
              return isLowScreen(context)
                  ? grid
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ProtocolLine(day: day, events: false),
                        Expanded(child: grid),
                      ],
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
                switchInCurve: Motion.out,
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
                child:
                    phone &&
                        _view != 'list' &&
                        !short &&
                        !loading &&
                        !failedEmpty(weekAsync)
                    ? Padding(
                        key: ValueKey(day),
                        padding: const EdgeInsets.only(bottom: Space.m),
                        child: _DayTimeline(
                          day: day,
                          isToday: day == today,
                          items: dayItems,
                          onSelect: (a) => _openDetails(context, a, canEdit),
                          onMove: canEdit ? moveTo : null,
                          onCreateAt: canEdit ? createAt : null,
                        ),
                      )
                    : _DayList(
                        key: ValueKey(day),
                        prayer: ref.watch(prayerOfDayProvider(day)),
                        items: dayItems,
                        onOpen: (a) => _openDetails(context, a, canEdit),
                        cancelledCount: cancelledCount,
                        loading: loading,
                        onRetry: failedEmpty(weekAsync)
                            ? () =>
                                  ref.invalidate(weekAgendaProvider(weekStart))
                            : null,
                        showCancelled: _showCancelled,
                        onToggleCancelled: () =>
                            setState(() => _showCancelled = !_showCancelled),
                      ),
              ),
            );
            // A tablet beside its menu: the day's hours over the whole
            // width, an appointment opening in its window.
            if (!wide &&
                !phone &&
                !short &&
                !loading &&
                !failedEmpty(weekAsync)) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ProtocolLine(day: day),
                  Expanded(
                    child: _DayTimeline(
                      key: ValueKey(day),
                      day: day,
                      isToday: day == today,
                      items: dayItems,
                      onSelect: (a) => _openDetails(context, a, canEdit),
                      onMove: canEdit ? moveTo : null,
                      onResize: canEdit ? resizeTo : null,
                      onCreateAt: canEdit ? createAt : null,
                    ),
                  ),
                ],
              );
            }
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
                  Padding(padding: EdgeInsets.only(top: phone ? 10 : Space.m)),
                  _ProtocolLine(day: day, events: !phone),
                  // Phones turned sideways keep the room for the list.
                  if (MediaQuery.sizeOf(context).height >= 560) ...[
                    _DayHeading(
                      day: day,
                      items: dayItems,
                      // Only where the header has no filter of its own.
                      trailing: MediaQuery.sizeOf(context).width < 600
                          ? Bleed(vertical: 2, end: 2, child: filter)
                          : null,
                    ),
                    Padding(padding: EdgeInsets.only(top: phone ? 14 : 12)),
                    if (phone) _ProtocolLine(day: day, date: false),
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
                        child: _DayTimeline(
                          key: ValueKey(day),
                          day: day,
                          isToday: day == today,
                          items: dayItems,
                          onSelect: (a) => _openDetails(context, a, canEdit),
                          onMove: canEdit ? moveTo : null,
                          onResize: canEdit ? resizeTo : null,
                          onCreateAt: canEdit ? createAt : null,
                        ),
                      ),
                      const SizedBox(width: Space.l),
                      SizedBox(
                        width: 306,
                        child: SingleChildScrollView(
                          padding: EdgeInsets.only(
                            bottom: pageEndPadding(context),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _MiniMonth(
                                selected: day,
                                today: today,
                                busy: {
                                  for (final a in [...week, ...monthItems])
                                    if (a.status != AppointmentStatus.cancelled)
                                      _dateOf(a.start),
                                },
                                onSelect: _select,
                              ),
                              const Padding(padding: EdgeInsets.only(top: 18)),
                              _DaySummary(
                                day: day,
                                items: dayItems,
                                onSelect: (a) =>
                                    _openDetails(context, a, canEdit),
                              ),
                            ],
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
      ),
    );
  }

  void _openDetails(BuildContext context, Appointment a, bool canEdit) =>
      showAppointmentDetails(
        context,
        a,
        canEdit: canEdit,
        onMoved: (d) => _select(_dateOf(d)),
      );
}

/// One appointment's details over the current page (agenda, home, a
/// notice), so a tap on an appointment always opens that appointment.
Future<void> showAppointmentDetails(
  BuildContext context,
  Appointment a, {
  required bool canEdit,
  ValueChanged<DateTime>? onMoved,
}) => showAppDialog<void>(
  context: context,
  builder: (context) =>
      _detailsSheet(context, a, canEdit: canEdit, onMoved: onMoved),
);

Widget _detailsSheet(
  BuildContext context,
  Appointment a, {
  required bool canEdit,
  ValueChanged<DateTime>? onMoved,
}) => SheetFrame(
  maxWidth: 460,
  child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Consumer(
        builder: (context, ref, _) => SheetHeader(
          title: statusLabel(
            AppLocalizations.of(context),
            a,
            ref.watch(minuteProvider),
          ),
        ),
      ),
      Flexible(
        child: SingleChildScrollView(
          child: AppointmentDetails(
            appointment: a,
            canEdit: canEdit,
            onClose: () => Navigator.of(context).pop(),
            onMoved: onMoved ?? (_) {},
          ),
        ),
      ),
    ],
  ),
);

class _WeekNavigator extends StatelessWidget {
  const _WeekNavigator({
    required this.weekStart,
    this.day,
    this.monthLabel,
    this.year = false,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime weekStart;

  /// Set when the arrows turn days: the label is that day.
  final DateTime? day;

  /// Set in the month view: « Décembre 2026 ».
  final String? monthLabel;

  /// The arrows turn years.
  final bool year;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  String _label(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    if (monthLabel != null) return latinDigits(monthLabel!);
    if (day case final d?) {
      final full = DateFormat.yMMMMEEEEd(locale).format(d);
      return latinDigits(full[0].toUpperCase() + full.substring(1));
    }
    final short = DateFormat.MMMd(locale);
    final end = weekStart.add(const Duration(days: 6));
    return latinDigits('${short.format(weekStart)} – ${short.format(end)}');
  }

  static TextStyle? _style(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 700;
    return titleTracking(
      context,
      Theme.of(context).textTheme.titleLarge?.copyWith(
        fontSize: compact ? null : 20,
        fontWeight: compact ? null : FontWeight.w700,
      ),
      -.02,
    );
  }

  /// How wide the title is, to know what fits beside it.
  double width(BuildContext context) {
    final words = TextPainter(
      text: TextSpan(text: _label(context), style: _style(context)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = words.width;
    words.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Arrows follow the reading direction: "previous" points back.
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Row(
      children: [
        Flexible(
          // The whole title always shows; it shrinks a little if it must.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(_label(context), maxLines: 1, style: _style(context)),
          ),
        ),
        const SizedBox(width: Space.s),
        RoundIconButton(
          bare: true,
          icon: rtl ? AppIcons.caretRight : AppIcons.caretLeft,
          tooltip: year
              ? l.previousYear
              : monthLabel != null
              ? l.previousMonth
              : (day != null ? l.previousDay : l.previousWeek),
          onPressed: onPrevious,
        ),
        RoundIconButton(
          bare: true,
          icon: rtl ? AppIcons.caretLeft : AppIcons.caretRight,
          tooltip: year
              ? l.nextYear
              : monthLabel != null
              ? l.nextMonth
              : (day != null ? l.nextDay : l.nextWeek),
          onPressed: onNext,
        ),
      ],
    );
  }
}

/// The seven days, as on top of Apple Calendar: a letter, a number, a disc
/// on the chosen one, red for today, and a dot where something is planned.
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
    // A phone on its side: slimmer days, the list keeps the room.
    final short = MediaQuery.sizeOf(context).height < 520;
    final tall = !short && isPhoneWidth(context);
    Widget tile(DateTime d) {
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
      return Semantics(
        button: true,
        selected: isSel,
        label:
            '${DateFormat.MMMMEEEEd(locale).format(d)}, ${l.appointmentsCount(count)}',
        excludeSemantics: true,
        child: InkResponse(
          onTap: () => onSelect(d),
          radius: 28,
          child: SizedBox(
            height: short
                ? 66
                : tall
                ? 93
                : 72,
            // Scales down instead of overflowing with large text sizes.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (tall) const Padding(padding: EdgeInsets.only(top: 1)),
                  Text(
                    DateFormat('ccccc', locale).format(d).toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      height: tall ? 1.45 : 1.2,
                      fontWeight: FontWeight.w600,
                      color: isToday ? _now : Palette.muted,
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Motion.out,
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: !isSel
                          ? Colors.transparent
                          : isToday
                          ? Palette.redFill
                          : Palette.ink,
                    ),
                    child: Text(
                      '${d.day}',
                      style: TextStyle(
                        fontSize: 19,
                        height: 1.1,
                        fontWeight: isSel || isToday
                            ? FontWeight.w700
                            : FontWeight.w400,
                        color: isSel
                            ? (isToday ? Palette.onRed : Palette.onInk)
                            : isToday
                            ? _now
                            : Palette.text,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: count == 0 ? Colors.transparent : Palette.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(children: [for (final d in days) Expanded(child: tile(d))]);
  }
}

/// Narrowest page that offers the week view.
const _weekMin = 720.0;

const _firstHour = 7;
const _lastHour = 21;
const _hourTall = 96.0;
const _hourShort = 76.0; // Phones: five hours and more in view.

/// Apple's red for today and for the current time.
Color get _now => BoxTone.agenda.ink;
const _gutter = 69.0;

/// The hours' column of one day.
double _dayGutter(BuildContext context) => _gutter;

/// The day as a vertical timeline from 7:00 to 21:00.
class _DayTimeline extends ConsumerStatefulWidget {
  const _DayTimeline({
    super.key,
    required this.day,
    required this.isToday,
    required this.items,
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

  /// Tap on a free slot: a new appointment starting there (people who
  /// manage the agenda only).
  final ValueChanged<DateTime>? onCreateAt;
  final ValueChanged<Appointment> onSelect;

  @override
  ConsumerState<_DayTimeline> createState() => _DayTimelineState();
}

class _DayTimelineState extends ConsumerState<_DayTimeline> {
  ScrollController? _scroll;

  /// The block being dragged and how far, in pixels.
  String? _dragId;
  double _dragDy = 0;

  double get _hourHeight =>
      MediaQuery.sizeOf(context).width < 600 ? _hourShort : _hourTall;

  /// How tall an appointment is drawn: its length, and one line at least.
  double _drawn(Appointment a) => math.max(
    (a.id == _sizeId ? _sizedMinutes(a) : a.minutes) * _hourHeight / 60 - 3,
    24,
  );

  /// The drag snapped to quarter hours.
  int get _dragMinutes => ((_dragDy / _hourHeight * 60) / 15).round() * 15;

  /// The block whose lower edge is being dragged, and its new length.
  String? _sizeId;
  double _sizeDy = 0;
  int _sizedMinutes(Appointment a) => math.max(
    15,
    ((a.minutes + _sizeDy / _hourHeight * 60) / 15).round() * 15,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scroll != null) return;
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
    _scroll?.dispose();
    super.dispose();
  }

  void _drop(Appointment a) {
    final m = _dragMinutes;
    setState(() {
      _dragId = null;
      _dragDy = 0;
    });
    if (m != 0) {
      HapticFeedback.mediumImpact();
      widget.onMove?.call(a, a.start.add(Duration(minutes: m)));
    }
  }

  double _y(DateTime t) =>
      ((t.hour - _firstHour) * 60 + t.minute) * _hourHeight / 60;

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(visitorCategoryMapProvider);
    final now = ref.watch(minuteProvider);
    final total = (_lastHour - _firstHour) * _hourHeight;
    final lanes = _lanes(widget.items);
    final prayer = ref.watch(prayerOfDayProvider(widget.day));

    final phone = MediaQuery.sizeOf(context).width < 600;
    final gutter = _dayGutter(context);
    const end = 13.0;
    final grid = Container(
      decoration: cardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ScrollConfiguration(
            behavior: const AppScrollBehavior(),
            child: SingleChildScrollView(
              controller: _scroll,
              // The last hour's label sits on its line: room below it.
              // On phones it also clears the floating tab bar.
              padding: EdgeInsets.only(
                top: 13,
                bottom: pageEndPadding(context) + Space.m,
              ),
              child: SizedBox(
                height: total + 1,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final width = box.maxWidth - gutter - end + 6;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: _HourGridPainter(
                                gutter: gutter,
                                hour: _hourHeight,
                                rtl:
                                    Directionality.of(context) ==
                                    TextDirection.rtl,
                              ),
                            ),
                          ),
                        ),
                        // Free slots, as in Apple Calendar.
                        if (widget.onCreateAt != null)
                          PositionedDirectional(
                            start: gutter - 5,
                            end: 0,
                            top: 0,
                            bottom: 0,
                            child: _FreeSlots(
                              day: widget.day,
                              hour: _hourHeight,
                              onCreateAt: widget.onCreateAt!,
                            ),
                          ),
                        // Under the appointments: it never strikes a name.
                        if (widget.isToday) _NowLine(y: _y),
                        for (var h = _firstHour; h < _lastHour; h++)
                          // The red « 09:20 » takes the place of an hour
                          // it would sit on.
                          if (!widget.isToday ||
                              ((now.hour - h) * 60 + now.minute).abs() > 12)
                            PositionedDirectional(
                              start: 0,
                              width: gutter - 14,
                              top: (h - _firstHour) * _hourHeight - 9,
                              child: Seat(
                                big: -1.4,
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
                            ),
                        if (prayer != null)
                          PositionedDirectional(
                            top: _y(prayer.start),
                            height: _y(prayer.end) - _y(prayer.start),
                            start: gutter - 1,
                            end: 3,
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
                                  1 +
                                  (a.id == _dragId
                                      ? _dragMinutes * _hourHeight / 60
                                      : 0),
                              // A short one is drawn at its true length, but its
                              // touch area never goes under 48.
                              height: math.max(_drawn(a), phone ? 48 : 40),
                              start:
                                  gutter +
                                  width * lanes[a.id]!.$1 / lanes[a.id]!.$2,
                              width: width / lanes[a.id]!.$2 - 6,
                              child: _LiftDrag(
                                onStart:
                                    widget.onMove == null ||
                                        a.status != AppointmentStatus.scheduled
                                    ? null
                                    : () => setState(() {
                                        _dragId = a.id;
                                        _dragDy = 0;
                                      }),
                                onUpdate: (d) => setState(() => _dragDy = d.dy),
                                onEnd: () => _drop(a),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Positioned.fill(
                                      child: _AppointmentBlock(
                                        appointment: a,
                                        category: categories[a.categoryId],
                                        selected: a.id == _dragId,
                                        alone: lanes[a.id]!.$2 == 1,
                                        height: _drawn(a),
                                        onTap: () => widget.onSelect(a),
                                      ),
                                    ),
                                    if (!phone &&
                                        widget.onResize != null &&
                                        a.status == AppointmentStatus.scheduled)
                                      _ResizeHandle(
                                        // On its drawn edge, not under it.
                                        rise: math.max(0, 40 - _drawn(a)),
                                        color: appointmentColor(
                                          a,
                                          categories[a.categoryId],
                                        ),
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
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (phone) return grid;
    // No taller than its hours.
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: total + 26),
        child: grid,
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

/// One hairline an hour and a fainter one at the half hour, as in Apple
/// Calendar.
class _HourGridPainter extends CustomPainter {
  const _HourGridPainter({
    required this.rtl,
    required this.hour,
    required this.gutter,
  });
  final double gutter;
  final bool rtl;
  final double hour;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Palette.line
      ..strokeWidth = 1;
    final half = Paint()
      ..color = Palette.line.withValues(alpha: Palette.line.a * .45)
      ..strokeWidth = 1;
    double x(double fromStart) => rtl ? size.width - fromStart : fromStart;
    for (var h = 0; h <= _lastHour - _firstHour; h++) {
      final y = h * hour + .5;
      canvas.drawLine(Offset(x(gutter - 4), y), Offset(x(size.width), y), line);
      if (h < _lastHour - _firstHour) {
        canvas.drawLine(
          Offset(x(gutter - 4), y + hour / 2),
          Offset(x(size.width), y + hour / 2),
          half,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_HourGridPainter old) =>
      old.rtl != rtl || old.hour != hour || old.gutter != gutter;
}

/// The current time: a red capsule in the hours' column and a red line
/// across the day. Refreshed every minute only.
class _NowLine extends ConsumerWidget {
  const _NowLine({required this.y});
  final double Function(DateTime) y;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(minuteProvider);
    if (now.hour < _firstHour || now.hour >= _lastHour) {
      return const SizedBox.shrink();
    }
    final gutter = _dayGutter(context);
    return PositionedDirectional(
      top: y(now) - 11,
      start: 0,
      end: 0,
      height: 23,
      child: IgnorePointer(
        child: Row(
          children: [
            Container(
              width: gutter - 4,
              alignment: AlignmentDirectional.centerEnd,
              child: Container(
                height: 23,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: Palette.redFill,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    hm(context, now),
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: Palette.onRed,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(child: Container(height: 1.5, color: _now)),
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
    this.alone = true,
    this.height,
  });

  final Appointment appointment;
  final VisitorCategory? category;
  final bool selected;

  /// No other one at the same time.
  final bool alone;

  /// The drawn height, when the touch area is taller; null fills it.
  final double? height;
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
    return Opacity(
      opacity: cancelled ? .42 : (done ? .68 : 1),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Align(
            alignment: Alignment.topCenter,
            child: AnimatedContainer(
              height: widget.height ?? double.infinity,
              width: double.infinity,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: Color.alphaBlend(
                  color.withValues(alpha: active ? .22 : .14),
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
                  // Larger text needs a taller block for its second line.
                  final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
                  final tall = box.maxHeight >= 50 * math.max(1, scale);
                  final airy = box.maxHeight >= 60;
                  final roomy = widget.alone && box.maxWidth >= 360;
                  final phone = MediaQuery.sizeOf(context).width < 768;
                  final name = Seat(
                    upright: 1.1,
                    big: .6,
                    child: NameText(
                      a.visitorName,
                      style: TextStyle(
                        fontSize: roomy && airy && !phone ? 16 : 14,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                        color: Palette.text,
                        decoration: cancelled
                            ? TextDecoration.lineThrough
                            : null,
                        decorationColor: Palette.muted,
                      ),
                    ),
                  );
                  final marked = !a.urgent
                      ? name
                      : Row(
                          spacing: Space.xs,
                          children: [
                            const _UrgentMark(),
                            Expanded(child: name),
                          ],
                        );
                  final time = Text(
                    tall
                        ? hmRange(context, a.start, a.end)
                        : hm(context, a.start),
                    maxLines: 1,
                    // On an Arabic screen the end of « 09:00 – 09:45 » was
                    // otherwise left out.
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: Color.lerp(Palette.text, color, .86),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  );
                  return Row(
                    children: [
                      // A rounded bar just inside the block, as Apple's.
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          6,
                          5,
                          0,
                          5,
                        ),
                        child: Container(
                          width: 4,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: 6,
                            end: 10,
                          ),
                          child: tall
                              ? Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [marked, time],
                                )
                              : Row(
                                  children: [
                                    Expanded(child: marked),
                                    // Many at once: the name alone, since the place on the page already tells the hour.
                                    if (box.maxWidth >= 170) ...[
                                      const SizedBox(width: Space.s),
                                      time,
                                    ],
                                  ],
                                ),
                        ),
                      ),
                      if (roomy && airy && !phone)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 14),
                          child: Row(
                            spacing: 6,
                            children: [
                              AppointmentPill(
                                // On a tinted block it stands out more.
                                wash: .18,
                                appointment: a,
                                category: widget.category,
                              ),
                              if (a.urgent) const UrgentPill(),
                            ],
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
    );
  }
}

/// Side panel when no appointment is selected: the day at a glance.
/// The red mark of what cannot wait, where a pill has no room.
class _UrgentMark extends StatelessWidget {
  const _UrgentMark();

  @override
  Widget build(BuildContext context) => Icon(
    AppIconsFill.warningCircle,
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

    return Container(
      width: double.infinity,
      decoration: cardDecoration(context),
      padding: const EdgeInsets.fromLTRB(21, 20.5, 21, 21),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            date[0].toUpperCase() + date.substring(1),
            style: text.bodySmall?.copyWith(
              color: Palette.text,
              fontWeight: FontWeight.w500,
              height: readLine(context),
            ),
          ),
          const Padding(padding: EdgeInsets.only(top: 6)),
          Text(
            l.appointmentsCount(active.length),
            style: titleTracking(
              context,
              text.headlineMedium?.copyWith(
                fontSize: 24,
                height: headLine(context, 1.2),
                fontWeight: FontWeight.w600,
              ),
              -.02,
            ),
          ),
          Container(
            height: 1,
            margin: const EdgeInsets.only(top: 20, bottom: 20),
            color: Palette.line,
          ),
          if (next != null) ...[
            Text(
              l.nextAppointment.toUpperCase(),
              style: text.labelSmall?.copyWith(
                color: Palette.muted,
                height: readLine(context),
              ),
            ),
            const SizedBox(height: Space.s),
            _NextCard(appointment: next, now: now, onTap: () => onSelect(next)),
          ],
          if (active.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                spacing: 8,
                children: [
                  for (final c in _byType(context, active, categories))
                    Row(
                      spacing: 9,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: c.$2,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            c.$1,
                            style: text.bodyMedium?.copyWith(
                              fontSize: 14,
                              height: readLine(context),
                            ),
                          ),
                        ),
                        Text(
                          '${c.$3}',
                          style: text.bodyMedium?.copyWith(
                            fontSize: 14,
                            height: readLine(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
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
    required this.now,
    required this.onTap,
  });

  final Appointment appointment;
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
        borderRadius: BorderRadius.circular(Radii.inner),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: 10,
                children: [
                  Text(
                    hm(context, a.start),
                    style: text.headlineSmall?.copyWith(
                      fontSize: 20,
                      height: 1.35,
                      color: Palette.accent,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (started)
                    Expanded(
                      child: Text(
                        l.statusNow,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          fontSize: 12.5,
                          color: Palette.text,
                        ),
                      ),
                    ),
                ],
              ),
              const Padding(padding: EdgeInsets.only(top: 3)),
              Text(
                isolate(a.visitorName),
                style: text.titleLarge?.copyWith(
                  fontSize: 17,
                  height: isArabic(context) ? 1.6 : 1.355,
                  fontWeight: Weights.name,
                ),
              ),
              if (a.organisation != null) ...[
                const Padding(padding: EdgeInsets.only(top: 3.5)),
                Text(
                  isolate(a.organisation!),
                  style: text.bodySmall?.copyWith(
                    fontSize: 14,
                    height: readLine(context),
                    color: Palette.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// « Reporter le rendez-vous »: who, until now when, and the new time.
class _PostponeDialog extends ConsumerStatefulWidget {
  const _PostponeDialog({required this.appointment});
  final Appointment appointment;

  @override
  ConsumerState<_PostponeDialog> createState() => _PostponeDialogState();
}

class _PostponeDialogState extends ConsumerState<_PostponeDialog> {
  late DateTime _start = widget.appointment.start;
  bool _busy = false;

  Future<void> _save() async {
    final a = widget.appointment;
    if (prayerClashText(ref, context, _start, a.minutes) != null) return;
    setState(() => _busy = true);
    await ref.read(receptionProvider).reschedule(a, _start).whenRefused(() {
      if (mounted) setState(() => _busy = false);
    });
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.of(context).pop(_start);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = widget.appointment;
    final body = Theme.of(context).textTheme.bodyLarge;
    return FormDialog(
      title: l.rescheduleTitle,
      icon: AppIcons.clockCounterClockwise,
      maxWidth: 460,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(label: l.save, busy: _busy, onPressed: _busy ? null : _save),
      ],
      child: FormStack(
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: isolate(a.visitorName),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const TextSpan(text: ' · '),
                TextSpan(
                  text: when(context, a.start),
                  style: TextStyle(color: Palette.muted),
                ),
              ],
            ),
            style: body,
          ),
          DateTimeField(
            value: _start,
            onTap: () async {
              final t = await pickDateTime(context, initial: _start);
              if (t != null && mounted) setState(() => _start = t);
            },
          ),
          Near(
            child: ProtocolTimeNote(start: _start, minutes: a.minutes),
          ),
        ],
      ),
    );
  }
}

/// Everything about one appointment, with the actions allowed to the user.
class AppointmentDetails extends ConsumerWidget {
  const AppointmentDetails({
    super.key,
    required this.appointment,
    required this.canEdit,
    required this.onClose,
    required this.onMoved,
  });

  final Appointment appointment;
  final bool canEdit;
  final VoidCallback onClose;
  final ValueChanged<DateTime> onMoved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final a = appointment;
    final category = ref.watch(visitorCategoryMapProvider)[a.categoryId];
    final now = ref.watch(minuteProvider);
    final service = ref.read(receptionProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final date = latinDigits(DateFormat.MMMMEEEEd(locale).format(a.start));

    // These windows close the one they come from.
    final host = Navigator.of(context, rootNavigator: true).context;

    Future<void> reschedule() async {
      final t = await showAppDialog<DateTime>(
        context: context,
        builder: (_) => _PostponeDialog(appointment: a),
        instead: true,
        back: false,
      );
      if (t == null) return;
      onMoved(t);
      if (host.mounted) {
        toast(
          host,
          l.appointmentMovedTo(when(host, t)),
          icon: AppIcons.clockClockwise,
        );
      }
    }

    Future<void> cancel() async {
      // 'one', or 'all' (this one and the later ones of its series).
      final choice = await showAppAlert<String>(
        context: context,
        title: l.cancelAppointment,
        instead: true,
        message: l.cancelAppointmentConfirm(isolate(a.visitorName)),
        detail: when(context, a.start),
        actions: [
          AlertAction(
            a.seriesId != null ? l.seriesCancelOne : l.cancelAppointment,
            'one',
            destructive: true,
          ),
          if (a.seriesId != null)
            AlertAction(l.seriesCancelAll, 'all', destructive: true),
        ],
      );
      if (choice == null || !host.mounted) return;
      final messenger = ScaffoldMessenger.of(host);
      HapticFeedback.mediumImpact();
      final cancelled = choice == 'all'
          ? await service.cancelSeries(a, await service.seriesOf(a))
          : [a];
      if (choice == 'one') await service.cancel(a);
      showActionToast(
        messenger,
        icon: AppIconsFill.calendarX,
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

    final facts = <Widget>[
      if (a.subject != null)
        DetailFact(label: l.subjectLabel, value: a.subject!),
      if (a.location != null || a.kind.isVisit)
        DetailFact(
          label: l.locationLabel,
          value:
              a.location ??
              (a.hostId == Office.minister.hostId
                  ? l.defaultLocation
                  : headOfHost(l, a.hostId)),
        ),
      DetailFact(
        label: l.durationLabel,
        value: duration(l, Duration(minutes: a.minutes)),
      ),
      if (a.notes != null) DetailFact(label: l.eventNotes, value: a.notes!),
      if (a.rescheduledFrom != null)
        DetailFact(
          label: l.reschedule,
          value: l.rescheduledFrom(dayAndTime(context, a.rescheduledFrom!)),
        ),
    ];

    return Padding(
      // In a window: straight on its grey ground.
      padding: detailPadding(context).copyWith(top: Space.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(padding: EdgeInsets.only(top: 3)),
          Wrap(
            spacing: Space.s,
            runSpacing: 6,
            children: [
              AppointmentPill(appointment: a, category: category),
              if (a.urgent) const UrgentPill(),
              if (a.seriesId != null)
                Pill(
                  label: l.seriesBadge,
                  icon: AppIcons.repeat,
                  color: Palette.muted,
                ),
            ],
          ),
          const Padding(padding: EdgeInsets.only(top: 18)),
          Text(
            isolate(a.visitorName),
            style: text.headlineSmall?.copyWith(
              fontSize: 21,
              letterSpacing: isArabic(context) ? 0 : -.55,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (a.organisation != null) ...[
            const Padding(padding: EdgeInsets.only(top: 1)),
            Text(
              isolate(a.organisation!),
              style: text.bodyMedium?.copyWith(
                fontSize: 15,
                color: Palette.muted,
              ),
            ),
          ],
          const SizedBox(height: Space.m),
          // When: the one big figure of the sheet.
          DetailBox(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    date[0].toUpperCase() + date.substring(1),
                    style: text.bodyMedium?.copyWith(color: Palette.muted),
                  ),
                  Text(
                    hmRange(context, a.start, a.end),
                    style: text.displaySmall?.copyWith(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.m),
          DetailBox(rows: facts),
          SpeechBox(event: SharedEvent.ofAppointment(a), top: Space.m),
          if (canEdit && a.isActive) ...[
            const Padding(padding: EdgeInsets.only(top: 22)),
            StackedButtons([
              if (!a.start.isAfter(now))
                PillButton(
                  label: l.markDone,
                  icon: const Icon(AppIcons.check, size: 18),
                  onPressed: () async {
                    await ref
                        .read(agendaRepositoryProvider)
                        .setStatus(a.id, AppointmentStatus.done);
                    if (context.mounted) onClose();
                  },
                ),
              PillButton(
                label: l.reschedule,
                kind: a.start.isAfter(now) ? PillKind.gold : PillKind.outline,
                icon: const Icon(AppIcons.clockCounterClockwise, size: 18),
                onPressed: reschedule,
              ),
              PillButton(
                label: l.edit,
                kind: PillKind.ghost,
                icon: const Icon(AppIcons.pencilSimple, size: 18),
                onPressed: () =>
                    showAppointmentEditor(context, existing: a, instead: true),
              ),
              PillButton(
                label: l.cancelAppointment,
                kind: PillKind.danger,
                icon: const Icon(AppIcons.x, size: 18),
                onPressed: cancel,
              ),
            ]),
          ],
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
    this.cancelledCount = 0,
    this.showCancelled = false,
    this.onToggleCancelled,
    this.loading = false,
    this.onRetry,
    this.flat = false,
  });

  /// Inside a page that scrolls by itself (under the month).
  final bool flat;
  final bool loading;

  /// Set when the week could not be read: shows the retry card.
  final VoidCallback? onRetry;

  /// The Friday prayer, over the appointments.
  final ({DateTime start, DateTime end})? prayer;
  final List<Appointment> items;
  final ValueChanged<Appointment> onOpen;
  final int cancelledCount;
  final bool showCancelled;
  final VoidCallback? onToggleCancelled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    if (onRetry case final retry?) {
      return Align(
        alignment: Alignment.topCenter,
        child: LoadError(onRetry: retry),
      );
    }
    if (loading) {
      return const SingleChildScrollView(
        physics: NeverScrollableScrollPhysics(),
        child: SkeletonList(count: 5, height: 88),
      );
    }
    if (items.isEmpty) {
      return Align(
        alignment: Alignment.topCenter,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (prayer case final p?) _PrayerNote(start: p.start, end: p.end),
            EmptyState(
              roomy: true,
              icon: AppIcons.sunHorizon,
              message: l.noAppointments,
            ),
          ],
        ),
      );
    }
    final body = <Widget>[
      if (prayer case final p?) _PrayerNote(start: p.start, end: p.end),
      // One box for the day, a hairline between its lines.
      DetailBox(rows: _lines(context, ref)),
      if (cancelledCount > 0)
        Padding(
          padding: const EdgeInsets.only(top: Space.sm),
          child: Center(
            child: PillButton(
              label: showCancelled
                  ? l.hideCancelled
                  : l.showCancelled(cancelledCount),
              kind: PillKind.ghost,
              height: 40,
              icon: Icon(
                showCancelled ? AppIcons.eyeSlash : AppIcons.calendarX,
                size: 18,
              ),
              onPressed: onToggleCancelled,
            ),
          ),
        ),
    ];
    if (flat) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: body,
      );
    }
    return PageListView(
      padding: EdgeInsets.only(bottom: pageEndPadding(context)),
      children: body,
    );
  }

  /// Each appointment, after the free time from half an hour before it.
  List<Widget> _lines(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(visitorCategoryMapProvider);
    final now = ref.watch(minuteProvider);
    final out = <Widget>[];
    Appointment? before;
    for (final a in items) {
      if (a.status != AppointmentStatus.cancelled) {
        if (before case final b?) {
          final free = a.start.difference(b.end);
          if (free.inMinutes >= 30) out.add(_GapLine(gap: free));
        }
        before = a;
      }
      out.add(
        _DayCard(
          appointment: a,
          category: categories[a.categoryId],
          now: now,
          onTap: () => onOpen(a),
        ),
      );
    }
    return out;
  }
}

/// One appointment of the day's list, as on the home page: its hours, its
/// category's bar, who comes, and what it is.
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
    final color = appointmentColor(a, category);
    final cancelled = a.status == AppointmentStatus.cancelled;
    final live =
        a.status == AppointmentStatus.scheduled &&
        !a.start.isAfter(now) &&
        a.end.isAfter(now);
    final phone = isPhoneWidth(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Small words share the taller line of the text around them.
    final small = text.bodySmall?.copyWith(
      height: smallLine(context),
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final place = a.organisation ?? a.location;
    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(17, 16, 17, 16),
            child: IntrinsicHeight(
              child: Row(
                spacing: 12,
                children: [
                  SizedBox(
                    width: 50,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hm(context, a.start),
                          style: text.titleMedium?.copyWith(
                            fontSize: phone ? 15 : 16,
                            fontWeight: live
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: live ? _now : Palette.text,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(hm(context, a.end), style: small),
                      ],
                    ),
                  ),
                  Container(
                    width: 4,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        NameText(
                          a.visitorName,
                          maxLines: 5,
                          style: text.titleMedium?.copyWith(
                            fontSize: phone ? 15 : 17,
                            fontWeight: Weights.name,
                            color: cancelled ? Palette.muted : Palette.text,
                            decoration: cancelled
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: Palette.muted,
                          ),
                        ),
                        if (place != null) NameText(place, style: small),
                        const SizedBox(height: Space.s),
                        Wrap(
                          spacing: Space.s,
                          runSpacing: Space.s,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            AppointmentPill(appointment: a, category: category),
                            if (a.urgent) const UrgentPill(),
                            if (live)
                              Text(
                                l.statusNow,
                                style: text.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: Palette.alert,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    rtl ? AppIcons.caretLeft : AppIcons.caretRight,
                    size: 18,
                    color: Palette.muted,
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

/// Free time between two appointments: a quiet line.
class _GapLine extends StatelessWidget {
  const _GapLine({required this.gap});
  final Duration gap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 10),
      child: Row(
        children: [
          Icon(AppIcons.clock, size: 16, color: Palette.muted),
          const SizedBox(width: Space.s),
          Expanded(
            child: Text(
              l.agendaFree(duration(l, gap)),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(height: readLine(context), color: Palette.muted),
            ),
          ),
        ],
      ),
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
    // A little low beside the round button, near its own hours.
    final low = EdgeInsets.only(
      top: trailing != null && isPhoneWidth(context) ? 8 : 0,
    );
    return Row(
      crossAxisAlignment: trailing == null
          ? CrossAxisAlignment.baseline
          : CrossAxisAlignment.center,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Padding(
            padding: low,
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
        ),
        const SizedBox(width: Space.s),
        Padding(
          padding: low,
          child: Text(l.appointmentsCount(count), style: text.bodySmall),
        ),
        if (trailing != null) ...[const SizedBox(width: Space.s), trailing!],
      ],
    );
  }
}

/// Top of the phone's calendar: the month, its arrows, the view and « + ».
class _PhoneBar extends StatelessWidget {
  const _PhoneBar({
    required this.title,
    required this.view,
    required this.month,
    required this.onView,
    required this.onPrevious,
    required this.onNext,
    required this.onPrint,
    this.onCreate,
    this.onTitle,
    this.withWeek = false,
    this.trailing,
  });
  final bool withWeek;
  final Widget? trailing;

  /// Steps back to the year.
  final VoidCallback? onTitle;
  final String title;
  final String view;
  final bool month;
  final ValueChanged<String> onView;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPrint;
  final VoidCallback? onCreate;

  static IconData _icon(String v) => switch (v) {
    'list' => AppIcons.listBullets,
    'week' => AppIcons.columns,
    'month' => AppIcons.calendarDots,
    'year' => AppIcons.gridNine,
    _ => AppIcons.rows,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // 40 from one arrow to the next, 48 each for the finger.
    Widget arrow(bool back) => IconButton(
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      padding: EdgeInsets.zero,
      tooltip: back
          ? (view == 'year'
                ? l.previousYear
                : month
                ? l.previousMonth
                : l.previousWeek)
          : (view == 'year'
                ? l.nextYear
                : month
                ? l.nextMonth
                : l.nextWeek),
      onPressed: back ? onPrevious : onNext,
      icon: Icon(
        back != rtl ? AppIcons.caretLeft : AppIcons.caretRight,
        size: 20,
        color: Palette.text,
      ),
    );
    return Bleed(
      end: 2,
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Semantics(
                    button: onTitle != null,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onTitle,
                      child: SizedBox(
                        height: 48,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            title,
                            maxLines: 1,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  fontSize: boxTitleSize(context),
                                  letterSpacing:
                                      Directionality.of(context) ==
                                          TextDirection.rtl
                                      ? 0
                                      : -.4,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 84,
                  height: 48,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      PositionedDirectional(start: -4, child: arrow(true)),
                      PositionedDirectional(start: 36, child: arrow(false)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[trailing!],
          AppMenu(
            items: [
              for (final (v, name) in [
                ('day', l.agendaViewDay),
                if (withWeek)
                  ('week', l.agendaViewWeek)
                else
                  ('list', l.agendaViewList),
                ('month', l.agendaViewMonth),
                ('year', l.agendaViewYear),
              ])
                AppMenuItem(
                  label: name,
                  icon: _icon(v),
                  checked: v == view,
                  onTap: () => onView(v),
                ),
              AppMenuItem(
                label: l.daySheetPrint,
                icon: AppIcons.printer,
                gapAbove: true,
                onTap: onPrint,
              ),
            ],
            builder: (context, toggle) => RoundIconButton(
              icon: _icon(view),
              tooltip: l.agendaView,
              onPressed: toggle,
            ),
          ),
          if (onCreate != null) ...[
            const Padding(padding: EdgeInsets.only(left: 2)),
            RoundIconButton(
              icon: AppIcons.plus,
              tooltip: l.newAppointment,
              onPressed: onCreate!,
            ),
          ],
        ],
      ),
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
    final value = view == 'list' || (!withWeek && view == 'week')
        ? 'day'
        : view;
    return Segmented<String>(
      hug: true,
      value: value,
      iconsOnly: iconsOnly,
      onChanged: onChanged,
      segments: [
        Segment('day', l.agendaViewDay, icon: AppIcons.rows),
        if (withWeek) Segment('week', l.agendaViewWeek, icon: AppIcons.columns),
        Segment('month', l.agendaViewMonth, icon: AppIcons.calendarDots),
        Segment('year', l.agendaViewYear, icon: AppIcons.gridNine),
      ],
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
      style: IconButton.styleFrom(
        minimumSize: const Size(34, 34),
        fixedSize: const Size(34, 34),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      tooltip: back ? l.agendaPreviousMonth : l.agendaNextMonth,
      onPressed: () => setState(
        () => _month = DateTime(_month.year, _month.month + (back ? -1 : 1)),
      ),
      icon: Icon(
        back != rtl ? AppIcons.caretLeft : AppIcons.caretRight,
        size: 18,
        color: Palette.muted,
      ),
    );
    return Container(
      decoration: cardDecoration(context),
      padding: const EdgeInsets.fromLTRB(21, 20.6, 21, 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title[0].toUpperCase() + title.substring(1),
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ),
              arrow(true),
              arrow(false),
            ],
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 42.4),
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                children: [
                  for (final w in weekdays)
                    Expanded(
                      child: Text(
                        w.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Palette.muted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          for (var w = 0; w < 6; w++)
            if (first
                .add(Duration(days: w * 7))
                .isBefore(DateTime(_month.year, _month.month + 1)))
              _weekRow(first.add(Duration(days: w * 7)), weekOf),
        ],
      ),
    );
  }

  Widget _weekRow(DateTime start, DateTime selectedWeek) {
    final locale = Localizations.localeOf(context).languageCode;
    return Stack(
      children: [
        if (start == selectedWeek)
          Positioned.fill(
            top: 4,
            bottom: 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Palette.inner,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(child: _cell(start.add(Duration(days: i)), locale)),
          ],
        ),
      ],
    );
  }

  Widget _cell(DateTime d, String locale) {
    final outside = d.month != _month.month;
    final sel = d == widget.selected;
    final today = d == widget.today;
    final color = sel
        ? (today ? Palette.onRed : Palette.onInk)
        : today
        ? _now
        : outside
        ? Palette.placeholder
        : Palette.text;
    return Semantics(
      button: true,
      selected: sel,
      label: DateFormat.MMMMEEEEd(locale).format(d),
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => widget.onSelect(d),
        // A disc of 32 in a line of 34; the rows touch, for the finger.
        child: SizedBox(
          height: 42,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: !sel
                      ? null
                      : today
                      ? Palette.redFill
                      : Palette.ink,
                ),
              ),
              Text(
                '${d.day}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: today ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (widget.busy.contains(d))
                Positioned(
                  bottom: 8,
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color,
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

const _weekHour = 64.0;

/// The hours at the side of the week.
const _weekEdge = 64.0;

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
    this.onCreateAt,
  });

  /// A tap on a free half hour; null for those who only read.
  final ValueChanged<DateTime>? onCreateAt;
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
        border: boxEdge(),
        color: Palette.surface,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Day heads: tap one to open that day.
          Row(
            children: [
              const Padding(
                padding: EdgeInsetsDirectional.only(end: _weekEdge),
              ),
              for (final d in days)
                Expanded(
                  child: _WeekHead(
                    day: d,
                    today: d == widget.today,
                    label: DateFormat.E(locale).format(d),
                    semantics:
                        '${DateFormat.MMMMEEEEd(locale).format(d)}, '
                        '${l.appointmentsCount(of(d).length)}',
                    onTap: () => widget.onOpenDay(d),
                  ),
                ),
            ],
          ),
          Divider(height: 1, thickness: 1, color: Palette.line),
          Expanded(
            child: ScrollConfiguration(
              behavior: const AppScrollBehavior(),
              child: SingleChildScrollView(
                controller: _scroll,
                padding: EdgeInsets.only(
                  top: Space.sm,
                  bottom: pageEndPadding(context),
                ),
                child: SizedBox(
                  height: total + Space.sm,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final col = (box.maxWidth - _weekEdge) / 7;
                      double startOf(int i) => _weekEdge + col * i;
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          if (todayIndex >= 0)
                            PositionedDirectional(
                              start: startOf(todayIndex),
                              width: col,
                              top: 0,
                              bottom: 0,
                              child: ColoredBox(
                                color: Palette.inner.withValues(
                                  alpha: Palette.inner.a * .6,
                                ),
                              ),
                            ),
                          Positioned.fill(
                            child: RepaintBoundary(
                              child: CustomPaint(
                                painter: _WeekGridPainter(rtl: rtl, col: col),
                              ),
                            ),
                          ),
                          for (var h = _firstHour; h < _lastHour; h++)
                            PositionedDirectional(
                              start: 0,
                              width: _weekEdge - 10,
                              top: (h - _firstHour) * _weekHour,
                              child: FractionalTranslation(
                                translation: const Offset(0, -.5),
                                child: Text(
                                  '${h.toString().padLeft(2, '0')}:00',
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: readLine(context),
                                    color: Palette.muted,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          // A free place: the mouse shows its hour, a tap
                          // opens a new appointment there.
                          if (widget.onCreateAt != null)
                            for (var i = 0; i < 7; i++)
                              PositionedDirectional(
                                start: startOf(i),
                                width: col,
                                top: 0,
                                bottom: 0,
                                child: _FreeSlots(
                                  day: days[i],
                                  hour: _weekHour,
                                  onCreateAt: widget.onCreateAt!,
                                ),
                              ),
                          // Under the appointments: it never strikes a name.
                          if (todayIndex >= 0 &&
                              now.hour >= _firstHour &&
                              now.hour < _lastHour)
                            PositionedDirectional(
                              top: _y(now) - 4,
                              start: startOf(todayIndex) - 5,
                              width: col + 5,
                              height: 10,
                              child: IgnorePointer(
                                child: Stack(
                                  children: [
                                    PositionedDirectional(
                                      start: 5,
                                      end: 0,
                                      top: 4,
                                      height: 1.5,
                                      child: ColoredBox(color: Palette.redFill),
                                    ),
                                    PositionedDirectional(
                                      start: 0,
                                      top: 0,
                                      width: 10,
                                      height: 10,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Palette.redFill,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          for (var i = 0; i < 7; i++) ...[
                            if (ref.watch(prayerOfDayProvider(days[i]))
                                case final p?)
                              PositionedDirectional(
                                start: startOf(i) + 4,
                                width: col - 7,
                                top: _y(p.start),
                                height: _y(p.end) - _y(p.start),
                                child: _PrayerBlock(
                                  start: p.start,
                                  end: p.end,
                                  named: false,
                                ),
                              ),
                            ..._blocks(
                              of(days[i]),
                              startOf(i),
                              col,
                              categories,
                              rtl,
                            ),
                          ],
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
    bool rtl,
  ) {
    final lanes = _DayTimelineState._lanes(items);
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
              height: math.max(shownMinutes * _weekHour / 60 - 3, 24),
              start:
                  start +
                  5 +
                  (moving ? days * col : (col - 1) * lane.$1 / lane.$2),
              width: (moving ? col - 1 : (col - 1) / lane.$2) - 8,
              child: _LiftDrag(
                onStart: editable
                    ? () => setState(() {
                        _dragId = a.id;
                        _drag = Offset.zero;
                      })
                    : null,
                onUpdate: (d) => setState(() => _drag = d),
                onEnd: () {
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
                },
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
                            onTap: () => widget.onOpen(a),
                          ),
                        ),
                      ),
                    ),
                    if (widget.onResize != null &&
                        a.status == AppointmentStatus.scheduled)
                      _ResizeHandle(
                        color: appointmentColor(a, categories[a.categoryId]),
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

/// Moves an appointment on the page. Fingers scroll: a long press lifts it
/// first, then it follows. A mouse takes it at once.
class _LiftDrag extends StatefulWidget {
  const _LiftDrag({
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
    required this.child,
  });

  /// Null: it stays where it is.
  final VoidCallback? onStart;

  /// How far from where it was lifted.
  final ValueChanged<Offset> onUpdate;
  final VoidCallback onEnd;
  final Widget child;

  @override
  State<_LiftDrag> createState() => _LiftDragState();
}

class _LiftDragState extends State<_LiftDrag> {
  static const _mouse = {PointerDeviceKind.mouse, PointerDeviceKind.trackpad};
  Offset _moved = Offset.zero;

  @override
  Widget build(BuildContext context) {
    if (widget.onStart == null) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      supportedDevices: {...PointerDeviceKind.values}..removeAll(_mouse),
      onLongPressStart: (_) {
        HapticFeedback.mediumImpact();
        widget.onStart!();
      },
      onLongPressMoveUpdate: (e) => widget.onUpdate(e.offsetFromOrigin),
      onLongPressEnd: (_) => widget.onEnd(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        supportedDevices: _mouse,
        onPanStart: (_) {
          _moved = Offset.zero;
          widget.onStart!();
        },
        onPanUpdate: (e) => widget.onUpdate(_moved += e.delta),
        onPanEnd: (_) => widget.onEnd(),
        child: widget.child,
      ),
    );
  }
}

/// A grip on a block's lower edge: drag it to change the length by
/// quarter hours. The editor's duration chips do the same without
/// dragging.
class _ResizeHandle extends StatefulWidget {
  const _ResizeHandle({
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
    required this.color,
    this.label,
    this.rise = 0,
  });

  /// How far over the end of its touch area the block really ends.
  final double rise;

  /// The appointment's own.
  final Color color;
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
  double _last = 0;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    bottom: widget.rise - 2,
    height: 14,
    child: ExcludeSemantics(
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeUpDown,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: _LiftDrag(
          onStart: () {
            _last = 0;
            widget.onStart();
          },
          onUpdate: (d) {
            widget.onUpdate(d.dy - _last);
            _last = d.dy;
          },
          onEnd: widget.onEnd,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                width: 26,
                height: 3,
                decoration: BoxDecoration(
                  color: widget.color.withValues(
                    alpha: _hover || widget.label != null ? .8 : .4,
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
    required this.label,
    required this.semantics,
    required this.onTap,
  });
  final DateTime day;
  final bool today;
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
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
        child: Column(
          children: [
            Text(
              label.toUpperCase(),
              maxLines: 1,
              style: TextStyle(
                fontSize: 12,
                height: readLine(context),
                letterSpacing: isArabic(context) ? 0 : .48,
                fontWeight: FontWeight.w600,
                color: Palette.muted,
              ),
            ),
            const SizedBox(height: Space.xs),
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: today ? Palette.redFill : null,
              ),
              child: Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 20,
                  height: 1.2,
                  fontWeight: today ? FontWeight.w600 : FontWeight.w400,
                  color: today ? Palette.onRed : Palette.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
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
    final line = Paint()
      ..color = Palette.line
      ..strokeWidth = 1;
    final half = Paint()
      ..color = Palette.line.withValues(alpha: Palette.line.a * .55)
      ..strokeWidth = 1;
    double x(double fromStart) => rtl ? size.width - fromStart : fromStart;
    void across(double y, Paint paint) => canvas.drawLine(
      Offset(x(_weekEdge), y + .5),
      Offset(x(_weekEdge + col * 7), y + .5),
      paint,
    );
    for (var h = 0; h <= _lastHour - _firstHour; h++) {
      across(h * _weekHour, line);
      if (h < _lastHour - _firstHour) across((h + .5) * _weekHour, half);
    }
    for (var i = 0; i < 7; i++) {
      final dx = x(_weekEdge + col * i + .5);
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), line);
    }
  }

  @override
  bool shouldRepaint(_WeekGridPainter old) => old.rtl != rtl || old.col != col;
}

class _WeekBlock extends StatefulWidget {
  const _WeekBlock({
    required this.appointment,
    required this.category,
    required this.onTap,
  });
  final Appointment appointment;
  final VisitorCategory? category;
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
          opacity: a.status == AppointmentStatus.done ? .68 : 1,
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
                    color.withValues(alpha: _hover ? .22 : .14),
                    Palette.card,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: LayoutBuilder(
                  builder: (context, box) {
                    // The name and its hour, one under the other.
                    final lines =
                        MediaQuery.textScalerOf(context).scale(15) / 15 * 35.1;
                    // A short one: the name alone, its place tells the hour.
                    final tiny = box.maxHeight < math.max(40, lines);
                    // Two lines too tall for its time start at its top.
                    final fits = tiny || box.maxHeight >= lines + 12;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            6,
                            5,
                            0,
                            5,
                          ),
                          child: Container(
                            width: 4,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 6,
                              end: 10,
                            ),
                            child: OverflowBox(
                              minHeight: 0,
                              maxHeight: double.infinity,
                              alignment: fits
                                  ? Alignment.center
                                  : Alignment.topCenter,
                              child: Padding(
                                padding: EdgeInsets.only(top: fits ? 0 : 6),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        if (a.urgent) ...[
                                          const _UrgentMark(),
                                          const SizedBox(width: Space.xs),
                                        ],
                                        Expanded(
                                          child: Seat(
                                            upright: 1.1,
                                            big: .6,
                                            child: NameText(
                                              a.visitorName,
                                              style: TextStyle(
                                                fontSize: 14,
                                                height: 1.3,
                                                fontWeight: FontWeight.w500,
                                                color: Palette.text,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (!tiny)
                                      Text(
                                        hm(context, a.start),
                                        maxLines: 1,
                                        style: TextStyle(
                                          fontSize: 13,
                                          height: 1.3,
                                          fontWeight: FontWeight.w600,
                                          color: Color.lerp(
                                            Palette.text,
                                            color,
                                            .86,
                                          ),
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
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
      ),
    );
  }
}

/// Hijri date, holidays and national days of the agenda's day (protocol
/// module); nothing when it is off.
class _ProtocolLine extends ConsumerWidget {
  const _ProtocolLine({
    required this.day,
    this.date = true,
    this.events = true,
  });
  final DateTime day;

  /// The Hijri date.
  final bool date;

  /// The holidays and ceremonies of the day.
  final bool events;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final special = events && ref.watch(protocolOfDayProvider(day)).isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (date && ref.watch(hijriOfDayProvider(day)) != null)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.m),
            child: HijriLine(day: day),
          ),
        if (special)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: ProtocolEvents(day: day),
          ),
      ],
    );
  }
}

/// The Friday prayer in the day: a quiet hatched band nobody books over.
/// The Friday prayer over the list of the day.
class _PrayerNote extends StatelessWidget {
  const _PrayerNote({required this.start, required this.end});
  final DateTime start;
  final DateTime end;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(Radii.inner),
      color: Color.alphaBlend(
        Palette.muted.withValues(alpha: .1),
        Palette.card,
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 9,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(AppIcons.mosque, size: 18, color: Palette.muted),
        ),
        Expanded(
          child: Text(
            '${AppLocalizations.of(context).fridayPrayer} · '
            '${hmRange(context, start, end)}',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontSize: 14),
          ),
        ),
      ],
    ),
  );
}

class _PrayerBlock extends StatelessWidget {
  const _PrayerBlock({
    required this.start,
    required this.end,
    this.named = true,
  });
  final DateTime start;
  final DateTime end;

  /// False in the week, too narrow for the words.
  final bool named;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      label: '${l.fridayPrayer}, ${hmRange(context, start, end)}',
      excludeSemantics: true,
      child: CustomPaint(
        painter: const _HatchPainter(),
        foregroundPainter: _DashedEdge(Palette.placeholder, 1),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 7,
          children: [
            Icon(AppIcons.mosque, size: 17, color: Palette.muted),
            if (named)
              Flexible(
                child: Text(
                  l.fridayPrayer,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: Palette.muted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A dashed line round a free place or the prayer.
class _DashedEdge extends CustomPainter {
  const _DashedEdge(this.color, this.width);
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final brush = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    final edge = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(width / 2),
          Radius.circular(10 - width / 2),
        ),
      );
    for (final line in edge.computeMetrics()) {
      final step = line.length / (line.length / 5).round();
      for (var at = 0.0; at < line.length; at += step) {
        canvas.drawPath(line.extractPath(at, at + step * .6), brush);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedEdge old) =>
      old.color != color || old.width != width;
}

/// The free half hours of a day: the mouse shows « + 10:30 », a tap opens a
/// new appointment there.
class _FreeSlots extends StatefulWidget {
  const _FreeSlots({
    required this.day,
    required this.hour,
    required this.onCreateAt,
  });
  final DateTime day;

  /// How tall an hour is.
  final double hour;
  final ValueChanged<DateTime> onCreateAt;

  @override
  State<_FreeSlots> createState() => _FreeSlotsState();
}

class _FreeSlotsState extends State<_FreeSlots> {
  /// The half hour under the mouse, counted from the first hour.
  int? _hover;

  int _at(double dy) =>
      (dy / widget.hour * 2).floor().clamp(0, (_lastHour - _firstHour) * 2 - 1);

  DateTime _time(int slot) => DateTime(
    widget.day.year,
    widget.day.month,
    widget.day.day,
    _firstHour + slot ~/ 2,
    slot.isOdd ? 30 : 0,
  );

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onHover: (e) {
            final slot = _at(e.localPosition.dy);
            if (slot != _hover) setState(() => _hover = slot);
          },
          onExit: (_) => setState(() => _hover = null),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            // « Nouveau rendez-vous » is the named way; this is the shortcut.
            excludeFromSemantics: true,
            onTapUp: (e) => widget.onCreateAt(_time(_at(e.localPosition.dy))),
          ),
        ),
      ),
      if (_hover case final slot?)
        PositionedDirectional(
          start: 5,
          end: 4,
          top: slot * widget.hour / 2 + 1,
          height: widget.hour / 2 - 2,
          child: IgnorePointer(
            child: CustomPaint(
              foregroundPainter: _DashedEdge(Palette.placeholder, 1.5),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Palette.card,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    '+ ${hm(context, _time(slot))}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Palette.muted,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class _HatchPainter extends CustomPainter {
  const _HatchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)),
    );
    final paint = Paint()
      ..color = Palette.inner
      ..strokeWidth = 2;
    // Every nine points across the lines.
    const step = 9 * math.sqrt2;
    for (var x = -size.height; x < size.width; x += step) {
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
  const _CategoryFilter({required this.hidden, required this.onChanged});

  final Set<String> hidden;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final categories =
        ref.watch(visitorCategoriesProvider).value ?? const <VisitorCategory>[];
    return AppMenu(
      items: [
        for (final c in categories)
          AppMenuItem(
            label: categoryName(context, c),
            dot: categoryColor(c),
            checked: !hidden.contains(c.id),
            closes: false,
            onTap: () {
              final next = {...hidden};
              if (!next.remove(c.id)) next.add(c.id);
              onChanged(next);
            },
          ),
        if (hidden.isNotEmpty)
          AppMenuItem(
            label: l.agendaFilterAll,
            icon: AppIcons.eye,
            gapAbove: true,
            onTap: () => onChanged(const {}),
          ),
      ],
      builder: (context, toggle) => RoundIconButton(
        icon: AppIcons.funnelSimple,
        tooltip: l.agendaFilter,
        badge: hidden.length,
        onPressed: toggle,
      ),
    );
  }
}

/// Apple's floating « Aujourd'hui »: on phones, the way back to today
/// stands over the page as soon as another day is open.
class _TodayOver extends ConsumerWidget {
  const _TodayOver({required this.label, required this.child, this.onTap});
  final String label;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // « Parler » has the corner until it is moved: then beside it.
    final spoken =
        ref.watch(spokenButtonProvider) &&
        ref.watch(spokenSpotProvider) == null;
    // Beside the menu it floats at the far corner, elsewhere over the tabs.
    final beside = MediaQuery.sizeOf(context).width >= 1024;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: child),
        if (onTap != null)
          PositionedDirectional(
            start: beside ? null : (isPhoneWidth(context) ? 0 : -16),
            end: beside ? (spoken ? 64 : -8) : null,
            bottom: beside ? (spoken ? 36 : 26) : pageEndPadding(context) - 36,
            child: Semantics(
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Container(
                  height: 44,
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 19),
                  alignment: Alignment.center,
                  decoration: floatDecoration(),
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontSize: 15, color: Palette.gold),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The month on a phone's side: rows tall enough to read, opened at the
/// chosen week, scrolling under the slim tab bar.
class _LowMonth extends StatefulWidget {
  const _LowMonth({super.key, required this.week, required this.child});
  final int week;
  final Widget child;

  @override
  State<_LowMonth> createState() => _LowMonthState();
}

class _LowMonthState extends State<_LowMonth> {
  static const _row = 72.0;
  late final _scroll = ScrollController(
    initialScrollOffset: math.max(0, widget.week) * _row,
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: _scroll,
    padding: EdgeInsets.only(bottom: pageEndPadding(context)),
    child: widget.child,
  );
}
