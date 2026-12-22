import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/announcer.dart';
import '../data/models.dart';
import 'providers.dart';

/// The sound of each kind of alert, chosen by each person.
final _mySoundsProvider = StreamProvider<Map<AlertType, String>>((ref) {
  final uid = ref.watch(currentUserProvider.select((u) => u.value?.uid));
  if (uid == null) return Stream.value(const {});
  return ref.watch(preferenceRepositoryProvider).watchSounds(uid);
});

final soundsProvider = Provider<Map<AlertType, String>>((ref) {
  final mine = ref.watch(_mySoundsProvider).value ?? const {};
  return {for (final t in AlertType.values) t: mine[t] ?? t.sound};
});

final soundServiceProvider = Provider<SoundService>(SoundService.new);

class SoundService {
  SoundService(this._ref);
  final Ref _ref;

  String of(AlertType t) => _ref.read(soundsProvider)[t]!;

  /// The sound chosen for [t], then [cue] said aloud when there is one.
  void ring(AlertType t, {Cue? cue, String? languageCode, int times = 2}) {
    final sound = of(t);
    if (sound == silentSound) return;
    final a = _ref.read(announcerProvider);
    if (cue != null) {
      a.say(cue, languageCode: languageCode!, times: times, sound: sound);
    } else {
      a.play(sound);
    }
  }

  Future<void> choose(AlertType t, String sound) async {
    final uid = _ref.read(currentUserProvider).value?.uid;
    if (uid == null) return;
    final all = {..._ref.read(soundsProvider), t: sound};
    await _ref.read(preferenceRepositoryProvider).saveSounds(uid, {
      for (final e in all.entries)
        if (e.value != e.key.sound) e.key: e.value,
    });
  }
}
