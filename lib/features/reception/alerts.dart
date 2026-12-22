import '../../core/office_text.dart';

import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/phosphor.dart';

import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../app/summons.dart';
import '../../app/staff.dart';
import '../../app/admin.dart';
import '../../app/router.dart' show routerProvider;
import '../../app/sounds.dart';
import '../../app/speeches.dart';
import '../speeches/speeches_ui.dart' show openSpeech;
import '../../app/meetings.dart';
import '../meetings/meetings_screen.dart' show responseName, responseColor;
import '../summons/summon_ui.dart';
import '../summons/summons_screen.dart' show SummonAlert;
import '../../core/announcer.dart';
import '../../app/folders.dart';
import '../folders/folders_screen.dart'
    show folderPriorityColor, folderPriorityIcon;
import '../../core/device_presence.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import 'reception_ui.dart';
import 'reminder_card.dart';
import '../../core/photo.dart';
import '../../core/voice_recorder.dart' show voiceRecording;
import '../protocol/protocol_ui.dart';
import '../staff/instructions_screen.dart'
    show instructionColor, instructionIcon, instructionStatusName;

/// Live alerts drawn above every screen:
/// - on the minister's devices, a visitor's arrival, with the strength set
///   by the visitor's category (full screen for diplomats and VIP, a banner
///   for priority visitors, a discreet banner for the others);
/// - on the secretariat's, the minister moving or cancelling an appointment.
///
/// Sounds and push notifications to sleeping devices come in phase 3.
class LiveAlerts extends ConsumerStatefulWidget {
  const LiveAlerts({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<LiveAlerts> createState() => _LiveAlertsState();
}

class _Banner {
  _Banner({
    required this.id,
    required this.title,
    required this.body,
    required this.color,
    required this.icon,
    this.visit,
  });
  final String id;
  final String title;
  final String body;
  final Color color;
  final IconData icon;
  final Visit? visit;
}

class _LiveAlertsState extends ConsumerState<LiveAlerts> {
  final _seenVisits = <String>{};
  final _seenNotices = <String>{};
  bool _visitsPrimed = false;
  bool _noticesPrimed = false;
  Visit? _special;

  /// Rings the VIP alert again until it is answered (5 more times).
  Timer? _specialRing;
  Summon? _summon;
  final _seenSummons = <String>{};
  final _summonStatus = <String, SummonStatus>{};
  bool _summonsPrimed = false;
  final _audienceStatus = <String, AudienceStatus>{};
  bool _audiencesPrimed = false;
  final _insStatus = <String, InstructionStatus>{};
  bool _insPrimed = false;
  final _myInsStatus = <String, InstructionStatus>{};
  bool _myInsPrimed = false;
  bool _dueSoonShown = false;
  final _myAudienceStatus = <String, AudienceStatus>{};
  bool _myAudiencesPrimed = false;
  final _myMeetings = <String, Meeting>{};
  bool _myMeetingsPrimed = false;
  final _meetings = <String, Meeting>{};
  bool _meetingsPrimed = false;
  final _reminded = <String>{};
  final _folders = <String, SignFolder>{};
  bool _foldersPrimed = false;
  final _myFolders = <String, FolderStatus>{};
  bool _myFoldersPrimed = false;
  DateTime? _foldersRemindedOn;
  final _reminders = <Reminder>[];
  final _banners = <_Banner>[];
  final _timers = <String, Timer>{};

  @override
  void initState() {
    super.initState();
    if (ref.read(surfaceProvider) == Surface.device) {
      ref.read(devicePresenceProvider).start();
    }
  }

  @override
  void dispose() {
    for (final t in _timers.values) {
      t.cancel();
    }
    _specialRing?.cancel();
    super.dispose();
  }

  Role? get _role => ref.read(currentUserProvider).value?.role;

  SoundService get _sounds => ref.read(soundServiceProvider);

  /// The minister or the SG: their phone rings only for what can't wait
  /// (VIP arrival, urgent, « très urgent », an event about to start, a
  /// convocation's answer). The rest waits in « À décider ».
  bool get _quiet => _role?.isPrincipal ?? false;

  void _onVisits(List<Visit>? visits) {
    if (visits == null) return;
    if (!_visitsPrimed) {
      _visitsPrimed = true;
      _seenVisits.addAll(visits.map((v) => v.id));
      return;
    }
    for (final v in visits) {
      if (!_seenVisits.add(v.id)) continue;
      if (v.status != VisitStatus.waiting || !(_role?.isPrincipal ?? false)) {
        continue;
      }
      final c = ref.read(visitorCategoryMapProvider)[v.categoryId];
      if (c?.alert == AlertStyle.special) {
        HapticFeedback.heavyImpact();
        setState(() => _special = v);
        // One chime is easy to miss in a meeting room: it comes back every
        // 8 s until the alert is answered, five more times at most.
        _specialRing?.cancel();
        var rings = 0;
        _specialRing = Timer.periodic(const Duration(seconds: 8), (t) {
          if (!mounted || _special?.id != v.id || ++rings > 5) {
            t.cancel();
            return;
          }
          HapticFeedback.heavyImpact();
          _sounds.ring(AlertType.vip);
        });
        ref
            .read(devicePresenceProvider)
            .notify(
              AppLocalizations.of(context)
                  .arrivalTitle(categoryName(context, c)),
              v.visitorName,
            );
        final ar = Localizations.localeOf(context).languageCode == 'ar';
        if (ref.read(settingsProvider).voice) {
          _sounds.ring(
            AlertType.vip,
            cue: Cue.visitor(c!.id),
            languageCode: ar ? 'ar' : 'fr',
          );
        } else {
          _sounds.ring(AlertType.vip);
        }
      } else {
        // Unavailable: only VIP and diplomat arrivals reach the minister;
        // the others still wait in the queue, in silence. What the desk
        // marked urgent comes through too: it cannot wait.
        if (!v.urgent && !ref.read(ministerAvailableProvider)) continue;
        if (v.urgent) {
          HapticFeedback.heavyImpact();
          _sounds.ring(AlertType.urgent);
          ref
              .read(devicePresenceProvider)
              .notify(
                AppLocalizations.of(context)
                    .arrivalTitle(categoryName(context, c)),
                v.visitorName,
              );
        }
        _show(
          _arrivalBanner(v, c),
          seconds: v.urgent
              ? 40
              : c?.alert == AlertStyle.priority
              ? 12
              : 6,
        );
      }
    }
  }

  void _onNotices(List<Notice>? notices) {
    if (notices == null) return;
    if (!_noticesPrimed) {
      _noticesPrimed = true;
      _seenNotices.addAll(notices.map((n) => n.id));
      return;
    }
    for (final n in notices) {
      if (!_seenNotices.add(n.id) || n.read) continue;
      final ctx = context;
      final l = AppLocalizations.of(ctx);
      if (n.kind.isSpeech) {
        _onSpeechNotice(n);
        continue;
      }
      if (n.audience.isPrincipal && n.kind != NoticeKind.delegated) {
        // Their agenda changed: the bell holds it; only VIP and diplomat
        // appointments show a banner, silent.
        final c = ref.read(visitorCategoryMapProvider)[n.categoryId];
        if (c?.alert != AlertStyle.special && !n.urgent) continue;
        if (n.urgent) {
          HapticFeedback.heavyImpact();
          _sounds.ring(AlertType.urgent);
        }
        _show(
          _Banner(
            id: n.id,
            title: l.navAgenda,
            body: noticeText(ctx, n),
            color: n.urgent ? Palette.urgent : Palette.gold,
            icon: switch (n.kind) {
              NoticeKind.cancelled => PhosphorIconsBold.calendarX,
              NoticeKind.rescheduled => PhosphorIconsBold.clockClockwise,
              _ => PhosphorIconsBold.calendarPlus,
            },
          ),
          seconds: 10,
        );
        continue;
      }
      _show(
        _Banner(
          id: n.id,
          title: l.notices,
          body: '${noticeText(ctx, n)} ${l.noticeInformVisitor}',
          color: Palette.accent,
          icon: n.kind == NoticeKind.cancelled
              ? PhosphorIconsBold.calendarX
              : PhosphorIconsBold.clockClockwise,
        ),
        seconds: 14,
      );
    }
  }

  void _onSummons(List<Summon>? all) {
    if (all == null) return;
    final user = ref.read(currentUserProvider).value;
    if (!_summonsPrimed) {
      _summonsPrimed = true;
      for (final x in all) {
        _summonStatus[x.id] = x.status;
        // An unanswered summons still rings after a restart.
        if (!(x.isFor(user) && x.status == SummonStatus.sent)) {
          _seenSummons.add(x.id);
        }
      }
    }
    final l = AppLocalizations.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    for (final x in all) {
      final before = _summonStatus[x.id];
      _summonStatus[x.id] = x.status;
      // Called in: full screen, chime and voice.
      if (x.isFor(user) &&
          x.status == SummonStatus.sent &&
          _seenSummons.add(x.id)) {
        HapticFeedback.heavyImpact();
        setState(() => _summon = x);
        ref
            .read(devicePresenceProvider)
            .notify(
              l.summonAlertTitle(headOfHost(l, x.hostId)),
              l.summonAlertBody(headOfHost(l, x.hostId)),
            );
        if (ref.read(settingsProvider).voice) {
          _sounds.ring(
            AlertType.summons,
            cue: x.hostId == Office.sg.hostId ? Cue.summonSg : Cue.summon,
            languageCode: ar ? 'ar' : 'fr',
          );
        } else {
          _sounds.ring(AlertType.summons);
        }
      }
      // Withdrawn while ringing.
      if (_summon?.id == x.id && !x.isOpen) setState(() => _summon = null);
      // The minister's side: the answer comes back.
      if ((user?.role.canSummon ?? false) &&
          !x.isFor(user) &&
          x.hostId == ref.read(hostIdProvider) &&
          before != null &&
          before != x.status &&
          (x.status == SummonStatus.coming ||
              x.status == SummonStatus.delayed ||
              x.status == SummonStatus.unavailable)) {
        _sounds.ring(AlertType.update);
        _show(
          _Banner(
            id: 'reply-${x.id}-${x.status.name}',
            title: l.summonReplyTitle,
            body: l.summonReplyBody(x.toName, summonStatusName(l, x)),
            color: summonStatusColor(x.status),
            icon: summonStatusIcon(x.status),
          ),
          seconds: 10,
        );
      }
    }
  }

  /// Minister and secretariat: a new request, or a requester asking for
  /// another time.
  void _onAudiences(List<AudienceRequest>? all) {
    if (all == null) return;
    if (!_audiencesPrimed) {
      _audiencesPrimed = true;
      for (final r in all) {
        _audienceStatus[r.id] = r.status;
      }
      return;
    }
    final l = AppLocalizations.of(context);
    for (final r in all) {
      final before = _audienceStatus[r.id];
      _audienceStatus[r.id] = r.status;
      if (r.status != AudienceStatus.pending ||
          before == AudienceStatus.pending) {
        continue;
      }
      final body = '${r.fromName} · ${r.subject}';
      // An urgent meeting request rings the minister like a priority
      // visitor: spoken aloud, red, and it stays longer.
      final special = r.isMeeting && r.urgent && (_role?.isPrincipal ?? false);
      // Ordinary requests wait in « À décider » without ringing him.
      if (_quiet && !special) continue;
      final title = r.isMeeting
          ? (r.urgent ? l.urgentMeetingRequest : l.newMeetingRequestAlert)
          : l.newAudienceAlert;
      if (special) {
        HapticFeedback.heavyImpact();
        if (ref.read(settingsProvider).voice) {
          final ar = Localizations.localeOf(context).languageCode == 'ar';
          _sounds.ring(
            AlertType.urgent,
            cue: Cue.meetingRequestUrgent,
            languageCode: ar ? 'ar' : 'fr',
          );
        } else {
          _sounds.ring(AlertType.urgent);
        }
      } else {
        _sounds.ring(r.urgent ? AlertType.urgent : AlertType.update);
      }
      ref.read(devicePresenceProvider).notify(title, body);
      _show(
        _Banner(
          id: 'aud-${r.id}-${all.length}-${_timers.length}',
          title: title,
          body: body,
          color: r.urgent ? Palette.alert : Palette.gold,
          icon: r.isMeeting
              ? PhosphorIconsBold.usersFour
              : PhosphorIconsBold.handWaving,
        ),
        seconds: special ? 40 : 14,
      );
    }
  }

  /// Minister and secretariat: an assignee reports done or blocked.
  void _onInstructions(List<Instruction>? all) {
    if (all == null) return;
    if (!_insPrimed) {
      _insPrimed = true;
      for (final i in all) {
        _insStatus[i.id] = i.status;
      }
      return;
    }
    final l = AppLocalizations.of(context);
    for (final i in all) {
      final before = _insStatus[i.id];
      _insStatus[i.id] = i.status;
      if (before == null || before == i.status) continue;
      if (i.status != InstructionStatus.done &&
          i.status != InstructionStatus.blocked) {
        continue;
      }
      // Finished work waits in « À décider »; blocked work is the desk's.
      if (_quiet) continue;
      final body = l.instructionUpdateBody(
        i.toName,
        instructionStatusName(l, i.status),
      );
      final full = '$body\n${instructionName(l, i)}';
      _sounds.ring(AlertType.update);
      ref.read(devicePresenceProvider).notify(l.instructionUpdateAlert, full);
      _show(
        _Banner(
          id: 'ins-${i.id}-${i.status.name}',
          title: l.instructionUpdateAlert,
          body: full,
          color: instructionColor(i.status),
          icon: instructionIcon(i.status),
        ),
        seconds: 14,
      );
    }
  }

  /// The assignee: a new instruction, one sent back, or a deadline close.
  void _onMyInstructions(List<Instruction>? mine) {
    if (mine == null) return;
    final l = AppLocalizations.of(context);
    if (!_myInsPrimed) {
      _myInsPrimed = true;
      for (final i in mine) {
        _myInsStatus[i.id] = i.status;
      }
      if (!_dueSoonShown) {
        _dueSoonShown = true;
        final now = DateTime.now();
        final soon = mine
            .where(
              (i) =>
                  i.isOpen &&
                  i.dueAt != null &&
                  i.dueAt!.isBefore(now.add(const Duration(hours: 24))),
            )
            .toList();
        if (soon.isNotEmpty) {
          _show(
            _Banner(
              id: 'due-soon',
              title: l.dueSoonAlert,
              body: soon.map((i) => instructionName(l, i)).join('\n'),
              color: Palette.alert,
              icon: PhosphorIconsBold.hourglassMedium,
            ),
            seconds: 12,
          );
        }
      }
      return;
    }
    for (final i in mine) {
      final before = _myInsStatus[i.id];
      _myInsStatus[i.id] = i.status;
      final isNew = before == null && i.status == InstructionStatus.sent;
      final sentBack =
          before == InstructionStatus.done &&
          i.status == InstructionStatus.inProgress;
      if (!isNew && !sentBack) continue;
      final title = isNew
          ? l.newInstructionAlert(headOfHost(l, i.hostId))
          : l.instructionUpdateAlert;
      final body = sentBack && i.reviewNote != null
          ? '${instructionName(l, i)}\n${l.sentBackLabel(i.reviewNote!)}'
          : instructionName(l, i);
      HapticFeedback.heavyImpact();
      _sounds.ring(
        i.priority == InstructionPriority.urgent
            ? AlertType.urgent
            : AlertType.update,
      );
      ref.read(devicePresenceProvider).notify(title, body);
      _show(
        _Banner(
          id: 'myins-${i.id}-${i.status.name}',
          title: title,
          body: body,
          color: i.priority == InstructionPriority.urgent
              ? Palette.alert
              : Palette.gold,
          icon: PhosphorIconsBold.clipboardText,
        ),
        seconds: 20,
      );
    }
  }

  /// The requester: the minister's answer comes back.
  void _onMyAudiences(List<AudienceRequest>? mine) {
    if (mine == null) return;
    if (!_myAudiencesPrimed) {
      _myAudiencesPrimed = true;
      for (final r in mine) {
        _myAudienceStatus[r.id] = r.status;
      }
      return;
    }
    final l = AppLocalizations.of(context);
    for (final r in mine) {
      final before = _myAudienceStatus[r.id];
      _myAudienceStatus[r.id] = r.status;
      if (before != AudienceStatus.pending || r.status == before) continue;
      final at = r.scheduledStart == null
          ? ''
          : '\u2068${dayAndTime(context, r.scheduledStart!)}\u2069';
      final String body;
      switch (r.status) {
        case AudienceStatus.accepted when r.isMeeting:
          body = l.meetingRequestAcceptedBody(at);
        case AudienceStatus.accepted:
          body = l.audienceAcceptedBody(at);
        case AudienceStatus.proposed:
          body = l.audienceProposedBody(headOfHost(l, r.hostId), at);
        case AudienceStatus.declined:
          body = l.audienceDeclinedBody;
        default:
          continue;
      }
      final full = r.note == null ? body : '$body\n« ${r.note} »';
      HapticFeedback.heavyImpact();
      _sounds.ring(AlertType.update);
      ref.read(devicePresenceProvider).notify(l.audienceAnswerAlert, full);
      _show(
        _Banner(
          id: 'myaud-${r.id}-${r.status.name}',
          title: l.audienceAnswerAlert,
          body: full,
          color: r.status == AudienceStatus.declined
              ? Palette.alert
              : (r.status == AudienceStatus.accepted
                    ? Palette.ok
                    : Palette.info),
          icon: r.status == AudienceStatus.accepted
              ? PhosphorIconsBold.calendarCheck
              : (r.status == AudienceStatus.declined
                    ? PhosphorIconsBold.prohibit
                    : PhosphorIconsBold.clockClockwise),
        ),
        seconds: 20,
      );
    }
  }

  /// An invitee: a new invitation, a meeting moved or cancelled.
  void _onMyMeetings(List<Meeting>? mine) {
    if (mine == null) return;
    if (!_myMeetingsPrimed) {
      _myMeetingsPrimed = true;
      for (final m in mine) {
        _myMeetings[m.id] = m;
      }
      return;
    }
    final l = AppLocalizations.of(context);
    final now = DateTime.now();
    for (final m in mine) {
      final before = _myMeetings[m.id];
      _myMeetings[m.id] = m;
      if (m.isOver(now)) continue;
      final String title;
      if (before == null && !m.cancelled) {
        title = l.meetingInvitation;
      } else if (before != null && !before.cancelled && m.cancelled) {
        title = l.meetingCancelledAlert;
      } else if (before != null &&
          !m.cancelled &&
          (before.start != m.start || before.minutes != m.minutes)) {
        title = l.meetingMovedAlert;
      } else {
        continue;
      }
      final body =
          '${m.title}\n\u2068${dayAndTime(context, m.start)}\u2069'
          '${m.location == null ? '' : '  ·  ${m.location}'}';
      HapticFeedback.heavyImpact();
      _sounds.ring(m.urgent ? AlertType.urgent : AlertType.update);
      ref.read(devicePresenceProvider).notify(title, body);
      _show(
        _Banner(
          id: 'mymeet-${m.id}-${m.start.millisecondsSinceEpoch}-${m.cancelled}',
          title: title,
          body: body,
          color: m.cancelled ? Palette.alert : Palette.gold,
          icon: m.cancelled
              ? PhosphorIconsBold.calendarX
              : PhosphorIconsBold.usersFour,
        ),
        seconds: 20,
      );
    }
  }

  /// The minister and the secretariat, who convene: each answer as it
  /// comes in.
  void _onMeetings(List<Meeting>? all) {
    if (all == null) return;
    if (!_meetingsPrimed) {
      _meetingsPrimed = true;
      for (final m in all) {
        _meetings[m.id] = m;
      }
      return;
    }
    final l = AppLocalizations.of(context);
    final role = _role;
    // Answers are the desk's business; the minister sees them on the card.
    if (!(role?.isDesk ?? false)) return;
    for (final m in all) {
      final before = _meetings[m.id];
      _meetings[m.id] = m;
      if (before == null || m.cancelled) continue;
      for (final i in m.invitees) {
        final was = before.inviteeOf(i.personId)?.response;
        if (was == i.response || i.response == MeetingResponse.pending) {
          continue;
        }
        final answer =
            i.response == MeetingResponse.represented && i.delegate != null
            ? l.representedBy(i.delegate!)
            : responseName(l, i.response);
        final body = '${l.meetingAnswer(i.name, answer)}\n${m.title}';
        HapticFeedback.mediumImpact();
        ref.read(devicePresenceProvider).notify(l.meetingAnswerAlert, body);
        _show(
          _Banner(
            id: 'meetans-${m.id}-${i.personId}-${i.response.name}',
            title: l.meetingAnswerAlert,
            body: body,
            color: responseColor(i.response),
            icon: PhosphorIconsBold.usersFour,
          ),
          seconds: 12,
        );
      }
    }
  }

  /// Before each event ([AppSettings.reminderMinutes], 10 by default):
  /// every invitee who is coming to a meeting, and, for the office's own
  /// agenda, its head and its secretariat.
  void _remind(DateTime now) {
    final role = _role;
    final personId = ref.read(currentUserProvider).value?.personId;
    final settings = ref.read(settingsProvider);
    final lead = settings.reminderMinutes;
    bool soon(DateTime start) {
      final left = start.difference(now);
      return !left.isNegative && left <= Duration(minutes: lead);
    }

    final meetings = <Meeting>[
      ...?ref.read(myMeetingsProvider).value,
      if (role?.isPrincipal ?? false) ...?ref.read(meetingsProvider).value,
    ];
    for (final m in meetings) {
      if (m.cancelled || !soon(m.start)) continue;
      final mine = personId == null ? null : m.inviteeOf(personId);
      if (mine != null &&
          (mine.response == MeetingResponse.absent ||
              mine.response == MeetingResponse.represented)) {
        continue;
      }
      _addReminder(
        Reminder(
          key: 'meet-${m.id}-${m.start.millisecondsSinceEpoch}',
          event: SharedEvent.ofMeeting(m),
          alert: m.urgent ? AlertType.urgent : AlertType.meeting,
          lead: lead,
        ),
      );
    }
    if (role?.canManageAgenda ?? false) {
      final categories = ref.read(visitorCategoryMapProvider);
      final agenda =
          ref.read(todayAgendaProvider).value ?? const <Appointment>[];
      for (final a in agenda) {
        if (a.status != AppointmentStatus.scheduled || !soon(a.start)) continue;
        final category = categories[a.categoryId];
        _addReminder(
          Reminder(
            key: 'appt-${a.id}-${a.start.millisecondsSinceEpoch}',
            event: SharedEvent.ofAppointment(a),
            alert: a.urgent
                ? AlertType.urgent
                : !a.kind.isVisit
                ? AlertType.protocol
                : category?.alert == AlertStyle.special
                ? AlertType.vip
                : AlertType.meeting,
            lead: lead,
            category: a.kind.isVisit ? category : null,
          ),
        );
      }
    }
    // Begun and never answered, cancelled or moved: it leaves by itself.
    final old = [
      for (final r in _reminders)
        if (now.difference(r.event.start) > const Duration(minutes: 5) ||
            !_stands(r.event))
          r,
    ];
    if (old.isNotEmpty) setState(() => _reminders.removeWhere(old.contains));
    _remindSpeeches(now);
  }

  /// Still in the calendar, at the same time?
  bool _stands(SharedEvent e) => e.meeting
      ? [
          ...?ref.read(myMeetingsProvider).value,
          ...?ref.read(meetingsProvider).value,
        ].any((m) => m.id == e.id && !m.cancelled && m.start == e.start)
      : (ref.read(todayAgendaProvider).value ?? const <Appointment>[]).any(
          (a) => a.id == e.id && a.isActive && a.start == e.start,
        );

  void _addReminder(Reminder r) {
    if (_reminded.add(r.key)) _ringReminder(r);
  }

  void _ringReminder(Reminder r) {
    final l = AppLocalizations.of(context);
    final e = r.event;
    HapticFeedback.heavyImpact();
    if (e.meeting && ref.read(settingsProvider).voice) {
      _sounds.ring(
        r.alert,
        cue: Cue.meetingSoon,
        languageCode: _isAr() ? 'ar' : 'fr',
        times: 1,
      );
    } else {
      _sounds.ring(r.alert);
    }
    ref
        .read(devicePresenceProvider)
        .notify(
          e.meeting ? l.meetingSoon(r.lead) : l.appointmentSoon(r.lead),
          '${e.title}\n${facts([hm(context, e.start), e.location])}',
        );
    setState(() {
      _reminders
        ..add(r)
        ..sort((a, b) => a.event.start.compareTo(b.event.start));
    });
  }

  void _closeReminder(Reminder r) {
    ref.read(announcerProvider).stop();
    setState(() => _reminders.remove(r));
  }

  void _snooze(Reminder r) {
    _closeReminder(r);
    final id = 'snooze-${r.key}';
    _timers[id]?.cancel();
    _timers[id] = Timer(const Duration(minutes: 5), () {
      _timers.remove(id);
      if (mounted && _stands(r.event)) _ringReminder(r);
    });
  }

  /// Half an hour before an event whose speech has not come: the
  /// secretariat and the people who write it.
  void _remindSpeeches(DateTime now) {
    if (_quiet) return;
    for (final e in ref.read(missingSpeechesProvider)) {
      final left = e.start.difference(now);
      if (left.isNegative || left > const Duration(minutes: 30)) continue;
      _speechMissing(
        e.id,
        AppLocalizations.of(context)
            .noticeSpeechMissing(e.title ?? '', dayAndTime(context, e.start)),
      );
    }
  }

  void _speechMissing(String eventId, String body) {
    // Once, whether this device or the server saw it first.
    if (!_reminded.add('speech-$eventId')) return;
    final l = AppLocalizations.of(context);
    HapticFeedback.heavyImpact();
    _sounds.ring(AlertType.urgent);
    ref.read(devicePresenceProvider).notify(l.speechMissing, body);
    _show(
      _Banner(
        id: 'speech-$eventId',
        title: l.speechMissing,
        body: body,
        color: Palette.urgent,
        icon: PhosphorIconsBold.fileDashed,
      ),
      seconds: 60,
    );
  }

  void _onSpeechNotice(Notice n) {
    final body = noticeText(context, n);
    if (n.kind == NoticeKind.speechMissing) {
      _speechMissing(n.appointmentId ?? n.id, body);
      return;
    }
    final l = AppLocalizations.of(context);
    if (n.urgent) {
      HapticFeedback.heavyImpact();
      _sounds.ring(AlertType.urgent);
    } else if (!_quiet) {
      _sounds.ring(AlertType.update);
    }
    ref.read(devicePresenceProvider).notify(l.navSpeeches, body);
    _show(
      _Banner(
        id: n.id,
        title: l.navSpeeches,
        body: body,
        color: n.urgent ? Palette.urgent : Palette.ok,
        icon: PhosphorIconsBold.filePdf,
      ),
      seconds: n.urgent ? 40 : 12,
    );
  }

  bool _isAr() => Localizations.localeOf(context).languageCode == 'ar';

  /// Minister: a folder arrives (très urgent is spoken and stays 40 s).
  /// Secretariat: the minister asks for one, or one is ready to hand back.
  void _onFolders(List<SignFolder>? all) {
    if (all == null) return;
    if (!_foldersPrimed) {
      _foldersPrimed = true;
      for (final f in all) {
        _folders[f.id] = f;
      }
      return;
    }
    final l = AppLocalizations.of(context);
    final role = _role;
    final minister = role?.isPrincipal ?? false;
    final desk = (role?.isDesk ?? false) || role == Role.superAdmin;
    final ar = _isAr();
    for (final f in all) {
      final before = _folders[f.id];
      _folders[f.id] = f;
      final body = '${f.subject}\n${f.fromName(ar)}';
      if (before == null) {
        if (!minister || !f.isWaiting) continue;
        if (f.hostId != ref.read(hostIdProvider)) continue;
        final very = f.priority == FolderPriority.veryUrgent;
        // Only « très urgent » rings; the rest waits in « À décider ».
        if (!very) continue;
        final title = very
            ? l.alertFolderVeryUrgent
            : f.visaed
            ? l.alertFolderVisaed
            : l.alertFolderNew;
        if (very) {
          HapticFeedback.heavyImpact();
          if (ref.read(settingsProvider).voice) {
            _sounds.ring(
              AlertType.urgent,
              cue: Cue.folderVeryUrgent,
              languageCode: ar ? 'ar' : 'fr',
            );
          } else {
            _sounds.ring(AlertType.urgent);
          }
        } else {
          _sounds.ring(AlertType.folder);
        }
        ref.read(devicePresenceProvider).notify(title, body);
        _show(
          _Banner(
            id: 'fol-${f.id}',
            title: title,
            body: body,
            color: folderPriorityColor(f.priority),
            icon: folderPriorityIcon(f.priority),
          ),
          seconds: very ? 40 : 14,
        );
        continue;
      }
      if (!desk) continue;
      if (f.isWanted && !before.isWanted) {
        HapticFeedback.heavyImpact();
        _sounds.ring(AlertType.folder);
        ref
            .read(devicePresenceProvider)
            .notify(l.alertFolderWanted(headOfHost(l, f.hostId)), body);
        _show(
          _Banner(
            id: 'folwant-${f.id}-${f.wantedAt?.millisecondsSinceEpoch}',
            title: l.alertFolderWanted(headOfHost(l, f.hostId)),
            body: body,
            color: Palette.gold,
            icon: PhosphorIconsBold.handGrabbing,
          ),
          seconds: 40,
        );
      }
      if (before.isWaiting &&
          (f.status == FolderStatus.signed ||
              f.status == FolderStatus.returned)) {
        final signed = f.status == FolderStatus.signed;
        final title = signed ? l.alertFolderSigned : l.alertFolderReturned;
        _sounds.ring(AlertType.folder);
        ref.read(devicePresenceProvider).notify(title, body);
        _show(
          _Banner(
            id: 'foldone-${f.id}-${f.status.name}',
            title: title,
            body: f.remark == null ? body : '$body\n« ${f.remark} »',
            color: signed ? Palette.ok : Palette.gold,
            icon: signed
                ? PhosphorIconsBold.signature
                : PhosphorIconsBold.arrowUUpLeft,
          ),
          seconds: 14,
        );
      }
    }
  }

  /// A director: their folder is signed or sent back.
  void _onMyFolders(List<SignFolder>? mine) {
    if (mine == null) return;
    if (!_myFoldersPrimed) {
      _myFoldersPrimed = true;
      for (final f in mine) {
        _myFolders[f.id] = f.status;
      }
      return;
    }
    final l = AppLocalizations.of(context);
    for (final f in mine) {
      final before = _myFolders[f.id];
      _myFolders[f.id] = f.status;
      if (before != FolderStatus.waiting) continue;
      if (f.status != FolderStatus.signed &&
          f.status != FolderStatus.returned) {
        continue;
      }
      final signed = f.status == FolderStatus.signed;
      final title = signed ? l.alertFolderReady : l.alertFolderBack;
      final body = f.remark == null
          ? f.subject
          : '${f.subject}\n« ${f.remark} »';
      _sounds.ring(AlertType.folder);
      ref.read(devicePresenceProvider).notify(title, body);
      _show(
        _Banner(
          id: 'myfol-${f.id}-${f.status.name}',
          title: title,
          body: body,
          color: signed ? Palette.ok : Palette.gold,
          icon: signed
              ? PhosphorIconsBold.signature
              : PhosphorIconsBold.arrowUUpLeft,
        ),
        seconds: 14,
      );
    }
  }

  /// Minister, once each afternoon from 14:00: urgent folders still waiting.
  /// (Normal ones go in the morning « Point du jour ».)
  void _remindFolders(DateTime now) {
    if (!(_role?.isPrincipal ?? false) || now.hour < 14) return;
    final today = DateTime(now.year, now.month, now.day);
    if (_foldersRemindedOn == today) return;
    final urgent = [
      for (final f in ref.read(waitingFoldersProvider))
        if (f.priority != FolderPriority.normal) f,
    ];
    if (ref.read(foldersProvider).value == null) return;
    _foldersRemindedOn = today;
    if (urgent.isEmpty) return;
    final l = AppLocalizations.of(context);
    final title = l.alertFoldersUrgent(urgent.length);
    final body = urgent.take(3).map((f) => f.subject).join('\n');
    ref.read(devicePresenceProvider).notify(title, body);
    _show(
      _Banner(
        id: 'folremind-${today.millisecondsSinceEpoch}',
        title: title,
        body: body,
        color: folderPriorityColor(FolderPriority.urgent),
        icon: PhosphorIconsBold.signature,
      ),
      seconds: 60,
    );
  }

  _Banner _arrivalBanner(Visit v, VisitorCategory? c) {
    final l = AppLocalizations.of(context);
    return _Banner(
      id: v.id,
      title: l.arrivalTitle(categoryName(context, c)),
      body: l.arrivalBody(v.visitorName),
      color: categoryColor(c),
      icon: categoryIcon(c),
      visit: v,
    );
  }

  void _show(_Banner b, {required int seconds}) {
    setState(() => _banners.insert(0, b));
    _timers[b.id] = Timer(Duration(seconds: seconds), () => _dismiss(b.id));
  }

  void _dismiss(String id) {
    _timers.remove(id)?.cancel();
    if (mounted) setState(() => _banners.removeWhere((b) => b.id == id));
  }

  Future<void> _admit(Visit v) async {
    HapticFeedback.mediumImpact();
    _dismiss(v.id);
    setState(() => _special = null);
    await ref.read(receptionProvider).admit(v);
  }

  /// A list being reloaded still carries the old one: wait for the new
  /// list, or a module switched back on would count as all new.
  static T? _settled<T>(AsyncValue<T> v) => v.isLoading ? null : v.value;

  /// Start counting again without replaying old events.
  void _restart() {
    _restartMeetings();
    _restartFolders();
    _restartAudiences();
    _restartInstructions();
    // A different person: start again without replaying old events.
    _visitsPrimed = false;
    _noticesPrimed = false;
    _summonsPrimed = false;
  }

  void _restartMeetings() {
    _myMeetingsPrimed = false;
    _meetingsPrimed = false;
    _myMeetings.clear();
    _meetings.clear();
    _reminded.clear();
    _reminders.clear();
  }

  void _restartFolders() {
    _foldersPrimed = false;
    _myFoldersPrimed = false;
    _folders.clear();
    _myFolders.clear();
    _foldersRemindedOn = null;
  }

  void _restartAudiences() {
    _audiencesPrimed = false;
    _myAudiencesPrimed = false;
  }

  void _restartInstructions() {
    _insPrimed = false;
    _myInsPrimed = false;
    _dueSoonShown = false;
    _insStatus.clear();
    _myInsStatus.clear();
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the categories loaded app-wide: alerts and queue ranks need them.
    ref.watch(visitorCategoryMapProvider);
    // Office devices report they are live; settings stay loaded.
    ref.watch(deviceHeartbeatProvider);
    ref.watch(settingsProvider);
    ref.listen(todayVisitsProvider, (_, next) => _onVisits(next.value));
    ref.listen(noticesProvider, (_, next) => _onNotices(next.value));
    ref.listen(todaySummonsProvider, (_, next) => _onSummons(next.value));
    ref.listen(audiencesProvider, (_, next) => _onAudiences(_settled(next)));
    ref.listen(
      myAudiencesProvider,
      (_, next) => _onMyAudiences(_settled(next)),
    );
    ref.listen(
      instructionsProvider,
      (_, next) => _onInstructions(_settled(next)),
    );
    ref.listen(
      myInstructionsProvider,
      (_, next) => _onMyInstructions(_settled(next)),
    );
    ref.listen(myMeetingsProvider, (_, next) => _onMyMeetings(_settled(next)));
    ref.listen(meetingsProvider, (_, next) => _onMeetings(_settled(next)));
    // Opened, or an appointment added, minutes before it starts: the
    // reminder does not wait for the next minute.
    ref.listen(todayAgendaProvider, (_, next) {
      if (next.hasValue) _remind(ref.read(clockProvider)());
    });
    ref.listen(missingSpeechesProvider, (_, _) {});
    ref.listen(soundsProvider, (_, _) {});
    ref.listen(minuteProvider, (_, now) {
      _remind(now);
      _remindFolders(now);
    });
    ref.listen(foldersProvider, (_, next) => _onFolders(_settled(next)));
    ref.listen(myFoldersProvider, (_, next) => _onMyFolders(_settled(next)));
    ref.listen(currentUserProvider.select((u) => u.value?.uid), (_, _) {
      _restart();
      setState(() {
        _special = null;
        _summon = null;
        _banners.clear();
      });
    });
    // A module switched on again: its lists come back whole; take them
    // as the new starting point instead of announcing each item.
    ref.listen(
      moduleOnProvider(AppModule.meetings),
      (_, _) => _restartMeetings(),
    );
    ref.listen(moduleOnProvider(AppModule.meetings), (_, _) {
      _restartAudiences(); // meeting requests come and go with meetings
    });
    ref.listen(
      moduleOnProvider(AppModule.audiences),
      (_, _) => _restartAudiences(),
    );
    ref.listen(
      moduleOnProvider(AppModule.folders),
      (_, _) => _restartFolders(),
    );
    ref.listen(
      moduleOnProvider(AppModule.instructions),
      (_, _) => _restartInstructions(),
    );

    final special = _special;
    final phone = MediaQuery.sizeOf(context).width < 600;
    return Stack(
      children: [
        widget.child,
        PositionedDirectional(
          top: 0,
          end: 0,
          child: ValueListenableBuilder<bool>(
            valueListenable: voiceRecording,
            builder: (context, busy, banners) =>
                Offstage(offstage: busy && phone, child: banners),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(Space.m),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: (MediaQuery.sizeOf(context).width - 32).clamp(
                      200,
                      420,
                    ),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // What starts soon stays on top until it is answered.
                        for (final r in _reminders.take(phone ? 1 : 2))
                          ReminderCard(
                            key: ValueKey('reminder-${r.key}'),
                            reminder: r,
                            onDone: () => _closeReminder(r),
                            onSnooze: () => _snooze(r),
                            onRead: (s) {
                              _closeReminder(r);
                              // This sits above the pages: the PDF opens on
                              // their navigator.
                              final pages = ref
                                  .read(routerProvider)
                                  .configuration
                                  .navigatorKey
                                  .currentContext;
                              if (pages != null) openSpeech(pages, s);
                            },
                          ),
                        // Phones: one banner at a time (it spans the width,
                        // more would cover the page), swiped up to dismiss
                        // like Android's own; wide screens: three, swiped
                        // sideways.
                        for (final b in _banners.take(
                          phone ? (_reminders.isEmpty ? 1 : 0) : 3,
                        ))
                          Dismissible(
                            key: ValueKey('banner-${b.id}'),
                            direction: phone
                                ? DismissDirection.up
                                : DismissDirection.horizontal,
                            onDismissed: (_) => _dismiss(b.id),
                            child: _BannerCard(
                              key: ValueKey(b.id),
                              banner: b,
                              onClose: () => _dismiss(b.id),
                              onAdmit: b.visit == null
                                  ? null
                                  : () => _admit(b.visit!),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_summon != null)
          Positioned.fill(
            child: SummonAlert(
              key: ValueKey(_summon!.id),
              summon: _summon!,
              onDone: () => setState(() => _summon = null),
            ),
          ),
        if (special != null)
          Positioned.fill(
            child: SpecialArrival(
              key: ValueKey(special.id),
              visit: special,
              onAdmit: () => _admit(special),
              onLater: () => setState(() => _special = null),
            ),
          ),
      ],
    );
  }
}

String noticeText(BuildContext context, Notice n) {
  final l = AppLocalizations.of(context);
  final from = n.from == null ? '' : dayAndTime(context, n.from!);
  final head = headOf(l, n.audience.office ?? Office.minister);
  return switch (n.kind) {
    // Addressed to the minister or SG: someone else changed their agenda.
    NoticeKind.added => l.noticeAgendaAdded(n.visitorName, from),
    NoticeKind.rescheduled when n.audience.isPrincipal => l.noticeAgendaMoved(
      n.visitorName,
      from,
      n.to == null ? '' : dayAndTime(context, n.to!),
    ),
    NoticeKind.cancelled when n.audience.isPrincipal => l.noticeAgendaCancelled(
      n.visitorName,
      from,
    ),
    NoticeKind.rescheduled => l.noticeRescheduled(
      head,
      n.visitorName,
      from,
      n.to == null ? '' : dayAndTime(context, n.to!),
    ),
    NoticeKind.cancelled => l.noticeCancelled(head, n.visitorName, from),
    NoticeKind.delegated => l.noticeDelegated(head, n.visitorName),
    NoticeKind.speechAdded => l.noticeSpeechAdded(n.visitorName, from),
    NoticeKind.speechMissing => l.noticeSpeechMissing(n.visitorName, from),
  };
}

class _BannerCard extends StatefulWidget {
  const _BannerCard({
    super.key,
    required this.banner,
    required this.onClose,
    this.onAdmit,
  });
  final _Banner banner;
  final VoidCallback onClose;
  final VoidCallback? onAdmit;

  @override
  State<_BannerCard> createState() => _BannerCardState();
}

class _BannerCardState extends State<_BannerCard>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final b = widget.banner;
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: FadeTransition(
        opacity: _c,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, -.4),
            end: Offset.zero,
          ).animate(curve),
          child: Container(
            decoration: BoxDecoration(
              color: Palette.card.withValues(alpha: 0.98),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: b.color.withValues(alpha: .7)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 30,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 8, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: b.color.withValues(alpha: .16),
                    border: Border.all(color: b.color.withValues(alpha: .6)),
                  ),
                  child: Icon(b.icon, color: b.color, size: 20),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b.title.toUpperCase(),
                        style: text.labelSmall?.copyWith(color: b.color),
                      ),
                      const SizedBox(height: 4),
                      Text(b.body, style: text.bodyMedium),
                      if (widget.onAdmit != null) ...[
                        const SizedBox(height: Space.s),
                        PillButton(
                          label: l.admit,
                          height: 48,
                          icon: const Icon(PhosphorIconsBold.signIn, size: 16),
                          onPressed: widget.onAdmit,
                        ),
                      ],
                    ],
                  ),
                ),
                // Banners float above the navigator (no overlay for a
                // tooltip): the name goes to screen readers directly.
                Semantics(
                  button: true,
                  label: MaterialLocalizations.of(context).closeButtonLabel,
                  onTap: widget.onClose,
                  excludeSemantics: true,
                  child: IconButton(
                    onPressed: widget.onClose,
                    icon: Icon(
                      PhosphorIconsBold.x,
                      size: 18,
                      color: Palette.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen arrival of a diplomat or VIP on the minister's tablet.
class SpecialArrival extends ConsumerWidget {
  const SpecialArrival({
    super.key,
    required this.visit,
    required this.onAdmit,
    required this.onLater,
  });

  final Visit visit;
  final VoidCallback onAdmit;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final v = visit;
    final category = ref.watch(visitorCategoryMapProvider)[v.categoryId];
    return AlertStage(
      color: categoryColor(category),
      icon: categoryIcon(category),
      kicker: l.arrivalTitle(categoryName(context, category)),
      title: v.visitorName,
      subtitle: v.organisation,
      body: [
        l.arrivedAt(hm(context, v.arrivedAt)),
        ?v.purpose,
      ].map(isolate).join(' · '),
      image: photoProvider(v.photo),
      footer: v.delegation.isEmpty
          ? null
          : DelegationList(members: v.delegation, center: true),
      actions: [
        PillButton(
          label: l.admit,
          height: 56,
          icon: const Icon(PhosphorIconsBold.signIn),
          onPressed: onAdmit,
        ),
        PillButton(
          label: l.later,
          kind: PillKind.ghost,
          height: 56,
          onPressed: onLater,
        ),
      ],
    );
  }
}

/// The full-screen alert layout: pulsing ring, kicker, title, actions.
class AlertStage extends StatefulWidget {
  const AlertStage({
    super.key,
    required this.color,
    required this.icon,
    required this.kicker,
    required this.title,
    required this.actions,
    this.subtitle,
    this.body,
    this.titleStyle,
    this.image,
    this.footer,
  });

  /// A portrait in place of the icon (a VIP photographed at the desk).
  final ImageProvider? image;

  /// Under the body (a VIP's delegation).
  final Widget? footer;

  final Color color;
  final IconData icon;
  final String kicker;
  final String title;
  final String? subtitle;
  final String? body;
  final TextStyle? titleStyle;
  final List<Widget> actions;

  @override
  State<AlertStage> createState() => _AlertStageState();
}

class _AlertStageState extends State<AlertStage> with TickerProviderStateMixin {
  late final _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  )..forward();
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void initState() {
    super.initState();
    if (!WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = widget.color;
    final curve = CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic);

    return Material(
      type: MaterialType.transparency,
      child: FadeTransition(
        opacity: curve,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            color: Palette.scrim,
            child: Stack(
              children: [
                Positioned.fill(
                  child: StarLattice(
                    cell: 48,
                    color: Palette.accent.withValues(alpha: 0.06),
                  ),
                ),
                Center(
                  child: ScaleTransition(
                    scale: Tween(begin: .94, end: 1.0).animate(curve),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(Space.l),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: Semantics(
                          liveRegion: true,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              RepaintBoundary(
                                child: AnimatedBuilder(
                                  animation: _pulse,
                                  builder: (context, child) => CustomPaint(
                                    painter: _PulsePainter(_pulse.value, color),
                                    child: child,
                                  ),
                                  child: Container(
                                    width: 132,
                                    height: 132,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          color.withValues(alpha: .28),
                                          Palette.card,
                                        ],
                                      ),
                                      border: Border.all(
                                        color: color,
                                        width: 2,
                                      ),
                                      image: widget.image == null
                                          ? null
                                          : DecorationImage(
                                              image: widget.image!,
                                              fit: BoxFit.cover,
                                            ),
                                    ),
                                    child: widget.image != null
                                        ? null
                                        : Icon(
                                            widget.icon,
                                            color: color,
                                            size: 54,
                                          ),
                                  ),
                                ),
                              ),
                              SizedBox(height: Space.xl),
                              Text(
                                widget.kicker.toUpperCase(),
                                textAlign: TextAlign.center,
                                style: text.labelSmall?.copyWith(
                                  color: color,
                                  fontSize: 13,
                                ),
                              ),
                              SizedBox(height: Space.m),
                              Text(
                                widget.title,
                                textAlign: TextAlign.center,
                                style: widget.titleStyle ?? text.displayMedium,
                              ),
                              if (widget.subtitle != null) ...[
                                SizedBox(height: Space.s),
                                Text(
                                  widget.subtitle!,
                                  textAlign: TextAlign.center,
                                  style: text.titleLarge?.copyWith(
                                    color: color,
                                  ),
                                ),
                              ],
                              SizedBox(height: Space.l),
                              OrnamentDivider(width: 160),
                              if (widget.body != null) ...[
                                const SizedBox(height: Space.l),
                                Text(
                                  widget.body!,
                                  textAlign: TextAlign.center,
                                  style: text.bodyLarge?.copyWith(
                                    color: Palette.muted,
                                  ),
                                ),
                              ],
                              if (widget.footer != null) ...[
                                const SizedBox(height: Space.l),
                                widget.footer!,
                              ],
                              const SizedBox(height: Space.xl),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: Space.m,
                                runSpacing: Space.m,
                                children: widget.actions,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PulsePainter extends CustomPainter {
  _PulsePainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    for (final phase in [0.0, .5]) {
      final p = (t + phase) % 1;
      canvas.drawCircle(
        c,
        r + 8 + 46 * p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = color.withValues(alpha: .55 * (1 - p)),
      );
    }
  }

  @override
  bool shouldRepaint(_PulsePainter old) => old.t != t || old.color != color;
}
