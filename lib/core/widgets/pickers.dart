import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/reception/reception_ui.dart' show dayAndTime;
import '../../l10n/app_localizations.dart';
import '../theme/phosphor.dart';
import '../theme/tokens.dart';
import 'app_shell.dart' show FormDialog;
import 'boxes.dart';
import 'modal.dart';
import 'ui.dart';

/// Picks a day and a time in one sheet: the month, then Apple's time
/// wheels. Returns null when cancelled.
Future<DateTime?> pickDateTime(
  BuildContext context, {
  required DateTime initial,
  DateTime? first,
}) => showAppDialog<DateTime>(
  context: context,
  builder: (_) => _WhenSheet(initial: initial, first: first),
);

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
  const _WhenSheet({required this.initial, this.first});
  final DateTime initial;
  final DateTime? first;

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
      title: l.meetingWhen,
      icon: PhosphorIconsBold.calendarBlank,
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
          Container(
            decoration: cardDecoration(context),
            padding: const EdgeInsets.only(bottom: Space.s),
            child: CalendarDatePicker(
              initialDate: _day,
              firstDate: first,
              lastDate: DateTime(widget.initial.year + 2),
              onDateChanged: (d) {
                HapticFeedback.selectionClick();
                setState(() => _day = d);
              },
            ),
          ),
          const SizedBox(height: Space.sm),
          TimeWheels(value: _time, onChanged: (t) => _time = t),
        ],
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
      icon: PhosphorIconsBold.clock,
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
              color: Palette.fill,
              borderRadius: BorderRadius.circular(10),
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
      curve: Curves.easeOutCubic,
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
                child: ListWheelScrollView.useDelegate(
                  controller: _scroll,
                  itemExtent: 40,
                  diameterRatio: 1.4,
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
  });
  final DateTime? value;
  final VoidCallback onTap;
  final String? label;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = value;
    // Apple's Calendar: the name at the start, the date in a grey pill.
    return Container(
      decoration: cardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsetsDirectional.only(
                start: Space.m,
                end: Space.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label ?? '${l.dateLabel} · ${l.timeLabel}',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  if (v == null)
                    Icon(
                      PhosphorIconsBold.calendarBlank,
                      size: 20,
                      color: Palette.gold,
                    )
                  else
                    ValuePill(dayAndTime(context, v)),
                  if (v == null) const SizedBox(width: Space.xs),
                  if (v != null && onClear != null)
                    IconButton(
                      tooltip: l.clearDate,
                      onPressed: onClear,
                      icon: Icon(
                        PhosphorIconsFill.xCircle,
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
