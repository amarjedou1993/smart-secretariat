import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';

/// A column whose keyed children fold away when they leave (accepted,
/// signed, handed back) and unfold when they arrive, instead of jumping.
///
/// Every child needs a unique [Key]. The first build shows the children as
/// they are. Exits run faster than entries; reduced motion turns both off.
class AnimatedItems extends StatefulWidget {
  const AnimatedItems({super.key, required this.children, this.gap = 0});

  final List<Widget> children;

  /// Space under each child, folded together with it.
  final double gap;

  @override
  State<AnimatedItems> createState() => _AnimatedItemsState();
}

class _Entry {
  _Entry(this.key, this.child, this.controller);
  final Key key;
  Widget child;
  final AnimationController controller;
  bool leaving = false;
}

class _AnimatedItemsState extends State<AnimatedItems>
    with TickerProviderStateMixin {
  static const _enter = Duration(milliseconds: 300);
  static const _exit = Duration(milliseconds: 200);

  final List<_Entry> _entries = [];

  /// A long list arrives a few rows per picture, from the top: made all at
  /// once, it held up the opening of its page.
  int _made = 6;

  void _more() {
    if (_made >= _entries.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _made < _entries.length) setState(() => _made += 4);
    });
  }

  @override
  void initState() {
    super.initState();
    for (final c in widget.children) {
      _entries.add(_Entry(c.key!, c, _controller(1)));
    }
  }

  AnimationController _controller(double value) => AnimationController(
    vsync: this,
    duration: _enter,
    reverseDuration: _exit,
    value: value,
  );

  @override
  void didUpdateWidget(AnimatedItems old) {
    super.didUpdateWidget(old);
    final still = MediaQuery.disableAnimationsOf(context);
    final next = {for (final c in widget.children) c.key!: c};
    // Leavers fold away where they stood.
    for (final e in _entries) {
      final c = next[e.key];
      if (c != null) {
        e.child = c;
        if (e.leaving) {
          e.leaving = false;
          e.controller.forward();
        }
      } else if (!e.leaving) {
        e.leaving = true;
        if (still) {
          e.controller.value = 0;
        } else {
          e.controller.reverse().whenComplete(() => _drop(e));
        }
      }
    }
    // Rebuild the order from the new list, keeping leavers in place.
    final known = {for (final e in _entries) e.key: e};
    final ordered = <_Entry>[];
    var cursor = 0;
    for (final c in widget.children) {
      // Carry over leavers that sat before this child.
      while (cursor < _entries.length && _entries[cursor].leaving) {
        ordered.add(_entries[cursor++]);
      }
      final e = known[c.key!];
      if (e != null) {
        ordered.add(e);
        if (cursor < _entries.length && _entries[cursor] == e) cursor++;
      } else {
        final added = _Entry(c.key!, c, _controller(still ? 1 : 0));
        if (!still) added.controller.forward();
        ordered.add(added);
      }
    }
    for (final e in _entries) {
      if (e.leaving && !ordered.contains(e)) ordered.add(e);
    }
    _entries
      ..clear()
      ..addAll(ordered);
    // Reduced motion: leavers go at once, no fold.
    if (still) {
      for (final e in [..._entries.where((e) => e.leaving)]) {
        _entries.remove(e);
        e.controller.dispose();
      }
    }
  }

  void _drop(_Entry e) {
    if (!mounted || !e.leaving) return;
    setState(() => _entries.remove(e));
    e.controller.dispose();
  }

  @override
  void dispose() {
    for (final e in _entries) {
      e.controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _more();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in _entries.take(_made))
          KeyedSubtree(
            key: e.key,
            child: _Fold(
              animation: e.controller,
              leaving: e.leaving,
              child: Padding(
                padding: EdgeInsets.only(bottom: widget.gap),
                child: e.child,
              ),
            ),
          ),
      ],
    );
  }
}

class _Fold extends StatefulWidget {
  const _Fold({
    required this.animation,
    required this.leaving,
    required this.child,
  });
  final Animation<double> animation;
  final bool leaving;
  final Widget child;

  @override
  State<_Fold> createState() => _FoldState();
}

class _FoldState extends State<_Fold> {
  late final CurvedAnimation _size = CurvedAnimation(
    parent: widget.animation,
    curve: Motion.out,
    reverseCurve: Curves.easeInCubic,
  );
  // Fade leads the fold on the way out, trails it on the way in.
  late final CurvedAnimation _fade = CurvedAnimation(
    parent: widget.animation,
    curve: const Interval(.3, 1, curve: Curves.easeOut),
    reverseCurve: const Interval(.4, 1, curve: Curves.easeIn),
  );
  late final Animation<double> _scale = Tween(
    begin: .97,
    end: 1.0,
  ).animate(_size);

  @override
  void dispose() {
    _size.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: widget.leaving,
      child: SizeTransition(
        sizeFactor: _size,
        axisAlignment: -1,
        child: FadeTransition(
          opacity: _fade,
          child: ScaleTransition(scale: _scale, child: widget.child),
        ),
      ),
    );
  }
}
