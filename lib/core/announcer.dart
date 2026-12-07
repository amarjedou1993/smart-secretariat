import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Spoken announcements on the tablets: a chime, then a short sentence said
/// twice ("Visiteur VIP"), in the interface language. Uses the device's own
/// text-to-speech engine, so it works without internet once the French and
/// Arabic voices are installed on the tablet.
abstract interface class Announcer {
  Future<void> chime();
  Future<void> announce(
    String text, {
    required String languageCode,
    int times = 2,
  });

  /// Stops what is being said.
  Future<void> stop();
}

final announcerProvider = Provider<Announcer>((ref) {
  final a = DeviceAnnouncer();
  ref.onDispose(a.dispose);
  return a;
});

class DeviceAnnouncer implements Announcer {
  final _player = AudioPlayer();
  FlutterTts? _tts;
  int _generation = 0;

  @override
  Future<void> chime() async {
    try {
      await _player.stop();
      await _player.play(AssetSource('sounds/chime.wav'), volume: 1);
    } on Object {
      // No audio output: the visual alert remains.
    }
  }

  @override
  Future<void> announce(
    String text, {
    required String languageCode,
    int times = 2,
  }) async {
    // A newer announcement cancels the one still speaking.
    final run = ++_generation;
    await chime();
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    try {
      final tts = _tts ??= FlutterTts();
      await tts.stop();
      await tts.awaitSpeakCompletion(true);
      await tts.setLanguage(languageCode == 'ar' ? 'ar' : 'fr-FR');
      await tts.setSpeechRate(.45);
      await tts.setPitch(1);
      for (var i = 0; i < times && run == _generation; i++) {
        await tts.speak(text);
        await Future<void>.delayed(const Duration(milliseconds: 700));
      }
    } on Object {
      // No voice for this language on the device: the chime and the screen
      // still alert the minister.
    }
  }

  @override
  Future<void> stop() async {
    _generation++;
    try {
      await _tts?.stop();
    } on Object {
      // Nothing was speaking.
    }
  }

  Future<void> dispose() async {
    _generation++;
    await _player.dispose();
    await _tts?.stop();
  }
}

/// Silent announcer for tests and design-review builds.
class SilentAnnouncer implements Announcer {
  final spoken = <String>[];
  int chimes = 0;

  @override
  Future<void> chime() async => chimes++;

  @override
  Future<void> announce(
    String text, {
    required String languageCode,
    int times = 2,
  }) async => spoken.add('$languageCode:$text');

  @override
  Future<void> stop() async {}
}
