import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How pressing a sound is, from calm to urgent.
enum Tone {
  /// One warm bell: an update, an answer.
  soft,

  /// Two rising notes: something new that needs action.
  call,

  /// A short three-note figure: the alerts that are also spoken.
  urgent,
}

/// The alerts said aloud. Each one is a short phrase recorded by a real
/// person in Arabic and French: assets/voice/<ar|fr>/<file>.m4a (see
/// assets/voice/README.md for the script). Until a clip exists, the alert
/// plays its chime only: the app never falls back to a synthetic voice.
enum Cue {
  visitorDiplomat('visitor_diplomat'),
  visitorVip('visitor_vip'),
  visitorSpecial('visitor_special'),
  summon('summon'),
  summonSg('summon_sg'),
  folderVeryUrgent('folder_very_urgent'),
  meetingRequestUrgent('meeting_request_urgent'),
  meetingSoon('meeting_soon');

  const Cue(this.file);
  final String file;

  /// The spoken cue for a visitor category that rings the minister.
  static Cue visitor(String? categoryId) => switch (categoryId) {
    'diplomat' => Cue.visitorDiplomat,
    'vip' => Cue.visitorVip,
    _ => Cue.visitorSpecial,
  };
}

abstract class Announcer {
  Future<void> chime([Tone tone = Tone.soft]) => play(tone.name);

  /// One of the sounds in assets/sounds, by name.
  Future<void> play(String sound);

  /// [sound], then the recorded phrase [times] times.
  Future<void> say(
    Cue cue, {
    required String languageCode,
    int times = 2,
    String sound = 'urgent',
  });

  /// Stops what is playing.
  Future<void> stop();
}

final announcerProvider = Provider<Announcer>((ref) {
  final a = DeviceAnnouncer();
  ref.onDispose(a.dispose);
  return a;
});

class DeviceAnnouncer extends Announcer {
  final _player = AudioPlayer();
  int _generation = 0;
  Set<String>? _clips;

  Future<Set<String>> _available() async {
    if (_clips case final c?) return c;
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      return _clips = manifest
          .listAssets()
          .where((a) => a.startsWith('assets/voice/'))
          .map((a) => a.substring('assets/'.length))
          .toSet();
    } on Object {
      return _clips = {};
    }
  }

  bool _contextSet = false;

  Future<void> _play(String asset) async {
    if (!_contextSet) {
      _contextSet = true;
      // Alerts sound on the alarm stream: they are heard even when the
      // media volume is down (the usual state of an office phone), and
      // music or a video lowers while they play.
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await _player.setAudioContext(
          AudioContext(
            android: const AudioContextAndroid(
              contentType: AndroidContentType.sonification,
              usageType: AndroidUsageType.alarm,
              audioFocus: AndroidAudioFocus.gainTransientMayDuck,
            ),
          ),
        );
      }
    }
    await _player.stop();
    await _player.play(AssetSource(asset), volume: 1);
  }

  Future<void> _playToEnd(String asset) async {
    final done = _player.onPlayerComplete.first;
    await _play(asset);
    await done.timeout(const Duration(seconds: 8), onTimeout: () {});
  }

  @override
  Future<void> play(String sound) async {
    try {
      await _play('sounds/$sound.wav');
    } on Object {
      // No audio output: the visual alert remains.
    }
  }

  @override
  Future<void> say(
    Cue cue, {
    required String languageCode,
    int times = 2,
    String sound = 'urgent',
  }) async {
    // A newer alert cancels the one still playing.
    final run = ++_generation;
    final lang = languageCode == 'ar' ? 'ar' : 'fr';
    final clips = await _available();
    final clip = ['m4a', 'mp3', 'wav']
        .map((ext) => 'voice/$lang/${cue.file}.$ext')
        .where(clips.contains)
        .firstOrNull;
    try {
      if (clip == null) {
        await _play('sounds/$sound.wav');
        return;
      }
      await _playToEnd('sounds/$sound.wav');
      for (var i = 0; i < times && run == _generation; i++) {
        if (i > 0) {
          await Future<void>.delayed(const Duration(milliseconds: 600));
        }
        if (run != _generation) break;
        await _playToEnd(clip);
      }
    } on Object {
      // No audio output: the visual alert remains.
    }
  }

  @override
  Future<void> stop() async {
    _generation++;
    try {
      await _player.stop();
    } on Object {
      // Nothing was playing.
    }
  }

  Future<void> dispose() async {
    _generation++;
    await _player.dispose();
  }
}

/// Silent announcer for tests and design-review builds.
class SilentAnnouncer extends Announcer {
  final spoken = <String>[];

  /// The sounds rung without words, in order.
  final played = <String>[];
  int chimes = 0;

  @override
  Future<void> play(String sound) async {
    chimes++;
    played.add(sound);
  }

  @override
  Future<void> say(
    Cue cue, {
    required String languageCode,
    int times = 2,
    String sound = 'urgent',
  }) async => spoken.add('$languageCode:${cue.file}');

  @override
  Future<void> stop() async {}
}
