import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/reception.dart';
import '../../core/theme/tokens.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../../core/widgets/ui.dart' show BoxTone, cardDecoration, isolate;
import '../../core/widgets/urgency.dart' show appointmentColor;
import '../reception/reception_ui.dart';

/// Monday on or before the first of [month]: where the month grid starts.
DateTime monthGridStart(DateTime month) {
  final first = DateTime(month.year, month.month);
  return first.subtract(Duration(days: first.weekday - 1));
}

/// The month at a glance, like Apple Calendar: six rows of seven days, a
/// few appointments per day as soft chips (dots on phones), « + n » for the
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
                height: weeks * 52,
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
              // Phones: Apple's bare grid, no lines.
              border: BorderDirectional(
                end: lastColumn || compact
                    ? BorderSide.none
                    : BorderSide(color: Palette.line),
                bottom: lastRow || compact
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
                              color: BoxTone.agenda.ink,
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
                              ? Palette.onInk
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
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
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
