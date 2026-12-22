import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/announcer.dart';
import '../core/call_media.dart';
import '../data/models.dart';
import 'admin.dart';
import 'providers.dart';
import 'sounds.dart';

/// Voice calls between the offices' devices (module « Appels »).
///
/// Lines: each person answers on their own id; each secretariat answers on
/// its office's desk line, so a call to « Secrétariat du Ministre » rings on
/// whichever device the secretary uses.

String deskLine(Office o) => 'desk-${o.hostId}';

/// The lines that ring on this account's devices.
Set<String> linesOf(AppUser u) => {
  if (u.role.isDesk) deskLine(u.role.office!),
  if (!u.role.isDesk && u.personId.isNotEmpty) u.personId,
};

/// The line this account calls from (where a call back reaches it).
String lineOf(AppUser u) => u.role.isDesk
    ? deskLine(u.role.office!)
    : (u.personId.isNotEmpty ? u.personId : 'uid-${u.uid}');

/// The heads of office and their secretaries place calls; anyone may call
/// back a call they received.
bool canPlaceCalls(Role r) => r.isPrincipal || r.isDesk || r == Role.superAdmin;

/// How long a call rings before it counts as missed.
const callRingFor = Duration(seconds: 30);

/// The STUN server lets two devices find each other across the internet in
/// the Firebase demo; on the ministry's own network they meet directly.
const _demoIceServers = [
  {'urls': 'stun:stun.l.google.com:19302'},
];

final callMediaFactoryProvider = Provider<CallMedia Function()>(
  (ref) => switch (ref.watch(backendProvider)) {
    Backend.firebase => () => WebRtcMedia(iceServers: _demoIceServers),
    Backend.server => WebRtcMedia.new,
    Backend.fake => FakeCallMedia.new,
  },
);

final _callsOnProvider = Provider<bool>(
  (ref) => ref.watch(moduleOnProvider(AppModule.calls)),
);

/// This account's calls of the last 7 days, newest first.
final myCallsProvider = StreamProvider<List<VoiceCall>>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null || !ref.watch(_callsOnProvider)) {
    return Stream.value(const []);
  }
  final lines = linesOf(user);
  final now = ref.read(clockProvider)();
  final from = DateTime(now.year, now.month, now.day - 7);
  return ref
      .watch(callRepositoryProvider)
      .watchSince(from)
      .map(
        (all) => [
          for (final c in all)
            if (c.fromUid == user.uid || lines.contains(c.toLine)) c,
        ],
      );
});

/// Missed calls to this account not looked at yet (badge on « Appels »).
final missedCallsProvider = Provider<List<VoiceCall>>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null) return const [];
  final lines = linesOf(user);
  final seen = ref.watch(callsSeenAtProvider);
  return [
    for (final c in ref.watch(myCallsProvider).value ?? const <VoiceCall>[])
      if (lines.contains(c.toLine) &&
          c.status == CallStatus.missed &&
          (seen == null || c.createdAt.isAfter(seen)))
        c,
  ];
});

/// When the person last opened « Appels » (missed calls before it are read).
final callsSeenAtProvider = NotifierProvider<_SeenAt, DateTime?>(_SeenAt.new);

class _SeenAt extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;
  void markSeen(DateTime at) => state = at;
}

enum CallPhase {
  /// Outgoing, the other side rings.
  dialing,

  /// Incoming, this device rings.
  incoming,

  /// Answered, the audio is being connected.
  connecting,

  /// Talking.
  live,

  /// Over: the screen shows how it ended, then closes.
  ended,
}

class CallSession {
  const CallSession({
    required this.call,
    required this.outgoing,
    required this.phase,
    this.muted = false,
    this.speaker = true,
    this.liveSince,
    this.endedAs,
    this.minimized = false,
  });

  final VoiceCall call;
  final bool outgoing;
  final CallPhase phase;
  final bool muted;
  final bool speaker;
  final DateTime? liveSince;
  final CallStatus? endedAs;
  final bool minimized;

  /// The person on the other side.
  String get otherName => outgoing ? call.toName : call.fromName;
  String get otherLine => outgoing ? call.toLine : call.fromLine;

  CallSession copyWith({
    VoiceCall? call,
    CallPhase? phase,
    bool? muted,
    bool? speaker,
    DateTime? liveSince,
    CallStatus? endedAs,
    bool? minimized,
  }) => CallSession(
    call: call ?? this.call,
    outgoing: outgoing,
    phase: phase ?? this.phase,
    muted: muted ?? this.muted,
    speaker: speaker ?? this.speaker,
    liveSince: liveSince ?? this.liveSince,
    endedAs: endedAs ?? this.endedAs,
    minimized: minimized ?? this.minimized,
  );
}

final callControllerProvider = NotifierProvider<CallController, CallSession?>(
  CallController.new,
);

/// The one call this device is in (or ringing for), and its actions.
class CallController extends Notifier<CallSession?> {
  CallMedia? _media;
  final _subs = <StreamSubscription<Object?>>[];
  final _added = <String>{};
  Timer? _ring;
  Timer? _timeout;
  Timer? _close;

  /// Calls this device already handled (so a ringing record is shown once).
  final handled = <String>{};

  @override
  CallSession? build() {
    ref.onDispose(_release);
    return null;
  }

  DateTime _now() => ref.read(clockProvider)();

  bool get busy => state != null && state!.phase != CallPhase.ended;

  /// Calls [line] (a person's id or a desk line).
  Future<void> call({required String line, required String name}) async {
    final user = ref.read(currentUserProvider).value;
    if (user == null || busy) return;
    _reset();
    final media = _media = ref.read(callMediaFactoryProvider)();
    final draft = VoiceCall(
      id: '',
      fromUid: user.uid,
      fromLine: lineOf(user),
      fromName: user.displayName,
      toLine: line,
      toName: name,
      createdAt: _now(),
    );
    state = CallSession(call: draft, outgoing: true, phase: CallPhase.dialing);
    final Map<String, Object?> offer;
    try {
      offer = await media.offer();
    } on Object {
      // No microphone, or permission refused.
      _finish(CallStatus.cancelled);
      return;
    }
    final repo = ref.read(callRepositoryProvider);
    final call = await repo.start(draft.copyWith(offer: offer));
    handled.add(call.id);
    if (state == null) return;
    state = state!.copyWith(call: call);
    _subs
      ..add(
        media.candidates.listen(
          (c) => repo.addCandidate(call.id, fromCaller: true, candidate: c),
        ),
      )
      ..add(media.connected.listen(_onConnected))
      ..add(
        repo
            .watchCandidates(call.id, fromCaller: false)
            .listen(_takeCandidates),
      )
      ..add(repo.watch(call.id).listen(_onRecord));
    _ringEvery(const Duration(seconds: 3), Tone.soft.name);
    _timeout = Timer(callRingFor, () {
      if (state?.phase == CallPhase.dialing) {
        repo.setStatus(call.id, CallStatus.missed, at: _now());
        _finish(CallStatus.missed);
      }
    });
  }

  /// A call ringing for this device: show it, or answer « busy ».
  void incoming(VoiceCall call) {
    if (!handled.add(call.id)) return;
    final repo = ref.read(callRepositoryProvider);
    if (busy) {
      repo.setStatus(call.id, CallStatus.busy, at: _now());
      return;
    }
    _reset();
    state = CallSession(call: call, outgoing: false, phase: CallPhase.incoming);
    _subs.add(repo.watch(call.id).listen(_onRecord));
    // The person's own ringtone; « Silencieux » still shows the call.
    _ringEvery(
      const Duration(milliseconds: 2500),
      ref.read(soundServiceProvider).of(AlertType.call),
    );
  }

  Future<void> answer() async {
    final s = state;
    if (s == null || s.phase != CallPhase.incoming) return;
    _stopRinging();
    final offer = s.call.offer;
    if (offer == null) return decline();
    final media = _media = ref.read(callMediaFactoryProvider)();
    final repo = ref.read(callRepositoryProvider);
    state = s.copyWith(phase: CallPhase.connecting);
    final Map<String, Object?> answer;
    try {
      answer = await media.answerTo(offer);
    } on Object {
      await repo.setStatus(s.call.id, CallStatus.declined, at: _now());
      _finish(CallStatus.declined);
      return;
    }
    _subs
      ..add(
        media.candidates.listen(
          (c) => repo.addCandidate(s.call.id, fromCaller: false, candidate: c),
        ),
      )
      ..add(media.connected.listen(_onConnected))
      ..add(
        repo
            .watchCandidates(s.call.id, fromCaller: true)
            .listen(_takeCandidates),
      );
    await media.speaker(true);
    await repo.answer(s.call.id, answer, _now());
  }

  Future<void> decline() async {
    final s = state;
    if (s == null) return;
    await ref
        .read(callRepositoryProvider)
        .setStatus(s.call.id, CallStatus.declined, at: _now());
    _finish(CallStatus.declined);
  }

  /// Hangs up (or cancels a call still ringing on the other side).
  Future<void> hangUp() async {
    final s = state;
    if (s == null || s.phase == CallPhase.ended) return;
    if (s.phase == CallPhase.incoming) return decline();
    final status = s.phase == CallPhase.dialing
        ? CallStatus.cancelled
        : CallStatus.ended;
    if (s.call.id.isNotEmpty) {
      await ref
          .read(callRepositoryProvider)
          .setStatus(s.call.id, status, at: _now());
    }
    _finish(status);
  }

  void toggleMute() {
    final s = state;
    if (s == null) return;
    _media?.mute(!s.muted);
    state = s.copyWith(muted: !s.muted);
  }

  void toggleSpeaker() {
    final s = state;
    if (s == null) return;
    _media?.speaker(!s.speaker);
    state = s.copyWith(speaker: !s.speaker);
  }

  void minimize(bool on) {
    if (state != null) state = state!.copyWith(minimized: on);
  }

  void _onRecord(VoiceCall? c) {
    final s = state;
    if (s == null || c == null || c.id != s.call.id) return;
    if (s.outgoing &&
        c.status == CallStatus.accepted &&
        s.phase == CallPhase.dialing &&
        c.answer != null) {
      _stopRinging();
      state = s.copyWith(call: c, phase: CallPhase.connecting);
      _media?.speaker(s.speaker);
      _media?.accept(c.answer!);
      return;
    }
    if (!c.status.isOpen && s.phase != CallPhase.ended) {
      _finish(c.status);
    }
  }

  void _onConnected(bool on) {
    final s = state;
    if (s == null || s.phase == CallPhase.ended) return;
    if (on && s.phase != CallPhase.live) {
      _timeout?.cancel();
      state = s.copyWith(phase: CallPhase.live, liveSince: _now());
    }
  }

  void _takeCandidates(List<Map<String, Object?>> list) {
    for (final c in list) {
      final key = '${c['candidate']}|${c['sdpMid']}|${c['sdpMLineIndex']}';
      if (_added.add(key)) _media?.addCandidate(c);
    }
  }

  void _ringEvery(Duration every, String sound) {
    if (sound == silentSound) return;
    final announcer = ref.read(announcerProvider);
    announcer.play(sound);
    _ring = Timer.periodic(every, (_) => announcer.play(sound));
  }

  void _stopRinging() {
    _ring?.cancel();
    _ring = null;
  }

  /// Shows how it ended for a moment, then frees the device.
  void _finish(CallStatus how) {
    final s = state;
    _stopRinging();
    _timeout?.cancel();
    for (final sub in _subs) {
      sub.cancel();
    }
    _subs.clear();
    _media?.close();
    _media = null;
    if (s == null) return;
    state = s.copyWith(phase: CallPhase.ended, endedAs: how, minimized: false);
    _close = Timer(const Duration(milliseconds: 1800), () {
      if (state?.phase == CallPhase.ended) state = null;
    });
  }

  void _reset() {
    _close?.cancel();
    _added.clear();
  }

  void _release() {
    _stopRinging();
    _timeout?.cancel();
    _close?.cancel();
    for (final sub in _subs) {
      sub.cancel();
    }
    _media?.close();
  }
}

/// Watches for calls ringing on this account's lines (kept alive by the
/// call overlay).
final incomingCallsProvider = Provider<void>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null) return;
  final lines = linesOf(user);
  ref.listen(myCallsProvider, (_, next) {
    final now = ref.read(clockProvider)();
    for (final c in next.value ?? const <VoiceCall>[]) {
      if (c.status == CallStatus.ringing &&
          lines.contains(c.toLine) &&
          c.fromUid != user.uid &&
          now.difference(c.createdAt) < callRingFor) {
        ref.read(callControllerProvider.notifier).incoming(c);
      }
    }
  }, fireImmediately: true);
});
