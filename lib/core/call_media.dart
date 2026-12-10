import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

/// The audio side of a voice call, kept apart from the call records so the
/// screens and the tests never touch WebRTC directly.
abstract class CallMedia {
  /// Network candidates this device finds, to send to the other side.
  Stream<Map<String, Object?>> get candidates;

  /// True once the two devices hear each other; false if the link drops.
  Stream<bool> get connected;

  /// Caller: opens the microphone and describes the connection it offers.
  Future<Map<String, Object?>> offer();

  /// Callee: opens the microphone and answers the caller's [offer].
  Future<Map<String, Object?>> answerTo(Map<String, Object?> offer);

  /// Caller: takes in the callee's answer.
  Future<void> accept(Map<String, Object?> answer);

  Future<void> addCandidate(Map<String, Object?> candidate);

  void mute(bool on);

  /// Loudspeaker on or off (phones; tablets and the web ignore it).
  Future<void> speaker(bool on);

  Future<void> close();
}

/// Real audio between two devices. On the ministry's network the devices
/// find each other directly; [iceServers] adds a public STUN server for the
/// demo over the internet.
class WebRtcMedia implements CallMedia {
  WebRtcMedia({this.iceServers = const []});

  final List<Map<String, Object?>> iceServers;

  RTCPeerConnection? _pc;
  MediaStream? _mic;
  RTCVideoRenderer? _out;
  final _candidates = StreamController<Map<String, Object?>>.broadcast();
  final _connected = StreamController<bool>.broadcast();
  final _early = <RTCIceCandidate>[];
  bool _remoteSet = false;

  @override
  Stream<Map<String, Object?>> get candidates => _candidates.stream;

  @override
  Stream<bool> get connected => _connected.stream;

  Future<RTCPeerConnection> _open() async {
    _mic = await navigator.mediaDevices.getUserMedia({
      'audio': {
        'echoCancellation': true,
        'noiseSuppression': true,
        'autoGainControl': true,
      },
      'video': false,
    });
    final pc = await createPeerConnection({
      'iceServers': iceServers,
      'sdpSemantics': 'unified-plan',
    });
    for (final t in _mic!.getAudioTracks()) {
      await pc.addTrack(t, _mic!);
    }
    pc.onIceCandidate = (c) {
      if (c.candidate == null) return;
      _candidates.add({
        'candidate': c.candidate,
        'sdpMid': c.sdpMid,
        'sdpMLineIndex': c.sdpMLineIndex,
      });
    };
    pc.onIceConnectionState = (s) {
      switch (s) {
        case RTCIceConnectionState.RTCIceConnectionStateConnected:
        case RTCIceConnectionState.RTCIceConnectionStateCompleted:
          _connected.add(true);
        case RTCIceConnectionState.RTCIceConnectionStateFailed:
        case RTCIceConnectionState.RTCIceConnectionStateDisconnected:
          _connected.add(false);
        default:
      }
    };
    pc.onTrack = (e) async {
      // The browser plays the other side's voice through a hidden element.
      if (!kIsWeb || e.streams.isEmpty) return;
      _out ??= RTCVideoRenderer();
      await _out!.initialize();
      _out!.srcObject = e.streams.first;
    };
    return _pc = pc;
  }

  Map<String, Object?> _desc(RTCSessionDescription d) => {
    'type': d.type,
    'sdp': d.sdp,
  };

  RTCSessionDescription _parse(Map<String, Object?> m) =>
      RTCSessionDescription(m['sdp'] as String?, m['type'] as String?);

  Future<void> _remote(Map<String, Object?> m) async {
    await _pc!.setRemoteDescription(_parse(m));
    _remoteSet = true;
    for (final c in _early) {
      await _pc!.addCandidate(c);
    }
    _early.clear();
  }

  @override
  Future<Map<String, Object?>> offer() async {
    final pc = await _open();
    final o = await pc.createOffer({'offerToReceiveAudio': true});
    await pc.setLocalDescription(o);
    return _desc(o);
  }

  @override
  Future<Map<String, Object?>> answerTo(Map<String, Object?> offer) async {
    final pc = await _open();
    await _remote(offer);
    final a = await pc.createAnswer({'offerToReceiveAudio': true});
    await pc.setLocalDescription(a);
    return _desc(a);
  }

  @override
  Future<void> accept(Map<String, Object?> answer) => _remote(answer);

  @override
  Future<void> addCandidate(Map<String, Object?> m) async {
    final c = RTCIceCandidate(
      m['candidate'] as String?,
      m['sdpMid'] as String?,
      (m['sdpMLineIndex'] as num?)?.toInt(),
    );
    if (!_remoteSet || _pc == null) {
      _early.add(c);
    } else {
      await _pc!.addCandidate(c);
    }
  }

  @override
  void mute(bool on) {
    for (final t in _mic?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = !on;
    }
  }

  @override
  Future<void> speaker(bool on) async {
    if (kIsWeb) return;
    try {
      await Helper.setSpeakerphoneOn(on);
    } on Object {
      // A device without an earpiece: always loud.
    }
  }

  @override
  Future<void> close() async {
    for (final t in _mic?.getTracks() ?? const <MediaStreamTrack>[]) {
      await t.stop();
    }
    await _mic?.dispose();
    await _pc?.close();
    _out?.srcObject = null;
    await _out?.dispose();
    _pc = null;
    await _candidates.close();
    await _connected.close();
  }
}

/// Stand-in audio for the demo build without a server and for the tests:
/// it « connects » a moment after both sides agree.
class FakeCallMedia implements CallMedia {
  FakeCallMedia({this.delay = const Duration(milliseconds: 600)});
  final Duration delay;

  final _candidates = StreamController<Map<String, Object?>>.broadcast();
  final _connected = StreamController<bool>.broadcast();
  bool muted = false;
  bool loud = false;
  bool closed = false;

  void _connectSoon() => Timer(delay, () {
    if (!closed) _connected.add(true);
  });

  @override
  Stream<Map<String, Object?>> get candidates => _candidates.stream;

  @override
  Stream<bool> get connected => _connected.stream;

  @override
  Future<Map<String, Object?>> offer() async {
    scheduleMicrotask(
      () => _candidates.add({'candidate': 'fake-caller', 'sdpMLineIndex': 0}),
    );
    return {'type': 'offer', 'sdp': 'fake'};
  }

  @override
  Future<Map<String, Object?>> answerTo(Map<String, Object?> offer) async {
    _connectSoon();
    return {'type': 'answer', 'sdp': 'fake'};
  }

  @override
  Future<void> accept(Map<String, Object?> answer) async => _connectSoon();

  @override
  Future<void> addCandidate(Map<String, Object?> candidate) async {}

  @override
  void mute(bool on) => muted = on;

  @override
  Future<void> speaker(bool on) async => loud = on;

  @override
  Future<void> close() async {
    closed = true;
    await _candidates.close();
    await _connected.close();
  }
}
