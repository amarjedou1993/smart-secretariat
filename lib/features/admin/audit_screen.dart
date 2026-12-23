import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart';
import '../../core/widgets/modal.dart';
import '../../app/reception.dart' show minuteProvider;
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';

/// Super-admin: the audit log, as a day-by-day timeline. Filter by area,
/// search by person or object. Entries cannot be changed.

IconData areaIcon(AuditArea a) => switch (a) {
  AuditArea.agenda => AppIcons.calendarBlank,
  AuditArea.reception => AppIcons.armchair,
  AuditArea.summons => AppIcons.megaphoneSimple,
  AuditArea.audiences => AppIcons.handWaving,
  AuditArea.instructions => AppIcons.clipboardText,
  AuditArea.meetings => AppIcons.usersFour,
  AuditArea.folders => AppIcons.signature,
  AuditArea.directory => AppIcons.addressBook,
  AuditArea.accounts => AppIcons.shieldCheck,
  AuditArea.settings => AppIcons.gearSix,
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

    final search = SearchField(
      controller: _search,
      hint: l.auditSearch,
      width: phone
          ? double.infinity
          : MediaQuery.sizeOf(context).width < 1000
          ? 420
          : 340,
      onChanged: (_) => setState(() => _limit = 40),
    );

    final count = Text(
      today.isEmpty
          ? l.auditTodayCount(0)
          : '${l.auditTodayCount(today.length)} '
                '${l.auditPeopleCount(actors)}',
      style: text.bodyMedium?.copyWith(color: Palette.muted, fontSize: 15),
    );

    return AppShell(
      location: '/admin/audit',
      title: l.navAudit,
      subtitle: l.auditSubtitle,
      actions: phone ? const [] : [search, count],
      child: PageListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (phone) ...[
                    PageTools([search]),
                    Bleed(vertical: 1, child: count),
                    const Padding(padding: EdgeInsets.only(top: 14)),
                  ],
                  Bleed(
                    vertical: Space.xs,
                    child: ChipLines(
                      children: [
                        _AreaChip(
                          label: l.auditAll,
                          selected: _area == null,
                          onTap: () => setState(() {
                            _area = null;
                            _limit = 40;
                          }),
                        ),
                        for (final a in AuditArea.values)
                          if (all.any((e) => e.action.area == a))
                            _AreaChip(
                              key: ValueKey('area-${a.name}'),
                              label: areaName(l, a),
                              icon: areaIcon(a),
                              selected: _area == a,
                              onTap: () => setState(() {
                                _area = _area == a ? null : a;
                                _limit = 40;
                              }),
                            ),
                      ],
                    ),
                  ),
                  const Padding(padding: EdgeInsets.only(top: 20)),
                  if (failedEmpty(async))
                    LoadError(onRetry: () => ref.invalidate(auditLogProvider))
                  else if (async.isLoading && !async.hasValue)
                    const SkeletonList(count: 6, height: 64)
                  else if (shown.isEmpty)
                    EmptyState(
                      roomy: true,
                      icon: AppIcons.clipboardText,
                      message: l.auditEmpty,
                    )
                  else ...[
                    for (final day in days.entries) ...[
                      BoxSection(
                        rows: true,
                        heading: SectionHeading(
                          label: _dayLabel(context, l, day.key, now),
                          count: day.value.length,
                          tone: BoxTone.instructions,
                          icon: AppIconsFill.fileText,
                        ),
                        child: Column(
                          children: [
                            for (final (i, e) in day.value.indexed)
                              GroupedItem(
                                index: i,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 17,
                                  ),
                                  child: AuditRow(entry: e),
                                ),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: sectionGap(context, Space.l)),
                    ],
                    if (shown.length > _limit)
                      Center(
                        child: PillButton(
                          label: l.showMore(
                            (shown.length - _limit).clamp(0, 40),
                          ),
                          kind: PillKind.outline,
                          height: 44,
                          icon: const Icon(AppIcons.caretDown, size: 18),
                          onPressed: () => setState(() => _limit += 40),
                        ),
                      ),
                  ],
                  if (shown.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: Space.l),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            AppIcons.lockSimple,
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

class _AreaChip extends StatelessWidget {
  const _AreaChip({
    super.key,
    required this.label,
    this.icon,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Choice(
      label: label,
      selected: selected,
      onSelected: (_) => onTap(),
      icon: icon,
    );
  }
}

/// One action as one sentence: when, « who did what · on what ».
class AuditRow extends StatelessWidget {
  const AuditRow({super.key, required this.entry});
  final AuditEntry entry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final e = entry;
    final detail = _detail(l, e);
    return MergeSemantics(
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: isPhoneWidth(context) ? 11.5 : Space.sm,
        ),
        child: Row(
          crossAxisAlignment: isPhoneWidth(context)
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: isPhoneWidth(context) ? 56 : 60,
              child: Text(
                hm(context, e.at),
                style: text.bodyMedium?.copyWith(
                  color: Palette.muted,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (!isPhoneWidth(context)) ...[
              IconBadge(areaIcon(e.action.area), size: 34, iconSize: 20),
              const Padding(padding: EdgeInsetsDirectional.only(end: 14)),
            ],
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: isolate(officeName(l, e.actorName)),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Palette.text,
                      ),
                    ),
                    TextSpan(text: ' ${auditVerb(l, e.action)}'),
                    if (e.target.isNotEmpty)
                      TextSpan(text: ' · ${isolate(e.target)}'),
                    if (detail != null) TextSpan(text: ' · ${isolate(detail)}'),
                  ],
                ),
                style: text.bodyMedium?.copyWith(
                  height: isPhoneWidth(context) && !isArabic(context)
                      ? 1.44
                      : null,
                  color: Palette.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
