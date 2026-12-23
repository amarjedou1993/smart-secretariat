import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/performance.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/modal.dart' show isPhoneWidth, isRoomyScreen;
import '../../core/widgets/ui.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';

Color get _better => Palette.ok;

/// The office's work in figures: six measures with their trend, the
/// waiting room day by day, and each directorate. The same figures measure
/// the trial.
class PerformanceScreen extends ConsumerWidget {
  const PerformanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final period = ref.watch(perfPeriodProvider);
    final report = ref.watch(perfReportProvider);
    final bottom = pageEndPadding(context);
    return AppShell(
      location: '/performance',
      title: l.navPerformance,
      subtitle: l.perfSubtitle,
      actions: [
        _PeriodPicker(
          value: period,
          onChanged: (p) => ref.read(perfPeriodProvider.notifier).set(p),
        ),
      ],
      child: switch (report.value) {
        null => const SkeletonList(count: 3, height: 140),
        final r => _PerfBody(report: r, bottom: bottom),
      },
    );
  }
}

/// Wide: the figures, then the wait chart and the directorates side by
/// side. Narrower: one of the three at a time, under a segmented bar.
class _PerfBody extends StatefulWidget {
  const _PerfBody({required this.report, required this.bottom});
  final PerfReport report;
  final double bottom;

  @override
  State<_PerfBody> createState() => _PerfBodyState();
}

class _PerfBodyState extends State<_PerfBody> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = widget.report;
    final note = Row(
      children: [
        Icon(AppIcons.info, size: 16, color: Palette.muted),
        const SizedBox(width: Space.s),
        Expanded(
          child: Text(
            l.perfTrial,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Palette.muted),
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= 1100) {
          return PageListView(
            padding: EdgeInsets.only(bottom: widget.bottom),
            children: [
              _Figures(report: r),
              const SizedBox(height: Space.l),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _WaitChart(stats: r.current)),
                  const SizedBox(width: Space.l),
                  Expanded(child: _Directorates(stats: r.current)),
                ],
              ),
              const SizedBox(height: Space.m),
              note,
            ],
          );
        }
        final tabs = [
          (l.perfTabFigures, _Figures(report: r)),
          (l.perfTabWait, _WaitChart(stats: r.current)),
          (l.perfTabDirectorates, _Directorates(stats: r.current)),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Segmented<int>(
              height: 50,
              segments: [
                for (final (i, (label, _)) in tabs.indexed) Segment(i, label),
              ],
              value: _tab,
              onChanged: (v) => setState(() => _tab = v),
            ),
            Padding(
              padding: EdgeInsets.only(top: isPhoneWidth(context) ? 14 : 20),
            ),
            Expanded(
              child: UnderBar(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: PageListView(
                    key: ValueKey(_tab),
                    padding: EdgeInsets.only(bottom: widget.bottom),
                    children: [
                      tabs[_tab].$2,
                      if (_tab == 0) ...[
                        const Padding(padding: EdgeInsets.only(top: 14)),
                        note,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PeriodPicker extends StatelessWidget {
  const _PeriodPicker({required this.value, required this.onChanged});
  final PerfPeriod value;
  final ValueChanged<PerfPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final phone = isPhoneWidth(context);
    final chips = Wrap(
      spacing: Space.s,
      children: [
        for (final p in PerfPeriod.values)
          Choice(
            slim: true,
            label: l.perfDays(p.days),
            selected: value == p,
            onSelected: (_) {
              HapticFeedback.selectionClick();
              onChanged(p);
            },
          ),
      ],
    );
    // The capsules are 34 high in a 48 px finger area.
    return Padding(
      padding: EdgeInsets.only(bottom: phone ? 4 : 0),
      child: Bleed(
        vertical: phone
            ? 7
            : isRoomyScreen(context)
            ? 8.1
            : 7.85,
        child: Seat(upright: 1.2, big: 1, child: chips),
      ),
    );
  }
}

/// "14 min", "2 h 05", "1 j 3 h".
String perfDuration(AppLocalizations l, Duration d) {
  if (d.inHours >= 24) return l.daysHours(d.inDays, d.inHours % 24);
  return duration(l, d);
}

/// Which way is better for a measure.
enum _Good { up, down }

class _Figure {
  const _Figure({
    required this.icon,
    required this.tone,
    required this.label,
    required this.value,
    required this.sub,
    this.now,
    this.before,
    this.good = _Good.up,
    this.isRate = false,
  });
  final IconData icon;
  final BoxTone tone;
  final String label;

  /// The headline, or null when there is nothing to measure yet.
  final String? value;
  final String sub;

  /// Raw numbers for the trend (minutes or percent).
  final num? now;
  final num? before;
  final _Good good;
  final bool isRate;
}

class _Figures extends StatelessWidget {
  const _Figures({required this.report});
  final PerfReport report;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = report.current;
    final p = report.previous;
    num? mins(Duration? d) => d?.inMinutes;
    final figures = [
      _Figure(
        icon: AppIconsFill.clipboardText,
        tone: BoxTone.instructions,
        label: l.perfOnTime,
        value: c.onTimeRate == null ? null : '${c.onTimeRate} %',
        sub: l.perfOnTimeSub(c.instructionsDone, c.lateNow),
        now: c.onTimeRate,
        before: p.onTimeRate,
        isRate: true,
      ),
      _Figure(
        icon: AppIconsFill.armchair,
        tone: BoxTone.waiting,
        label: l.perfWait,
        value: c.averageWait == null ? null : perfDuration(l, c.averageWait!),
        sub: l.perfWaitSub(c.longWaits, c.visitors),
        now: mins(c.averageWait),
        before: mins(p.averageWait),
        good: _Good.down,
      ),
      _Figure(
        icon: AppIconsFill.megaphoneSimple,
        tone: BoxTone.progress,
        label: l.perfSummons,
        value: c.averageSummonAnswer == null
            ? null
            : perfDuration(l, c.averageSummonAnswer!),
        sub: l.perfSummonsSub(c.summons),
        now: c.averageSummonAnswer?.inSeconds,
        before: p.averageSummonAnswer?.inSeconds,
        good: _Good.down,
      ),
      _Figure(
        icon: AppIconsFill.handWaving,
        tone: BoxTone.people,
        label: l.perfRequests,
        value: c.requestsRate == null ? null : '${c.requestsRate} %',
        sub: c.averageRequestAnswer == null
            ? l.perfRequestsSubNone(c.requestsAnswered, c.requests)
            : l.perfRequestsSub(
                c.requestsAnswered,
                perfDuration(l, c.averageRequestAnswer!),
                c.requests,
              ),
        now: c.requestsRate,
        before: p.requestsRate,
        isRate: true,
      ),
      _Figure(
        icon: AppIconsFill.signature,
        tone: BoxTone.folders,
        label: l.perfSign,
        value: c.averageSignTime == null
            ? null
            : perfDuration(l, c.averageSignTime!),
        sub: l.perfSignSub(c.foldersDecided, c.foldersReceived),
        now: mins(c.averageSignTime),
        before: mins(p.averageSignTime),
        good: _Good.down,
      ),
      _Figure(
        icon: AppIconsFill.checkSquare,
        tone: BoxTone.done,
        label: l.perfDecisions,
        value: c.decisionsRate == null ? null : '${c.decisionsRate} %',
        sub: l.perfDecisionsSub(c.decisionsDone, c.decisions),
        now: c.decisionsRate,
        before: p.decisionsRate,
        isRate: true,
      ),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        // Phones: two small tiles a row; wide: three.
        final cols = box.maxWidth >= 900 ? 3 : 2;
        final compact = box.maxWidth < 600;
        final gap = compact ? Space.sm : Space.m;
        // Rows of equal height, whatever the length of each caption.
        return Column(
          children: [
            for (var r = 0; r < figures.length; r += cols) ...[
              if (r > 0) SizedBox(height: gap),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var k = r; k < r + cols; k++) ...[
                      if (k > r) SizedBox(width: gap),
                      Expanded(
                        child: k < figures.length
                            ? _FigureTile(figure: figures[k], compact: compact)
                            : const SizedBox.shrink(),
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
}

class _FigureTile extends StatelessWidget {
  const _FigureTile({required this.figure, this.compact = false});
  final _Figure figure;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final f = figure;
    // Never cut: the rows take the height of their longest caption.
    final label = Text(
      f.label,
      style: text.titleMedium?.copyWith(
        fontSize: compact ? 14 : 18,
        height: headLine(context, compact ? 1.15 : 1.2),
        fontWeight: FontWeight.w700,
        color: f.tone.ink,
      ),
    );
    return GlassCard(
      padding: compact
          ? const EdgeInsets.fromLTRB(17, 17, 17, 15.5)
          : EdgeInsets.fromLTRB(
              Space.card,
              Space.card,
              Space.card,
              isRoomyScreen(context) ? 21.2 : 20.3,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ToneIcon(f.icon, f.tone, size: compact ? 24 : 32),
              const SizedBox(width: Space.s),
              Expanded(child: Seat(upright: 1.9, big: 1.4, child: label)),
            ],
          ),
          if (f.value == null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                l.perfNoData,
                style: text.bodyMedium?.copyWith(
                  fontSize: 15,
                  height: compact ? 1.355 : 1.31,
                  color: Palette.muted,
                ),
              ),
            )
          else ...[
            Padding(padding: EdgeInsets.only(top: compact ? 8 : 11)),
            Seat(
              phone: 1.6,
              upright: .5,
              big: 1.5,
              child: Text(
                f.value!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: Theme.of(context)
                      .textTheme
                      .displaySmall
                      ?.fontFamily,
                  fontSize: compact ? 30 : 38,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: isArabic(context)
                      ? -.02 * (compact ? 30 : 38) * .92
                      : compact
                      ? -.75
                      : -.5,
                  color: Palette.text,
                ),
              ),
            ),
            Text(
              f.sub,
              style: text.bodySmall?.copyWith(
                height: compact || isArabic(context)
                    ? smallLine(context)
                    : 1.785,
                color: Palette.muted,
              ),
            ),
            if (f.now != null && f.before != null) ...[
              Padding(padding: EdgeInsets.only(top: compact ? 12 : 10.3)),
              Seat(
                phone: -1.3,
                big: 1,
                child: _Trend(figure: f, compact: compact),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Better / worse than the previous period: an icon and words, never the
/// colour alone.
class _Trend extends StatelessWidget {
  const _Trend({required this.figure, this.compact = false});
  final _Figure figure;

  /// Phones: the words only, the points would be cut.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final f = figure;
    final now = f.now;
    final before = f.before;
    if (now == null || before == null) return const SizedBox(height: 20);
    final diff = now - before;
    // Within 5 %: stable.
    final threshold = f.isRate ? 2 : (before.abs() * .05).clamp(1, 1 << 30);
    final same = diff.abs() < threshold;
    final better = !same && ((diff > 0) == (f.good == _Good.up));
    final color = same
        ? Palette.muted
        : better
        ? _better
        : Palette.alert;
    final icon = same
        ? AppIcons.equals
        : diff > 0
        ? AppIcons.trendUp
        : AppIcons.trendDown;
    final words = same
        ? l.perfSame
        : better
        ? (compact ? l.perfBetterShort : l.perfBetter)
        : (compact ? l.perfWorseShort : l.perfWorse);
    final detail = f.isRate && !same && !compact
        ? ' · ${l.perfPoints(diff.abs().round(), diff > 0 ? '+' : '−')}'
        : '';
    return Row(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 1.5),
          child: Icon(icon, size: 18, color: color),
        ),
        const Padding(padding: EdgeInsets.only(left: 8)),
        Flexible(
          child: Text(
            '$words$detail',
            style: text.bodySmall?.copyWith(
              fontWeight: FontWeight.w400,
              color: Palette.text,
            ),
          ),
        ),
      ],
    );
  }
}

/// Average wait per working day: one series, so no legend; a tap or a
/// hover on a bar tells the day, the visitors and the wait.
class _WaitChart extends StatefulWidget {
  const _WaitChart({required this.stats});
  final PerfStats stats;

  @override
  State<_WaitChart> createState() => _WaitChartState();
}

class _WaitChartState extends State<_WaitChart> {
  int? _hover;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final days = widget.stats.days;
    final ar = isArabic(context);
    final worst = days
        .map((d) => d.averageWait?.inMinutes ?? 0)
        .fold<int>(0, math.max);
    // Whole quarters of an hour; four lines at most.
    final step = const [
      5, 10, 15, 30, 60, 120, 240, //
    ].firstWhere((s) => worst / s <= 4, orElse: () => 480);
    final top = math.max(1, (worst / step).ceil()) * step;
    final picked = _hover == null ? null : days[_hover!];
    String dayLabel(DateTime d) =>
        latinDigits(DateFormat.MMMEd(ar ? 'ar' : 'fr').format(d));
    final average = widget.stats.averageWait;
    final tip = picked == null
        ? null
        : l.perfWaitTip(
            dayLabel(picked.day),
            picked.visitors,
            picked.averageWait == null
                ? l.perfNoVisitors
                : perfDuration(l, picked.averageWait!),
          );
    final small = text.labelSmall?.copyWith(
      fontSize: 12,
      height: readLine(context),
      letterSpacing: 0,
      fontWeight: FontWeight.w400,
      color: Palette.muted,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final height = isPhoneWidth(context) ? 190.0 : 230.0;
    return BoxSection(
      rows: true,
      heading: Row(
        spacing: Space.s,
        children: [
          Expanded(
            child: ToneTitle(
              label: l.perfWaitChart,
              tone: BoxTone.waiting,
              icon: AppIcons.hourglassMedium,
            ),
          ),
          if (average != null)
            Text(
              l.perfAverage(perfDuration(l, average)),
              style: text.bodyMedium?.copyWith(color: Palette.muted),
            ),
        ],
      ),
      child: worst == 0
          ? EmptyState(
              roomy: true,
              icon: AppIcons.hourglassMedium,
              message: l.perfNoData,
            )
          : Padding(
              padding: isPhoneWidth(context)
                  ? const EdgeInsets.fromLTRB(17, 21, 17, 18)
                  : const EdgeInsets.fromLTRB(21, 26, 21, 21),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      8,
                      0,
                      8,
                      isPhoneWidth(context) ? 10 : 11.7,
                    ),
                    child: Text(
                      l.perfWaitChartHint,
                      style: text.bodyMedium?.copyWith(
                        fontSize: 14,
                        color: Palette.muted,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: height,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: Space.s,
                      children: [
                        SizedBox(
                          width: 28,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              for (var n = 0; n <= top; n += step)
                                PositionedDirectional(
                                  end: 0,
                                  bottom:
                                      n / top * height -
                                      (isArabic(context) ? 9 : 8),
                                  child: Text('$n', style: small),
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: _plot(days, top, step, average, tip, height),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Space.s),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 36),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final d in [
                          days.first,
                          days[days.length ~/ 2],
                          days.last,
                        ])
                          Flexible(
                            child: Text(
                              dayLabel(d.day),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: small,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _plot(
    List<WaitDay> days,
    int top,
    int step,
    Duration? average,
    String? tip,
    double height,
  ) => LayoutBuilder(
    builder: (context, box) {
      final n = days.length;
      final slot = box.maxWidth / n;
      final fill = BoxTone.progress.fill;
      return MouseRegion(
        onExit: (_) => setState(() => _hover = null),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (e) => _pick(e.localPosition.dx, slot, n),
          onHorizontalDragUpdate: (e) => _pick(e.localPosition.dx, slot, n),
          child: Listener(
            onPointerHover: (e) => _pick(e.localPosition.dx, slot, n),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var v = 0; v <= top; v += step)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: v / top * height,
                    child: Container(height: 1, color: Palette.line),
                  ),
                Positioned.fill(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final (i, d) in days.indexed)
                        SizedBox(
                          width: slot,
                          child: Center(
                            heightFactor: 1,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              curve: Motion.out,
                              width: math.min(24, math.max(1, slot - 2)),
                              height: d.averageWait == null
                                  ? 0
                                  : math.max(
                                      2,
                                      d.averageWait!.inMinutes / top * height,
                                    ),
                              decoration: BoxDecoration(
                                color: _hover == null || _hover == i
                                    ? fill
                                    : fill.withValues(alpha: .45),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (average != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: math.min(1, average.inMinutes / top) * height,
                    child: CustomPaint(
                      size: const Size.fromHeight(1.5),
                      painter: _Dashes(Palette.text),
                    ),
                  ),
                if (tip != null)
                  PositionedDirectional(
                    top: -Space.s,
                    start: ((_hover! + .5) * slot - 110).clamp(
                      0,
                      math.max(0, box.maxWidth - 220),
                    ),
                    width: math.min(220, box.maxWidth),
                    child: Semantics(
                      liveRegion: true,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Palette.ink,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            tip,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Palette.onInk,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  void _pick(double dx, double slot, int n) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    var i = (dx / slot).floor().clamp(0, n - 1);
    if (rtl) i = n - 1 - i;
    if (i != _hover) {
      HapticFeedback.selectionClick();
      setState(() => _hover = i);
    }
  }
}

/// The period's average, as a dashed line over the bars.
class _Dashes extends CustomPainter {
  const _Dashes(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(math.min(x + 3, size.width), 0),
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}

class _Directorates extends StatelessWidget {
  const _Directorates({required this.stats});
  final PerfStats stats;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ar = isArabic(context);
    final lines = stats.directorates;
    return BoxSection(
      rows: true,
      heading: ToneTitle(
        label: l.perfByDirectorate,
        tone: BoxTone.progress,
        icon: AppIconsFill.buildings,
      ),
      child: lines.isEmpty
          ? EmptyState(
              roomy: true,
              icon: AppIcons.clipboardText,
              message: l.perfNoData,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, line) in lines.indexed) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: Space.m,
                      endIndent: Space.m,
                      color: Palette.line,
                    ),
                  _DirectorateRow(line: line, ar: ar),
                ],
              ],
            ),
    );
  }
}

class _DirectorateRow extends StatelessWidget {
  const _DirectorateRow({required this.line, required this.ar});
  final DirectorateLine line;
  final bool ar;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final rate = line.onTimeRate;
    final color = rate != null && rate < 60 ? Palette.alert : Palette.ok;
    final phone = isPhoneWidth(context);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ar ? line.directorate.nameAr : line.directorate.nameFr,
          style: text.titleMedium?.copyWith(
            fontSize: 15,
            height: headLine(context, 1.45),
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          facts([
            l.perfLine(line.folders, line.given, line.lateNow),
            if (line.averageDelay != null)
              l.perfLateBy(perfDuration(l, line.averageDelay!)),
          ]),
          style: text.bodySmall?.copyWith(
            height: phone ? smallLine(context) : readLine(context),
            color: Palette.muted,
          ),
        ),
      ],
    );
    final Widget meter;
    if (rate == null) {
      meter = Text('—', style: text.bodyMedium?.copyWith(color: Palette.muted));
    } else {
      final bar = ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: ColoredBox(
          color: color.withValues(alpha: .18),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: rate / 100,
              child: Container(
                height: 7,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
          ),
        ),
      );
      final share = Text(
        l.perfOnTimeShort(rate),
        style: text.labelLarge?.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      );
      meter = phone
          ? Row(
              spacing: 10,
              children: [
                Expanded(child: SizedBox(height: 7, child: bar)),
                share,
              ],
            )
          : SizedBox(
              width: 168,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 6,
                children: [
                  SizedBox(height: 7, child: bar),
                  share,
                ],
              ),
            );
    }
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 17,
        vertical: isRoomyScreen(context) ? 15.6 : 14,
      ),
      child: phone
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [words, meter],
            )
          : Row(
              spacing: 20,
              children: [
                Expanded(child: words),
                meter,
              ],
            ),
    );
  }
}
