import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import 'providers.dart';

/// Something one can swipe out of one's own lists: its kind, its id and the
/// time it happened. The kinds are the web's (ClearKind in models.ts), for
/// both share what was cleared.
class Clearable {
  const Clearable(this.kind, this.id, this.at);

  /// A word that something changed, in the bell.
  Clearable.notice(Notice n) : this('notice', n.id, n.createdAt);

  /// « X asks for an audience », in the bell: the request waits on its page.
  Clearable.request(AudienceRequest r) : this('request', r.id, r.createdAt);

  /// A request that was answered.
  Clearable.answer(AudienceRequest r) : this('answer', r.id, r.createdAt);
  Clearable.task(Instruction i)
    : this('task', i.id, i.updatedAt ?? i.createdAt);
  Clearable.photo(PhotoRequest p) : this('photo', p.personId, p.requestedAt);
  Clearable.call(VoiceCall c) : this('call', c.id, c.createdAt);
  Clearable.summon(Summon s) : this('summon', s.id, s.createdAt);
  Clearable.visit(Visit v) : this('visit', v.id, v.admittedAt ?? v.arrivedAt);
  Clearable.folder(SignFolder f)
    : this('folder', f.id, f.handedBackAt ?? f.receivedAt);
  Clearable.meeting(Meeting m) : this('meeting', m.id, m.end);

  final String kind;
  final String id;
  final DateTime at;

  String get key => '${kind}_$id';
}

final _storedProvider = StreamProvider<Map<String, int>>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null || user.role == Role.wallScreen) {
    return Stream.value(const {});
  }
  return ref.watch(preferenceRepositoryProvider).watchCleared(user.uid);
});

/// What this account swiped away: gone from its own lists, on every device.
/// The records stay, for the others and for the figures; a thing comes back
/// when it changes later.
final clearedProvider = Provider<Cleared>(
  (ref) => Cleared(ref.watch(_storedProvider).value ?? const {}),
);

class Cleared {
  const Cleared(this._at);
  final Map<String, int> _at;

  bool hides(Clearable c) => c.at.millisecondsSinceEpoch <= (_at[c.key] ?? 0);

  /// [all] without what was swiped away.
  List<T> keep<T>(Iterable<T> all, Clearable Function(T) of) => [
    for (final x in all)
      if (!hides(of(x))) x,
  ];
}

final clearServiceProvider = Provider<ClearService>(ClearService.new);

class ClearService {
  ClearService(this._ref);
  final Ref _ref;

  Future<void> clear(Iterable<Clearable> items) =>
      _save({for (final c in items) c.key: c.at.millisecondsSinceEpoch});

  Future<void> putBack(Iterable<Clearable> items) =>
      _save({for (final c in items) c.key: 0});

  Future<void> _save(Map<String, int> items) async {
    final uid = _ref.read(currentUserProvider).value?.uid;
    if (uid == null || items.isEmpty) return;
    await _ref.read(preferenceRepositoryProvider).clear(uid, items);
  }
}
