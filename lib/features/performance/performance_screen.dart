import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/performance.dart';
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';

const _better = Color(0xFF7FD1A5);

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
        const Icon(PhosphorIconsLight.info, size: 16, color: Palette.muted),
        const SizedBox(width: Space.s),
        Expanded(
          child: Text(
            l.perfTrial,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Palette.muted),
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= 1100) {
          return ListView(
            padding: EdgeInsets.only(bottom: widget.bottom),
            children: [
              Reveal(child: _Figures(report: r)),
              const SizedBox(height: Space.l),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Reveal(
                      index: 1,
                      child: _WaitChart(stats: r.current),
                    ),
                  ),
                  const SizedBox(width: Space.l),
                  Expanded(
                    child: Reveal(
                      index: 2,
                      child: _Directorates(stats: r.current),
                    ),
                  ),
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
            SegmentedButton<int>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: Palette.gold,
                selectedForegroundColor: Palette.night,
                foregroundColor: Palette.text,
                side: const BorderSide(color: Palette.cardBorder),
                minimumSize: const Size(0, 48),
              ),
              segments: [
                for (final (i, (label, _)) in tabs.indexed)
                  ButtonSegment(
                    value: i,
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label, maxLines: 1, softWrap: false),
                    ),
                  ),
              ],
              selected: {_tab},
              onSelectionChanged: (v) {
                HapticFeedback.selectionClick();
                setState(() => _tab = v.first);
              },
            ),
            const SizedBox(height: Space.m),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: ListView(
                  key: ValueKey(_tab),
                  padding: EdgeInsets.only(bottom: widget.bottom),
                  children: [
                    tabs[_tab].$2,
                    const SizedBox(height: Space.m),
                    note,
                  ],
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
    return Wrap(
      spacing: Space.s,
      children: [
        for (final p in PerfPeriod.values)
          ChoiceChip(
            label: Text(l.perfDays(p.days)),
            selected: value == p,
            showCheckmark: false,
            onSelected: (_) {
              HapticFeedback.selectionClick();
              onChanged(p);
            },
          ),
      ],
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
    required this.label,
    required this.value,
    required this.sub,
    this.now,
    this.before,
    this.good = _Good.up,
    this.isRate = false,
  });
  final IconData icon;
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
        icon: PhosphorIconsLight.clipboardText,
        label: l.perfOnTime,
        value: c.onTimeRate == null ? null : '${c.onTimeRate} %',
        sub: l.perfOnTimeSub(c.instructionsDone, c.lateNow),
        now: c.onTimeRate,
        before: p.onTimeRate,
        isRate: true,
      ),
      _Figure(
        icon: PhosphorIconsLight.armchair,
        label: l.perfWait,
        value: c.averageWait == null ? null : perfDuration(l, c.averageWait!),
        sub: l.perfWaitSub(c.longWaits, c.visitors),
        now: mins(c.averageWait),
        before: mins(p.averageWait),
        good: _Good.down,
      ),
      _Figure(
        icon: PhosphorIconsLight.megaphoneSimple,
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
        icon: PhosphorIconsLight.handWaving,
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
        icon: PhosphorIconsLight.signature,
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
        icon: PhosphorIconsLight.checkSquare,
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
      style: compact ? text.labelLarge : text.titleMedium,
    );
    return GlassCard(
      padding: EdgeInsets.all(compact ? Space.m : Space.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (compact)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: label,
              ),
            )
          else
            Row(
              children: [
                IconBadge(f.icon, size: 40),
                const SizedBox(width: Space.sm),
                Expanded(child: label),
              ],
            ),
          SizedBox(height: compact ? Space.s : Space.m),
          Text(
            f.value ?? '—',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: Fonts.serif,
              fontSize: compact ? 30 : 38,
              height: 1.1,
              color: f.value == null ? Palette.muted : Palette.text,
              fontFeatures: const [FontFeature.liningFigures()],
            ),
          ),
          const SizedBox(height: Space.xs),
          Text(
            f.value == null ? l.perfNoData : f.sub,
            style: text.bodySmall?.copyWith(color: Palette.muted),
          ),
          const SizedBox(height: Space.sm),
          _Trend(figure: f, compact: compact),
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
        ? PhosphorIconsLight.equals
        : diff > 0
        ? PhosphorIconsLight.trendUp
        : PhosphorIconsLight.trendDown;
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
        Icon(icon, size: 18, color: color),
        const SizedBox(width: Space.s),
        Flexible(
          child: Text(
            '$words$detail',
            style: text.labelMedium?.copyWith(color: Palette.text),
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
    final top = days
        .map((d) => d.averageWait?.inMinutes ?? 0)
        .fold<int>(0, (a, b) => a > b ? a : b);
    final scale = top <= 0 ? 1 : top;
    final picked = _hover == null ? null : days[_hover!];
    String dayLabel(DateTime d) =>
        latinDigits(DateFormat.MMMEd(ar ? 'ar' : 'fr').format(d));
    final caption = picked == null
        ? (widget.stats.averageWait == null
              ? l.perfNoData
              : l.perfAverage(perfDuration(l, widget.stats.averageWait!)))
        : l.perfWaitTip(
            dayLabel(picked.day),
            picked.visitors,
            picked.averageWait == null
                ? l.perfNoVisitors
                : perfDuration(l, picked.averageWait!),
          );
    return GlassCard(
      padding: const EdgeInsets.all(Space.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconBadge(PhosphorIconsLight.chartBar, size: 40),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.perfWaitChart, style: text.titleLarge),
                    Text(
                      l.perfWaitChartHint,
                      style: text.bodySmall?.copyWith(color: Palette.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: Text(
              caption,
              key: ValueKey(caption),
              style: text.labelLarge?.copyWith(
                color: picked == null ? Palette.muted : Palette.text,
              ),
            ),
          ),
          const SizedBox(height: Space.sm),
          SizedBox(
            height: 160,
            child: LayoutBuilder(
              builder: (context, box) {
                final n = days.length;
                if (n == 0) return const SizedBox.shrink();
                final slot = box.maxWidth / n;
                final gap = slot > 8 ? 2.0 : 1.0;
                return MouseRegion(
                  onExit: (_) => setState(() => _hover = null),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (e) => _pick(e.localPosition.dx, slot, n),
                    onHorizontalDragUpdate: (e) =>
                        _pick(e.localPosition.dx, slot, n),
                    child: Listener(
                      onPointerHover: (e) => _pick(e.localPosition.dx, slot, n),
                      child: Stack(
                        children: [
                          // One recessive gridline at the top value.
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 0,
                            child: Container(height: 1, color: Palette.line),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: Container(height: 1, color: Palette.line),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (var i = 0; i < n; i++)
                                SizedBox(
                                  width: slot,
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: gap / 2,
                                    ),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 300,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      height:
                                          ((days[i].averageWait?.inMinutes ??
                                                      0) /
                                                  scale *
                                                  150)
                                              .clamp(
                                                days[i].visitors > 0 ? 2.0 : 0,
                                                150.0,
                                              ),
                                      decoration: BoxDecoration(
                                        color: _hover == null || _hover == i
                                            ? Palette.gold
                                            : Palette.gold.withValues(
                                                alpha: .35,
                                              ),
                                        borderRadius:
                                            const BorderRadius.vertical(
                                              top: Radius.circular(4),
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: Space.s),
          if (days.isNotEmpty)
            Row(
              children: [
                for (final (i, t) in [
                  dayLabel(days.first.day),
                  top > 0 ? 'max ${duration(l, Duration(minutes: top))}' : '',
                  dayLabel(days.last.day),
                ].indexed)
                  Expanded(
                    child: Text(
                      t,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: [
                        TextAlign.start,
                        TextAlign.center,
                        TextAlign.end,
                      ][i],
                      style: text.bodySmall?.copyWith(color: Palette.muted),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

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

class _Directorates extends StatelessWidget {
  const _Directorates({required this.stats});
  final PerfStats stats;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = isArabic(context);
    final lines = stats.directorates;
    return GlassCard(
      padding: const EdgeInsets.all(Space.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconBadge(PhosphorIconsLight.buildings, size: 40),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(l.perfByDirectorate, style: text.titleLarge),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          if (lines.isEmpty)
            Text(
              l.perfNoData,
              style: text.bodyMedium?.copyWith(color: Palette.muted),
            ),
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0) const Divider(height: Space.l, color: Palette.line),
            _DirectorateRow(line: lines[i], ar: ar),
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
    final weak = rate != null && rate < 60;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                ar ? line.directorate.nameAr : line.directorate.nameFr,
                style: text.titleMedium,
              ),
            ),
            const SizedBox(width: Space.s),
            if (weak) ...[
              const Icon(
                PhosphorIconsLight.warning,
                size: 16,
                color: Palette.alert,
              ),
              const SizedBox(width: Space.xs),
            ],
            Text(
              rate == null ? '—' : l.perfOnTimeShort(rate),
              style: text.labelLarge?.copyWith(color: Palette.text),
            ),
          ],
        ),
        const SizedBox(height: Space.s),
        // On-time share as a thin meter.
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 6,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: Palette.surfaceHigh),
                ),
                FractionallySizedBox(
                  widthFactor: (rate ?? 0) / 100,
                  child: Container(color: weak ? Palette.alert : Palette.gold),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.s),
        Text(
          [
            l.perfLine(line.folders, line.given, line.lateNow),
            if (line.averageDelay != null)
              l.perfLateBy(perfDuration(l, line.averageDelay!)),
          ].map(isolate).join(' · '),
          style: text.bodySmall?.copyWith(color: Palette.muted),
        ),
      ],
    );
  }
}
