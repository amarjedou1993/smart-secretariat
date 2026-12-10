import '../../core/greeting.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/protocol.dart';
import '../protocol/protocol_ui.dart';
import '../../app/admin.dart'
    show moduleOnProvider, modulesOffProvider, settingsProvider;
import '../../app/brief.dart';
import '../../app/providers.dart' show currentUserProvider;
import '../../app/reception.dart'
    show minuteProvider, visitorCategoryMapProvider;
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../folders/folders_screen.dart'
    show folderPriorityColor, folderPriorityIcon, folderPriorityName, waitedFor;
import '../reception/reception_ui.dart';
import 'weekly_pdf.dart';

const _vipGold = Palette.goldLight;
const _late = Palette.alert;
const _calm = Color(0xFF7FD1A5);

/// The morning brief: the day in one screen for the minister. It opens by
/// itself at 8:00 on the minister's tablet.
class BriefScreen extends ConsumerWidget {
  const BriefScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final b = ref.watch(morningBriefProvider);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final programme = _ProgrammeCard(brief: b);
    final decide = _DecideCard(brief: b);
    final follow = _FollowCard(brief: b);
    final sign = _SignCard(brief: b);
    final protocol = ref.watch(protocolWeekProvider);
    final protocolCard = _ProtocolCard(events: protocol, now: b.now);
    final hasSign = ref.watch(moduleOnProvider(AppModule.folders));
    final hasFollow = ref.watch(moduleOnProvider(AppModule.instructions));
    final hasDecide =
        hasFollow ||
        ref.watch(moduleOnProvider(AppModule.audiences)) ||
        ref.watch(moduleOnProvider(AppModule.meetings));
    // Cards of switched-off modules are left out.
    final side = [
      if (hasSign) sign,
      if (hasDecide) decide,
      if (hasFollow) follow,
      if (protocol.isNotEmpty) protocolCard,
    ];
    return AppShell(
      location: '/brief',
      title: l.navBrief,
      subtitle: l.briefSubtitle,
      actions: [
        PillButton(
          label: l.reportButton,
          kind: PillKind.outline,
          icon: const Icon(PhosphorIconsLight.newspaper, size: 20),
          onPressed: () => showWeeklyReport(context),
        ),
      ],
      child: ListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          Reveal(child: _Masthead(brief: b)),
          // Thursday afternoon: the week's report is ready for the cabinet.
          if (b.now.weekday == DateTime.thursday && b.now.hour >= 12) ...[
            const SizedBox(height: Space.m),
            Reveal(index: 1, child: const _ReportReady()),
          ],
          const SizedBox(height: Space.l),
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: Reveal(index: 1, child: programme)),
                const SizedBox(width: Space.l),
                Expanded(
                  flex: 4,
                  child: Column(
                    children: [
                      for (var i = 0; i < side.length; i++) ...[
                        if (i > 0) const SizedBox(height: Space.l),
                        Reveal(index: i + 2, child: side[i]),
                      ],
                    ],
                  ),
                ),
              ],
            )
          else ...[
            for (final (i, w) in [
              if (hasSign) sign,
              if (hasDecide) decide,
              programme,
              if (hasFollow) follow,
              if (protocol.isNotEmpty) protocolCard,
            ].indexed) ...[
              if (i > 0) const SizedBox(height: Space.m),
              Reveal(index: i + 1, child: w),
            ],
          ],
        ],
      ),
    );
  }
}

/// "Bonjour" until 17:00, then "Bonsoir": the brief can be reopened late.
String briefGreeting(AppLocalizations l, DateTime now) =>
    '${greetingFor(l, now)}'
    '${l.localeName == 'ar' ? '، ' : ', '}${l.ministerAddress}';

class _Masthead extends ConsumerStatefulWidget {
  const _Masthead({required this.brief});
  final MorningBrief brief;

  @override
  ConsumerState<_Masthead> createState() => _MastheadState();
}

class _MastheadState extends ConsumerState<_Masthead> {
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final b = widget.brief;
    final ar = isArabic(context);
    final phone = MediaQuery.sizeOf(context).width < 600;
    final date = withHijri(
      latinDigits(DateFormat.MMMMEEEEd(ar ? 'ar' : 'fr').format(b.now)),
      ref.watch(hijriTodayProvider),
      ar: ar,
    );
    final ministry = ref.watch(settingsProvider).ministry(ar);
    final summary = Text(
      b.calm
          ? l.briefCalm
          : [
              l.briefDecideCount(b.toDecide),
              if (b.folders.isNotEmpty) l.briefSignCount(b.folders.length),
              l.briefLateCount(b.late.length),
            ].map(isolate).join(' · '),
      style: text.bodyLarge?.copyWith(color: b.calm ? _calm : Palette.text),
    );
    final off = ref.watch(modulesOffProvider);
    final facts = [
      _Fact(
        PhosphorIconsLight.calendarBlank,
        b.appointments.length,
        l.briefFactAppointments,
        Palette.gold,
        '/agenda',
      ),
      _Fact(
        PhosphorIconsLight.crown,
        b.vip.length,
        l.briefFactVip,
        _vipGold,
        '/agenda',
      ),
      _Fact(
        PhosphorIconsLight.usersFour,
        b.meetings.length,
        l.briefFactMeetings,
        const Color(0xFF8FC1E3),
        '/meetings',
      ),
      _Fact(
        PhosphorIconsLight.scales,
        b.toDecide,
        l.briefFactDecide,
        const Color(0xFFE3B98F),
        '/audiences',
      ),
      _Fact(
        PhosphorIconsLight.signature,
        b.folders.length,
        l.briefFactSign,
        b.veryUrgentFolders > 0 ? _late : const Color(0xFFE3B98F),
        '/folders',
      ),
      _Fact(
        PhosphorIconsLight.hourglassMedium,
        b.late.length,
        l.briefFactLate,
        b.late.isEmpty ? _calm : _late,
        '/instructions',
      ),
    ].where((f) => !off.contains(AppModule.ofPath(f.route))).toList();
    return GlassCard(
      highlight: true,
      padding: EdgeInsets.all(phone ? Space.card : Space.xl2),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -Space.l,
            top: -Space.l,
            child: IgnorePointer(
              child: Opacity(
                opacity: .07,
                child: BrandMark(size: phone ? 120 : 180),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionLabel('${l.navBrief} · $ministry', color: Palette.gold),
              const SizedBox(height: Space.s),
              Text(
                briefGreeting(l, b.now),
                style: phone
                    ? text.headlineMedium
                    : text.displaySmall?.copyWith(fontSize: 38),
              ),
              const SizedBox(height: Space.xs),
              Text(
                date,
                style: text.titleMedium?.copyWith(color: Palette.muted),
              ),
              const SizedBox(height: Space.m),
              const OrnamentDivider(),
              const SizedBox(height: Space.m),
              summary,
              const SizedBox(height: Space.l),
              LayoutBuilder(
                builder: (context, box) {
                  // Phones: one swipeable row rather than a ragged grid.
                  if (box.maxWidth < 420) {
                    return FadingRow(
                      children: [
                        for (var i = 0; i < facts.length; i++) ...[
                          if (i > 0) const SizedBox(width: Space.sm),
                          SizedBox(
                            width: 128,
                            child: _FactTile(fact: facts[i]),
                          ),
                        ],
                      ],
                    );
                  }
                  final cols = box.maxWidth >= 860 ? facts.length : 3;
                  final w = (box.maxWidth - Space.sm * (cols - 1)) / cols;
                  return Wrap(
                    spacing: Space.sm,
                    runSpacing: Space.sm,
                    children: [
                      for (final f in facts)
                        SizedBox(
                          width: w,
                          child: _FactTile(fact: f),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Fact {
  const _Fact(this.icon, this.value, this.label, this.color, this.route);
  final IconData icon;
  final int value;
  final String label;
  final Color color;
  final String route;
}

class _FactTile extends StatelessWidget {
  const _FactTile({required this.fact});
  final _Fact fact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final f = fact;
    final quiet = f.value == 0;
    return Pressable(
      onTap: () => context.go(f.route),
      semanticLabel: '${f.value} ${f.label}',
      child: Container(
        padding: const EdgeInsets.all(Space.m),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.field),
          border: Border.all(
            color: quiet ? Palette.stroke : f.color.withValues(alpha: .35),
          ),
          color: Color.alphaBlend(
            f.color.withValues(alpha: quiet ? .03 : .10),
            Palette.surfaceLow,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CountUp(
                  f.value,
                  style: TextStyle(
                    fontFamily: Fonts.serif,
                    fontSize: 38,
                    height: 1,
                    fontWeight: FontWeight.w500,
                    color: quiet
                        ? Palette.ghost
                        : Color.lerp(f.color, Palette.text, .3),
                    fontFeatures: const [FontFeature.liningFigures()],
                  ),
                ),
                const Spacer(),
                Icon(f.icon, size: 20, color: quiet ? Palette.muted : f.color),
              ],
            ),
            const SizedBox(height: Space.s),
            // Shrinks a little rather than « Rendez-v… ».
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                f.label,
                style: text.bodyMedium?.copyWith(color: Palette.muted),
                maxLines: 1,
                softWrap: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A titled panel of the brief.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.icon,
    required this.title,
    required this.children,
    this.route,
    this.accent = Palette.badge,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;
  final String? route;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return GlassCard(
      padding: const EdgeInsets.all(Space.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconBadge(icon, color: accent, size: 40),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: text.titleLarge),
                ),
              ),
              if (route != null)
                TextButton(
                  onPressed: () => context.go(route!),
                  style: TextButton.styleFrom(foregroundColor: Palette.link),
                  child: Text(l.seeAll),
                ),
            ],
          ),
          const SizedBox(height: Space.m),
          ...children,
        ],
      ),
    );
  }
}

class _ProgrammeCard extends ConsumerWidget {
  const _ProgrammeCard({required this.brief});
  final MorningBrief brief;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cats = ref.watch(visitorCategoryMapProvider);
    final items = brief.programme;
    final now = brief.now;
    // The first item not over yet carries the "now" marker.
    final next = items.indexWhere((o) => _end(o).isAfter(now));
    return _Panel(
      icon: PhosphorIconsLight.calendarCheck,
      title: l.briefProgramme,
      route: '/agenda',
      children: [
        if (items.isEmpty)
          _Quiet(l.briefNoProgramme)
        else
          for (var i = 0; i < items.length; i++)
            _ProgrammeRow(
              item: items[i],
              category: items[i] is Appointment
                  ? cats[(items[i] as Appointment).categoryId]
                  : null,
              past: !_end(items[i]).isAfter(now),
              current: i == next && !_start(items[i]).isAfter(now),
              last: i == items.length - 1,
            ),
      ],
    );
  }

  static DateTime _start(Object o) =>
      o is Appointment ? o.start : (o as Meeting).start;
  static DateTime _end(Object o) => o is Appointment
      ? o.start.add(Duration(minutes: o.minutes))
      : (o as Meeting).start.add(Duration(minutes: o.minutes));
}

class _ProgrammeRow extends StatelessWidget {
  const _ProgrammeRow({
    required this.item,
    required this.category,
    required this.past,
    required this.current,
    required this.last,
  });

  final Object item;
  final VisitorCategory? category;
  final bool past;
  final bool current;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final meeting = item is Meeting ? item as Meeting : null;
    final appt = item is Appointment ? item as Appointment : null;
    final start = appt?.start ?? meeting!.start;
    final vip = category?.alert == AlertStyle.special;
    final color = meeting != null
        ? const Color(0xFF8FC1E3)
        : (vip ? _vipGold : Palette.gold);
    final title = appt?.visitorName ?? meeting!.title;
    final detail = appt != null
        ? [
            categoryName(context, category),
            if (appt.subject != null) appt.subject!,
          ].where((s) => s.isNotEmpty).map(isolate).join(' · ')
        : [
            l.briefMeetingTag,
            if (meeting!.location != null) meeting.location!,
          ].map(isolate).join(' · ');
    return Opacity(
      opacity: past ? .5 : 1,
      child: Pressable(
        onTap: () => context.go(meeting != null ? '/meetings' : '/agenda'),
        radius: Radii.field,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 56,
                child: Padding(
                  padding: const EdgeInsets.only(top: Space.sm),
                  child: Text(
                    hm(context, start),
                    style: text.titleMedium?.copyWith(
                      color: current ? Palette.gold : Palette.text,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              // The rail: a dot per item, joined by a hairline.
              SizedBox(
                width: 24,
                child: Column(
                  children: [
                    const SizedBox(height: Space.m),
                    Container(
                      width: current ? 12 : 10,
                      height: current ? 12 : 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: past ? Palette.ghost : color,
                        boxShadow: current
                            ? [
                                BoxShadow(
                                  color: color.withValues(alpha: .5),
                                  blurRadius: 12,
                                ),
                              ]
                            : null,
                      ),
                    ),
                    if (!last)
                      Expanded(
                        child: Container(
                          width: 1,
                          margin: const EdgeInsets.only(top: Space.xs),
                          color: Palette.line,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: Space.s),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.only(bottom: Space.sm),
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.sm,
                    vertical: Space.s,
                  ),
                  decoration: vip && !past
                      ? BoxDecoration(
                          borderRadius: BorderRadius.circular(Radii.field),
                          border: Border.all(
                            color: _vipGold.withValues(alpha: .4),
                          ),
                          color: _vipGold.withValues(alpha: .06),
                        )
                      : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (vip) ...[
                            const Icon(
                              PhosphorIconsFill.crown,
                              size: 16,
                              color: _vipGold,
                            ),
                            const SizedBox(width: Space.xs),
                          ],
                          if (meeting != null) ...[
                            Icon(
                              PhosphorIconsLight.usersFour,
                              size: 16,
                              color: color,
                            ),
                            const SizedBox(width: Space.xs),
                          ],
                          Expanded(
                            child: NameText(title, style: text.titleMedium),
                          ),
                          if (current)
                            Pill(label: l.briefNow, color: Palette.gold)
                          else if (past)
                            Text(l.briefDone, style: text.bodySmall),
                        ],
                      ),
                      if (detail.isNotEmpty)
                        Text(
                          detail,
                          style: text.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DecideCard extends StatelessWidget {
  const _DecideCard({required this.brief});
  final MorningBrief brief;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final b = brief;
    final rows = <Widget>[
      for (final r in b.requests.take(4))
        _LineRow(
          icon: r.isMeeting
              ? PhosphorIconsLight.usersFour
              : PhosphorIconsLight.handWaving,
          color: r.urgent ? _late : const Color(0xFFE3B98F),
          title: r.subject,
          detail: [
            r.fromName,
            if (r.isMeeting) l.meetingRequestBadge,
          ].map(isolate).join(' · '),
          tag: r.urgent ? l.audienceUrgent : null,
          onTap: () => context.go('/audiences'),
        ),
      for (final i in b.toValidate.take(3))
        _LineRow(
          icon: PhosphorIconsLight.sealCheck,
          color: _calm,
          title: i.title,
          detail: '${l.briefToValidate} · ${i.toName}',
          onTap: () => context.go('/instructions'),
        ),
      for (final d in b.decisions.take(3))
        _LineRow(
          icon: PhosphorIconsLight.gavel,
          color: Palette.gold,
          title: d.decision.text,
          detail: '${l.briefDecisionToAssign} · ${d.meeting.title}',
          onTap: () => context.go('/meetings'),
        ),
    ];
    return _Panel(
      icon: PhosphorIconsLight.scales,
      title: l.briefToDecide,
      accent: const Color(0xFFE3B98F),
      route: b.requests.isEmpty ? null : '/audiences',
      children: rows.isEmpty ? [_Quiet(l.briefDecideCount(0))] : rows,
    );
  }
}

/// The paper folders on the minister's desk, most pressing first.
class _SignCard extends StatelessWidget {
  const _SignCard({required this.brief});
  final MorningBrief brief;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final b = brief;
    final ar = isArabic(context);
    final rows = <Widget>[
      for (final f in b.folders.take(4))
        _LineRow(
          icon: folderPriorityIcon(f.priority),
          color: folderPriorityColor(f.priority),
          title: f.subject,
          // How long it waits first: the directorate is the long part.
          detail:
              '${waitedFor(l, b.now.difference(f.receivedAt))} · '
              '${f.fromName(ar)}',
          tag: f.priority == FolderPriority.normal
              ? (f.isLate(b.now) ? l.folderOverdue : null)
              : folderPriorityName(l, f.priority),
          onTap: () => context.go('/folders'),
        ),
    ];
    return _Panel(
      icon: PhosphorIconsLight.signature,
      title: l.briefFolders,
      accent: b.veryUrgentFolders > 0 ? _late : const Color(0xFFE3B98F),
      route: '/folders',
      children: rows.isEmpty ? [_Quiet(l.briefNothingToSign)] : rows,
    );
  }
}

class _FollowCard extends StatelessWidget {
  const _FollowCard({required this.brief});
  final MorningBrief brief;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final b = brief;
    final today = DateTime(b.now.year, b.now.month, b.now.day);
    final rows = <Widget>[
      for (final i in b.late.take(4))
        _LineRow(
          icon: PhosphorIconsLight.hourglassMedium,
          color: _late,
          title: i.title,
          detail:
              '${i.toName} · ${l.briefLateBy(today.difference(DateTime(i.dueAt!.year, i.dueAt!.month, i.dueAt!.day)).inDays)}',
          onTap: () => context.go('/instructions'),
        ),
      for (final i in b.dueToday.take(3))
        _LineRow(
          icon: PhosphorIconsLight.clock,
          color: Palette.gold,
          title: i.title,
          detail: '${i.toName} · ${l.briefDueAt(hm(context, i.dueAt!))}',
          onTap: () => context.go('/instructions'),
        ),
    ];
    return _Panel(
      icon: PhosphorIconsLight.clipboardText,
      title: l.briefFollowUp,
      accent: b.late.isEmpty ? _calm : _late,
      route: '/instructions',
      children: rows.isEmpty ? [_Quiet(l.briefNothingLate)] : rows,
    );
  }
}

/// Holidays, national days and observances of the coming week: the time
/// to prepare congratulations.
class _ProtocolCard extends StatelessWidget {
  const _ProtocolCard({required this.events, required this.now});
  final List<ProtocolEvent> events;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = isArabic(context);
    return _Panel(
      icon: PhosphorIconsLight.flagBanner,
      title: l.briefProtocol,
      children: [
        Text(l.briefProtocolHint, style: text.bodySmall),
        const SizedBox(height: Space.s),
        for (final e in events.take(6))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.s),
            child: Row(
              children: [
                Icon(
                  protocolIcon(e.day.kind),
                  size: 20,
                  color: protocolColor(e.day.kind),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NameText(
                        protocolTitle(l, e.day, ar),
                        style: text.titleSmall,
                      ),
                      Text(_weekday(context, e.date), style: text.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: Space.s),
                Pill(
                  label: protocolWhen(l, e.date, now),
                  color: DateUtils.isSameDay(e.date, now)
                      ? Palette.gold
                      : Palette.muted,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

String _weekday(BuildContext context, DateTime d) {
  final s = latinDigits(
    DateFormat.MMMMEEEEd(isArabic(context) ? 'ar' : 'fr').format(d),
  );
  return s[0].toUpperCase() + s.substring(1);
}

class _LineRow extends StatelessWidget {
  const _LineRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.detail,
    required this.onTap,
    this.tag,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String detail;
  final String? tag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      radius: Radii.field,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.s),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 40,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(Radii.chip),
              ),
            ),
            const SizedBox(width: Space.sm),
            Icon(icon, size: 20, color: color),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NameText(title, style: text.titleSmall, maxLines: 2),
                  Text(
                    detail,
                    style: text.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (tag != null) ...[
              const SizedBox(width: Space.s),
              Pill(label: tag!, color: color, filled: true),
            ],
            const SizedBox(width: Space.xs),
            Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? PhosphorIconsLight.caretLeft
                  : PhosphorIconsLight.caretRight,
              size: 16,
              color: Palette.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _Quiet extends StatelessWidget {
  const _Quiet(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Space.s),
    child: Row(
      children: [
        const Icon(PhosphorIconsLight.checkCircle, size: 20, color: _calm),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Palette.muted),
          ),
        ),
      ],
    ),
  );
}

/// Opens the brief by itself once a day on the minister's tablet: at 8:00
/// when the app is on, or at the first opening after that.
class BriefAutoOpen extends ConsumerStatefulWidget {
  const BriefAutoOpen({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<BriefAutoOpen> createState() => _BriefAutoOpenState();
}

class _BriefAutoOpenState extends ConsumerState<BriefAutoOpen> {
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    if (_checking || !mounted) return;
    _checking = true;
    try {
      if (ref.read(settingsProvider).has(AppModule.brief) &&
          await ref.read(briefScheduleProvider).due() &&
          mounted) {
        final router = GoRouter.of(context);
        if (router.state.matchedLocation != '/brief') router.go('/brief');
      }
    } finally {
      _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(minuteProvider, (_, _) => _check());
    ref.listen(
      currentUserProvider.select((u) => u.value?.role),
      (_, _) => _check(),
    );
    return widget.child;
  }
}

class _ReportReady extends StatelessWidget {
  const _ReportReady();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: () => showWeeklyReport(context),
      child: Container(
        padding: const EdgeInsets.all(Space.m),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(
            color: lookQuiet
                ? Palette.stroke
                : Palette.gold.withValues(alpha: .45),
          ),
          color: lookQuiet
              ? Palette.surfaceLow
              : Palette.gold.withValues(alpha: .08),
        ),
        child: Row(
          children: [
            const IconBadge(PhosphorIconsLight.newspaper, size: 40),
            const SizedBox(width: Space.sm),
            // Title over its link: one line each, never a 3-line squeeze.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.reportReady, style: text.titleMedium),
                  const SizedBox(height: Space.xs),
                  Row(
                    children: [
                      Text(
                        l.reportOpen,
                        style: text.labelLarge?.copyWith(color: Palette.link),
                      ),
                      const SizedBox(width: Space.xs),
                      Icon(
                        Directionality.of(context) == TextDirection.rtl
                            ? PhosphorIconsLight.arrowLeft
                            : PhosphorIconsLight.arrowRight,
                        size: 16,
                        color: Palette.link,
                      ),
                    ],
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
