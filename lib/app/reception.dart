import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models.dart';
import '../data/repositories.dart';
import 'admin.dart';
import 'providers.dart';

/// Shared state and actions of the agenda and the waiting room.

/// The minister's office id, for records that always belong to him.
const pilotHostId = 'minister';

/// The office the screens show: the user's own (minister and his
/// secretariat, the SG and his secretary). The super-admin and reception
/// work for both and switch between them.
final officeProvider = NotifierProvider<OfficeController, Office>(
  OfficeController.new,
);

class OfficeController extends Notifier<Office> {
  @override
  Office build() {
    final role = ref.watch(currentUserProvider.select((u) => u.value?.role));
    // The SG's office switched off: shared roles only work for the minister.
    ref.watch(moduleOnProvider(AppModule.sgOffice));
    return role?.office ?? Office.minister;
  }

  /// Only roles that work for both offices can switch, and only while the
  /// SG's office is on.
  bool get canSwitch =>
      ref.read(currentUserProvider).value?.role.office == null &&
      ref.read(settingsProvider).has(AppModule.sgOffice);

  void set(Office office) {
    if (canSwitch) state = office;
  }
}

/// Whose agenda, waiting room, requests and folders are shown.
final hostIdProvider = Provider<String>(
  (ref) => ref.watch(officeProvider).hostId,
);

/// Today's date (midnight). Follows the ticking clock, so it changes at
/// midnight without a timer of its own.
final todayProvider = Provider<AsyncValue<DateTime>>((ref) {
  final clock = ref.watch(clockProvider);
  final day = ref.watch(
    nowProvider.select((v) {
      final t = v.value ?? clock();
      return DateTime(t.year, t.month, t.day);
    }),
  );
  return AsyncData(day);
});

/// The current minute: rebuilds waiting times without rebuilding every second.
final minuteProvider = Provider<DateTime>((ref) {
  final clock = ref.watch(clockProvider);
  final now = ref.watch(
    nowProvider.select((v) {
      final t = v.value ?? clock();
      return DateTime(t.year, t.month, t.day, t.hour, t.minute);
    }),
  );
  return now;
});

/// Uid of the signed-in user: streams that need a session watch it, so they
/// re-subscribe after sign-in and stop after sign-out.
final _uidProvider = Provider<String?>(
  (ref) => ref.watch(currentUserProvider.select((u) => u.value?.uid)),
);

final visitorCategoriesProvider = StreamProvider<List<VisitorCategory>>((ref) {
  if (ref.watch(_uidProvider) == null) return Stream.value(const []);
  return ref.watch(visitorCategoryRepositoryProvider).watchAll();
});

final visitorCategoryMapProvider = Provider<Map<String, VisitorCategory>>(
  (ref) => {
    for (final c in ref.watch(visitorCategoriesProvider).value ?? const [])
      c.id: c,
  },
);

/// Today's visits of the office shown, in queue order.
final todayVisitsProvider = StreamProvider<List<Visit>>((ref) {
  final today = ref.watch(todayProvider).value;
  if (today == null || ref.watch(_uidProvider) == null) {
    return const Stream.empty();
  }
  return ref
      .watch(visitRepositoryProvider)
      .watchDay(ref.watch(hostIdProvider), today);
});

/// The visitor's number for the day (1, 2, 3…), by order of arrival in
/// that office. Reception tells it to the visitor; the lobby's wall screen
/// calls by number, never by name.
int ticketOf(Visit v, Iterable<Visit> day) =>
    v.ticket ??
    1 +
        day
            .where(
              (o) =>
                  o.arrivedAt.isBefore(v.arrivedAt) ||
                  (o.arrivedAt == v.arrivedAt && o.id.compareTo(v.id) < 0),
            )
            .length;

/// Ticket numbers of today's visitors in this office, by visit id.
final ticketsProvider = Provider<Map<String, int>>((ref) {
  final day = ref.watch(todayVisitsProvider).value ?? const <Visit>[];
  return {for (final v in day) v.id: ticketOf(v, day)};
});

/// Today's visitors of one office (the wall screen shows both).
final officeVisitsProvider = StreamProvider.family<List<Visit>, String>((
  ref,
  hostId,
) {
  final today = ref.watch(todayProvider).value;
  if (today == null || ref.watch(_uidProvider) == null) {
    return const Stream.empty();
  }
  return ref.watch(visitRepositoryProvider).watchDay(hostId, today);
});

/// Today's appointments of one office (the wall screen shows both).
final officeAgendaProvider = StreamProvider.family<List<Appointment>, String>((
  ref,
  hostId,
) {
  final today = ref.watch(todayProvider).value;
  if (today == null || ref.watch(_uidProvider) == null) {
    return const Stream.empty();
  }
  return ref
      .watch(agendaRepositoryProvider)
      .watchRange(hostId, today, today.add(const Duration(days: 1)));
});

final waitingVisitsProvider = Provider<List<Visit>>(
  (ref) => [
    for (final v in ref.watch(todayVisitsProvider).value ?? const <Visit>[])
      if (v.status == VisitStatus.waiting) v,
  ],
);

/// Appointments of the 7 days starting at [weekStart] (a Monday).
/// The six weeks shown by the month view, from the Monday on or before
/// [gridStart].
final monthAgendaProvider = StreamProvider.family<List<Appointment>, DateTime>((
  ref,
  gridStart,
) {
  if (ref.watch(_uidProvider) == null) return const Stream.empty();
  return ref
      .watch(agendaRepositoryProvider)
      .watchRange(
        ref.watch(hostIdProvider),
        gridStart,
        gridStart.add(const Duration(days: 42)),
      );
});

final weekAgendaProvider = StreamProvider.family<List<Appointment>, DateTime>((
  ref,
  weekStart,
) {
  if (ref.watch(_uidProvider) == null) return const Stream.empty();
  return ref
      .watch(agendaRepositoryProvider)
      .watchRange(
        ref.watch(hostIdProvider),
        weekStart,
        weekStart.add(const Duration(days: 7)),
      );
});

/// Today's appointments (for reception: "the visitor has an appointment").
final todayAgendaProvider = StreamProvider<List<Appointment>>((ref) {
  final today = ref.watch(todayProvider).value;
  if (today == null || ref.watch(_uidProvider) == null) {
    return const Stream.empty();
  }
  return ref
      .watch(agendaRepositoryProvider)
      .watchRange(
        ref.watch(hostIdProvider),
        today,
        today.add(const Duration(days: 1)),
      );
});

final noticesProvider = StreamProvider<List<Notice>>((ref) {
  final role = ref.watch(currentUserProvider).value?.role;
  final office = ref.watch(officeProvider);
  final audience = switch (role) {
    Role.secretariat ||
    Role.sgSecretariat ||
    Role.superAdmin ||
    Role.reception => office.desk,
    Role.minister || Role.secretaryGeneral => office.principal,
    // On the ministry's server, the notices of the people entrusted with
    // speeches; empty for the others.
    final r? when r.onlyMySpace => r,
    _ => null,
  };
  if (audience == null) return Stream.value(const []);
  return ref.watch(noticeRepositoryProvider).watch(audience);
});

DateTime mondayOf(DateTime d) {
  final day = DateTime(d.year, d.month, d.day);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

/// Gap between two neighbours in the queue when there is no neighbour.
const _rankStep = 1000.0;

/// Rank that puts a visit between [before] and [after] (either may be null).
double rankBetween(double? before, double? after) {
  if (before == null && after == null) return _rankStep;
  if (before == null) return after! - _rankStep;
  if (after == null) return before + _rankStep;
  return (before + after) / 2;
}

/// Rank of a new visitor: after everyone of the same or higher priority,
/// before lower priorities, so a diplomat goes ahead of citizens.
double rankForNewVisit(
  List<Visit> waiting,
  int priority,
  Map<String, VisitorCategory> categories,
) {
  final sorted = [...waiting]..sort((a, b) => a.rank.compareTo(b.rank));
  var index = 0;
  for (var i = 0; i < sorted.length; i++) {
    final p = categories[sorted[i].categoryId]?.priority ?? 0;
    if (p >= priority) index = i + 1;
  }
  final before = index > 0 ? sorted[index - 1].rank : null;
  final after = index < sorted.length ? sorted[index].rank : null;
  return rankBetween(before, after);
}

final receptionProvider = Provider<ReceptionService>(ReceptionService.new);

/// Actions of the agenda and the waiting room, independent of the backend.
class ReceptionService {
  ReceptionService(this._ref);
  final Ref _ref;

  DateTime _now() => _ref.read(clockProvider)();
  AppUser? get _user => _ref.read(currentUserProvider).value;
  void _log(AuditAction a, String target, {String? detail}) =>
      _ref.read(auditProvider).record(a, target, detail: detail);

  Future<Visit> registerVisit({
    required String visitorName,
    required String categoryId,
    String? organisation,
    String? purpose,
    String? appointmentId,
    String? photo,
    List<DelegationMember> delegation = const [],
    String? categoryDetail,
    bool urgent = false,
  }) async {
    final categories = _ref.read(visitorCategoryMapProvider);
    final waiting = _ref.read(waitingVisitsProvider);
    final priority = categories[categoryId]?.priority ?? 0;
    _log(
      AuditAction.visitorRegistered,
      visitorName.trim(),
      detail: categories[categoryId]?.nameFr,
    );
    return _ref
        .read(visitRepositoryProvider)
        .register(
          Visit(
            id: '',
            hostId: _ref.read(hostIdProvider),
            visitorName: visitorName.trim(),
            organisation: _blank(organisation),
            categoryId: categoryId,
            purpose: _blank(purpose),
            appointmentId: appointmentId,
            arrivedAt: _now(),
            // Urgent rings louder; the order of the queue stays the desk's.
            rank: rankForNewVisit(waiting, priority, categories),
            registeredBy: _user?.uid,
            photo: photo,
            delegation: delegation,
            categoryDetail: _blank(categoryDetail),
            urgent: urgent,
          ),
        );
  }

  /// Moves a waiting visitor to [newIndex] of the [waiting] list.
  Future<void> move(List<Visit> waiting, int oldIndex, int newIndex) async {
    if (oldIndex == newIndex) return;
    final list = [...waiting];
    final v = list.removeAt(oldIndex);
    list.insert(newIndex, v);
    _log(AuditAction.queueReordered, v.visitorName);
    final before = newIndex > 0 ? list[newIndex - 1].rank : null;
    final after = newIndex < list.length - 1 ? list[newIndex + 1].rank : null;
    await _ref
        .read(visitRepositoryProvider)
        .setRank(v.id, rankBetween(before, after));
  }

  /// Shows the visitor in. The minister can receive several visitors at
  /// once (a delegation, two guests): those already inside stay until
  /// their own audience is ended.
  Future<void> admit(Visit visit) {
    _log(AuditAction.visitorAdmitted, visit.visitorName);
    return _ref
        .read(visitRepositoryProvider)
        .setStatus(visit.id, VisitStatus.withHost, at: _now());
  }

  Future<void> finish(Visit visit) => _finishVisit(visit);

  Future<void> _finishVisit(Visit v) async {
    await _ref.read(visitRepositoryProvider).setStatus(v.id, VisitStatus.done);
    if (v.appointmentId != null) {
      await _ref
          .read(agendaRepositoryProvider)
          .setStatus(v.appointmentId!, AppointmentStatus.done);
    }
  }

  /// The visitor left without being received.
  Future<void> leave(Visit visit) =>
      _ref.read(visitRepositoryProvider).setStatus(visit.id, VisitStatus.left);

  Future<Appointment> saveAppointment(Appointment a) async {
    _log(AuditAction.appointmentSaved, a.visitorName.trim());
    final saved = await _ref
        .read(agendaRepositoryProvider)
        .save(
          a.id.isEmpty
              ? Appointment(
                  id: '',
                  hostId: a.hostId,
                  visitorName: a.visitorName.trim(),
                  organisation: _blank(a.organisation),
                  categoryId: a.categoryId,
                  subject: _blank(a.subject),
                  location: _blank(a.location),
                  start: a.start,
                  minutes: a.minutes,
                  createdBy: _user?.uid,
                  onWall: a.onWall,
                  seriesId: a.seriesId,
                  categoryDetail: _blank(a.categoryDetail),
                  kind: a.kind,
                  urgent: a.urgent,
                  speechWanted: a.speechWanted,
                  notes: _blank(a.notes),
                )
              : a,
        );
    if (a.id.isEmpty) await _tellPrincipal(saved, NoticeKind.added);
    return saved;
  }

  /// The same appointment at each of [starts], as one series. Returns the
  /// first one.
  Future<Appointment> saveSeries(Appointment a, List<DateTime> starts) async {
    final repo = _ref.read(agendaRepositoryProvider);
    if (repo case final SeriesAgenda s) return s.saveSeries(a, starts);
    final shared = a.copyWith(
      seriesId: 's${DateTime.now().microsecondsSinceEpoch}',
    );
    Appointment? first;
    for (final start in starts) {
      final saved = await saveAppointment(shared.copyWith(start: start));
      first ??= saved;
    }
    return first!;
  }

  /// Moves an appointment. When the minister moves a diplomat or VIP
  /// appointment, the secretariat is told so it can inform the visitor.
  Future<void> reschedule(Appointment a, DateTime newStart) async {
    await _ref.read(agendaRepositoryProvider).reschedule(a, newStart);
    _log(AuditAction.appointmentMoved, a.visitorName);
    await _tellSecretariat(a, NoticeKind.rescheduled, to: newStart);
    await _tellPrincipal(a, NoticeKind.rescheduled, to: newStart);
  }

  Future<void> cancel(Appointment a) async {
    await _ref
        .read(agendaRepositoryProvider)
        .setStatus(a.id, AppointmentStatus.cancelled);
    _log(AuditAction.appointmentCancelled, a.visitorName);
    await _tellSecretariat(a, NoticeKind.cancelled);
    await _tellPrincipal(a, NoticeKind.cancelled);
  }

  /// The appointments of [a]'s series from its day on (series last at
  /// most 12 weeks, so 100 days covers them).
  Future<List<Appointment>> seriesOf(Appointment a) async {
    final id = a.seriesId;
    if (id == null) return [a];
    final from = DateTime(a.start.year, a.start.month, a.start.day);
    final all = await _ref
        .read(agendaRepositoryProvider)
        .watchRange(a.hostId, from, from.add(const Duration(days: 100)))
        .first;
    return [
      for (final s in all)
        if (s.seriesId == id) s,
    ];
  }

  /// Cancels this appointment and every later one of its series.
  Future<List<Appointment>> cancelSeries(
    Appointment a,
    List<Appointment> series,
  ) async {
    final repo = _ref.read(agendaRepositoryProvider);
    if (repo case final SeriesAgenda s) return s.cancelLater(a);
    final later = [
      for (final s in series)
        if (s.isActive && !s.start.isBefore(a.start)) s,
    ];
    for (final s in later) {
      await _ref
          .read(agendaRepositoryProvider)
          .setStatus(s.id, AppointmentStatus.cancelled);
    }
    _log(AuditAction.appointmentCancelled, '${a.visitorName} ×${later.length}');
    await _tellSecretariat(a, NoticeKind.cancelled);
    await _tellPrincipal(a, NoticeKind.cancelled);
    return later;
  }

  /// Applies the editor's details (not the time) to the later appointments
  /// of a series.
  Future<void> updateSeries(
    Appointment edited,
    List<Appointment> series,
  ) async {
    final repo = _ref.read(agendaRepositoryProvider);
    if (repo case final SeriesAgenda s) return s.saveLater(edited);
    for (final s in series) {
      if (s.id == edited.id || !s.isActive || s.start.isBefore(edited.start)) {
        continue;
      }
      await _ref
          .read(agendaRepositoryProvider)
          .save(
            s.copyWith(
              visitorName: edited.visitorName,
              organisation: edited.organisation,
              categoryId: edited.categoryId,
              subject: edited.subject,
              location: edited.location,
              minutes: edited.minutes,
              onWall: edited.onWall,
              kind: edited.kind,
              urgent: edited.urgent,
              speechWanted: edited.speechWanted,
              notes: edited.notes,
            ),
          );
    }
  }

  /// Undo of [cancel], from the confirmation toast.
  Future<void> restore(Appointment a) => _ref
      .read(agendaRepositoryProvider)
      .setStatus(a.id, AppointmentStatus.scheduled);

  Future<void> _tellSecretariat(
    Appointment a,
    NoticeKind kind, {
    DateTime? to,
  }) async {
    final category = _ref.read(visitorCategoryMapProvider)[a.categoryId];
    if (!(_user?.role.isPrincipal ?? false)) return;
    if (!(category?.notifySecretariatOnReschedule ?? false)) return;
    await _ref
        .read(noticeRepositoryProvider)
        .add(
          Notice(
            id: '',
            kind: kind,
            audience: Office.fromHost(a.hostId).desk,
            createdAt: _now(),
            visitorName: a.visitorName,
            categoryId: a.categoryId,
            appointmentId: a.id,
            from: a.start,
            to: to,
          ),
        );
  }

  /// The minister or SG learns that someone else changed their agenda
  /// (Amar, 2026-12-10): quietly in the bell; a banner for VIP and
  /// diplomats (see LiveAlerts), never a sound.
  Future<void> _tellPrincipal(
    Appointment a,
    NoticeKind kind, {
    DateTime? to,
  }) async {
    if (_user?.role.isPrincipal ?? true) return;
    try {
      await _ref
          .read(noticeRepositoryProvider)
          .add(
            Notice(
              id: '',
              kind: kind,
              audience: Office.fromHost(a.hostId).principal,
              createdAt: _now(),
              visitorName: a.visitorName,
              categoryId: a.categoryId,
              appointmentId: a.id,
              from: a.start,
              to: to,
              urgent: a.urgent,
            ),
          );
    } on Object {
      // The appointment is saved; a missing notice must not undo that.
    }
  }

  /// « Confier au secrétariat »: the principal hands [title] to their desk,
  /// which finds it in its bell with [note] and opens [link].
  Future<void> delegate({
    required String title,
    required String link,
    String? note,
  }) async {
    final office = _ref.read(officeProvider);
    await _ref
        .read(noticeRepositoryProvider)
        .add(
          Notice(
            id: '',
            kind: NoticeKind.delegated,
            audience: office.desk,
            createdAt: _now(),
            visitorName: title,
            note: _blank(note),
            link: link,
          ),
        );
  }

  Future<void> markNoticeRead(Notice n) =>
      _ref.read(noticeRepositoryProvider).markRead(n.id);
}

String? _blank(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

/// This device opens the wall screen (« Écran d'accueil ») by itself after
/// sign-in: the hall's TV box restarts straight on the board. Kept on the
/// device only, never in the account.
abstract final class WallStart {
  static const _key = 'wall_on_start';
  static bool enabled = false;

  static Future<void> load() async {
    try {
      enabled = (await SharedPreferences.getInstance()).getBool(_key) ?? false;
    } on Object {
      enabled = false; // No storage (tests).
    }
  }

  static Future<void> set(bool on) async {
    enabled = on;
    try {
      await (await SharedPreferences.getInstance()).setBool(_key, on);
    } on Object {
      // No storage (tests): the choice lasts this run.
    }
  }
}
