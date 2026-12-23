import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'theme/tokens.dart';

/// Smoothness meter for real devices, hidden by default: tap the title of
/// the menu five times to show or hide it. It counts the frames drawn over the last
/// two seconds, the share of frames whose own work missed the 60 Hz budget,
/// and the slowest UI (build/layout) and GPU (raster) times at the 90th
/// percentile, so a number can be reported from the tablet itself.
///
/// A frame counts as slow when its build or its raster took longer than
/// the budget. The total span (vsync to raster end) is not used: build and
/// raster of consecutive frames overlap on two threads, so that span runs
/// past 16 ms on frames that were shown on time.
/// Which build is running, so a report can always be matched to the code. Set
/// by CI with --dart-define=BUILD=<commit>; shown by the meter.
const buildId = String.fromEnvironment('BUILD', defaultValue: 'dev');

final frameMeterOn = ValueNotifier<bool>(false);

class FrameMeter extends StatefulWidget {
  const FrameMeter({super.key, required this.child});
  final Widget child;

  @override
  State<FrameMeter> createState() => _FrameMeterState();
}

class _FrameMeterState extends State<FrameMeter> {
  static const _window = Duration(seconds: 2);
  static const _budgetUs = 16667;
  final _frames = <(int at, int ui, int gpu)>[];
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    frameMeterOn.addListener(_toggle);
  }

  void _toggle() {
    final on = frameMeterOn.value;
    if (on && !_listening) {
      SchedulerBinding.instance.addTimingsCallback(_onTimings);
    } else if (!on && _listening) {
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
      _frames.clear();
    }
    _listening = on;
    setState(() {});
  }

  void _onTimings(List<FrameTiming> timings) {
    final now = DateTime.now().microsecondsSinceEpoch;
    for (final t in timings) {
      _frames.add((
        now,
        t.buildDuration.inMicroseconds,
        t.rasterDuration.inMicroseconds,
      ));
    }
    _frames.removeWhere((f) => now - f.$1 > _window.inMicroseconds);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    frameMeterOn.removeListener(_toggle);
    if (_listening) SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!frameMeterOn.value) return widget.child;
    final n = _frames.length;
    final slow = _frames
        .where((f) => f.$2 > _budgetUs || f.$3 > _budgetUs)
        .length;
    int p90(Iterable<int> v) {
      if (v.isEmpty) return 0;
      final l = v.toList()..sort();
      return l[((l.length - 1) * .9).round()];
    }

    final ui = p90(_frames.map((f) => f.$2));
    final gpu = p90(_frames.map((f) => f.$3));
    final fps = (n / _window.inSeconds).round();
    final pct = n == 0 ? 0 : (100 * slow / n).round();
    String ms(int us) => (us / 1000).toStringAsFixed(1);
    final ok = pct <= 5;
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        widget.child,
        Positioned(
          top: MediaQuery.paddingOf(context).top + 6,
          left: 6,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Version $buildId · $fps img/s · $pct % lentes · UI ${ms(ui)} · GPU ${ms(gpu)} ms',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontFamily: Fonts.sans,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.none,
                  color: ok ? Palette.ok : Palette.alert,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
