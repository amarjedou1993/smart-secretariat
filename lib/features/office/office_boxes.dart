import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart' show modulesOffProvider;
import '../../app/office_board.dart';
import '../../app/protocol.dart';
import '../../app/reception.dart';
import '../../app/speeches.dart';
import '../../app/staff.dart';
import '../../core/widgets/app_shell.dart' show latinDigits;
import '../../core/office_text.dart' show instructionName;
import '../../core/photo.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ui.dart';
import '../../core/widgets/urgency.dart' show appointmentColor;
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../agenda/month_view.dart' show monthGridStart;
import '../home/principal_home.dart';
import '../reception/reception_ui.dart';
import '../reception/visitors_screen.dart' show showVisitSheet;
import '../speeches/speeches_ui.dart' show showEventSheet;
import '../staff/instructions_screen.dart';
import '../summons/bring_in.dart';

String boxName(AppLocalizations l, OfficeBox b) => switch (b) {
  OfficeBox.now => l.boxNow,
  OfficeBox.decide => l.homeDecide,
  OfficeBox.today => l.boxToday,
  OfficeBox.waiting => l.navVisitors,
  OfficeBox.people => l.bringIn,
  OfficeBox.voice => l.voiceInstruction,
  OfficeBox.clock => l.boxClock,
  OfficeBox.next => l.boxNext,
  OfficeBox.month => l.boxMonth,
  OfficeBox.instructions => l.boxInstructions,
};

String boxAbout(AppLocalizations l, OfficeBox b) => switch (b) {
  OfficeBox.now => l.boxNowAbout,
  OfficeBox.decide => l.boxDecideAbout,
  OfficeBox.today => l.boxTodayAbout,
  OfficeBox.waiting => l.boxWaitingAbout,
  OfficeBox.people => l.boxPeopleAbout,
  OfficeBox.voice => l.boxVoiceAbout,
  OfficeBox.clock => l.boxClockAbout,
  OfficeBox.next => l.boxNextAbout,
  OfficeBox.month => l.boxMonthAbout,
  OfficeBox.instructions => l.boxInstructionsAbout,
};

(BoxTone, IconData) boxLook(OfficeBox b) => switch (b) {
  OfficeBox.now => (BoxTone.progress, AppIconsFill.userCircle),
  OfficeBox.decide => (BoxTone.instructions, AppIconsFill.checkCircle),
  OfficeBox.today => (BoxTone.agenda, AppIconsFill.calendarBlank),
  OfficeBox.waiting => (BoxTone.waiting, AppIconsFill.armchair),
  OfficeBox.people => (BoxTone.people, AppIconsFill.bellRinging),
  OfficeBox.voice => (BoxTone.progress, AppIconsFill.microphone),
  OfficeBox.clock => (BoxTone.past, AppIconsFill.clock),
  OfficeBox.next => (BoxTone.agenda, AppIconsFill.calendarCheck),
  OfficeBox.month => (BoxTone.agenda, AppIconsFill.calendarStar),
  OfficeBox.instructions => (BoxTone.instructions, AppIconsFill.clipboardText),
};

/// False for a box whose module the ministry switched off.
bool boxAvailable(WidgetRef ref, OfficeBox b) {
  final off = ref.read(modulesOffProvider);
  return switch (b) {
    OfficeBox.voice ||
    OfficeBox.instructions => !off.contains(AppModule.instructions),
    OfficeBox.people => ref.read(callTargetsProvider).isNotEmpty,
    _ => true,
  };
}

/// While the boxes are arranged, the marks on their corners give way to the
/// buttons that stand there.
class BoardEditing extends InheritedWidget {
  const BoardEditing({super.key, required this.on, required super.child});
  final bool on;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BoardEditing>()?.on ?? false;

  @override
  bool updateShouldNotify(BoardEditing old) => old.on != on;
}

/// What a box shows, whatever its size.
class OfficeBoxContent extends StatelessWidget {
  const OfficeBoxContent({super.key, required this.box});
  final OfficeBox box;

  @override
  Widget build(BuildContext context) => switch (box) {
    OfficeBox.now => const HomeNowCard(fill: true),
    OfficeBox.decide => const _Decide(),
    OfficeBox.today => const _Today(),
    OfficeBox.waiting => const _Waiting(),
    OfficeBox.people => const _People(),
    OfficeBox.voice => const _Voice(),
    OfficeBox.clock => const _Clock(),
    OfficeBox.next => const _Next(),
    OfficeBox.month => const _Month(),
    OfficeBox.instructions => const _Instructions(),
  };
}

// ---- Frame --------------------------------------------------------------------

/// The title of a box, in its subject's colour, then what it holds. The
/// title opens the page behind it.
class _Titled extends StatelessWidget {
  const _Titled({
    required this.box,
    required this.child,
    this.count,
    this.label,
    this.page,
  });
  final OfficeBox box;
  final int? count;
  final String? label;
  final String? page;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (tone, icon) = boxLook(box);
    final name = label ?? boxName(l, box);
    final title = Padding(
      padding: const EdgeInsets.fromLTRB(Space.m, Space.sm, Space.m, Space.s),
      child: ToneTitle(
        label: name,
        tone: tone,
        icon: icon,
        // Read from the desk: large, and shrunk rather than cut.
        small: true,
        size: 21,
        iconShown: !BoardEditing.of(context),
        trailing: BoardEditing.of(context)
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if ((count ?? 0) > 0)
                    Text(
                      '$count',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: Palette.muted),
                    ),
                  if (page != null) ...[
                    const SizedBox(width: Space.s),
                    Icon(
                      isArabic(context)
                          ? AppIcons.caretLeft
                          : AppIcons.caretRight,
                      size: 14,
                      color: Palette.muted,
                    ),
                  ],
                ],
              ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (page == null)
          title
        else
          Semantics(
            button: true,
            label: l.boardOpen(name),
            child: InkWell(onTap: () => context.go(page!), child: title),
          ),
        Expanded(child: child),
      ],
    );
  }
}

/// A list in a box: only the lines that fit whole, never one cut in two.
/// The count in the title says how many there are.
class _Rows extends StatelessWidget {
  const _Rows({
    required this.rows,
    required this.none,
    required this.icon,
    this.lines = true,
  });
  final IconData icon;
  final List<Widget> rows;

  /// Said when there is nothing.
  final String none;
  final bool lines;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.m),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconBadge(icon, size: 48, color: Palette.gold),
                const SizedBox(height: Space.sm),
                Text(
                  none,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: Palette.muted),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return _WholeRows(
      line: lines ? Palette.line : null,
      children: [for (final r in rows.take(14)) r],
    );
  }
}

class _WholeRows extends MultiChildRenderObjectWidget {
  const _WholeRows({required super.children, required this.line});

  /// The hairline between rows, null for none.
  final Color? line;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWholeRows(line);

  @override
  void updateRenderObject(BuildContext context, _RenderWholeRows object) =>
      object.line = line;
}

class _RowsData extends ContainerBoxParentData<RenderBox> {
  bool fits = true;
}

/// Lays its children one under the other and leaves out, for the eye, the
/// finger and the screen reader alike, those that would be cut.
class _RenderWholeRows extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _RowsData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _RowsData> {
  _RenderWholeRows(this._line);

  Color? _line;
  set line(Color? c) {
    if (c == _line) return;
    if ((c == null) != (_line == null)) markNeedsLayout();
    _line = c;
    markNeedsPaint();
  }

  /// Air over and under each row.
  double _air = 0;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _RowsData) child.parentData = _RowsData();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    size = constraints.biggest;
    var y = 0.0;
    var open = true;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      c.layout(
        BoxConstraints.tightFor(width: size.width),
        parentUsesSize: true,
      );
      final data = c.parentData! as _RowsData;
      open = open && y + c.size.height <= size.height + .5;
      data
        ..offset = Offset(0, y)
        ..fits = open;
      y += c.size.height;
    }
    // Rows left out: those shown share the height that is left, so the box
    // looks full, not cut short.
    _air = 0;
    if (_line == null || open) return;
    final n = _fitting.length;
    if (n == 0) return;
    final used = _fitting.fold(0.0, (h, c) => h + c.size.height);
    _air = ((size.height - Space.s - used) / (2 * n)).clamp(0.0, 14.0);
    for (final (i, c) in _fitting.indexed) {
      final data = c.parentData! as _RowsData;
      data.offset += Offset(0, _air * (2 * i + 1));
    }
  }

  Iterable<RenderBox> get _fitting sync* {
    for (var c = firstChild; c != null; c = childAfter(c)) {
      if (!(c.parentData! as _RowsData).fits) return;
      yield c;
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final (i, c) in _fitting.indexed) {
      final at = offset + (c.parentData! as _RowsData).offset;
      if (i > 0 && _line != null) {
        final y = (at.dy - _air).roundToDouble();
        context.canvas.drawRect(
          Rect.fromLTRB(
            at.dx + Space.m,
            y,
            at.dx + size.width - Space.m,
            y + 1,
          ),
          Paint()..color = _line!,
        );
      }
      context.paintChild(c, at);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final c in _fitting) {
      final hit = result.addWithPaintOffset(
        offset: (c.parentData! as _RowsData).offset,
        position: position,
        hitTest: (result, p) => c.hitTest(result, position: p),
      );
      if (hit) return true;
    }
    return false;
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) =>
      _fitting.forEach(visitor);
}

// ---- Boxes --------------------------------------------------------------------

class _Decide extends ConsumerWidget {
  const _Decide();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = decideItems(context, ref);
    // The SG's button says more (« to the Minister »): it goes under the
    // words sooner.
    final beside = ref.watch(officeProvider) == Office.sg ? 600 : 440;
    return _Titled(
      box: OfficeBox.decide,
      count: items.length,
      page: '/decide',
      child: LayoutBuilder(
        builder: (context, box) => _Rows(
          icon: AppIcons.sealCheck,
          none: AppLocalizations.of(context).homeDecideNone,
          rows: [
            for (final i in items)
              DecideRow(
                key: ValueKey(i.id),
                item: i,
                narrow: box.maxWidth < beside,
              ),
          ],
        ),
      ),
    );
  }
}

class _Today extends ConsumerWidget {
  const _Today();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(minuteProvider);
    // What is over leaves the room to what is ahead; the last one done
    // stays while nothing else is left.
    final all = todayEntries(context, ref);
    final ahead = [
      for (final e in all)
        if (e.$2.isAfter(now)) e,
    ];
    return _Titled(
      box: OfficeBox.today,
      count: ahead.length,
      page: '/agenda',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.m),
        child: _Rows(
          icon: AppIcons.sunHorizon,
          none: ahead.isEmpty && all.isNotEmpty
              ? l.homeCalmFree
              : l.homeTodayEmpty,
          lines: false,
          rows: [
            for (final (i, e) in ahead.indexed)
              TimelineRow(
                air: 10,
                start: e.$1,
                end: e.$2,
                title: e.$3,
                subtitle: e.$4,
                color: e.$5,
                icon: e.$6,
                onTap: e.$7,
                now: now,
                last: i == ahead.length - 1,
              ),
          ],
        ),
      ),
    );
  }
}

/// A line of a box: something at the start, two lines of words, something
/// at the end.
class _Line extends StatelessWidget {
  const _Line({
    required this.lead,
    required this.title,
    required this.detail,
    required this.onTap,
    this.detailColor,
    this.trailing,
  });
  final Widget lead;
  final String title;
  final String detail;
  final Color? detailColor;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.m,
            vertical: Space.s,
          ),
          child: Row(
            children: [
              lead,
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NameText(
                      title,
                      maxLines: 1,
                      style: text.titleMedium?.copyWith(height: 1.25),
                    ),
                    const SizedBox(height: Space.xs),
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: detailColor ?? Palette.muted,
                        fontWeight: detailColor == null
                            ? null
                            : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: Space.sm),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Waiting extends ConsumerWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(minuteProvider);
    final cats = ref.watch(visitorCategoryMapProvider);
    final waiting = ref.watch(waitingVisitsProvider);
    return _Titled(
      box: OfficeBox.waiting,
      count: waiting.length,
      page: '/visitors',
      child: LayoutBuilder(
        builder: (context, box) => _Rows(
          icon: AppIcons.armchair,
          none: l.boxWaitingNone,
          rows: [
            for (final (i, v) in waiting.indexed)
              _Line(
                lead: v.photo == null
                    ? IconBadge(
                        categoryIcon(cats[v.categoryId]),
                        color: categoryColor(cats[v.categoryId]),
                      )
                    : SizedBox.square(
                        dimension: 44,
                        child: PersonPortrait(
                          name: v.visitorName,
                          initials: '',
                          photo: photoProvider(v.photo),
                        ),
                      ),
                title: v.visitorName,
                detail: facts([
                  duration(l, now.difference(v.arrivedAt)),
                  categoryName(
                    context,
                    cats[v.categoryId],
                    detail: v.categoryDetail,
                  ),
                ]),
                trailing: box.maxWidth < 340
                    ? null
                    : CapsuleButton(
                        label: l.admit,
                        kind: PillKind.outline,
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          ref.read(receptionProvider).admit(v);
                        },
                      ),
                onTap: () => showVisitSheet(context, v, i + 1),
              ),
          ],
        ),
      ),
    );
  }
}

class _People extends ConsumerWidget {
  const _People();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(callTargetsProvider).length;
    return _Titled(
      box: OfficeBox.people,
      child: LayoutBuilder(
        builder: (context, box) {
          final letters = MediaQuery.textScalerOf(context).scale(16) / 16;
          // One under the other while they fit, else side by side.
          final list =
              box.maxWidth < 220.0 * n &&
              box.maxHeight >= n * (72 * letters + Space.s);
          return ScrollConfiguration(
            // No lane kept for a scrollbar in so small a box.
            behavior: ScrollConfiguration.of(context)
                .copyWith(scrollbars: false),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(Space.s, 0, Space.s, Space.s),
              child: BringIn(list: list, dense: true),
            ),
          );
        },
      ),
    );
  }
}

class _Voice extends StatelessWidget {
  const _Voice();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '${l.voiceInstruction}. ${l.voiceInstructionHint}',
      excludeSemantics: true,
      onTap: () => showNewInstruction(context, spoken: true),
      child: InkWell(
        onTap: () => showNewInstruction(context, spoken: true),
        child: LayoutBuilder(
          builder: (context, box) {
            final tall = box.maxHeight >= 150;
            final narrow = box.maxWidth < 220;
            final disc = tall ? 64.0 : 48.0;
            final mic = Container(
              width: disc,
              height: disc,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Palette.ink,
              ),
              child: Icon(
                AppIconsFill.microphone,
                size: disc / 2,
                color: Palette.onInk,
              ),
            );
            final words = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: tall
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  l.voiceInstruction,
                  maxLines: narrow ? 2 : 1,
                  textAlign: tall ? TextAlign.center : null,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (!narrow && (tall || box.maxHeight >= 84))
                  Text(
                    l.voiceInstructionHint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall,
                  ),
              ],
            );
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.m),
              child: tall
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        mic,
                        const SizedBox(height: Space.sm),
                        words,
                      ],
                    )
                  : Row(
                      children: [
                        mic,
                        const SizedBox(width: Space.sm),
                        Expanded(child: words),
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }
}

/// The time in the largest letters the box can hold.
class _Clock extends ConsumerWidget {
  const _Clock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final now = ref.watch(minuteProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final hijri = ref.watch(hijriTodayProvider);
    final date = latinDigits(DateFormat.MMMMEEEEd(locale).format(now));
    return LayoutBuilder(
      builder: (context, box) {
        final tall = box.maxHeight >= 150;
        return MergeSemantics(
          child: Padding(
            padding: const EdgeInsets.all(Space.m),
            child: Column(
              children: [
                Expanded(
                  child: SizedBox.expand(
                    child: FittedBox(
                      // As wide as the box, its digits touching neither side.
                      child: Text(
                        hm(context, now),
                        textScaler: TextScaler.noScaling,
                        style: text.displaySmall?.copyWith(
                          fontFamily: Fonts.serif,
                          fontSize: 72,
                          height: .86,
                          letterSpacing: -2.2,
                        ),
                      ),
                    ),
                  ),
                ),
                if (tall) ...[
                  const SizedBox(height: Space.s),
                  Text(
                    toBeginningOfSentenceCase(date),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium,
                  ),
                  if (hijri != null)
                    Text(
                      hijriLabel(hijri, ar: isArabic(context)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(color: Palette.muted),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A day as on a tear-off calendar: its name over its number.
class _DayTile extends StatelessWidget {
  const _DayTile(this.day);
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).languageCode;
    return SizedBox(
      width: 44,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              DateFormat.E(locale).format(day),
              maxLines: 1,
              style: text.bodySmall?.copyWith(
                color: BoxTone.agenda.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text('${day.day}', style: text.titleLarge?.copyWith(height: 1.2)),
        ],
      ),
    );
  }
}

class _Next extends ConsumerWidget {
  const _Next();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(minuteProvider);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final office = ref.watch(officeProvider);
    final events = [
      for (final e
          in ref.watch(upcomingEventsProvider(office)).value ??
              const <SharedEvent>[])
        if (!e.isBusyOnly && !e.start.isBefore(tomorrow)) e,
    ];
    return _Titled(
      box: OfficeBox.next,
      count: events.length,
      page: '/agenda',
      child: _Rows(
        icon: AppIcons.calendarBlank,
        none: l.boxNextNone,
        rows: [
          for (final e in events)
            _Line(
              lead: _DayTile(e.start),
              title: e.title!,
              detail: facts([hmRange(context, e.start, e.end), e.location]),
              onTap: () => showEventSheet(context, e),
            ),
        ],
      ),
    );
  }
}

class _Instructions extends ConsumerWidget {
  const _Instructions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(minuteProvider);
    final open = [
      for (final i
          in ref.watch(instructionsProvider).value ?? const <Instruction>[])
        if (i.isOpen) i,
    ];
    // Late, then blocked, then by date.
    int rank(Instruction i) => i.isLate(now)
        ? 0
        : i.status == InstructionStatus.blocked
        ? 1
        : 2;
    open.sort((a, b) {
      final r = rank(a) - rank(b);
      return r != 0
          ? r
          : (a.dueAt ?? DateTime(2100)).compareTo(b.dueAt ?? DateTime(2100));
    });
    return _Titled(
      box: OfficeBox.instructions,
      count: open.length,
      page: '/instructions',
      child: _Rows(
        icon: AppIcons.clipboardText,
        none: l.boxInstructionsNone,
        rows: [
          for (final i in open)
            _Line(
              lead: IconBadge(
                instructionIcon(i.status),
                color: i.isLate(now)
                    ? Palette.alert
                    : instructionColor(i.status),
              ),
              title: instructionName(l, i),
              detail: facts([
                i.isLate(now) ? l.late : instructionStatusName(l, i.status),
                i.toName,
              ]),
              detailColor: i.isLate(now) ? Palette.alert : null,
              onTap: () => showInstructionSheet(context, i, decider: true),
            ),
        ],
      ),
    );
  }
}

/// The month with a dot under the busy days, today on a red disc.
class _Month extends ConsumerWidget {
  const _Month();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(minuteProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final cats = ref.watch(visitorCategoryMapProvider);
    final month = DateTime(now.year, now.month);
    final start = monthGridStart(month);
    final weeks =
        ((DateTime(now.year, now.month + 1, 0).day + month.weekday - 1) / 7)
            .ceil();
    final byDay = <int, List<Appointment>>{};
    for (final a
        in ref.watch(monthAgendaProvider(start)).value ??
            const <Appointment>[]) {
      if (a.status == AppointmentStatus.cancelled ||
          a.start.month != month.month) {
        continue;
      }
      byDay.putIfAbsent(a.start.day, () => []).add(a);
    }
    DateTime day(int i) => DateTime(start.year, start.month, start.day + i);
    return _Titled(
      box: OfficeBox.month,
      label: toBeginningOfSentenceCase(
        latinDigits(DateFormat.yMMMM(locale).format(now)),
      ),
      page: '/agenda',
      child: Semantics(
        label: AppLocalizations.of(context).boxMonthAbout,
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.sm, 0, Space.sm, Space.sm),
          child: Column(
            children: [
              Row(
                children: [
                  for (var d = 0; d < 7; d++)
                    Expanded(
                      child: Text(
                        DateFormat('ccccc', locale).format(day(d)),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: Palette.muted),
                      ),
                    ),
                ],
              ),
              for (var w = 0; w < weeks; w++)
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var d = 0; d < 7; d++)
                        Expanded(
                          child: _MonthDay(
                            day: day(w * 7 + d),
                            now: now,
                            colors: [
                              for (final a
                                  in byDay[day(w * 7 + d).day] ??
                                      const <Appointment>[])
                                appointmentColor(a, cats[a.categoryId]),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthDay extends StatelessWidget {
  const _MonthDay({required this.day, required this.now, required this.colors});
  final DateTime day;
  final DateTime now;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    // Other months stay blank, as on Apple's month widget.
    if (day.month != now.month) return const SizedBox.shrink();
    final today = day.day == now.day;
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, box) {
        final side = math
            .min(box.maxWidth, box.maxHeight - 10)
            .clamp(0.0, 48.0);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: side,
              height: side,
              alignment: Alignment.center,
              decoration: today
                  ? BoxDecoration(
                      shape: BoxShape.circle,
                      color: Palette.redFill,
                    )
                  : null,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${day.day}',
                  style: text.titleMedium?.copyWith(
                    fontWeight: today ? FontWeight.w700 : FontWeight.w500,
                    color: today ? Palette.onRed : Palette.text,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 8,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final c in colors.take(3))
                    Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c,
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
