import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models.dart';
import 'folders.dart';
import 'meetings.dart';
import 'providers.dart';
import 'reception.dart';
import 'staff.dart';

/// The hour the morning brief opens by itself on the minister's tablet.
const briefHour = 8;

/// A meeting decision that has no instruction yet: someone still has to
/// turn it into work.
typedef PendingDecision = ({Meeting meeting, MeetingDecision decision});

/// Everything the minister should know at the start of the day, in one
/// place: the programme, what waits for a decision, and what is late.
class MorningBrief {
  const MorningBrief({
    required this.now,
    required this.appointments,
    required this.vip,
    required this.meetings,
    required this.requests,
    required this.toValidate,
    required this.late,
    required this.dueToday,
    required this.decisions,
    this.folders = const [],
  });

  final DateTime now;

  /// Today's appointments still on, by time.
  final List<Appointment> appointments;

  /// The ones whose visitor category raises a special alert
  /// (diplomats, VIPs).
  final List<Appointment> vip;

  /// Today's meetings, by time.
  final List<Meeting> meetings;

  /// Audience and meeting requests waiting for an answer, urgent first.
  final List<AudienceRequest> requests;

  /// Instructions reported done, waiting for validation.
  final List<Instruction> toValidate;

  /// Open instructions past their due date, the oldest first.
  final List<Instruction> late;

  /// Open instructions due before tonight.
  final List<Instruction> dueToday;

  /// Meeting decisions not sent as instructions yet.
  final List<PendingDecision> decisions;

  /// Paper folders waiting for the minister's signature, most pressing
  /// first.
  final List<SignFolder> folders;

  int get veryUrgentFolders =>
      folders.where((f) => f.priority == FolderPriority.veryUrgent).length;

  /// How many things wait on the minister's word.
  int get toDecide => requests.length + toValidate.length + decisions.length;

  int get urgentRequests => requests.where((r) => r.urgent).length;

  /// Nothing to decide and nothing late: a calm day.
  bool get calm => toDecide == 0 && late.isEmpty && folders.isEmpty;

  /// The programme, appointments and meetings together, by time.
  List<Object> get programme =>
      [...appointments, ...meetings]
        ..sort((a, b) => _start(a).compareTo(_start(b)));

  static DateTime _start(Object o) =>
      o is Appointment ? o.start : (o as Meeting).start;
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Builds the brief from plain lists, so it can be tested without screens.
MorningBrief buildBrief({
  required DateTime now,
  required List<Appointment> agenda,
  required Map<String, VisitorCategory> categories,
  required List<Meeting> meetings,
  required List<AudienceRequest> audiences,
  required List<Instruction> instructions,
  List<SignFolder> folders = const [],
}) {
  final appts = [
    for (final a in agenda)
      if (a.status != AppointmentStatus.cancelled && _sameDay(a.start, now)) a,
  ]..sort((a, b) => a.start.compareTo(b.start));
  final todayMeetings = [
    for (final m in meetings)
      if (!m.cancelled && _sameDay(m.start, now)) m,
  ]..sort((a, b) => a.start.compareTo(b.start));
  final requests =
      [
        for (final r in audiences)
          if (r.status == AudienceStatus.pending) r,
      ]..sort((a, b) {
        if (a.urgent != b.urgent) return a.urgent ? -1 : 1;
        return a.createdAt.compareTo(b.createdAt);
      });
  final open = [
    for (final i in instructions)
      if (i.isOpen) i,
  ];
  final late = [
    for (final i in open)
      if (i.dueAt != null && i.dueAt!.isBefore(now)) i,
  ]..sort((a, b) => a.dueAt!.compareTo(b.dueAt!));
  final dueToday = [
    for (final i in open)
      if (i.dueAt != null && !i.dueAt!.isBefore(now) && _sameDay(i.dueAt!, now))
        i,
  ]..sort((a, b) => a.dueAt!.compareTo(b.dueAt!));
  return MorningBrief(
    now: now,
    appointments: appts,
    vip: [
      for (final a in appts)
        if (categories[a.categoryId]?.alert == AlertStyle.special) a,
    ],
    meetings: todayMeetings,
    requests: requests,
    toValidate: [
      for (final i in instructions)
        if (i.status == InstructionStatus.done) i,
    ],
    late: late,
    dueToday: dueToday,
    decisions: [
      for (final m in meetings)
        if (!m.cancelled)
          for (final d in m.decisions)
            if (d.instructionId == null && d.personId != null)
              (meeting: m, decision: d),
    ],
    folders: [
      for (final f in folders)
        if (f.isWaiting) f,
    ]..sort(compareFolders),
  );
}

final morningBriefProvider = Provider<MorningBrief>(
  (ref) => buildBrief(
    now: ref.watch(minuteProvider),
    agenda: ref.watch(todayAgendaProvider).value ?? const [],
    categories: ref.watch(visitorCategoryMapProvider),
    meetings: ref.watch(visibleMeetingsProvider),
    audiences: ref.watch(audiencesProvider).value ?? const [],
    instructions: ref.watch(instructionsProvider).value ?? const [],
    folders: ref.watch(foldersProvider).value ?? const [],
  ),
);

/// Opens the brief by itself once a day, on the minister's device: at
/// [briefHour] when the tablet is on, or at the first opening after it.
class BriefSchedule {
  BriefSchedule(this._ref);
  final Ref _ref;

  static const _key = 'brief_shown_on';

  /// Off in widget tests, so that the minister's screens open as asked.
  static bool enabled = true;

  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// True (once per day) when the brief should open now.
  Future<bool> due() async {
    if (!enabled) return false;
    final user = _ref.read(currentUserProvider).value;
    if (user?.role != Role.minister) return false;
    final now = _ref.read(clockProvider)();
    if (now.hour < briefHour) return false;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_key) == _day(now)) return false;
    await prefs.setString(_key, _day(now));
    return true;
  }
}

final briefScheduleProvider = Provider<BriefSchedule>(BriefSchedule.new);
