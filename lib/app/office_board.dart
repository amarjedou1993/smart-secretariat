import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'providers.dart';

/// The boxes the Minister or the SG can put on the big screen of their
/// office. The names are saved on the device: never rename one.
enum OfficeBox {
  now(min: (3, 2), small: (3, 2), medium: (5, 2), large: (6, 3)),
  decide(min: (3, 2), small: (3, 2), medium: (5, 4), large: (7, 5)),
  today(min: (3, 2), small: (3, 3), medium: (4, 4), large: (6, 6)),
  waiting(min: (2, 2), small: (3, 2), medium: (4, 3), large: (6, 4)),
  people(min: (2, 2), small: (3, 3), medium: (4, 3), large: (8, 2)),
  voice(min: (2, 1), small: (3, 1), medium: (4, 1), large: (4, 2)),
  clock(min: (2, 1), small: (2, 1), medium: (3, 2), large: (5, 3)),
  next(min: (2, 2), small: (3, 3), medium: (4, 4), large: (6, 5)),
  month(min: (3, 3), small: (3, 3), medium: (4, 4), large: (6, 5)),
  instructions(min: (2, 2), small: (3, 2), medium: (4, 4), large: (6, 5));

  const OfficeBox({
    required this.min,
    required this.small,
    required this.medium,
    required this.large,
  });

  /// Smallest size at which the box still says something.
  final (int, int) min;
  final (int, int) small;
  final (int, int) medium;
  final (int, int) large;
}

/// Where a box sits, in cells of the grid.
class BoxSpot {
  const BoxSpot(this.box, this.x, this.y, this.w, this.h);
  final OfficeBox box;
  final int x;
  final int y;
  final int w;
  final int h;

  int get right => x + w;
  int get bottom => y + h;

  BoxSpot at({int? x, int? y, int? w, int? h}) =>
      BoxSpot(box, x ?? this.x, y ?? this.y, w ?? this.w, h ?? this.h);

  bool crosses(BoxSpot o) =>
      o.box != box &&
      x < o.right &&
      o.x < right &&
      y < o.bottom &&
      o.y < bottom;

  @override
  bool operator ==(Object other) =>
      other is BoxSpot &&
      other.box == box &&
      other.x == x &&
      other.y == y &&
      other.w == w &&
      other.h == h;

  @override
  int get hashCode => Object.hash(box, x, y, w, h);

  @override
  String toString() => '${box.name}($x,$y ${w}x$h)';
}

/// The rules of the grid. Boxes never overlap and always rise to the top,
/// so whatever one does the screen stays tidy.
abstract final class BoardGrid {
  /// Columns lying flat, and upright.
  static const wide = 12;
  static const tall = 8;

  static int rows(List<BoxSpot> l) =>
      l.fold(0, (r, s) => math.max(r, s.bottom));

  /// Every box as high as it can go. [lead] is the box in hand, with the
  /// height (in half cells) that decides who goes over whom.
  static List<BoxSpot> settle(List<BoxSpot> spots, {(OfficeBox, int)? lead}) {
    int key(BoxSpot s) =>
        s.box == lead?.$1 ? lead!.$2 : 2 * s.y + s.h; // its middle
    final order = [...spots]
      ..sort((a, b) {
        final k = key(a).compareTo(key(b));
        if (k != 0) return k;
        if (a.box == lead?.$1) return -1;
        if (b.box == lead?.$1) return 1;
        return a.x.compareTo(b.x);
      });
    final done = <BoxSpot>[];
    for (final s in order) {
      var y = 0;
      for (final d in done) {
        if (s.x < d.right && d.x < s.right) y = math.max(y, d.bottom);
      }
      done.add(s.at(y: y));
    }
    return done;
  }

  /// [box] carried to cell ([x], [y]) from the arrangement [from].
  static List<BoxSpot> move(
    List<BoxSpot> from,
    OfficeBox box,
    int x,
    int y,
    int columns,
  ) {
    final old = from.firstWhere((s) => s.box == box);
    var to = old.at(x: x.clamp(0, columns - old.w), y: math.max(0, y));
    final met = [
      for (final s in from)
        if (s.crosses(to)) s,
    ];
    // Sideways, onto boxes that stood beside it: they change places.
    final beside =
        met.isNotEmpty &&
        met.every((s) => s.x >= old.right || s.right <= old.x);
    final moved = <OfficeBox, BoxSpot>{};
    if (beside) {
      final left = to.x < old.x;
      final start = met.map((s) => s.x).reduce(math.min);
      final end = met.map((s) => s.right).reduce(math.max);
      final span = left ? old.right - start : end - old.x;
      final others = end - start;
      if ((to.x - old.x).abs() * 2 < others) {
        // Not yet half way over them: nothing gives way.
        to = to.at(x: old.x);
      } else if (others + old.w <= span) {
        to = to.at(x: left ? start : end - old.w);
        for (final s in met) {
          moved[s.box] = s.at(
            x: left ? s.x - start + old.right - others : s.x - start + old.x,
          );
        }
      }
    }
    final key = to.y > old.y
        ? 2 * to.bottom
        : to.y < old.y
        ? 2 * to.y
        : 2 * to.y + to.h;
    return _tuck(
      from,
      settle(
        [for (final s in from) s.box == box ? to : moved[s.box] ?? s],
        lead: (box, key),
      ),
      box,
      columns,
    );
  }

  /// A box pushed under the screen takes a free place on it instead, when
  /// one is left that it fits.
  static List<BoxSpot> _tuck(
    List<BoxSpot> from,
    List<BoxSpot> to,
    OfficeBox lead,
    int columns,
  ) {
    final end = rows(from);
    var all = to;
    for (final s in to) {
      if (s.box == lead || s.bottom <= end) continue;
      final others = [
        for (final o in all)
          if (o.box != s.box) o,
      ];
      place:
      for (var y = 0; y + s.h <= end; y++) {
        for (var x = 0; x + s.w <= columns; x++) {
          final free = s.at(x: x, y: y);
          if (others.any(free.crosses)) continue;
          all = [...others, free];
          break place;
        }
      }
    }
    return settle(all);
  }

  /// [box] pulled to [w] by [h] cells. A neighbour gives up room while it
  /// can, as two halves of a screen do; otherwise it goes under.
  static List<BoxSpot> resize(
    List<BoxSpot> from,
    OfficeBox box,
    int w,
    int h,
    int columns,
  ) {
    final old = from.firstWhere((s) => s.box == box);
    final to = old.at(
      w: w.clamp(math.min(box.min.$1, columns), columns - old.x),
      h: h.clamp(box.min.$2, 12),
    );
    return _tuck(
      from,
      settle(
        [
          for (final s in from)
            if (s.box == box)
              to
            else if (!s.crosses(to))
              s
            else if (s.x >= old.right && s.right - to.right >= s.box.min.$1)
              s.at(x: to.right, w: s.right - to.right)
            else if (s.y >= old.bottom && s.bottom - to.bottom >= s.box.min.$2)
              s.at(y: to.bottom, h: s.bottom - to.bottom)
            else
              s,
        ],
        lead: (box, 2 * old.y),
      ),
      box,
      columns,
    );
  }

  /// One step with the menu, for whoever does not drag: past the nearest
  /// box that way, or one cell when nothing stands there.
  static List<BoxSpot> step(
    List<BoxSpot> from,
    OfficeBox box,
    int dx,
    int dy,
    int columns,
  ) {
    final s = from.firstWhere((s) => s.box == box);
    if (dx != 0) {
      final side = [
        for (final o in from)
          if (o.y < s.bottom &&
              s.y < o.bottom &&
              (dx > 0 ? o.x >= s.right : o.right <= s.x))
            o,
      ]..sort((a, b) => dx > 0 ? a.x - b.x : b.right - a.right);
      final near = side.firstOrNull;
      final gap = near == null
          ? 1
          : (dx > 0 ? near.x - s.right : s.x - near.right);
      if (near == null || gap > 0) {
        return move(from, box, s.x + dx, s.y, columns);
      }
      final x = dx > 0 ? near.right - s.w : near.x;
      return move(from, box, x, s.y, columns);
    }
    final stack = [
      for (final o in from)
        if (o.x < s.right &&
            s.x < o.right &&
            (dy > 0 ? o.y >= s.bottom : o.bottom <= s.y))
          o,
    ]..sort((a, b) => dy > 0 ? a.y - b.y : b.bottom - a.bottom);
    final near = stack.firstOrNull;
    if (near == null) return from;
    return move(from, box, s.x, dy > 0 ? s.y + near.h : near.y, columns);
  }

  /// [box] at the first free place, reading from the top.
  static List<BoxSpot> add(List<BoxSpot> from, OfficeBox box, int columns) {
    final w = math.min(box.medium.$1, columns);
    final end = rows(from);
    for (final (bw, bh) in [(w, box.medium.$2), box.small]) {
      for (var y = 0; y + bh <= end; y++) {
        for (var x = 0; x + bw <= columns; x++) {
          final s = BoxSpot(box, x, y, bw, bh);
          if (!from.any(s.crosses)) return settle([...from, s]);
        }
      }
    }
    return settle([...from, BoxSpot(box, 0, end, w, box.medium.$2)]);
  }

  static List<BoxSpot> remove(List<BoxSpot> from, OfficeBox box) => settle([
    for (final s in from)
      if (s.box != box) s,
  ]);
}

/// The arrangement one starts with: what a head of office asks first, on
/// one screen without scrolling.
const boardStart = <int, List<BoxSpot>>{
  BoardGrid.wide: [
    BoxSpot(OfficeBox.now, 0, 0, 5, 2),
    BoxSpot(OfficeBox.decide, 0, 2, 5, 4),
    BoxSpot(OfficeBox.today, 5, 0, 4, 4),
    BoxSpot(OfficeBox.waiting, 5, 4, 4, 2),
    BoxSpot(OfficeBox.clock, 9, 0, 3, 2),
    BoxSpot(OfficeBox.people, 9, 2, 3, 3),
    BoxSpot(OfficeBox.voice, 9, 5, 3, 1),
  ],
  BoardGrid.tall: [
    BoxSpot(OfficeBox.now, 0, 0, 5, 2),
    BoxSpot(OfficeBox.clock, 5, 0, 3, 2),
    BoxSpot(OfficeBox.decide, 0, 2, 8, 4),
    BoxSpot(OfficeBox.today, 0, 6, 4, 4),
    BoxSpot(OfficeBox.people, 4, 6, 4, 3),
    BoxSpot(OfficeBox.voice, 4, 9, 4, 1),
  ],
};

/// Screens the big layout is offered on: a big tablet either way up, a
/// wall screen, a computer. A small tablet keeps the usual home.
bool isBigScreen(Size s) => s.shortestSide >= 640 && s.longestSide >= 1000;

/// How much everything grows on a wall screen: the layout is drawn as on a
/// big tablet, then enlarged whole, so nothing moves out of place.
double bigScreenScale(Size s) {
  if (!isBigScreen(s)) return 1;
  final flat = s.width >= s.height;
  final k = flat
      ? math.min(s.width / 1280, s.height / 760)
      : math.min(s.width / 834, s.height / 1194);
  return k.clamp(1.0, 4.0);
}

/// What this device remembers for each person who signs in on it: a wall
/// screen and a tablet each keep their own arrangement.
abstract final class OfficeBoardPref {
  static SharedPreferences? _store;
  static final _memory = <String, String>{};

  static Future<void> load() async {
    try {
      _store = await SharedPreferences.getInstance();
    } on Object {
      _store = null; // No storage (tests).
    }
  }

  static String? _read(String key) => _memory[key] ?? _store?.getString(key);

  static void _write(String key, String value) {
    _memory[key] = value;
    _store?.setString(key, value).ignore();
  }

  static void forget() => _memory.clear();
}

final _meProvider = Provider<String?>(
  (ref) => ref.watch(currentUserProvider.select((u) => u.value?.uid)),
);

/// True once this person chose the big-screen layout on this device.
final officeBoardOnProvider = NotifierProvider<OfficeBoardOn, bool>(
  OfficeBoardOn.new,
);

class OfficeBoardOn extends Notifier<bool> {
  /// Review builds: `--dart-define=OFFICE_BOARD=true`.
  static const _define = bool.fromEnvironment('OFFICE_BOARD');

  String get _key => 'office_board_on_${ref.read(_meProvider)}';

  @override
  bool build() {
    final me = ref.watch(currentUserProvider.select((u) => u.value?.role));
    ref.watch(_meProvider);
    if (!(me?.isPrincipal ?? false)) return false;
    final saved = OfficeBoardPref._read(_key);
    return saved == null ? _define : saved == '1';
  }

  void set(bool on) {
    OfficeBoardPref._write(_key, on ? '1' : '0');
    state = on;
  }
}

/// The arrangement for a number of columns, kept on the device.
final officeBoardProvider =
    NotifierProvider.family<OfficeBoard, List<BoxSpot>, int>(OfficeBoard.new);

class OfficeBoard extends Notifier<List<BoxSpot>> {
  OfficeBoard(this.columns);
  final int columns;

  String get _key => 'office_board_${columns}_${ref.read(_meProvider)}';
  List<BoxSpot> get start => boardStart[columns]!;

  @override
  List<BoxSpot> build() {
    ref.watch(_meProvider);
    return decode(OfficeBoardPref._read(_key), columns) ?? start;
  }

  void set(List<BoxSpot> spots) {
    state = spots;
    OfficeBoardPref._write(_key, encode(spots));
  }

  static String encode(List<BoxSpot> l) => jsonEncode([
    for (final s in l) [s.box.name, s.x, s.y, s.w, s.h],
  ]);

  /// Null when nothing usable was saved. A box this version does not know
  /// is left out; sizes are brought back inside the grid.
  static List<BoxSpot>? decode(String? saved, int columns) {
    if (saved == null) return null;
    try {
      final spots = <OfficeBox, BoxSpot>{};
      for (final e in jsonDecode(saved) as List) {
        final [name as String, x as int, y as int, w as int, h as int] =
            e as List;
        final box = OfficeBox.values.where((b) => b.name == name).firstOrNull;
        if (box == null) continue;
        final width = w.clamp(box.min.$1, columns);
        spots[box] = BoxSpot(
          box,
          x.clamp(0, columns - width),
          y.clamp(0, 200),
          width,
          h.clamp(box.min.$2, 12),
        );
      }
      return BoardGrid.settle([...spots.values]);
    } on Object {
      return null;
    }
  }
}
