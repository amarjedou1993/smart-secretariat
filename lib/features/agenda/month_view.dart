import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/reception.dart';
import '../../core/theme/tokens.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../../core/widgets/app_shell.dart' show pageEndPadding;
import '../../core/widgets/ui.dart'
    show BoxTone, PageListView, cardDecoration, isolate;
import '../../core/widgets/urgency.dart' show appointmentColor;
import '../reception/reception_ui.dart';

/// Monday on or before the first of [month]: where the month grid starts.
DateTime monthGridStart(DateTime month) {
  final first = DateTime(month.year, month.month);
  return first.subtract(Duration(days: first.weekday - 1));
}

/// The month at a glance, like Apple Calendar: six rows of seven days, a
/// few appointments per day as soft chips (short bars on phones), « + n » for the
/// rest. A tap opens that day.
class MonthGrid extends ConsumerWidget {
  const MonthGrid({
    super.key,
    required this.month,
    required this.today,
    required this.selected,
    required this.items,
    required this.onOpenDay,
  });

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
          // Phones: only the weeks this month needs, in a page that scrolls.
          final weeks = !compact
              ? 6
              : ((DateTime(month.year, month.month + 1, 0).day +
                            DateTime(month.year, month.month).weekday -
                            1) /
                        7)
                    .ceil();
          return Column(
            children: [
              // Weekday initials.
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.s),
                child: Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Text(
                          DateFormat(
                            compact ? 'ccccc' : 'E',
                            locale,
                          ).format(start.add(Duration(days: i))).toUpperCase(),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .8,
                            color: Palette.muted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (!compact) Divider(height: 1, color: Palette.line),
              _MonthRows(
                compact: compact,
                height: weeks * 56,
                child: Column(
                  children: [
                    for (var w = 0; w < weeks; w++)
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var d = 0; d < 7; d++)
                              Expanded(
                                child: _DayCell(
                                  day: start.add(Duration(days: w * 7 + d)),
                                  inMonth:
                                      start
                                          .add(Duration(days: w * 7 + d))
                                          .month ==
                                      month.month,
                                  isToday:
                                      start.add(Duration(days: w * 7 + d)) ==
                                      today,
                                  isSelected:
                                      start.add(Duration(days: w * 7 + d)) ==
                                      selected,
                                  items:
                                      byDay[start.add(
                                        Duration(days: w * 7 + d),
                                      )] ??
                                      const [],
                                  categories: categories,
                                  compact: compact,
                                  lastColumn: d == 6,
                                  lastRow: w == weeks - 1,
                                  onTap: () => onOpenDay(
                                    start.add(Duration(days: w * 7 + d)),
                                  ),
                                ),
                              ),
                          ],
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
}

/// The weeks fill the window on wide screens and have their own height on
/// phones, where the chosen day follows below.
class _MonthRows extends StatelessWidget {
  const _MonthRows({
    required this.compact,
    required this.height,
    required this.child,
  });
  final bool compact;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) => compact
      ? SizedBox(height: height + Space.s, child: child)
      : Expanded(child: child);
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
  });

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
        color: isSelected && !compact ? Palette.inner : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              // Phones: only a hairline between the weeks, as in Apple's
              // Calendar.
              border: BorderDirectional(
                end: lastColumn || compact
                    ? BorderSide.none
                    : BorderSide(color: Palette.line),
                bottom: lastRow
                    ? BorderSide.none
                    : BorderSide(color: Palette.line),
              ),
            ),
            padding: EdgeInsets.all(compact ? 4 : Space.s),
            child: LayoutBuilder(
              builder: (context, box) {
                // How many chips fit under the day number.
                final room = ((box.maxHeight - 30) / 22).floor();
                // With a « + n » line, that line takes its own room.
                final withMore = ((box.maxHeight - 30 - 16) / 22).floor();
                final shown = compact
                    ? 0
                    : (items.length > room ? withMore : items.length).clamp(
                        0,
                        items.length,
                      );
                return Column(
                  crossAxisAlignment: compact
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: compact ? 34 : 28,
                      height: compact ? 34 : 28,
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
                          fontSize: compact ? 16 : 13,
                          fontWeight: isToday || isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color:
                              (isToday && !compact) || (isSelected && compact)
                              ? (isToday ? Palette.onRed : Palette.onInk)
                              : isToday
                              ? BoxTone.agenda.ink
                              : (inMonth ? Palette.text : Palette.placeholder),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    if (compact && items.isNotEmpty) ...[
                      const Padding(padding: EdgeInsets.only(top: 2)),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final a in items.take(3))
                            Container(
                              width: 10,
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(3),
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
                      const SizedBox(height: Space.xs),
                      for (final a in items.take(shown))
                        _Chip(
                          appointment: a,
                          color: appointmentColor(a, categories[a.categoryId]),
                        ),
                      if (items.length > shown && shown >= 0)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 6),
                          child: Text(
                            '+ ${items.length - shown}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Palette.muted,
                            ),
                          ),
                        ),
                    ],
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

class _Chip extends StatelessWidget {
  const _Chip({required this.appointment, required this.color});
  final Appointment appointment;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    height: 20,
    margin: const EdgeInsets.only(bottom: 2),
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(
      color: Palette.soft(color),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Row(
      children: [
        Text(
          hm(context, appointment.start),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Palette.text,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            isolate(appointment.visitorName),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: Palette.text),
          ),
        ),
      ],
    ),
  );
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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final cols = box.maxWidth >= 1000
          ? 4
          : box.maxWidth >= 480
          ? 3
          : 2;
      return PageListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          for (var r = 0; r < 12; r += cols) ...[
            if (r > 0) const SizedBox(height: Space.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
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
              padding: const EdgeInsets.all(Space.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name[0].toUpperCase() + name.substring(1),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: current ? red : Palette.text,
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  for (var w = 0; w < 6; w++)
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
