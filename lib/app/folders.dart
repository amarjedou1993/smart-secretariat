import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import '../data/repositories.dart';
import 'admin.dart';
import 'providers.dart';
import 'reception.dart' show hostIdProvider;
import 'staff.dart' show myPersonProvider;

/// « Courrier à signer »: the paper parapheurs on their way to the
/// minister's signature. Nobody signs in the app; it follows the folders.

final _roleProvider = Provider<Role?>(
  (ref) => ref.watch(currentUserProvider).value?.role,
);

/// The office's folders. Every parapheur starts at the SG's office; those
/// the SG approves move on to the minister's, and the SG keeps seeing them
/// as « transmis ».
final foldersProvider = StreamProvider<List<SignFolder>>((ref) {
  final role = ref.watch(_roleProvider);
  if (role == null) return const Stream.empty();
  if (!role.handlesAudiences) return Stream.value(const []);
  if (!ref.watch(moduleOnProvider(AppModule.folders))) {
    return Stream.value(const []);
  }
  final host = ref.watch(hostIdProvider);
  return ref
      .watch(folderRepositoryProvider)
      .watchAll()
      .map(
        (l) => [
          for (final f in l)
            if (f.hostId == host || (host == Office.sg.hostId && f.visaed)) f,
        ],
      );
});

/// On this office's desk, the most pressing first.
final waitingFoldersProvider = Provider<List<SignFolder>>((ref) {
  final host = ref.watch(hostIdProvider);
  return [
    for (final f in ref.watch(foldersProvider).value ?? const <SignFolder>[])
      if (f.isWaiting && f.hostId == host) f,
  ]..sort(compareFolders);
});

/// The folders sent by the signed-in person's directorate (staff).
final myFoldersProvider = StreamProvider<List<SignFolder>>((ref) {
  final role = ref.watch(_roleProvider);
  if (role == null) return const Stream.empty();
  if (!ref.watch(moduleOnProvider(AppModule.folders))) {
    return Stream.value(const []);
  }
  if (!role.isStaff) return Stream.value(const []);
  final dir = ref.watch(myPersonProvider.select((p) => p?.directorateId));
  if (dir == null || dir.isEmpty) return Stream.value(const []);
  return ref.watch(folderRepositoryProvider).watchFrom(dir);
});

/// Directorates, for the "sent by" choice.
final folderDirectoratesProvider = StreamProvider<List<Directorate>>(
  (ref) => ref.watch(directoryRepositoryProvider).watchDirectorates(),
);

final folderServiceProvider = Provider<FolderService>(FolderService.new);

class FolderService {
  FolderService(this._ref);
  final Ref _ref;

  DateTime _now() => _ref.read(clockProvider)();
  FolderRepository get _repo => _ref.read(folderRepositoryProvider);

  void _log(AuditAction a, SignFolder f, {String? detail}) =>
      _ref.read(auditProvider).record(a, f.subject, detail: detail);

  static String? _clean(String? s) {
    final t = s?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  /// The secretariat records a folder that has just arrived.
  Future<SignFolder> log({
    SignFolder? existing,
    required String subject,
    required Directorate from,
    required FolderPriority priority,
    DateTime? dueAt,
    String? photo,
    String? note,
  }) async {
    final me = _ref.read(currentUserProvider).value;
    final base =
        existing ??
        SignFolder(
          id: '',
          hostId: _ref.read(hostIdProvider),
          subject: '',
          fromDirectorateId: '',
          fromNameFr: '',
          fromNameAr: '',
          receivedAt: _now(),
          receivedBy: me?.displayName ?? '',
        );
    final f = await _repo.save(
      base.copyWith(
        subject: subject.trim(),
        fromDirectorateId: from.id,
        fromNameFr: from.nameFr,
        fromNameAr: from.nameAr,
        priority: priority,
        dueAt: () => dueAt,
        photo: () => photo,
        note: () => _clean(note),
      ),
    );
    if (existing == null) _log(AuditAction.folderLogged, f);
    return f;
  }

  Future<void> sign(SignFolder f) async {
    await _repo.save(
      f.copyWith(status: FolderStatus.signed, decidedAt: _now()),
    );
    _log(AuditAction.folderSigned, f);
  }

  Future<void> giveBack(SignFolder f, String? remark) async {
    await _repo.save(
      f.copyWith(
        status: FolderStatus.returned,
        remark: () => _clean(remark),
        decidedAt: _now(),
      ),
    );
    _log(AuditAction.folderReturned, f, detail: _clean(remark));
  }

  /// « Apportez-le moi »: the secretariat is asked to bring it.
  Future<void> want(SignFolder f) async {
    await _repo.save(f.copyWith(wantedAt: _now()));
    _log(AuditAction.folderWanted, f);
  }

  /// The SG approves the folder: it moves on to the minister's desk.
  Future<void> visa(SignFolder f) async {
    final me = _ref.read(currentUserProvider).value;
    await _repo.save(
      f.copyWith(
        hostId: Office.minister.hostId,
        visaAt: _now(),
        visaBy: me?.displayName ?? '',
      ),
    );
    _log(AuditAction.folderVisaed, f);
  }

  Future<void> brought(SignFolder f) =>
      _repo.save(f.copyWith(broughtAt: _now()));

  /// Back on the desk: the minister changed his mind, or it came back
  /// corrected.
  Future<void> reopen(SignFolder f) => _repo.save(
    SignFolder(
      id: f.id,
      hostId: f.hostId,
      visaAt: f.visaAt,
      visaBy: f.visaBy,
      subject: f.subject,
      fromDirectorateId: f.fromDirectorateId,
      fromNameFr: f.fromNameFr,
      fromNameAr: f.fromNameAr,
      receivedAt: f.receivedAt,
      receivedBy: f.receivedBy,
      priority: f.priority,
      dueAt: f.dueAt,
      photo: f.photo,
      note: f.note,
    ),
  );

  /// The secretariat gives it back to the directorate.
  Future<void> handBack(SignFolder f) async {
    await _repo.save(
      f.copyWith(status: FolderStatus.handedBack, handedBackAt: _now()),
    );
    _log(AuditAction.folderHandedBack, f);
  }
}
