import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import '../data/repositories.dart';
import 'admin.dart';
import 'providers.dart';
import 'reception.dart' show minuteProvider;
import 'staff.dart' show staffServiceProvider;

/// Meetings: the minister's and the secretariat's board, each person's
/// invitations, and who is in a meeting right now.

final _roleProvider = Provider<Role?>(
  (ref) => ref.watch(currentUserProvider.select((u) => u.value?.role)),
);

/// Every meeting (minister, secretariat, super-admin).
final meetingsProvider = StreamProvider<List<Meeting>>((ref) {
  final role = ref.watch(_roleProvider);
  if (role == null) return const Stream.empty();
  if (!role.handlesAudiences) return Stream.value(const []);
  return ref.watch(meetingRepositoryProvider).watchAll();
});

/// Meetings the signed-in person is invited to.
final myMeetingsProvider = StreamProvider<List<Meeting>>((ref) {
  final id = ref.watch(currentUserProvider.select((u) => u.value?.personId));
  if (id == null) return const Stream.empty();
  if (id.isEmpty) return Stream.value(const []);
  return ref.watch(meetingRepositoryProvider).watchFor(id);
});

/// What this person can see: all meetings for those who convene them,
/// their own invitations for everyone else.
final visibleMeetingsProvider = Provider<List<Meeting>>((ref) {
  final role = ref.watch(_roleProvider);
  return (role?.handlesAudiences ?? false)
      ? ref.watch(meetingsProvider).value ?? const []
      : ref.watch(myMeetingsProvider).value ?? const [];
});

/// People attending a meeting under way (answered "present").
final inMeetingNowProvider = Provider<Set<String>>((ref) {
  final now = ref.watch(minuteProvider);
  return {
    for (final m in ref.watch(visibleMeetingsProvider))
      if (m.isLive(now))
        for (final i in m.invitees)
          if (i.response == MeetingResponse.present) i.personId,
  };
});

final meetingServiceProvider = Provider<MeetingService>(MeetingService.new);

class MeetingService {
  MeetingService(this._ref);
  final Ref _ref;

  DateTime _now() => _ref.read(clockProvider)();
  AppUser? get _me => _ref.read(currentUserProvider).value;
  MeetingRepository get _repo => _ref.read(meetingRepositoryProvider);

  void _log(AuditAction a, String target, {String? detail}) =>
      _ref.read(auditProvider).record(a, target, detail: detail);

  static String? _clean(String? s) {
    final t = s?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  static MeetingInvitee _invitee(Person p, [MeetingInvitee? before]) =>
      before ??
      MeetingInvitee(
        personId: p.id,
        name: p.fullName,
        titleFr: p.titleFr,
        titleAr: p.titleAr,
      );

  /// Creates or edits a meeting. Answers already given are kept for the
  /// people still invited.
  Future<Meeting> save({
    Meeting? existing,
    required String title,
    String? agenda,
    String? location,
    required DateTime start,
    required int minutes,
    required List<Person> invitees,
  }) {
    _log(
      existing == null
          ? AuditAction.meetingConvened
          : AuditAction.meetingEdited,
      title.trim(),
    );
    return _repo.save(
      Meeting(
        id: existing?.id ?? '',
        title: title.trim(),
        agenda: _clean(agenda),
        location: _clean(location),
        start: start,
        minutes: minutes,
        createdAt: existing?.createdAt ?? _now(),
        createdBy: existing?.createdBy ?? _me?.displayName ?? '',
        invitees: [
          for (final p in invitees) _invitee(p, existing?.inviteeOf(p.id)),
        ],
        decisions: existing?.decisions ?? const [],
        closedAt: existing?.closedAt,
      ),
    );
  }

  Future<void> cancel(Meeting m) {
    _log(AuditAction.meetingCancelled, m.title);
    return _repo.save(m.copyWith(cancelled: true));
  }

  /// The signed-in person answers their invitation.
  Future<void> respond(
    Meeting m,
    MeetingResponse response, {
    String? delegate,
  }) async {
    final id = _me?.personId;
    final me = id == null ? null : m.inviteeOf(id);
    if (me == null) return;
    await _repo.respond(
      m.id,
      me.answer(response, delegate: _clean(delegate), at: _now()),
    );
  }

  /// Records a decision. With a person and [asInstruction], it is also
  /// sent to them as an instruction, linked to the decision.
  Future<void> addDecision(
    Meeting m, {
    required String text,
    Person? person,
    DateTime? dueAt,
    bool asInstruction = false,
  }) async {
    var d = MeetingDecision(
      id: 'dec-${_now().microsecondsSinceEpoch}',
      text: text.trim(),
      personId: person?.id,
      personName: person?.fullName,
      dueAt: dueAt,
    );
    if (person != null && asInstruction) {
      final sent = await _ref
          .read(staffServiceProvider)
          .sendInstruction(
            to: [person],
            title: d.text,
            details: m.title,
            priority: InstructionPriority.normal,
            dueAt: dueAt,
          );
      if (sent.isNotEmpty) d = d.sent(sent.first.id);
    }
    await _repo.save(m.copyWith(decisions: [...m.decisions, d]));
    _log(AuditAction.decisionRecorded, m.title, detail: d.text);
  }

  Future<void> removeDecision(Meeting m, MeetingDecision d) => _repo.save(
    m.copyWith(
      decisions: [
        for (final x in m.decisions)
          if (x.id != d.id) x,
      ],
    ),
  );

  /// Closes the minutes: the meeting is done, decisions are final.
  Future<void> close(Meeting m) {
    _log(AuditAction.meetingClosed, m.title);
    return _repo.save(m.copyWith(closedAt: _now()));
  }
}
