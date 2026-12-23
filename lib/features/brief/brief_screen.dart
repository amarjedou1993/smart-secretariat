import '../../core/greeting.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/office_board.dart' show officeBoardOnProvider;
import '../../app/protocol.dart';
import '../protocol/protocol_ui.dart';
import '../../app/admin.dart'
    show moduleOnProvider, modulesOffProvider, settingsProvider;
import '../../app/brief.dart';
import '../../app/providers.dart' show currentUserProvider;
import '../../app/reception.dart'
    show minuteProvider, visitorCategoryMapProvider;
import '../../core/theme/app_icons.dart';
import '../../core/office_text.dart' show instructionName;
import '../../core/widgets/urgency.dart' show appointmentTypeName;
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../folders/folders_screen.dart'
    show folderPriorityColor, folderPriorityIcon, folderPriorityName, waitedFor;
import '../reception/reception_ui.dart';
import 'weekly_pdf.dart';

Color get _vipGold => Palette.goldLight;
Color get _late => Palette.alert;
Color get _calm => Palette.ok;

/// The morning brief: the day in one screen for the minister. It opens by
/// itself at 8:00 on the minister's tablet.
class BriefScreen extends ConsumerWidget {
  const BriefScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final b = ref.watch(morningBriefProvider);
    final wide = MediaQuery.sizeOf(context).width >= 1100;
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
          icon: Icon(AppIcons.newspaper, size: 20),
          onPressed: () => showWeeklyReport(context),
        ),
      ],
      child: PageListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          Reveal(child: _Masthead(brief: b)),
          // Thursday afternoon: the week's report is ready for the cabinet.
          if (b.now.weekday == DateTime.thursday && b.now.hour >= 12) ...[
            SizedBox(height: Space.m),
            Reveal(index: 1, child: _ReportReady()),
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
      // Read on the ink hero band.
      style: text.bodyLarge?.copyWith(
        color: Palette.onHero.withValues(alpha: b.calm ? 1 : .72),
      ),
    );
    final off = ref.watch(modulesOffProvider);
    final facts = [
      _Fact(
        AppIcons.calendarBlank,
        b.appointments.length,
        l.briefFactAppointments,
        Palette.muted,
        '/agenda',
      ),
      _Fact(
        AppIcons.crown,
        b.vip.length,
        l.briefFactVip,
        Palette.muted,
        '/agenda',
      ),
      _Fact(
        AppIcons.usersFour,
        b.meetings.length,
        l.briefFactMeetings,
        Palette.info,
        '/meetings',
      ),
      _Fact(
        AppIcons.scales,
        b.toDecide,
        l.briefFactDecide,
        Palette.accent,
        '/audiences',
      ),
      _Fact(
        AppIcons.signature,
        b.folders.length,
        l.briefFactSign,
        b.veryUrgentFolders > 0 ? _late : Palette.accent,
        '/folders',
      ),
      _Fact(
        AppIcons.hourglassMedium,
        b.late.length,
        l.briefFactLate,
        b.late.isEmpty ? _calm : _late,
        '/instructions',
      ),
    ].where((f) => !off.contains(AppModule.ofPath(f.route))).toList();
    final upcoming = b.appointments
        .where((a) => a.start.isAfter(b.now))
        .toList();
    final next = upcoming.isEmpty ? null : upcoming.first;
    final onInk = Palette.onHero;
    final soft = onInk.withValues(alpha: .72);
    // An ink hero band, the one bold surface of the page (Apple Wallet /
    // Weather feel): greeting, date, the day as a ribbon, then the figures
    // in a calm white box below.
    final hero = Container(
      padding: EdgeInsets.all(phone ? Space.card : Space.xl),
      decoration: BoxDecoration(
        color: Palette.hero,
        borderRadius: BorderRadius.circular(Radii.box),
        border: Scheme.current.isDark ? Border.all(color: Palette.edge) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!phone) ...[
            Text(
              '${l.navBrief} · $ministry'.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
                color: Palette.accentOnHero,
              ),
            ),
            const SizedBox(height: Space.s),
          ],
          Text(
            briefGreeting(l, b.now),
            style: (phone ? text.headlineMedium : text.displaySmall)?.copyWith(
              color: onInk,
              fontWeight: FontWeight.w600,
              fontSize: phone ? 21 : 38,
            ),
          ),
          const SizedBox(height: Space.xs),
          Text(
            date,
            style: (phone ? text.bodySmall : text.titleMedium)?.copyWith(
              color: soft,
            ),
          ),
          SizedBox(height: phone ? Space.m : Space.l),
          ExcludeSemantics(
            child: _DayRibbon(
              now: b.now,
              appointments: b.appointments,
              vip: b.vip,
              meetings: b.meetings.map((m) => m.start).toList(),
            ),
          ),
          if (next != null) ...[
            const SizedBox(height: Space.m),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${l.homeNextAppointment} · ',
                    style: TextStyle(color: soft),
                  ),
                  TextSpan(
                    text: '${hm(context, next.start)}  ',
                    style: TextStyle(
                      color: Palette.accentOnHero,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(text: isolate(next.visitorName)),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.bodyLarge?.copyWith(
                color: onInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          // Phones: the figures just below say the same.
          if (!phone || b.calm) ...[const SizedBox(height: Space.s), summary],
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        hero,
        const SizedBox(height: Space.m),
        LayoutBuilder(
          builder: (context, box) {
            final cols = box.maxWidth >= 900 ? facts.length : 3;
            final w = (box.maxWidth - Space.s * (cols - 1)) / cols;
            return Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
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
    );
  }
}

/// The working day (08:00 to 19:00) as a ribbon: elapsed part in amber,
/// a dot per appointment (larger amber ones for VIPs and diplomats), a
/// ring per meeting, and the « now » mark.
class _DayRibbon extends StatelessWidget {
  const _DayRibbon({
    required this.now,
    required this.appointments,
    required this.vip,
    required this.meetings,
  });
  final DateTime now;
  final List<Appointment> appointments;
  final List<Appointment> vip;
  final List<DateTime> meetings;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    width: double.infinity,
    child: CustomPaint(
      painter: _RibbonPainter(
        now: now,
        dots: [for (final a in appointments) a.start],
        vip: {for (final a in vip) a.id},
        vipTimes: [for (final a in vip) a.start],
        meetings: meetings,
        rtl: Directionality.of(context) == TextDirection.rtl,
        onInk: Palette.onHero,
        accent: Palette.accentOnHero,
      ),
    ),
  );
}

class _RibbonPainter extends CustomPainter {
  _RibbonPainter({
    required this.now,
    required this.dots,
    required this.vip,
    required this.vipTimes,
    required this.meetings,
    required this.rtl,
    required this.onInk,
    required this.accent,
  });
  final DateTime now;
  final List<DateTime> dots;
  final Set<String> vip;
  final List<DateTime> vipTimes;
  final List<DateTime> meetings;
  final bool rtl;
  final Color onInk;
  final Color accent;

  static const _from = 8;
  static const _to = 19;

  double _x(DateTime t, double w) {
    final h = t.hour + t.minute / 60;
    final f = ((h - _from) / (_to - _from)).clamp(0.0, 1.0);
    final x = 8 + f * (w - 16);
    return rtl ? w - x : x;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    const y = 12.0;
    final track = Paint()
      ..color = onInk.withValues(alpha: .18)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(8, y), Offset(w - 8, y), track);
    final nowX = _x(now, w);
    final done = Paint()
      ..color = accent
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(rtl ? w - 8 : 8, y), Offset(nowX, y), done);
    for (final t in meetings) {
      canvas.drawCircle(
        Offset(_x(t, w), y),
        6,
        Paint()
          ..color = onInk
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    for (final t in dots) {
      final isVip = vipTimes.contains(t);
      canvas.drawCircle(
        Offset(_x(t, w), y),
        isVip ? 8 : 6,
        Paint()..color = isVip ? accent : onInk,
      );
      if (isVip) {
        canvas.drawCircle(
          Offset(_x(t, w), y),
          10.5,
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    }
    // Now: a small upright mark.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(nowX, y), width: 4, height: 22),
        const Radius.circular(2),
      ),
      Paint()..color = onInk,
    );
    // Hours under the ribbon.
    for (var h = _from; h <= _to; h += 2) {
      final tp = TextPainter(
        text: TextSpan(
          text: h.toString().padLeft(2, '0'),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: onInk.withValues(alpha: .6),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = _x(DateTime(now.year, now.month, now.day, h), w);
      tp.paint(canvas, Offset(x - tp.width / 2, y + 14));
    }
  }

  @override
  bool shouldRepaint(_RibbonPainter old) =>
      old.now != now ||
      old.dots.length != dots.length ||
      old.onInk != onInk ||
      old.rtl != rtl;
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
        padding: isPhoneWidth(context)
            ? const EdgeInsets.symmetric(
                horizontal: Space.s,
                vertical: Space.sm,
              )
            : const EdgeInsets.all(Space.m),
        // A soft grey tile, as in the mockups' figures box.
        decoration: cardDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: CountUp(
                      f.value,
                      style: TextStyle(
                        fontFamily: Fonts.serif,
                        fontSize: 30,
                        height: 1,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.6,
                        color: quiet ? Palette.placeholder : Palette.text,
                        fontFeatures: [FontFeature.liningFigures()],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: Space.xs),
                IconBadge(
                  f.icon,
                  color: quiet ? Palette.muted : f.color,
                  size: 28,
                ),
              ],
            ),
            SizedBox(height: Space.s),
            // Shrinks a little rather than « Rendez-v… ».
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                f.label,
                style: text.bodySmall?.copyWith(
                  color: Palette.muted,
                  fontWeight: FontWeight.w600,
                ),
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
    this.count,
    required this.tone,
  });

  /// Beside the title when no page holds the rest.
  final int? count;

  final IconData icon;
  final String title;
  final List<Widget> children;
  final String? route;
  final BoxTone tone;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(
          ToneTitle(
            label: title,
            tone: tone,
            icon: icon,
            trailing: route == null
                ? (count == null || count == 0
                      ? null
                      : Text(
                          '$count',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: Palette.muted),
                        ))
                : LinkButton(
                    label: l.seeAll,
                    onPressed: () => context.go(route!),
                  ),
          ),
        ),
        SizedBox(height: route == null ? Space.sm : Space.xs),
        GlassCard(
          padding: EdgeInsets.symmetric(
            horizontal: isPhoneWidth(context) ? Space.m : Space.card,
            vertical: Space.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, c) in children.indexed) ...[
                if (i > 0 && c is _LineRow)
                  Divider(height: 1, thickness: 1, color: Palette.line),
                c,
              ],
            ],
          ),
        ),
      ],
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
      icon: AppIconsFill.calendarBlank,
      tone: BoxTone.agenda,
      title: l.briefProgramme,
      route: '/agenda',
      children: [
        if (items.isEmpty)
          EmptyState(icon: AppIcons.sunHorizon, message: l.briefNoProgramme)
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
    final phone = isPhoneWidth(context);
    final meeting = item is Meeting ? item as Meeting : null;
    final appt = item is Appointment ? item as Appointment : null;
    final start = appt?.start ?? meeting!.start;
    final vip = category?.alert == AlertStyle.special;
    final color = meeting != null
        ? Palette.info
        : (vip ? _vipGold : Palette.gold);
    final title = appt?.visitorName ?? meeting!.title;
    final detail = appt != null
        ? [
            appointmentTypeName(context, appt, category),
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
                  // The one going on now sits on a soft tile.
                  decoration: current
                      ? BoxDecoration(
                          borderRadius: BorderRadius.circular(Radii.field),
                          color: Palette.inner,
                        )
                      : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (vip) ...[
                            Icon(AppIconsFill.crown, size: 16, color: _vipGold),
                            const SizedBox(width: Space.xs),
                          ],
                          if (meeting != null) ...[
                            Icon(AppIcons.usersFour, size: 16, color: color),
                            const SizedBox(width: Space.xs),
                          ],
                          Expanded(
                            child: NameText(title, style: text.titleMedium),
                          ),
                          if (current && !phone)
                            Pill(label: l.briefNow, color: Palette.gold)
                          else if (past)
                            Text(l.briefDone, style: text.bodySmall),
                        ],
                      ),
                      if (detail.isNotEmpty || (current && phone))
                        Text(
                          [
                            if (current && phone) l.briefNow,
                            if (detail.isNotEmpty) detail,
                          ].join(' · '),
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
          icon: AppIcons.handWaving,
          color: r.urgent ? _late : Palette.info,
          kicker: r.isMeeting ? l.homeKindMeetingRequest : l.homeKindAudience,
          title: r.subject,
          detail: [
            r.fromName,
            waitedFor(l, b.now.difference(r.createdAt)),
          ].map(isolate).join(' · '),
          onTap: () => context.go('/audiences'),
        ),
      for (final i in b.toValidate.take(3))
        _LineRow(
          icon: AppIcons.sealCheck,
          color: _calm,
          title: instructionName(l, i),
          kicker: l.briefToValidate,
          detail: i.toName,
          onTap: () => context.go('/instructions'),
        ),
      for (final d in b.decisions.take(3))
        _LineRow(
          icon: AppIcons.usersFour,
          color: Palette.accent,
          kicker: l.briefDecisionToAssign,
          title: d.decision.text,
          detail: d.meeting.title,
          onTap: () => context.go('/meetings'),
        ),
    ];
    return _Panel(
      icon: AppIconsFill.scales,
      title: l.briefToDecide,
      tone: BoxTone.instructions,
      count: b.toDecide,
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
          icon: f.priority == FolderPriority.normal
              ? AppIcons.signature
              : folderPriorityIcon(f.priority),
          color: f.priority == FolderPriority.normal
              ? Palette.muted
              : folderPriorityColor(f.priority),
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
      icon: AppIconsFill.signature,
      // Short, so it holds on one line beside « Tout voir ».
      title: l.briefFactSign,
      tone: BoxTone.folders,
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
          icon: AppIcons.clipboardText,
          color: _late,
          kicker: l.briefLateBy(
            today.difference(DateUtils.dateOnly(i.dueAt!)).inDays,
          ),
          title: instructionName(l, i),
          detail: i.toName,
          onTap: () => context.go('/instructions'),
        ),
      for (final i in b.dueToday.take(3))
        _LineRow(
          icon: AppIcons.clipboardText,
          color: Palette.accent,
          kicker: l.briefDueAt(hm(context, i.dueAt!)),
          title: instructionName(l, i),
          detail: i.toName,
          onTap: () => context.go('/instructions'),
        ),
    ];
    return _Panel(
      icon: AppIconsFill.clipboardText,
      title: l.briefFollowUp,
      tone: b.late.isEmpty ? BoxTone.done : BoxTone.agenda,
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
      icon: AppIconsFill.flagBanner,
      tone: BoxTone.people,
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
    this.kicker,
  });

  /// What it is, over the title (« Réunion demandée »).
  final String? kicker;

  final IconData icon;
  final Color color;
  final String title;
  final String detail;
  final String? tag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final phone = isPhoneWidth(context);
    return Pressable(
      onTap: onTap,
      radius: Radii.field,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Row(
          children: [
            IconBadge(icon, color: color, size: 40),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (kicker != null)
                    Text(
                      kicker!.toUpperCase(),
                      style: text.labelSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                        letterSpacing: isArabic(context) ? 0 : 1,
                      ),
                    ),
                  NameText(
                    title,
                    style: text.titleSmall?.copyWith(
                      fontSize: 15,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 2,
                  ),
                  // Phones: the urgency opens the second line, so the title
                  // keeps the whole width.
                  Text.rich(
                    TextSpan(
                      children: [
                        if (phone && tag != null)
                          TextSpan(
                            text: '$tag · ',
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        TextSpan(text: detail),
                      ],
                    ),
                    style: text.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (tag != null && !phone) ...[
              const SizedBox(width: Space.s),
              Pill(label: tag!, color: color, filled: true),
            ],
            const SizedBox(width: Space.xs),
            Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? AppIcons.caretLeft
                  : AppIcons.caretRight,
              size: 18,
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
        Icon(AppIcons.checkCircle, size: 20, color: _calm),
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
      // The big screen of the office stays on its boxes.
      if (!ref.read(officeBoardOnProvider) &&
          ref.read(settingsProvider).has(AppModule.brief) &&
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
        padding: EdgeInsets.all(Space.m),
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
            IconBadge(AppIcons.newspaper, size: 40),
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
                            ? AppIcons.arrowLeft
                            : AppIcons.arrowRight,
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
