import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import 'admin.dart';
import 'providers.dart';
import 'meetings.dart' show inMeetingNowProvider;
import 'reception.dart' show hostIdProvider;

/// State and actions of "Mon espace" (members of staff) and of the audience
/// requests handled by the minister and the secretariat.

final _sessionProvider = Provider<AppUser?>(
  (ref) => ref.watch(currentUserProvider).value,
);

/// The active directory (also for staff, who do not see the directory
/// screen but need names and portraits).
final staffPeopleProvider = StreamProvider<List<Person>>((ref) {
  if (ref.watch(_sessionProvider.select((u) => u?.uid)) == null) {
    return Stream.value(const []);
  }
  return ref.watch(directoryRepositoryProvider).watchPeople();
});

/// The directory record of the signed-in person, if any.
final myPersonProvider = Provider<Person?>((ref) {
  final id = ref.watch(_sessionProvider.select((u) => u?.personId));
  if (id == null) return null;
  return (ref.watch(staffPeopleProvider).value ?? const <Person>[])
      .where((p) => p.id == id)
      .firstOrNull;
});

final _storedPresenceProvider = StreamProvider<Map<String, Presence>>((ref) {
  if (ref.watch(_sessionProvider.select((u) => u?.uid)) == null) {
    return Stream.value(const {});
  }
  return ref.watch(presenceRepositoryProvider).watchAll();
});

/// Everyone's status. Someone attending a meeting that is under way shows
/// "in a meeting" on their own, unless they set themselves absent.
final presenceProvider = Provider<AsyncValue<Map<String, Presence>>>((ref) {
  final stored = ref.watch(_storedPresenceProvider);
  final inMeeting = ref.watch(inMeetingNowProvider);
  if (inMeeting.isEmpty) return stored;
  return stored.whenData(
    (m) => {
      ...m,
      for (final id in inMeeting)
        if (m[id] != Presence.away && !_officeIds.contains(id))
          id: Presence.meeting,
    },
  );
});

/// Presence entries that are an office's availability, not a person's.
final _officeIds = {for (final o in Office.values) o.hostId};

/// The head of the office's own switch (the minister's, or the SG's),
/// "available" or "unavailable", with no reason asked. Stored as the
/// office's presence (away = unavailable), so every
/// screen, and later the office screens, show the same state live.
final ministerAvailableProvider = Provider<bool>((ref) {
  final host = ref.watch(hostIdProvider);
  return ref.watch(presenceProvider.select((m) => m.value?[host])) !=
      Presence.away;
});

/// The pending portrait of the signed-in person.
final myPhotoRequestProvider = StreamProvider<PhotoRequest?>((ref) {
  final id = ref.watch(_sessionProvider.select((u) => u?.personId));
  if (id == null || id.isEmpty) return Stream.value(null);
  return ref.watch(photoRequestRepositoryProvider).watch(id);
});

/// Portraits waiting for the secretariat.
final photoRequestsProvider = StreamProvider<List<PhotoRequest>>((ref) {
  final role = ref.watch(_sessionProvider.select((u) => u?.role));
  if (!(role?.canManageDirectory ?? false)) return Stream.value(const []);
  return ref.watch(photoRequestRepositoryProvider).watchAll();
});

/// Every audience request (minister, secretariat).
final audiencesProvider = StreamProvider<List<AudienceRequest>>((ref) {
  final role = ref.watch(_sessionProvider.select((u) => u?.role));
  // Signed out: stay loading, so that live alerts only start counting
  // from the first real list.
  if (role == null) return const Stream.empty();
  if (!role.handlesAudiences) return Stream.value(const []);
  if (!ref.watch(moduleOnProvider(AppModule.audiences))) {
    return Stream.value(const []);
  }
  final host = ref.watch(hostIdProvider);
  final meetingsOn = ref.watch(moduleOnProvider(AppModule.meetings));
  return ref
      .watch(audienceRepositoryProvider)
      .watchAll()
      .map(
        (l) => [
          for (final r in l)
            if (r.hostId == host && (meetingsOn || !r.isMeeting)) r,
        ],
      );
});

/// Requests waiting for an answer from the minister's side.
final pendingAudiencesProvider = Provider<List<AudienceRequest>>(
  (ref) => [
    for (final r in ref.watch(audiencesProvider).value ?? const [])
      if (r.status == AudienceStatus.pending) r,
  ],
);

/// The signed-in person's own requests.
final myAudiencesProvider = StreamProvider<List<AudienceRequest>>((ref) {
  final uid = ref.watch(_sessionProvider.select((u) => u?.uid));
  if (uid == null) return const Stream.empty();
  if (!ref.watch(moduleOnProvider(AppModule.audiences))) {
    return Stream.value(const []);
  }
  return ref.watch(audienceRepositoryProvider).watchMine(uid);
});

/// Every instruction (minister, secretariat).
final instructionsProvider = StreamProvider<List<Instruction>>((ref) {
  final role = ref.watch(_sessionProvider.select((u) => u?.role));
  if (role == null) return const Stream.empty();
  if (!role.handlesAudiences) return Stream.value(const []);
  if (!ref.watch(moduleOnProvider(AppModule.instructions))) {
    return Stream.value(const []);
  }
  final host = ref.watch(hostIdProvider);
  return ref
      .watch(instructionRepositoryProvider)
      .watchAll()
      .map(
        (l) => [
          for (final i in l)
            if (i.hostId == host) i,
        ],
      );
});

/// Instructions addressed to the signed-in person.
final myInstructionsProvider = StreamProvider<List<Instruction>>((ref) {
  final id = ref.watch(_sessionProvider.select((u) => u?.personId));
  if (id == null) return const Stream.empty();
  if (!ref.watch(moduleOnProvider(AppModule.instructions))) {
    return Stream.value(const []);
  }
  if (id.isEmpty) return Stream.value(const []);
  return ref.watch(instructionRepositoryProvider).watchFor(id);
});

/// What was recorded for a spoken instruction.
typedef VoiceNote = ({Uint8List bytes, String mime, int seconds});

final staffServiceProvider = Provider<StaffService>(StaffService.new);

class StaffService {
  StaffService(this._ref);
  final Ref _ref;

  DateTime _now() => _ref.read(clockProvider)();
  AppUser? get _me => _ref.read(currentUserProvider).value;

  Future<void> setPresence(Presence p) {
    final id = _me?.personId;
    if (id == null || id.isEmpty) return Future.value();
    return _ref.read(presenceRepositoryProvider).set(id, p);
  }

  /// Only the minister sets this, from the switch.
  Future<void> setMinisterAvailable(bool available) => _ref
      .read(presenceRepositoryProvider)
      .set(
        _ref.read(hostIdProvider),
        available ? Presence.office : Presence.away,
      );

  Future<void> submitPhoto(Person me, String photo) => _ref
      .read(photoRequestRepositoryProvider)
      .submit(
        PhotoRequest(
          personId: me.id,
          personName: me.fullName,
          photo: photo,
          requestedAt: _now(),
        ),
      );

  Future<void> withdrawPhoto(String personId) =>
      _ref.read(photoRequestRepositoryProvider).reject(personId);

  Future<void> approvePhoto(PhotoRequest r) => _logged(
    AuditAction.photoApproved,
    r.personName,
    _ref.read(photoRequestRepositoryProvider).approve(r),
  );

  Future<void> rejectPhoto(PhotoRequest r) => _logged(
    AuditAction.photoRejected,
    r.personName,
    _ref.read(photoRequestRepositoryProvider).reject(r.personId),
  );

  // ---- Audit -----------------------------------------------------------

  Future<T> _logged<T>(
    AuditAction a,
    String target,
    Future<T> f, {
    String? detail,
  }) {
    _ref.read(auditProvider).record(a, target, detail: detail);
    return f;
  }

  // ---- Audience requests: the requester -------------------------------

  Future<AudienceRequest> requestAudience({
    required Person me,
    required String subject,
    required bool urgent,
    required int minutes,
    required List<DateTime> preferred,
    Office office = Office.minister,
  }) => _logged(
    AuditAction.audienceRequested,
    me.fullName,
    detail: subject.trim(),
    _ref
        .read(audienceRepositoryProvider)
        .create(
          AudienceRequest(
            id: '',
            hostId: office.hostId,
            fromUid: _me!.uid,
            fromPersonId: me.id,
            fromName: me.fullName,
            fromTitleFr: me.titleFr,
            fromTitleAr: me.titleAr,
            subject: subject.trim(),
            urgent: urgent,
            minutes: minutes,
            preferred: preferred,
            createdAt: _now(),
          ),
        ),
  );

  /// Accepts the time proposed by the minister: the appointment is created.
  /// Only the office convenes a meeting: it gets the agreed time back.
  Future<void> confirmProposal(AudienceRequest r) => r.isMeeting
      ? askAnotherTime(r, r.scheduledStart!, null)
      : _schedule(
          r.copyWith(status: AudienceStatus.accepted),
          r.scheduledStart!,
        );

  /// Asks for another time instead of the one proposed.
  Future<void> askAnotherTime(AudienceRequest r, DateTime time, String? note) =>
      _ref
          .read(audienceRepositoryProvider)
          .update(
            AudienceRequest(
              id: r.id,
              hostId: r.hostId,
              fromUid: r.fromUid,
              fromPersonId: r.fromPersonId,
              fromName: r.fromName,
              fromTitleFr: r.fromTitleFr,
              fromTitleAr: r.fromTitleAr,
              subject: r.subject,
              urgent: r.urgent,
              minutes: r.minutes,
              createdAt: r.createdAt,
              kind: r.kind,
              organIds: r.organIds,
              attendeeIds: r.attendeeIds,
              preferred: [time],
              requesterNote: _clean(note),
              note: r.note,
              decidedBy: r.decidedBy,
              decidedAt: r.decidedAt,
            ),
          );

  Future<void> cancel(AudienceRequest r) => _ref
      .read(audienceRepositoryProvider)
      .update(r.copyWith(status: AudienceStatus.cancelled));

  // ---- Audience requests: the minister and the secretariat --------------

  Future<void> accept(AudienceRequest r, DateTime start, {String? note}) =>
      _logged(
        AuditAction.audienceAccepted,
        r.fromName,
        detail: r.subject,
        _schedule(
          r.copyWith(
            status: AudienceStatus.accepted,
            note: _clean(note),
            decidedBy: _me?.displayName,
            decidedAt: _now(),
          ),
          start,
        ),
      );

  Future<void> propose(AudienceRequest r, DateTime start, {String? note}) =>
      _logged(
        AuditAction.audienceProposed,
        r.fromName,
        detail: r.subject,
        _ref
            .read(audienceRepositoryProvider)
            .update(
              r.copyWith(
                status: AudienceStatus.proposed,
                scheduledStart: start,
                note: _clean(note),
                decidedBy: _me?.displayName,
                decidedAt: _now(),
              ),
            ),
      );

  Future<void> decline(AudienceRequest r, {String? note}) => _logged(
    AuditAction.audienceDeclined,
    r.fromName,
    detail: r.subject,
    _ref
        .read(audienceRepositoryProvider)
        .update(
          r.copyWith(
            status: AudienceStatus.declined,
            note: _clean(note),
            decidedBy: _me?.displayName,
            decidedAt: _now(),
          ),
        ),
  );

  Future<void> _schedule(AudienceRequest r, DateTime start) => _ref
      .read(audienceRepositoryProvider)
      .schedule(
        r.copyWith(scheduledStart: start),
        Appointment(
          id: '',
          hostId: r.hostId,
          visitorName: r.fromName,
          organisation: r.fromTitleFr,
          categoryId: 'staff',
          subject: r.subject,
          start: start,
          minutes: r.minutes,
          createdBy: _me?.displayName,
          audienceId: r.id,
        ),
      );

  // ---- Instructions ------------------------------------------------------

  Future<List<Instruction>> sendInstruction({
    required List<Person> to,
    required String title,
    String? details,
    required InstructionPriority priority,
    DateTime? dueAt,
    List<VoiceNote> voices = const [],
  }) async {
    final now = _now();
    final host = _ref.read(hostIdProvider);
    // Stored once for all, before anyone is told of it.
    final files = _ref.read(fileRepositoryProvider);
    final recordings = await Future.wait([
      for (final v in voices)
        files
            .storeVoice(v.bytes, v.mime, host)
            .then((file) => (file: file, seconds: v.seconds)),
    ]);
    final group = 'g-${now.microsecondsSinceEpoch}';
    _ref
        .read(auditProvider)
        .record(
          AuditAction.instructionSent,
          to.map((p) => p.fullName).join(', '),
          detail: title.trim(),
        );
    return _ref.read(instructionRepositoryProvider).send([
      for (final p in to)
        Instruction(
          id: '',
          hostId: host,
          groupId: group,
          title: title.trim(),
          details: _clean(details),
          toPersonId: p.id,
          toName: p.fullName,
          fromName: _me?.displayName ?? '',
          priority: priority,
          dueAt: dueAt,
          createdAt: now,
          recordings: recordings,
        ),
    ]);
  }

  /// The person moves their instruction forward.
  Future<void> report(
    Instruction i,
    InstructionStatus status, {
    String? note,
  }) => _ref
      .read(instructionRepositoryProvider)
      .update(
        i.copyWith(
          status: status,
          progressNote: _clean(note) ?? i.progressNote,
          updatedAt: _now(),
        ),
      );

  Future<void> validate(Instruction i) => _logged(
    AuditAction.instructionValidated,
    i.toName,
    detail: i.title,
    _ref
        .read(instructionRepositoryProvider)
        .update(
          i.copyWith(status: InstructionStatus.validated, updatedAt: _now()),
        ),
  );

  /// Back to the person, with the reason.
  Future<void> sendBack(Instruction i, String? note) => _logged(
    AuditAction.instructionSentBack,
    i.toName,
    detail: i.title,
    _ref
        .read(instructionRepositoryProvider)
        .update(
          i.copyWith(
            status: InstructionStatus.inProgress,
            reviewNote: _clean(note),
            updatedAt: _now(),
          ),
        ),
  );

  Future<void> withdrawInstruction(Instruction i) => _logged(
    AuditAction.instructionWithdrawn,
    i.toName,
    detail: i.title,
    _ref
        .read(instructionRepositoryProvider)
        .update(
          i.copyWith(status: InstructionStatus.cancelled, updatedAt: _now()),
        ),
  );

  String? _clean(String? s) =>
      (s == null || s.trim().isEmpty) ? null : s.trim();
}
