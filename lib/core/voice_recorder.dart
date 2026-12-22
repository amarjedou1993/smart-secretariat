import 'dart:async';
import 'dart:io' show Directory, File;
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:record/record.dart';

import '../app/staff.dart' show VoiceNote;

/// True while a voice instruction is being recorded: banners wait, so that
/// nothing covers the microphone and its stop button.
final voiceRecording = ValueNotifier<bool>(false);

/// Longest spoken instruction. At 32 kbit/s it stays under the demo's file
/// limit.
const maxVoiceSeconds = 180;

/// Recordings in one instruction, as on the server.
const maxRecordings = 10;

/// The microphone, for spoken instructions.
abstract interface class VoiceRecorder {
  /// False when the person refuses the microphone.
  Future<bool> start();

  /// How loud it is now, 0 to 1, about ten times a second.
  Stream<double> get level;

  /// What was recorded, or null when there is nothing to hear.
  Future<VoiceNote?> stop();

  Future<void> cancel();
  Future<void> dispose();
}

final voiceRecorderProvider = Provider.autoDispose<VoiceRecorder>((ref) {
  final r = DeviceVoiceRecorder();
  ref.onDispose(r.dispose);
  return r;
});

class DeviceVoiceRecorder implements VoiceRecorder {
  final _rec = AudioRecorder();
  final _watch = Stopwatch();

  @override
  Future<bool> start() async {
    if (!await _rec.hasPermission()) return false;
    final aac = await _rec.isEncoderSupported(AudioEncoder.aacLc);
    final name = 'voice-${DateTime.now().microsecondsSinceEpoch}.m4a';
    await _rec.start(
      RecordConfig(
        encoder: aac ? AudioEncoder.aacLc : AudioEncoder.opus,
        bitRate: 32000,
        sampleRate: aac ? 22050 : 48000,
        numChannels: 1,
        noiseSuppress: true,
        autoGain: true,
      ),
      path: kIsWeb ? '' : '${Directory.systemTemp.path}/$name',
    );
    _watch
      ..reset()
      ..start();
    return true;
  }

  @override
  Stream<double> get level => _rec
      .onAmplitudeChanged(const Duration(milliseconds: 100))
      // From -45 dB (a quiet room) to 0.
      .map((a) => ((a.current + 45) / 45).clamp(0.0, 1.0));

  @override
  Future<VoiceNote?> stop() async {
    _watch.stop();
    final path = await _rec.stop();
    if (path == null) return null;
    final bytes = await XFile(path).readAsBytes();
    if (!kIsWeb) await File(path).delete();
    if (bytes.isEmpty) return null;
    return (
      bytes: bytes,
      mime: soundMime(bytes),
      seconds: max(1, (_watch.elapsedMilliseconds / 1000).round()),
    );
  }

  @override
  Future<void> cancel() async {
    _watch.stop();
    await _rec.cancel();
  }

  @override
  Future<void> dispose() => _rec.dispose();
}

/// What a recording is, from its first bytes.
String soundMime(Uint8List b) {
  bool at(int i, String s) =>
      b.length >= i + s.length &&
      String.fromCharCodes(b.sublist(i, i + s.length)) == s;
  if (at(4, 'ftyp')) return 'audio/mp4';
  if (at(0, 'OggS')) return 'audio/ogg';
  if (at(0, 'RIFF')) return 'audio/wav';
  return 'audio/webm';
}

/// Who may be heard now: the bar that plays, or nobody while the microphone
/// is open. The others pause.
final voiceFloorProvider = Provider((ref) {
  final floor = ValueNotifier<Object?>(null);
  ref.onDispose(floor.dispose);
  return floor;
});

/// Plays one recording at a time.
abstract interface class VoicePlayer {
  Future<void> play(Uint8List bytes);
  Future<void> pause();
  Future<void> resume();
  Stream<Duration> get position;
  Stream<void> get ended;
  Future<void> dispose();
}

final voicePlayerProvider = Provider<VoicePlayer Function()>(
  (ref) => DeviceVoicePlayer.new,
);

class DeviceVoicePlayer implements VoicePlayer {
  final _p = AudioPlayer();

  @override
  Future<void> play(Uint8List bytes) =>
      _p.play(BytesSource(bytes, mimeType: soundMime(bytes)));
  @override
  Future<void> pause() => _p.pause();
  @override
  Future<void> resume() => _p.resume();
  @override
  Stream<Duration> get position => _p.onPositionChanged;
  @override
  Stream<void> get ended => _p.onPlayerComplete;
  @override
  Future<void> dispose() => _p.dispose();
}
