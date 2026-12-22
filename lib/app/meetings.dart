import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import '../data/repositories.dart';
import 'admin.dart';
import 'providers.dart';
import 'reception.dart' show hostIdProvider, minuteProvider;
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
  if (!ref.watch(moduleOnProvider(AppModule.meetings))) {
    return Stream.value(const []);
  }
  final host = ref.watch(hostIdProvider);
  return ref
      .watch(meetingRepositoryProvider)
      .watchAll()
      .map(
        (l) => [
          for (final m in l)
            if (m.hostId == host) m,
        ],
      );
});

/// Meetings the signed-in person is invited to.
final myMeetingsProvider = StreamProvider<List<Meeting>>((ref) {
  final id = ref.watch(currentUserProvider.select((u) => u.value?.personId));
  if (id == null) return const Stream.empty();
  if (!ref.watch(moduleOnProvider(AppModule.meetings))) {
    return Stream.value(const []);
  }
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

/// Bodies under supervision, for everyone signed in.
final organsProvider = StreamProvider<List<Organ>>((ref) {
  if (ref.watch(_roleProvider) == null) return const Stream.empty();
  if (!ref.watch(moduleOnProvider(AppModule.organs))) {
    return Stream.value(const []);
  }
  return ref.watch(organRepositoryProvider).watchAll();
});

final organMapProvider = Provider<Map<String, Organ>>(
  (ref) => {
    for (final o in ref.watch(organsProvider).value ?? const []) o.id: o,
  },
);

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
    List<String>? organIds,
    List<MeetingGuest>? guests,
    String? requestId,
    String? hostId,
    bool? urgent,
    bool? speechWanted,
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
        hostId: existing?.hostId ?? hostId ?? _ref.read(hostIdProvider),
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
        organIds: organIds ?? existing?.organIds ?? const [],
        guests: guests ?? existing?.guests ?? const [],
        requestId: requestId ?? existing?.requestId,
        urgent: urgent ?? existing?.urgent ?? false,
        speechWanted: speechWanted ?? existing?.speechWanted ?? false,
        version: existing?.version,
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
    if (_repo case final MeetingDecisions r) {
      return r.addDecision(
        m,
        text: text.trim(),
        personId: person?.id,
        dueAt: dueAt,
        asInstruction: person != null && asInstruction,
      );
    }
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
  // ---- Meeting requests from staff ---------------------------------------

  /// A director, adviser or chargé de mission asks for a meeting. It reaches
  /// the minister and the secretariat at once, like an audience request.
  Future<AudienceRequest> request({
    required Person me,
    required String subject,
    required bool urgent,
    required int minutes,
    required List<DateTime> preferred,
    required List<String> organIds,
    required List<String> attendeeIds,
    Office office = Office.minister,
  }) {
    _log(AuditAction.meetingRequested, me.fullName, detail: subject.trim());
    return _ref
        .read(audienceRepositoryProvider)
        .create(
          AudienceRequest(
            id: '',
            hostId: office.hostId,
            kind: RequestKind.meeting,
            fromUid: _me!.uid,
            fromPersonId: me.id,
            fromName: me.fullName,
            fromTitleFr: me.titleFr,
            fromTitleAr: me.titleAr,
            subject: subject.trim(),
            urgent: urgent,
            minutes: minutes,
            preferred: preferred,
            organIds: organIds,
            attendeeIds: attendeeIds,
            createdAt: _now(),
          ),
        );
  }

  /// The minister or the secretariat accepts: the meeting is convened with
  /// the requester, the staff asked for, and the heads of the bodies.
  Future<Meeting> acceptRequest(
    AudienceRequest r,
    DateTime start, {
    String? note,
    String? location,
    required List<Person> people,
    required Map<String, Organ> organs,
  }) async {
    if (_ref.read(audienceRepositoryProvider) case final MeetingRequests q) {
      return q.acceptMeeting(
        r,
        start,
        note: _clean(note),
        location: _clean(location),
      );
    }
    final byId = {for (final p in people) p.id: p};
    final invitees = [
      for (final id in {r.fromPersonId, ...r.attendeeIds})
        if (byId[id] != null) byId[id]!,
    ];
    final meeting = await save(
      title: r.subject,
      location: location,
      start: start,
      minutes: r.minutes,
      invitees: invitees,
      organIds: r.organIds,
      guests: [
        for (final id in r.organIds)
          if (organs[id] != null) ...organs[id]!.people.take(1),
      ],
      requestId: r.id,
      hostId: r.hostId,
    );
    await _ref
        .read(audienceRepositoryProvider)
        .update(
          r.copyWith(
            status: AudienceStatus.accepted,
            scheduledStart: start,
            note: _clean(note),
            decidedBy: _me?.displayName,
            decidedAt: _now(),
            meetingId: meeting.id,
          ),
        );
    _log(AuditAction.audienceAccepted, r.fromName, detail: r.subject);
    return meeting;
  }
}
