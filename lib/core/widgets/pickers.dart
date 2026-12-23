import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../features/reception/reception_ui.dart' show dayAndTime;
import '../../l10n/app_localizations.dart';
import '../theme/app_icons.dart';
import '../theme/tokens.dart';
import 'app_shell.dart' show FormDialog, latinDigits;
import 'boxes.dart';
import 'modal.dart';
import 'ui.dart';

/// Picks a day and a time in one sheet: the month, then Apple's time
/// wheels. Returns null when cancelled.
Future<DateTime?> pickDateTime(
  BuildContext context, {
  required DateTime initial,
  DateTime? first,
  String? title,
}) => showAppDialog<DateTime>(
  context: context,
  builder: (_) => _WhenSheet(initial: initial, first: first, title: title),
);

/// Picks the day something is due, which ends at 17:00. Returns null when
/// cancelled.
Future<DateTime?> pickDueDay(
  BuildContext context, {
  required DateTime initial,
  required DateTime first,
  required String title,
}) async {
  final d = await showAppDialog<DateTime>(
    context: context,
    builder: (_) =>
        _WhenSheet(initial: initial, first: first, title: title, dayOnly: true),
  );
  return d == null ? null : DateTime(d.year, d.month, d.day, 17);
}

/// « Mercredi 23 décembre 2026 ».
String fullDay(BuildContext context, DateTime d) {
  final locale = Localizations.localeOf(context).languageCode;
  final s = latinDigits(DateFormat.yMMMMEEEEd(locale).format(d));
  return s[0].toUpperCase() + s.substring(1);
}

/// Picks an hour and a minute. Returns null when cancelled.
Future<TimeOfDay?> pickTime(
  BuildContext context, {
  required TimeOfDay initial,
  required String title,
}) => showAppDialog<TimeOfDay>(
  context: context,
  builder: (_) => _TimeSheet(initial: initial, title: title),
);

class _WhenSheet extends StatefulWidget {
  const _WhenSheet({
    required this.initial,
    this.first,
    this.title,
    this.dayOnly = false,
  });
  final DateTime initial;
  final DateTime? first;
  final String? title;

  /// No wheels: only the day counts.
  final bool dayOnly;

  @override
  State<_WhenSheet> createState() => _WhenSheetState();
}

class _WhenSheetState extends State<_WhenSheet> {
  late DateTime _day = DateUtils.dateOnly(widget.initial);
  late TimeOfDay _time = TimeOfDay.fromDateTime(widget.initial);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    var first = DateUtils.dateOnly(
      widget.first ?? DateTime(widget.initial.year - 1),
    );
    if (first.isAfter(_day)) first = _day;
    return FormDialog(
      title: widget.title ?? l.meetingWhen,
      icon: AppIcons.calendarBlank,
      maxWidth: 420,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.choose,
          onPressed: () => Navigator.of(context).pop(
            DateTime(_day.year, _day.month, _day.day, _time.hour, _time.minute),
          ),
        ),
      ],
      child: Column(
        children: [
          MonthPick(
            value: _day,
            first: first,
            last: DateTime(widget.initial.year + 2),
            onChanged: (d) => setState(() => _day = d),
          ),
          if (!widget.dayOnly) ...[
            const SizedBox(height: Space.sm),
            TimeWheels(value: _time, onChanged: (t) => _time = t),
          ],
        ],
      ),
    );
  }
}

/// A month to pick a day from: its name, two arrows, then the days.
class MonthPick extends StatefulWidget {
  const MonthPick({
    super.key,
    required this.value,
    required this.first,
    required this.last,
    required this.onChanged,
  });
  final DateTime value;
  final DateTime first;
  final DateTime last;
  final ValueChanged<DateTime> onChanged;

  @override
  State<MonthPick> createState() => _MonthPickState();
}

class _MonthPickState extends State<MonthPick> {
  late DateTime _month = DateTime(widget.value.year, widget.value.month);

  void _turn(int by) {
    HapticFeedback.selectionClick();
    setState(() => _month = DateTime(_month.year, _month.month + by));
  }

  @override
  Widget build(BuildContext context) {
    final loc = MaterialLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final name = latinDigits(DateFormat.yMMMM(locale).format(_month));
    final today = DateUtils.dateOnly(DateTime.now());
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    // Weeks start on Monday, as on the calendar's pages.
    final lead = _month.weekday - 1;
    final monday = DateTime(2024);

    Widget arrow(IconData icon, String label, int by, bool on) => IconButton(
      tooltip: label,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      padding: EdgeInsets.zero,
      onPressed: on ? () => _turn(by) : null,
      icon: Icon(
        icon,
        size: 18,
        color: on ? Palette.text : Palette.text.withValues(alpha: .35),
      ),
    );

    Widget day(int n) {
      if (n < 1 || n > days) return const SizedBox.shrink();
      final d = DateTime(_month.year, _month.month, n);
      final on = DateUtils.isSameDay(d, widget.value);
      final off = d.isBefore(widget.first) || d.isAfter(widget.last);
      final now = DateUtils.isSameDay(d, today);
      return Semantics(
        button: !off,
        selected: on,
        label: loc.formatFullDate(d),
        excludeSemantics: true,
        child: InkResponse(
          radius: 24,
          onTap: off
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  widget.onChanged(d);
                },
          child: SizedBox(
            height: 44,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: on ? Palette.ink : Colors.transparent,
                ),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: Text(
                    '$n',
                    style: TextStyle(
                      fontSize: 17,
                      height: 1.1,
                      fontWeight: on || now ? FontWeight.w700 : FontWeight.w400,
                      color: on
                          ? Palette.onInk
                          : off
                          ? Palette.placeholder.withValues(alpha: .6)
                          : now
                          ? Palette.alert
                          : Palette.text,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: cardDecoration(context),
      padding: const EdgeInsets.fromLTRB(13, 9, 13, 13),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            Bleed(
              vertical: 2,
              child: Row(
                children: [
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        name[0].toUpperCase() + name.substring(1),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  arrow(
                    rtl ? AppIcons.caretRight : AppIcons.caretLeft,
                    loc.previousMonthTooltip,
                    -1,
                    _month.isAfter(
                      DateTime(widget.first.year, widget.first.month),
                    ),
                  ),
                  arrow(
                    rtl ? AppIcons.caretLeft : AppIcons.caretRight,
                    loc.nextMonthTooltip,
                    1,
                    DateTime(
                      _month.year,
                      _month.month + 1,
                    ).isBefore(widget.last),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(0, 4, 0, 6),
                      child: ExcludeSemantics(
                        child: Text(
                          DateFormat(
                            'ccccc',
                            locale,
                          ).format(monday.add(Duration(days: i))).toUpperCase(),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Palette.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            for (var w = 0; w * 7 < lead + days; w++)
              Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(child: day(w * 7 + i - lead + 1)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _TimeSheet extends StatefulWidget {
  const _TimeSheet({required this.initial, required this.title});
  final TimeOfDay initial;
  final String title;

  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  late TimeOfDay _time = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FormDialog(
      title: widget.title,
      icon: AppIcons.clock,
      maxWidth: 360,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.choose,
          onPressed: () => Navigator.of(context).pop(_time),
        ),
      ],
      child: TimeWheels(value: _time, onChanged: (t) => _time = t),
    );
  }
}

/// Hours and minutes on two wheels, in a box. Minutes go by five; a time
/// that is not a multiple keeps its own line.
class TimeWheels extends StatefulWidget {
  const TimeWheels({super.key, required this.value, required this.onChanged});
  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onChanged;

  @override
  State<TimeWheels> createState() => _TimeWheelsState();
}

class _TimeWheelsState extends State<TimeWheels> {
  late int _h = widget.value.hour;
  late int _m = widget.value.minute;
  late final List<int> _minutes = [
    for (var i = 0; i < 60; i++)
      if (i % 5 == 0 || i == widget.value.minute) i,
  ];

  void _set({int? h, int? m}) {
    setState(() {
      _h = h ?? _h;
      _m = m ?? _m;
    });
    widget.onChanged(TimeOfDay(hour: _h, minute: _m));
  }

  @override
  Widget build(BuildContext context) {
    final loc = MaterialLocalizations.of(context);
    return Container(
      height: 156,
      decoration: cardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 40,
            margin: const EdgeInsets.symmetric(horizontal: Space.sm),
            decoration: BoxDecoration(
              color: Palette.inner,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          // A time always reads hours then minutes, in Arabic too.
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _Wheel(
                  label: loc.timePickerHourLabel,
                  values: [for (var i = 0; i < 24; i++) i],
                  value: _h,
                  onChanged: (v) => _set(h: v),
                ),
                Text(
                  ':',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                    color: Palette.text,
                  ),
                ),
                _Wheel(
                  label: loc.timePickerMinuteLabel,
                  values: _minutes,
                  value: _m,
                  onChanged: (v) => _set(m: v),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Wheel extends StatefulWidget {
  const _Wheel({
    required this.label,
    required this.values,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final List<int> values;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> {
  // Starts far from both ends, so the loop turns either way.
  late int _at =
      widget.values.length * 20 + widget.values.indexOf(widget.value);
  late final _scroll = FixedExtentScrollController(initialItem: _at);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  String _name(int offset) =>
      '${widget.values[(_at + offset) % widget.values.length]}'.padLeft(2, '0');

  void _step(int by) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpToItem(_at + by);
      return;
    }
    _scroll.animateToItem(
      _at + by,
      duration: const Duration(milliseconds: 180),
      curve: Motion.out,
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    value: _name(0),
    increasedValue: _name(1),
    decreasedValue: _name(-1),
    onIncrease: () => _step(1),
    onDecrease: () => _step(-1),
    child: ExcludeSemantics(
      child: Focus(
        onKeyEvent: (_, e) {
          if (e is KeyUpEvent) return KeyEventResult.ignored;
          final by = switch (e.logicalKey) {
            LogicalKeyboardKey.arrowUp => -1,
            LogicalKeyboardKey.arrowDown => 1,
            _ => 0,
          };
          if (by == 0) return KeyEventResult.ignored;
          _step(by);
          return KeyEventResult.handled;
        },
        child: Builder(
          builder: (context) => Container(
            width: 96,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.field),
              border: Border.all(
                width: 2,
                color: Focus.of(context).hasFocus
                    ? Palette.accent
                    : Colors.transparent,
              ),
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // A tap above or below the band turns the wheel one step.
              onTapUp: (d) {
                Focus.of(context).requestFocus();
                final dy = d.localPosition.dy - 76;
                if (dy.abs() > 20) _step((dy / 40).round());
              },
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  scrollbars: false,
                  dragDevices: PointerDeviceKind.values.toSet(),
                ),
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black,
                      Colors.black,
                      Colors.transparent,
                    ],
                    stops: [0, .34, .66, 1],
                  ).createShader(r),
                  child: ListWheelScrollView.useDelegate(
                    controller: _scroll,
                    itemExtent: 40,
                    diameterRatio: 4,
                    physics: const FixedExtentScrollPhysics(),
                    onSelectedItemChanged: (i) {
                      HapticFeedback.selectionClick();
                      setState(() => _at = i);
                      widget.onChanged(widget.values[i % widget.values.length]);
                    },
                    childDelegate: ListWheelChildLoopingListDelegate(
                      children: [
                        for (final v in widget.values)
                          Center(
                            child: Text(
                              '$v'.padLeft(2, '0'),
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: v == widget.value
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: v == widget.value
                                    ? Palette.text
                                    : Palette.muted,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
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
        ),
      ),
    ),
  );
}

/// A date and time as a field of a form; a tap opens [pickDateTime].
class DateTimeField extends StatelessWidget {
  const DateTimeField({
    super.key,
    required this.value,
    required this.onTap,
    this.label,
    this.onClear,
    this.dayOnly = false,
    this.words,
    this.error = false,
  });

  /// In place of the date: an hour alone.
  final String? words;
  final bool error;
  final DateTime? value;
  final VoidCallback onTap;
  final String? label;
  final VoidCallback? onClear;

  /// Shows « Mercredi 23 décembre 2026 », without an hour.
  final bool dayOnly;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = value;
    // Apple's Calendar: the name at the start, the date in a grey pill.
    return Container(
      decoration: error
          ? cardDecoration(context)
                .copyWith(border: Border.all(color: Palette.alert))
          : cardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsetsDirectional.only(
                start: 17,
                end: Space.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label ?? l.meetingWhen,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  if (words case final w?)
                    ValuePill(w)
                  else if (v == null)
                    ValuePill(l.choose, color: Palette.gold)
                  else
                    ValuePill(
                      dayOnly ? fullDay(context, v) : dayAndTime(context, v),
                    ),
                  if (v != null && onClear != null)
                    IconButton(
                      tooltip: l.clearDate,
                      onPressed: onClear,
                      icon: Icon(
                        AppIconsFill.xCircle,
                        size: 20,
                        color: Palette.muted,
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
