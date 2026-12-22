import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import 'admin.dart';
import 'providers.dart';
import 'reception.dart';

/// Today's summons, newest first (minister, secretariat, and the people
/// summoned, who only look at their own).
final todaySummonsProvider = StreamProvider<List<Summon>>((ref) {
  final today = ref.watch(todayProvider).value;
  final uid = ref.watch(currentUserProvider.select((u) => u.value?.uid));
  if (today == null || uid == null) return const Stream.empty();
  return ref.watch(summonRepositoryProvider).watchDay(today);
});

/// Today's summons sent from the office shown (its head or secretary).
final officeSummonsProvider = Provider<AsyncValue<List<Summon>>>((ref) {
  final host = ref.watch(hostIdProvider);
  return ref
      .watch(todaySummonsProvider)
      .whenData(
        (l) => [
          for (final s in l)
            if (s.hostId == host) s,
        ],
      );
});

/// Open summons addressed to the signed-in person.
final mySummonsProvider = Provider<List<Summon>>((ref) {
  final me = ref.watch(currentUserProvider).value;
  return [
    for (final s in ref.watch(todaySummonsProvider).value ?? const <Summon>[])
      if (s.isFor(me) && s.isOpen) s,
  ];
});

final summonServiceProvider = Provider<SummonService>(SummonService.new);

class SummonService {
  SummonService(this._ref);
  final Ref _ref;

  DateTime _now() => _ref.read(clockProvider)();

  Future<Summon> send(
    Person person, {
    required SummonUrgency urgency,
    String? note,
  }) {
    final user = _ref.read(currentUserProvider).value;
    _ref.read(auditProvider).record(AuditAction.summonSent, person.fullName);
    return _ref
        .read(summonRepositoryProvider)
        .send(
          Summon(
            id: '',
            hostId: _ref.read(hostIdProvider),
            toPersonId: person.id,
            toName: person.fullName,
            fromName: user?.displayName ?? '',
            urgency: urgency,
            note: (note == null || note.trim().isEmpty) ? null : note.trim(),
            createdAt: _now(),
          ),
        );
  }

  /// « Faire venir », one tap: at once, no form. Without a [person], the
  /// office's own secretariat ([deskName] is how the lists show it).
  Future<Summon> call(Person? person, {required String deskName}) {
    if (person != null) {
      return send(person, urgency: SummonUrgency.immediate);
    }
    final user = _ref.read(currentUserProvider).value;
    _ref.read(auditProvider).record(AuditAction.summonSent, deskName);
    return _ref
        .read(summonRepositoryProvider)
        .send(
          Summon(
            id: '',
            hostId: _ref.read(hostIdProvider),
            toPersonId: '',
            toDesk: true,
            toName: deskName,
            fromName: user?.displayName ?? '',
            urgency: SummonUrgency.immediate,
            createdAt: _now(),
          ),
        );
  }

  /// The summoned person answers.
  Future<void> reply(Summon s, SummonStatus status, {int? etaMinutes}) => _ref
      .read(summonRepositoryProvider)
      .setStatus(s.id, status, at: _now(), etaMinutes: etaMinutes);

  Future<void> arrived(Summon s) => _ref
      .read(summonRepositoryProvider)
      .setStatus(s.id, SummonStatus.arrived, at: _now());

  Future<void> withdraw(Summon s) {
    _ref.read(auditProvider).record(AuditAction.summonWithdrawn, s.toName);
    return _ref
        .read(summonRepositoryProvider)
        .setStatus(s.id, SummonStatus.cancelled, at: _now());
  }
}
