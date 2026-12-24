import 'dart:typed_data';

import 'models.dart';

/// The data layer. Screens only talk to these interfaces, never to Firebase
/// directly, so that the trial can swap Firebase for the ministry's own
/// server (build plan, phase 6) without touching any screen.
///
/// Phase 0 defines accounts and the directory, phase 2 the agenda and the
/// visitors. Summons, instructions and devices are added in their own phases.

class AuthFailure implements Exception {
  const AuthFailure(this.code);

  /// 'wrong-pin', 'wrong-credentials', 'wrong-code', 'not-authorized',
  /// 'email-in-use', 'weak-password', 'locked', 'network', and 'ask-admin'
  /// where no e-mail can be sent.
  final String code;

  @override
  String toString() => 'AuthFailure($code)';
}

/// The ministry's server refused an action, or could not be reached.
class ServerFailure implements Exception {
  const ServerFailure(this.code, [this.status = 0]);

  /// 'network', 'certificate', or the server's own code: 'stale' (someone
  /// changed it meanwhile), 'wrong-state', 'not-authorized', 'not-found'…
  final String code;

  /// The HTTP status; 0 when there was no answer.
  final int status;

  @override
  String toString() => 'ServerFailure [$code]';
}

abstract interface class AuthRepository {
  /// Emits the signed-in user, or null when signed out.
  Stream<AppUser?> watchUser();

  AppUser? get currentUser;

  /// The person this device is assigned to, or null on an unassigned
  /// device and on the web dashboard.
  Future<DeviceProfile?> deviceProfile();

  /// Tablet and phone sign-in with the 4-digit PIN of [profile].
  /// Throws [AuthFailure] ('wrong-pin' or 'locked').
  Future<AppUser> signInWithPin(DeviceProfile profile, String pin);

  /// Assigns this tablet to a person with the code shown in the dashboard.
  /// Throws [AuthFailure] ('wrong-code').
  Future<DeviceProfile> enrolDevice(String code);

  /// Forgets the person assigned to this device.
  Future<void> forgetDevice();

  /// Web dashboard sign-in. Throws [AuthFailure] ('wrong-credentials').
  Future<AppUser> signInWithEmail(String email, String password);

  /// Sends a reset link to [email]. Says nothing about whether an account
  /// exists, so the form cannot be used to find addresses. Throws
  /// [AuthFailure] ('network', 'too-many').
  Future<void> sendPasswordReset(String email, {String languageCode = 'fr'});

  Future<void> signOut();
}

abstract interface class DirectoryRepository {
  Stream<List<Person>> watchPeople({bool includeInactive = false});
  Stream<List<StaffCategory>> watchCategories();
  Stream<List<Directorate>> watchDirectorates();

  Future<void> savePerson(Person person);
  Future<void> setActive(String personId, bool active);

  Future<void> saveCategory(StaffCategory category);
  Future<void> deleteCategory(String id);
}

abstract interface class VisitorCategoryRepository {
  Stream<List<VisitorCategory>> watchAll();
  Future<void> save(VisitorCategory category);
  Future<void> delete(String id);
}

/// Accounts and roles, managed by the super-admin.
abstract interface class AccountRepository {
  Stream<List<Account>> watchAll();

  /// Tablet or phone account signed in with a 4-digit [pin]. Returns the
  /// account with its enrolment code.
  Future<Account> createDeviceAccount({
    required Person person,
    required Role role,
    required String pin,
  });

  /// Dashboard account signed in with e-mail and password.
  Future<Account> createDashboardAccount({
    required String displayName,
    required Role role,
    required String email,
    required String password,
    String? personId,
  });

  Future<void> setRole(String uid, Role role);

  /// Removes the account's access (the sign-in identity remains but has no
  /// profile, so every screen refuses it).
  Future<void> revoke(String uid);
}

/// Keys the super-admin renews by hand, where no e-mail can be sent.
abstract interface class AccountKeys {
  /// A code works once and is shown once: a tablet that is replaced needs a
  /// new one.
  Future<Account> newEnrolmentCode(String uid);

  /// A forgotten password or PIN. Throws [AuthFailure] ('weak-password',
  /// 'weak-pin', 'network').
  Future<void> resetSecret(String uid, String secret);
}

/// The agenda of a host (the minister in the pilot).
abstract interface class AgendaRepository {
  /// Appointments of [hostId] starting in [from, to), sorted by start.
  Stream<List<Appointment>> watchRange(
    String hostId,
    DateTime from,
    DateTime to,
  );

  /// Creates the appointment when its id is empty. Returns it with its id.
  Future<Appointment> save(Appointment appointment);

  Future<void> setStatus(String id, AppointmentStatus status);

  /// Moves the appointment and keeps its previous start time.
  Future<void> reschedule(Appointment appointment, DateTime newStart);
}

/// An agenda that changes a whole repeated series in one step (the
/// ministry's server); otherwise it is done one appointment at a time.
abstract interface class SeriesAgenda {
  /// [first] at each of [starts], as one series. Returns the first one.
  Future<Appointment> saveSeries(Appointment first, List<DateTime> starts);

  /// The details (not the time) of [edited] for it and the later ones.
  Future<void> saveLater(Appointment edited);

  /// Cancels [a] and the later ones; returns what was cancelled.
  Future<List<Appointment>> cancelLater(Appointment a);
}

/// Visitors at reception.
abstract interface class VisitRepository {
  /// Visits of [hostId] that arrived on [day], sorted by queue rank.
  Stream<List<Visit>> watchDay(String hostId, DateTime day);

  /// Visits of [hostId] that arrived in [from, to), read once (figures).
  Future<List<Visit>> fetchRange(String hostId, DateTime from, DateTime to);

  /// Creates the visit. Returns it with its id.
  Future<Visit> register(Visit visit);

  Future<void> setStatus(String id, VisitStatus status, {DateTime? at});
  Future<void> setRank(String id, double rank);
}

/// Notices shown in the bell panel of a role.
abstract interface class NoticeRepository {
  /// Newest first.
  Stream<List<Notice>> watch(Role audience);
  Future<void> add(Notice notice);
  Future<void> markRead(String id);
}

/// Summons from the minister to members of staff.
abstract interface class SummonRepository {
  /// Summons created on [day], newest first.
  Stream<List<Summon>> watchDay(DateTime day);

  /// Summons created in [from, to), read once (figures).
  Future<List<Summon>> fetchRange(DateTime from, DateTime to);
  Future<Summon> send(Summon summon);
  Future<void> setStatus(
    String id,
    SummonStatus status, {
    DateTime? at,
    int? etaMinutes,
  });
}

/// Where each member of staff is (Au bureau / En réunion / Absent).
abstract interface class PresenceRepository {
  /// personId → presence. People who never set it are absent from the map.
  Stream<Map<String, Presence>> watchAll();
  Future<void> set(String personId, Presence presence);
}

/// Portraits proposed by staff, approved by the secretariat.
abstract interface class PhotoRequestRepository {
  Stream<List<PhotoRequest>> watchAll();

  /// The pending request of one person, or null.
  Stream<PhotoRequest?> watch(String personId);
  Future<void> submit(PhotoRequest request);

  /// Puts the photo in the directory and closes the request.
  Future<void> approve(PhotoRequest request);
  Future<void> reject(String personId);
}

/// Audience requests from staff to the minister.
abstract interface class AudienceRepository {
  /// All requests, newest first (minister and secretariat).
  Stream<List<AudienceRequest>> watchAll();

  /// Requests made by the account [uid], newest first.
  Stream<List<AudienceRequest>> watchMine(String uid);

  Future<AudienceRequest> create(AudienceRequest request);
  Future<void> update(AudienceRequest request);

  /// Creates [appointment] and saves [request] (accepted, pointing to it) in
  /// one step: when the minister accepts, or the requester confirms a
  /// proposed time. Returns the appointment with its id.
  Future<Appointment> schedule(
    AudienceRequest request,
    Appointment appointment,
  );
}

/// Accepts a meeting request in one step: the meeting is convened and the
/// request answered together, or neither.
abstract interface class MeetingRequests {
  Future<Meeting> acceptMeeting(
    AudienceRequest request,
    DateTime start, {
    String? note,
    String? location,
  });
}

/// Instructions from the minister to staff.
abstract interface class InstructionRepository {
  /// All instructions, newest first (minister and secretariat).
  Stream<List<Instruction>> watchAll();

  /// Instructions addressed to [personId], newest first.
  Stream<List<Instruction>> watchFor(String personId);

  /// Creates one record per instruction (same group). Returns them with ids.
  Future<List<Instruction>> send(List<Instruction> instructions);
  Future<void> update(Instruction instruction);
}

/// Paper parapheurs followed by the secretariat (collection folders).
abstract interface class FolderRepository {
  /// Every folder still open, plus the ones handed back in the last 30
  /// days, newest first.
  Stream<List<SignFolder>> watchAll();

  /// Folders sent by a directorate (its people follow them).
  Stream<List<SignFolder>> watchFrom(String directorateId);

  /// Creates (empty id) or updates a folder. Returns it with its id.
  Future<SignFolder> save(SignFolder folder);
}

/// Meetings convened by the minister.
abstract interface class MeetingRepository {
  /// Every meeting, soonest first (minister, secretariat).
  Stream<List<Meeting>> watchAll();

  /// Meetings [personId] is invited to.
  Stream<List<Meeting>> watchFor(String personId);

  /// Creates (empty id) or replaces a meeting. Returns it with its id.
  Future<Meeting> save(Meeting meeting);

  /// One invitee's answer, without touching the rest.
  Future<void> respond(String meetingId, MeetingInvitee answer);
}

/// Records a decision and sends it as an instruction in one step.
abstract interface class MeetingDecisions {
  Future<void> addDecision(
    Meeting meeting, {
    required String text,
    String? personId,
    DateTime? dueAt,
    required bool asInstruction,
  });
}

/// Audit log: written by every action that matters, read by the
/// super-admin. Entries are never changed.
abstract interface class AuditRepository {
  Stream<List<AuditEntry>> watchRecent({int limit = 500});
  Future<void> add(AuditEntry entry);
}

/// Office devices report themselves every minute while the app is open.
abstract interface class DeviceRepository {
  Stream<List<DeviceStatus>> watchAll();
  Future<void> report(DeviceStatus status);
}

/// Installation settings (one document).
abstract interface class SettingsRepository {
  Stream<AppSettings> watch();
  Future<void> save(AppSettings settings);

  /// When the data was last copied to safety, if this installation says.
  Stream<DateTime?> watchBackup();
}

/// Bodies under the ministry's supervision (organismes sous tutelle).
abstract interface class OrganRepository {
  Stream<List<Organ>> watchAll();
  Future<Organ> save(Organ organ);
}

/// Voice calls: the call records and the network candidates each side
/// finds (the signalling). The ministry's own server replaces Firebase here
/// with a WebSocket, nothing else changes.
abstract interface class CallRepository {
  /// Calls created since [from], newest first.
  Stream<List<VoiceCall>> watchSince(DateTime from);

  /// One call as it changes (null once gone).
  Stream<VoiceCall?> watch(String id);

  Future<VoiceCall> start(VoiceCall call);

  /// The callee answers with its own session description.
  Future<void> answer(String id, Map<String, Object?> sdp, DateTime at);

  /// Ends the call ([at] is when) or marks it busy, missed, declined.
  Future<void> setStatus(String id, CallStatus status, {DateTime? at});

  Future<void> addCandidate(
    String id, {
    required bool fromCaller,
    required Map<String, Object?> candidate,
  });

  /// Candidates sent by one side, as they arrive (all of them each time).
  Stream<List<Map<String, Object?>>> watchCandidates(
    String id, {
    required bool fromCaller,
  });
}

/// Speeches (PDF) and voice notes. Records only hold the address.
abstract interface class FileRepository {
  /// Largest file it takes, in bytes.
  int get maxBytes;

  /// Stores a speech (PDF) of [hostId]'s office; returns its address.
  Future<String> storeSpeech(Uint8List pdf, String hostId);

  /// Stores a voice note recorded as [mime].
  Future<String> storeVoice(Uint8List sound, String mime, String hostId);

  Future<Uint8List> read(String address);
}

/// The speeches of an office's events.
abstract interface class SpeechRepository {
  /// Every version, newest first.
  Stream<List<Speech>> watch(String hostId);

  /// The number, the author and the time are given on arrival.
  Future<Speech> add(Speech speech);

  /// A version sent by mistake; the previous one is current again.
  Future<void> remove(Speech speech);
}

/// The calendar of an office for the people entrusted with its protocol or
/// its speeches (not the office itself, which has [AgendaRepository]).
abstract interface class SharedCalendarRepository {
  Stream<List<SharedEvent>> watch(
    String hostId,
    DateTime from,
    DateTime to, {
    required Set<Grant> grants,
  });
}

/// Permissions given to named members of staff.
abstract interface class GrantRepository {
  /// personId → permissions (super-admin).
  Stream<Map<String, Set<Grant>>> watchAll();

  /// Those of [personId], who is signed in.
  Stream<Set<Grant>> watchMine(String personId);
  Future<void> save(String personId, Set<Grant> grants);
}

/// What each account chose for itself.
abstract interface class PreferenceRepository {
  /// Only the sounds changed; the others are the defaults.
  Stream<Map<AlertType, String>> watchSounds(String uid);
  Future<void> saveSounds(String uid, Map<AlertType, String> sounds);

  /// What this account swiped out of its own lists: `call_x7f` to the time
  /// (milliseconds) the thing had then. The record itself stays.
  Stream<Map<String, int>> watchCleared(String uid);

  /// Added to what is already cleared; 0 puts a thing back.
  Future<void> clear(String uid, Map<String, int> items);
}
