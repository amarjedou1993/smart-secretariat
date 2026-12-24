import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Why nothing was heard.
enum Deaf { refused, offline, silence }

typedef EarEvents = ({
  /// The words so far.
  void Function(String words) onWords,

  /// Every way the sentence may have been heard, the likeliest first.
  void Function(List<String> heard) onEnd,
  void Function(Deaf why) onFail,
});

/// The microphone, for one sentence at a time.
abstract interface class Ear {
  Future<void> listen(EarEvents on);

  /// The person says they have finished: what was heard is used.
  Future<void> stop();

  /// Nobody waits for the answer any more.
  Future<void> cancel();
}

final earProvider = Provider<Ear>((ref) => PhoneEar());

/// The speech service of the device, in French.
class PhoneEar implements Ear {
  final _speech = SpeechToText();

  /// Nobody speaks for this long: the microphone closes.
  static const _patience = Duration(seconds: 9);

  /// After the last word.
  static const _pause = Duration(milliseconds: 1800);

  EarEvents? _on;
  var _words = const <String>[];
  Timer? _quiet;
  Timer? _tail;

  void _close(void Function(EarEvents on) tell) {
    final on = _on;
    if (on == null) return;
    _on = null;
    _quiet?.cancel();
    _tail?.cancel();
    tell(on);
  }

  void _end() => _close(
    (on) => _words.isEmpty ? on.onFail(Deaf.silence) : on.onEnd(_words),
  );

  @override
  Future<void> listen(EarEvents on) async {
    await cancel();
    _on = on;
    _words = const [];
    try {
      final ready = await _speech.initialize(
        onError: _onError,
        onStatus: _onStatus,
        // The office's tablet itself: no second question about headsets.
        options: [SpeechToText.androidNoBluetooth],
      );
      if (_on != on) return;
      if (!ready) {
        final allowed = await _speech.hasPermission;
        return _close((on) => on.onFail(allowed ? Deaf.offline : Deaf.refused));
      }
      _quiet = Timer(_patience, () {
        _close((on) => on.onFail(Deaf.silence));
        unawaited(_speech.cancel());
      });
      await _speech.listen(
        onResult: _onResult,
        listenOptions: SpeechListenOptions(
          localeId: 'fr_FR',
          listenMode: ListenMode.dictation,
          cancelOnError: true,
          listenFor: const Duration(seconds: 30),
        ),
      );
    } on Object {
      _close((on) => on.onFail(Deaf.offline));
    }
  }

  void _onResult(SpeechRecognitionResult r) {
    final on = _on;
    if (on == null) return;
    final heard = {
      for (final a in r.alternates)
        if (a.recognizedWords.trim() case final w when w.isNotEmpty) w,
    }.toList();
    if (heard.isEmpty) return;
    _quiet?.cancel();
    _words = heard;
    on.onWords(heard.first);
    if (r.finalResult) return _end();
    // Some services never say that the sentence is over.
    _tail?.cancel();
    _tail = Timer(_pause, () => unawaited(stop()));
  }

  void _onError(SpeechRecognitionError e) {
    // Words came before the trouble: they are used.
    if (_words.isNotEmpty) return _end();
    _close(
      (on) => on.onFail(switch (e.errorMsg) {
        'error_permission' || 'not-allowed' => Deaf.refused,
        'error_no_match' ||
        'error_speech_timeout' ||
        'no-speech' => Deaf.silence,
        _ => Deaf.offline,
      }),
    );
  }

  void _onStatus(String status) {
    // « done »: the last words have all been given.
    if (status == SpeechToText.doneStatus) _end();
  }

  @override
  Future<void> stop() async {
    await _speech.stop();
    // The final words follow at once, or not at all.
    _tail?.cancel();
    if (_on != null) _tail = Timer(const Duration(milliseconds: 1200), _end);
  }

  @override
  Future<void> cancel() async {
    final open = _on != null;
    _close((_) {});
    if (open) await _speech.cancel();
  }
}
