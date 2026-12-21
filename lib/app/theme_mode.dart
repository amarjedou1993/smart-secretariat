import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/scheme.dart';
import 'reception.dart' show minuteProvider;

/// How the app picks between ivory (day) and ink (night), asked by Amar on
/// 21 December 2026: automatic, or chosen by hand.
enum LookMode {
  /// Night from [nightFrom] to [nightTo] o'clock, ivory the rest of the day.
  auto,

  /// Follows the device's own dark mode setting.
  device,

  /// Always ivory.
  light,

  /// Always ink.
  night,
}

/// Hours of the automatic night (local time).
const nightFrom = 19;
const nightTo = 7;

/// Night by the clock: from 19:00 to 06:59.
bool isNightHour(DateTime t) => t.hour >= nightFrom || t.hour < nightTo;

/// The person's choice, kept on the device. Review builds can force it with
/// `--dart-define=LOOK_MODE=night` (or light, auto, device).
class LookModeController extends Notifier<LookMode> {
  static const _key = 'look_mode';
  static const _define = String.fromEnvironment('LOOK_MODE');

  /// Mode before any choice. Tests use [LookMode.light].
  static LookMode fallback = LookMode.auto;

  @override
  LookMode build() {
    final forced = LookMode.values.where((m) => m.name == _define);
    if (forced.isNotEmpty) return forced.first;
    _restore();
    return fallback;
  }

  Future<void> _restore() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      final mode = LookMode.values.where((m) => m.name == saved);
      if (mode.isNotEmpty && mode.first != state) state = mode.first;
    } on Object {
      // No storage (tests): keep the fallback.
    }
  }

  void set(LookMode mode) {
    state = mode;
    SharedPreferences.getInstance()
        .then((p) => p.setString(_key, mode.name))
        .ignore();
  }
}

final lookModeProvider = NotifierProvider<LookModeController, LookMode>(
  LookModeController.new,
);

/// The device's own light or dark setting, kept up to date by the app root.
class PlatformBrightness extends Notifier<Brightness> {
  @override
  Brightness build() =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness;

  void set(Brightness b) => state = b;
}

final platformBrightnessProvider =
    NotifierProvider<PlatformBrightness, Brightness>(PlatformBrightness.new);

/// The scheme to show now, from the mode, the hour and the device.
final schemeProvider = Provider<Scheme>((ref) {
  switch (ref.watch(lookModeProvider)) {
    case LookMode.light:
      return Scheme.ivoire;
    case LookMode.night:
      return Scheme.nuit;
    case LookMode.device:
      return ref.watch(platformBrightnessProvider) == Brightness.dark
          ? Scheme.nuit
          : Scheme.ivoire;
    case LookMode.auto:
      final night = ref.watch(minuteProvider.select(isNightHour));
      return night ? Scheme.nuit : Scheme.ivoire;
  }
});

/// Marks every element under [root] for rebuild: colours are read from
/// [Scheme.current] by plain getters, so a switch must repaint the whole
/// tree. State (scroll, forms, navigation) is kept.
void rebuildAll(Element root) {
  void visit(Element e) {
    e.markNeedsBuild();
    // Painters compare their own fields only: repaint them too.
    if (e is RenderObjectElement) e.renderObject.markNeedsPaint();
    e.visitChildren(visit);
  }

  root.visitChildren(visit);
}
