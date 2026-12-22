import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart';
import '../../core/widgets/modal.dart';
import '../../app/reception.dart' show minuteProvider;
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';

/// Super-admin: the audit log, as a day-by-day timeline. Filter by area,
/// search by person or object. Entries cannot be changed.

IconData areaIcon(AuditArea a) => switch (a) {
  AuditArea.agenda => PhosphorIconsBold.calendarBlank,
  AuditArea.reception => PhosphorIconsBold.armchair,
  AuditArea.summons => PhosphorIconsBold.megaphoneSimple,
  AuditArea.audiences => PhosphorIconsBold.handWaving,
  AuditArea.instructions => PhosphorIconsBold.clipboardText,
  AuditArea.meetings => PhosphorIconsBold.usersFour,
  AuditArea.folders => PhosphorIconsBold.signature,
  AuditArea.directory => PhosphorIconsBold.addressBook,
  AuditArea.accounts => PhosphorIconsBold.shieldCheck,
  AuditArea.settings => PhosphorIconsBold.gearSix,
};

Color areaColor(AuditArea a) => switch (a) {
  AuditArea.agenda => Palette.gold,
  AuditArea.reception => Palette.ok,
  AuditArea.summons => Palette.alert,
  AuditArea.audiences => Palette.accent,
  AuditArea.instructions => Palette.info,
  AuditArea.meetings => Palette.violet,
  AuditArea.folders => Palette.accent,
  AuditArea.directory => Palette.accent,
  AuditArea.accounts => Palette.accent,
  AuditArea.settings => Palette.muted,
};

String areaName(AppLocalizations l, AuditArea a) => switch (a) {
  AuditArea.agenda => l.areaAgenda,
  AuditArea.reception => l.areaReception,
  AuditArea.summons => l.areaSummons,
  AuditArea.audiences => l.areaAudiences,
  AuditArea.instructions => l.areaInstructions,
  AuditArea.meetings => l.areaMeetings,
  AuditArea.folders => l.areaFolders,
  AuditArea.directory => l.areaDirectory,
  AuditArea.accounts => l.areaAccounts,
  AuditArea.settings => l.areaSettings,
};

String auditVerb(AppLocalizations l, AuditAction a) => switch (a) {
  AuditAction.appointmentSaved => l.auditAppointmentSaved,
  AuditAction.appointmentMoved => l.auditAppointmentMoved,
  AuditAction.appointmentCancelled => l.auditAppointmentCancelled,
  AuditAction.visitorRegistered => l.auditVisitorRegistered,
  AuditAction.visitorAdmitted => l.auditVisitorAdmitted,
  AuditAction.queueReordered => l.auditQueueReordered,
  AuditAction.summonSent => l.auditSummonSent,
  AuditAction.summonWithdrawn => l.auditSummonWithdrawn,
  AuditAction.audienceRequested => l.auditAudienceRequested,
  AuditAction.audienceAccepted => l.auditAudienceAccepted,
  AuditAction.audienceProposed => l.auditAudienceProposed,
  AuditAction.audienceDeclined => l.auditAudienceDeclined,
  AuditAction.instructionSent => l.auditInstructionSent,
  AuditAction.instructionValidated => l.auditInstructionValidated,
  AuditAction.instructionSentBack => l.auditInstructionSentBack,
  AuditAction.instructionWithdrawn => l.auditInstructionWithdrawn,
  AuditAction.meetingConvened => l.auditMeetingConvened,
  AuditAction.meetingEdited => l.auditMeetingEdited,
  AuditAction.meetingCancelled => l.auditMeetingCancelled,
  AuditAction.meetingClosed => l.auditMeetingClosed,
  AuditAction.decisionRecorded => l.auditDecisionRecorded,
  AuditAction.meetingRequested => l.auditMeetingRequested,
  AuditAction.folderLogged => l.auditFolderLogged,
  AuditAction.folderSigned => l.auditFolderSigned,
  AuditAction.folderVisaed => l.auditFolderVisaed,
  AuditAction.folderReturned => l.auditFolderReturned,
  AuditAction.folderWanted => l.auditFolderWanted,
  AuditAction.folderHandedBack => l.auditFolderHandedBack,
  AuditAction.personSaved => l.auditPersonSaved,
  AuditAction.personArchived => l.auditPersonArchived,
  AuditAction.organSaved => l.auditOrganSaved,
  AuditAction.photoApproved => l.auditPhotoApproved,
  AuditAction.photoRejected => l.auditPhotoRejected,
  AuditAction.accountCreated => l.auditAccountCreated,
  AuditAction.roleChanged => l.auditRoleChanged,
  AuditAction.accountRevoked => l.auditAccountRevoked,
  AuditAction.categorySaved => l.auditCategorySaved,
  AuditAction.settingsChanged => l.auditSettingsChanged,
  AuditAction.appointmentRestored => l.auditAppointmentRestored,
  AuditAction.speechAdded => l.auditSpeechAdded,
  AuditAction.speechRemoved => l.auditSpeechRemoved,
  AuditAction.decisionRemoved => l.auditDecisionRemoved,
  AuditAction.folderEdited => l.auditFolderEdited,
  AuditAction.folderReopened => l.auditFolderReopened,
  AuditAction.folderBrought => l.auditFolderBrought,
  AuditAction.permissionsChanged => l.auditPermissionsChanged,
  AuditAction.secretChanged => l.auditSecretChanged,
  AuditAction.secretReset => l.auditSecretReset,
  AuditAction.enrolmentCodeCreated => l.auditEnrolmentCodeCreated,
  AuditAction.deviceEnrolled => l.auditDeviceEnrolled,
  AuditAction.deviceRemoved => l.auditDeviceRemoved,
};

/// The stored detail, made readable: role codes become role names.
String? _detail(AppLocalizations l, AuditEntry e) {
  final d = e.detail;
  if (d == null || d.isEmpty) return null;
  if (e.action == AuditAction.roleChanged) {
    for (final r in Role.values) {
      if (r.name == d) return roleName(l, r);
    }
  }
  if (e.action == AuditAction.accountCreated) return null;
  return d;
}

class AuditScreen extends ConsumerStatefulWidget {
  const AuditScreen({super.key});

  @override
  ConsumerState<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends ConsumerState<AuditScreen> {
  final _search = TextEditingController();
  AuditArea? _area;
  int _limit = 40;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final now = ref.watch(minuteProvider);
    final async = ref.watch(auditLogProvider);
    final all = async.value ?? const <AuditEntry>[];
    final q = _search.text.trim().toLowerCase();
    final shown = [
      for (final e in all)
        if ((_area == null || e.action.area == _area) &&
            (q.isEmpty ||
                '${e.actorName} ${e.target} ${e.detail ?? ''}'
                    .toLowerCase()
                    .contains(q)))
          e,
    ];
    final today = [
      for (final e in all)
        if (DateUtils.isSameDay(e.at, now)) e,
    ];
    final actors = {for (final e in today) e.actorUid}.length;
    final page = shown.take(_limit).toList();

    // Day groups, newest first.
    final days = <DateTime, List<AuditEntry>>{};
    for (final e in page) {
      days.putIfAbsent(DateUtils.dateOnly(e.at), () => []).add(e);
    }
    final phone = isPhoneWidth(context);

    return AppShell(
      location: '/admin/audit',
      title: l.navAudit,
      subtitle: l.auditSubtitle,
      actions: [
        SearchField(
          controller: _search,
          hint: l.auditSearch,
          width: 340,
          onChanged: (_) => setState(() => _limit = 40),
        ),
      ],
      child: PageListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Reveal(
                    child: _TodayStrip(count: today.length, people: actors),
                  ),
                  const SizedBox(height: Space.l),
                  SizedBox(
                    height: 44,
                    child: FadingRow(
                      children: [
                        _AreaChip(
                          label: l.auditAll,
                          icon: PhosphorIconsBold.squaresFour,
                          color: Palette.gold,
                          selected: _area == null,
                          onTap: () => setState(() {
                            _area = null;
                            _limit = 40;
                          }),
                        ),
                        for (final a in AuditArea.values)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: Space.s,
                            ),
                            child: _AreaChip(
                              key: ValueKey('area-${a.name}'),
                              label: areaName(l, a),
                              icon: areaIcon(a),
                              color: areaColor(a),
                              selected: _area == a,
                              onTap: () => setState(() {
                                _area = _area == a ? null : a;
                                _limit = 40;
                              }),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  if (failedEmpty(async))
                    LoadError(onRetry: () => ref.invalidate(auditLogProvider))
                  else if (async.isLoading && !async.hasValue)
                    const SkeletonList(count: 6, height: 64)
                  else if (shown.isEmpty)
                    EmptyState(
                      icon: PhosphorIconsBold.clockCounterClockwise,
                      message: l.auditEmpty,
                      art: EmptyArt.night,
                    )
                  else ...[
                    for (final day in days.entries) ...[
                      SectionHeading(
                        label: _dayLabel(context, l, day.key, now),
                        count: day.value.length,
                      ),
                      const SizedBox(height: Space.m),
                      GlassCard(
                        padding: EdgeInsets.symmetric(
                          horizontal: phone ? Space.m : Space.card,
                          vertical: Space.s,
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < day.value.length; i++) ...[
                              if (i > 0)
                                Divider(height: 1, color: Palette.stroke),
                              AuditRow(entry: day.value[i]),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: Space.l),
                    ],
                    if (shown.length > _limit)
                      Center(
                        child: PillButton(
                          label: l.showMore(
                            (shown.length - _limit).clamp(0, 40),
                          ),
                          kind: PillKind.outline,
                          height: 44,
                          icon: const Icon(
                            PhosphorIconsBold.caretDown,
                            size: 18,
                          ),
                          onPressed: () => setState(() => _limit += 40),
                        ),
                      ),
                  ],
                  Padding(
                    padding: EdgeInsets.only(top: Space.l),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          PhosphorIconsBold.lockSimple,
                          size: 14,
                          color: Palette.muted,
                        ),
                        SizedBox(width: Space.s),
                        Flexible(
                          child: Text(
                            l.auditSubtitle,
                            style: text.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _dayLabel(
    BuildContext context,
    AppLocalizations l,
    DateTime day,
    DateTime now,
  ) {
    final today = DateUtils.dateOnly(now);
    if (day == today) return l.auditToday;
    if (day == today.subtract(Duration(days: 1))) {
      return l.auditYesterday;
    }
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return latinDigits(DateFormat.MMMMEEEEd(ar ? 'ar' : 'fr').format(day));
  }
}

/// "12 actions today, by 3 people", with a live dot.
class _TodayStrip extends StatelessWidget {
  const _TodayStrip({required this.count, required this.people});
  final int count;
  final int people;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return GlassCard(
      padding: EdgeInsets.all(Space.card),
      child: Row(
        children: [
          IconBadge(PhosphorIconsBold.clockCounterClockwise, size: 48),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.auditTodayCount(count), style: text.titleLarge),
                if (count > 0)
                  Text(l.auditPeopleCount(people), style: text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AreaChip extends StatelessWidget {
  const _AreaChip({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        radius: Radii.chip,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: Space.m),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.chip),
            color: selected ? color.withValues(alpha: .18) : Palette.surface,
            border: Border.all(
              color: selected ? color.withValues(alpha: .7) : Palette.stroke,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: selected ? color : Palette.muted),
              const SizedBox(width: Space.s),
              Text(
                label,
                style: text.labelLarge?.copyWith(
                  color: selected ? Palette.text : Palette.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One action: time, area badge, "Who did what", then on what.
class AuditRow extends StatelessWidget {
  const AuditRow({super.key, required this.entry});
  final AuditEntry entry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final e = entry;
    final area = e.action.area;
    final detail = _detail(l, e);
    final second = [
      if (e.target.isNotEmpty) isolate(e.target),
      if (detail != null) isolate(detail),
    ].join('  ·  ');
    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 48,
              child: Padding(
                padding: const EdgeInsets.only(top: Space.s),
                child: Text(
                  hm(context, e.at),
                  style: text.labelMedium?.copyWith(
                    color: Palette.muted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            IconBadge(areaIcon(area), color: areaColor(area), size: 36),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: isolate(officeName(l, e.actorName)),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(text: ' ${auditVerb(l, e.action)}'),
                      ],
                    ),
                    style: text.bodyMedium,
                  ),
                  if (second.isNotEmpty)
                    Text(
                      second,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
