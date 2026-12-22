import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import 'admin.dart';
import 'providers.dart';
import 'reception.dart';
import 'staff.dart' show staffPeopleProvider;

/// Speeches attached to the events of a calendar, and the people entrusted
/// with them.

final _meProvider = Provider<AppUser?>(
  (ref) => ref.watch(currentUserProvider).value,
);

/// What the super-admin entrusted to the signed-in member of staff.
final myGrantsProvider = StreamProvider<Set<Grant>>((ref) {
  final id = ref.watch(_meProvider.select((u) => u?.personId));
  final staff = ref.watch(_meProvider.select((u) => u?.role.onlyMySpace));
  if (id == null || id.isEmpty || !(staff ?? false)) {
    return Stream.value(const {});
  }
  return ref.watch(grantRepositoryProvider).watchMine(id);
});

/// The offices whose calendar the signed-in member of staff follows without
/// being part of that office: the Directeur de Cabinet, the people entrusted
/// with protocol or speeches.
final sharedOfficesProvider = Provider<List<Office>>((ref) {
  final role = ref.watch(_meProvider.select((u) => u?.role));
  final grants = ref.watch(myGrantsProvider).value ?? const {};
  final sg = ref.watch(moduleOnProvider(AppModule.sgOffice));
  return [
    for (final o in Office.values)
      if (o == Office.minister || sg)
        if (o == Office.minister && role == Role.cabinetDirector ||
            grants.any((g) => g.office == o))
          o,
  ];
});

/// The pages a member of staff has beside « Mon espace ».
final entrustedPagesProvider = Provider<Set<String>>((ref) {
  final offices = ref.watch(sharedOfficesProvider);
  return {
    if (offices.any((o) => ref.watch(mayAddEventsProvider(o)))) '/programme',
    if (offices.any((o) => ref.watch(readsSpeechesProvider(o)))) '/speeches',
  };
});

bool _has(Ref ref, Permission p, Office o) =>
    (ref.watch(myGrantsProvider).value ?? const {}).contains(Grant(p, o));

/// May the signed-in person add events to this office's calendar?
final mayAddEventsProvider = Provider.family<bool, Office>((ref, o) {
  final role = ref.watch(_meProvider.select((u) => u?.role));
  return (role?.canManageAgenda ?? false) ||
      (role == Role.cabinetDirector && o == Office.minister) ||
      _has(ref, Permission.protocol, o);
});

/// May they read its speeches? Send them?
final readsSpeechesProvider = Provider.family<bool, Office>((ref, o) {
  if (!ref.watch(moduleOnProvider(AppModule.speeches))) return false;
  final role = ref.watch(_meProvider.select((u) => u?.role));
  return (role?.canManageAgenda ?? false) ||
      (role == Role.cabinetDirector && o == Office.minister) ||
      _has(ref, Permission.speeches, o);
});
final sendsSpeechesProvider = Provider.family<bool, Office>((ref, o) {
  if (!ref.watch(moduleOnProvider(AppModule.speeches))) return false;
  final role = ref.watch(_meProvider.select((u) => u?.role));
  return (role?.canManageAgenda ?? false) || _has(ref, Permission.speeches, o);
});

/// Every speech of an office, newest first.
final speechesProvider = StreamProvider.family<List<Speech>, Office>((ref, o) {
  if (ref.watch(_meProvider.select((u) => u?.uid)) == null) {
    return const Stream.empty();
  }
  if (!ref.watch(readsSpeechesProvider(o))) return Stream.value(const []);
  return ref.watch(speechRepositoryProvider).watch(o.hostId);
});

/// The versions of one event, the current one first.
typedef EventKey = ({Office office, String id});
final eventSpeechesProvider = Provider.family<List<Speech>, EventKey>(
  (ref, k) => [
    for (final s in ref.watch(speechesProvider(k.office)).value ?? const [])
      if (s.eventId == k.id) s,
  ]..sort((a, b) => b.number.compareTo(a.number)),
);

/// How far ahead the speeches and the shared calendar look.
const _daysAhead = 21;

/// What an office has ahead (today included), as far as the signed-in
/// person may see it.
final upcomingEventsProvider =
    Provider.family<AsyncValue<List<SharedEvent>>, Office>((ref, o) {
      final role = ref.watch(_meProvider.select((u) => u?.role));
      if (!(role?.canManageAgenda ?? false)) {
        return ref.watch(_sharedCalendarProvider(o));
      }
      final meetings = ref.watch(_officeMeetingsProvider).value ?? const [];
      final from = ref.watch(todayProvider).value ?? DateTime.now();
      final to = from.add(const Duration(days: _daysAhead));
      return ref
          .watch(_officeAheadProvider(o))
          .whenData(
            (l) => [
              for (final a in l)
                if (a.status != AppointmentStatus.cancelled)
                  SharedEvent.ofAppointment(a, editable: a.isActive),
              for (final m in meetings)
                if (m.hostId == o.hostId &&
                    !m.cancelled &&
                    !m.start.isBefore(from) &&
                    m.start.isBefore(to))
                  SharedEvent.ofMeeting(m),
            ]..sort((a, b) => a.start.compareTo(b.start)),
          );
    });

final _officeMeetingsProvider = StreamProvider<List<Meeting>>((ref) {
  if (!ref.watch(moduleOnProvider(AppModule.meetings))) {
    return Stream.value(const []);
  }
  return ref.watch(meetingRepositoryProvider).watchAll();
});

final _officeAheadProvider = StreamProvider.family<List<Appointment>, Office>((
  ref,
  o,
) {
  final from = ref.watch(todayProvider).value;
  if (from == null) return const Stream.empty();
  return ref
      .watch(agendaRepositoryProvider)
      .watchRange(o.hostId, from, from.add(const Duration(days: _daysAhead)));
});

final _sharedCalendarProvider =
    StreamProvider.family<List<SharedEvent>, Office>((ref, o) {
      final from = ref.watch(todayProvider).value;
      final role = ref.watch(_meProvider.select((u) => u?.role));
      if (from == null || role == null) return const Stream.empty();
      if (!ref.watch(sharedOfficesProvider).contains(o)) {
        return Stream.value(const []);
      }
      final grants = {
        ...?ref.watch(myGrantsProvider).value,
        // Coordinates the Minister's office: sees all of it.
        if (role == Role.cabinetDirector) ...{
          const Grant(Permission.protocol, Office.minister),
          const Grant(Permission.speeches, Office.minister),
        },
      };
      return ref
          .watch(sharedCalendarRepositoryProvider)
          .watch(
            o.hostId,
            from,
            from.add(const Duration(days: _daysAhead)),
            grants: grants,
          );
    });

/// The events of an office that need a speech or already have one.
final speechEventsProvider =
    Provider.family<List<({SharedEvent event, Speech? speech})>, Office>((
      ref,
      o,
    ) {
      final now = ref.watch(minuteProvider);
      final current = <String, Speech>{};
      for (final s
          in ref.watch(speechesProvider(o)).value ?? const <Speech>[]) {
        if ((current[s.eventId]?.number ?? 0) < s.number) {
          current[s.eventId] = s;
        }
      }
      return [
        for (final e
            in ref.watch(upcomingEventsProvider(o)).value ??
                const <SharedEvent>[])
          if (!e.isBusyOnly &&
              e.end.isAfter(now) &&
              (e.speechWanted || current.containsKey(e.id)))
            (event: e, speech: current[e.id]),
      ];
    });

/// Speeches still expected, over the offices the person works for.
final missingSpeechesProvider = Provider<List<SharedEvent>>((ref) {
  final role = ref.watch(_meProvider.select((u) => u?.role));
  final offices = (role?.canManageAgenda ?? false)
      ? [ref.watch(officeProvider)]
      : [
          for (final o in ref.watch(sharedOfficesProvider))
            if (ref.watch(sendsSpeechesProvider(o))) o,
        ];
  return [
    for (final o in offices)
      for (final x in ref.watch(speechEventsProvider(o)))
        if (x.speech == null) x.event,
  ];
});

final speechServiceProvider = Provider<SpeechService>(SpeechService.new);

/// Why a file cannot be a speech.
enum SpeechRefusal { notPdf, tooLarge }

class SpeechService {
  SpeechService(this._ref);
  final Ref _ref;

  int get maxBytes => _ref.read(fileRepositoryProvider).maxBytes;

  SpeechRefusal? check(Uint8List bytes) {
    // « %PDF- » opens every PDF, whatever the file's name says.
    const mark = [0x25, 0x50, 0x44, 0x46, 0x2d];
    if (bytes.length < mark.length) return SpeechRefusal.notPdf;
    for (var i = 0; i < mark.length; i++) {
      if (bytes[i] != mark[i]) return SpeechRefusal.notPdf;
    }
    return bytes.length > maxBytes ? SpeechRefusal.tooLarge : null;
  }

  Future<Speech> send(
    SharedEvent event, {
    required Uint8List pdf,
    required String name,
    required bool urgent,
  }) async {
    final me = _ref.read(currentUserProvider).value!;
    final now = _ref.read(clockProvider)();
    final file = await _ref
        .read(fileRepositoryProvider)
        .storeSpeech(pdf, event.hostId);
    final speech = await _ref
        .read(speechRepositoryProvider)
        .add(
          Speech(
            id: '',
            hostId: event.hostId,
            appointmentId: event.meeting ? null : event.id,
            meetingId: event.meeting ? event.id : null,
            file: file,
            name: name,
            urgent: urgent,
            uploadedBy: me.uid,
            uploadedByName: me.displayName,
            uploadedAt: now,
          ),
        );
    _ref
        .read(auditProvider)
        .record(
          AuditAction.speechAdded,
          event.title ?? '',
          detail: '$name (v${speech.number})',
        );
    // On the ministry's server these notices are its own work, and [add]
    // does nothing.
    final office = Office.fromHost(event.hostId);
    for (final role in [office.principal, office.desk]) {
      if (role == me.role) continue;
      await _ref
          .read(noticeRepositoryProvider)
          .add(
            Notice(
              id: '',
              kind: NoticeKind.speechAdded,
              audience: role,
              createdAt: now,
              visitorName: event.title ?? '',
              appointmentId: event.id,
              from: event.start,
              note: name,
              link: '/speeches',
              urgent: urgent,
            ),
          );
    }
    return speech;
  }

  Future<void> remove(Speech s) async {
    await _ref.read(speechRepositoryProvider).remove(s);
    _ref
        .read(auditProvider)
        .record(AuditAction.speechRemoved, s.name, detail: 'v${s.number}');
  }

  Future<void> saveGrants(Person p, Set<Grant> grants) async {
    await _ref.read(grantRepositoryProvider).save(p.id, grants);
    _ref
        .read(auditProvider)
        .record(
          AuditAction.permissionsChanged,
          p.fullName,
          detail: ([for (final g in grants) g.key]..sort()).join(', '),
        );
  }
}

/// Bytes of a stored PDF or recording, kept while a screen shows it.
final storedFileProvider = FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, address) => ref.watch(fileRepositoryProvider).read(address),
);

// ---- « Faire venir » --------------------------------------------------------

/// Whom the head of an office calls in with one tap: their own secretariat,
/// and the closest members of staff.
typedef CallTarget = ({Person? person, Office office});

final callTargetsProvider = Provider<List<CallTarget>>((ref) {
  final role = ref.watch(_meProvider.select((u) => u?.role));
  if (role == null || !role.isPrincipal) return const [];
  final office = role.office!;
  final people = ref.watch(staffPeopleProvider).value ?? const <Person>[];
  bool close(Person p) => office == Office.minister
      ? p.role == Role.secretaryGeneral || p.role == Role.cabinetDirector
      : p.role == Role.adviser && p.attachedTo == Office.sg.hostId;
  return [
    (person: null, office: office),
    for (final p in people)
      if (p.active && p.canBeSummoned && close(p)) (person: p, office: office),
  ];
});
