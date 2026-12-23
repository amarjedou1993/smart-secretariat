import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/reception.dart';
import '../../core/theme/tokens.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../../core/widgets/app_shell.dart' show pageEndPadding;
import '../../core/widgets/modal.dart' show isLowScreen;
import '../../core/widgets/ui.dart'
    show
        BoxTone,
        PageListView,
        cardDecoration,
        headLine,
        isolate,
        readLine,
        smallLine;
import '../../core/widgets/urgency.dart' show appointmentColor;
import '../reception/reception_ui.dart';

/// Monday on or before the first of [month]: where the month grid starts.
DateTime monthGridStart(DateTime month) {
  final first = DateTime(month.year, month.month);
  return DateTime(first.year, first.month, 2 - first.weekday);
}

/// The weeks a month needs: four, five or six.
int monthWeeks(DateTime month) =>
    ((DateTime(month.year, month.month + 1, 0).day +
                DateTime(month.year, month.month).weekday -
                1) /
            7)
        .ceil();

/// The month at a glance, like Apple Calendar: its weeks, up to three
/// appointments per day as soft chips (short bars on phones), « + n » for
/// the rest. A tap opens that day.
class MonthGrid extends ConsumerWidget {
  const MonthGrid({
    super.key,
    required this.month,
    required this.today,
    required this.selected,
    required this.items,
    required this.onOpenDay,
    this.onOpen,
  });

  /// A tap on an appointment written in its day.
  final ValueChanged<Appointment>? onOpen;
  final DateTime month;
  final DateTime today;
  final DateTime selected;
  final List<Appointment> items;
  final ValueChanged<DateTime> onOpenDay;

  static DateTime _dateOf(DateTime t) => DateTime(t.year, t.month, t.day);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context).languageCode;
    final categories = ref.watch(visitorCategoryMapProvider);
    final start = monthGridStart(month);
    final byDay = <DateTime, List<Appointment>>{};
    for (final a in items) {
      if (a.status == AppointmentStatus.cancelled) continue;
      byDay.putIfAbsent(_dateOf(a.start), () => []).add(a);
    }
    for (final l in byDay.values) {
      l.sort((a, b) => a.start.compareTo(b.start));
    }
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: cardDecoration(context),
      child: LayoutBuilder(
        builder: (context, box) {
          final compact = box.maxWidth < 600;
          final weeks = monthWeeks(month);
          DateTime at(int i) =>
              DateTime(start.year, start.month, start.day + i);
          return Column(
            children: [
              // Weekday initials.
              Padding(
                padding: compact
                    ? const EdgeInsets.fromLTRB(1, 14, 1, 6)
                    : const EdgeInsets.symmetric(vertical: Space.sm),
                child: Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Text(
                          DateFormat(
                            compact ? 'ccccc' : 'E',
                            locale,
                          ).format(at(i)).toUpperCase(),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: compact ? 12 : 11,
                            height: compact
                                ? readLine(context)
                                : headLine(context, 1.4),
                            fontWeight: compact
                                ? FontWeight.w600
                                : FontWeight.w700,
                            letterSpacing: compact || locale == 'ar' ? 0 : 1.1,
                            color: Palette.muted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              for (var w = 0; w < weeks; w++)
                _week(context, [
                  for (var d = 0; d < 7; d++)
                    Expanded(
                      child: _DayCell(
                        day: at(w * 7 + d),
                        inMonth: at(w * 7 + d).month == month.month,
                        isToday: at(w * 7 + d) == today,
                        isSelected: at(w * 7 + d) == selected,
                        items: byDay[at(w * 7 + d)] ?? const [],
                        categories: categories,
                        compact: compact,
                        lastColumn: d == 6,
                        lastRow: w == weeks - 1,
                        onTap: () => onOpenDay(at(w * 7 + d)),
                        onOpen: onOpen,
                      ),
                    ),
                ]),
            ],
          );
        },
      ),
    );
  }

  /// A phone's weeks all have one height; elsewhere a full day makes its
  /// week taller.
  static Widget _week(BuildContext context, List<Widget> days) {
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: days,
    );
    if (MediaQuery.sizeOf(context).width < 600) {
      return SizedBox(height: 56, child: row);
    }
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: isLowScreen(context) ? 72 : 104),
      child: IntrinsicHeight(child: row),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.inMonth,
    required this.isToday,
    required this.isSelected,
    required this.items,
    required this.categories,
    required this.compact,
    required this.lastColumn,
    required this.lastRow,
    required this.onTap,
    this.onOpen,
  });

  final ValueChanged<Appointment>? onOpen;
  final DateTime day;
  final bool inMonth;
  final bool isToday;
  final bool isSelected;
  final List<Appointment> items;
  final Map<String, VisitorCategory> categories;
  final bool compact;
  final bool lastColumn;
  final bool lastRow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${DateFormat.MMMMEEEEd(locale).format(day)}, '
          '${l.appointmentsCount(items.length)}',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              // Phones: only a hairline between the weeks, as in Apple's
              // Calendar.
              border: compact
                  ? Border(
                      bottom: lastRow
                          ? BorderSide.none
                          : BorderSide(color: Palette.line),
                    )
                  : BorderDirectional(
                      top: BorderSide(color: Palette.line),
                      end: lastColumn
                          ? BorderSide.none
                          : BorderSide(color: Palette.line),
                    ),
            ),
            padding: compact
                ? const EdgeInsets.only(top: 6)
                : const EdgeInsets.fromLTRB(6, 6, 6, 6),
            child: Column(
              crossAxisAlignment: compact
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  width: compact ? 34 : 30,
                  height: compact ? 34 : 30,
                  alignment: Alignment.center,
                  // The chosen day in a disc; today in Apple's red.
                  decoration: isToday && (isSelected || !compact)
                      ? BoxDecoration(
                          shape: BoxShape.circle,
                          color: Palette.redFill,
                        )
                      : isSelected && compact
                      ? BoxDecoration(
                          shape: BoxShape.circle,
                          color: Palette.ink,
                        )
                      : null,
                  child: Text(
                    '${day.day}',
                    style: TextStyle(
                      fontSize: compact ? 17 : 15,
                      fontWeight: !compact
                          ? FontWeight.w500
                          : isToday || isSelected
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: (isToday && !compact) || (isSelected && compact)
                          ? (isToday ? Palette.onRed : Palette.onInk)
                          : isToday
                          ? BoxTone.agenda.ink
                          : (inMonth ? Palette.text : Palette.placeholder),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (compact && items.isNotEmpty) ...[
                  const Padding(padding: EdgeInsets.only(top: 3)),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final a in items.take(_shown))
                        Container(
                          width: 10,
                          height: 5,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(9),
                            color: appointmentColor(
                              a,
                              categories[a.categoryId],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (!compact) ...[
                  for (final a in items.take(_shown))
                    _Chip(
                      appointment: a,
                      color: appointmentColor(a, categories[a.categoryId]),
                      onTap: onOpen == null ? null : () => onOpen!(a),
                    ),
                  if (items.length > _shown)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '+ ${items.length - _shown}',
                        style: TextStyle(
                          fontSize: 13,
                          height: smallLine(context),
                          color: Palette.muted,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// How many appointments a day names before « + n ».
const _shown = 3;

class _Chip extends StatelessWidget {
  const _Chip({required this.appointment, required this.color, this.onTap});
  final Appointment appointment;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // A phone on its side has no room for the words.
    if (isLowScreen(context)) {
      return Container(
        height: 5,
        margin: const EdgeInsets.only(top: 3),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(9),
        ),
      );
    }
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(top: 3),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: Color.alphaBlend(color.withValues(alpha: .11), Palette.card),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          spacing: 5,
          children: [
            Text(
              hm(context, appointment.start),
              style: TextStyle(
                fontSize: 13,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Expanded(
              child: Text(
                isolate(appointment.visitorName),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.3,
                  color: Palette.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The year: twelve small months, the current one in red. A tap opens the
/// month.
class YearGrid extends StatelessWidget {
  const YearGrid({
    super.key,
    required this.year,
    required this.today,
    required this.onOpenMonth,
  });
  final int year;
  final DateTime today;
  final ValueChanged<DateTime> onOpenMonth;

  @override
  Widget build(BuildContext context) => Builder(
    builder: (context) {
      final width = MediaQuery.sizeOf(context).width;
      final cols = width >= 1200 ? 4 : (width >= 560 ? 3 : 2);
      return PageListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          for (var r = 0; r < 12; r += cols) ...[
            if (r > 0) const SizedBox(height: Space.sm),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var c = 0; c < cols; c++) ...[
                    if (c > 0) const SizedBox(width: Space.sm),
                    Expanded(
                      child: _SmallMonth(
                        month: DateTime(year, r + c + 1),
                        today: today,
                        onTap: () => onOpenMonth(DateTime(year, r + c + 1)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}

class _SmallMonth extends StatelessWidget {
  const _SmallMonth({
    required this.month,
    required this.today,
    required this.onTap,
  });
  final DateTime month;
  final DateTime today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final name = DateFormat.MMMM(locale).format(month);
    final current = month.year == today.year && month.month == today.month;
    final start = monthGridStart(month);
    final red = BoxTone.agenda.ink;
    return Semantics(
      button: true,
      label: DateFormat.yMMMM(locale).format(month),
      excludeSemantics: true,
      child: Container(
        decoration: cardDecoration(context),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 4,
                      bottom: 8,
                    ),
                    child: Text(
                      name[0].toUpperCase() + name.substring(1),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 17,
                        height: readLine(context),
                        fontWeight: FontWeight.w700,
                        color: current ? red : Palette.text,
                      ),
                    ),
                  ),
                  for (var w = 0; w < monthWeeks(month); w++)
                    Row(
                      children: [
                        for (var d = 0; d < 7; d++)
                          Expanded(
                            child: _day(
                              DateTime(
                                start.year,
                                start.month,
                                start.day + w * 7 + d,
                              ),
                              red,
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _day(DateTime d, Color red) {
    final here = d.month == month.month;
    final isToday = here && DateUtils.isSameDay(d, today);
    return Container(
      height: 20,
      alignment: Alignment.center,
      decoration: isToday
          ? BoxDecoration(shape: BoxShape.circle, color: Palette.redFill)
          : null,
      child: here
          ? Text(
              '${d.day}',
              maxLines: 1,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 11,
                height: 1,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                color: isToday
                    ? Palette.onRed
                    : d.weekday >= DateTime.saturday
                    ? Palette.muted
                    : Palette.text,
              ),
            )
          : null,
    );
  }
}
