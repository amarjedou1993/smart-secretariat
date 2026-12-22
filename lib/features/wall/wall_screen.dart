import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart' show initializeDateFormatting;
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart';
import '../../app/protocol.dart';
import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../app/staff.dart' show staffPeopleProvider;
import '../../core/announcer.dart';
import '../../core/nav_history.dart';
import '../../core/photo.dart';
import '../../core/theme/daylight.dart';
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart' show FormDialog, latinDigits;
import '../../core/widgets/modal.dart' show showAppDialog;
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart' show toast;
import '../protocol/protocol_ui.dart' show protocolIcon, protocolTitle;

/// How long an admitted visitor's number stays « en cours » on the wall.
const wallCallFor = Duration(minutes: 4);

/// A call shown on the wall: a ticket number and the office that calls.
typedef WallCall = ({Visit visit, int ticket, Office office});

/// What the lobby's screen shows, from the visits and appointments of the
/// offices (pure, so it is tested without a screen).
({WallCall? current, Map<Office, List<int>> next, List<Appointment> programme})
wallBoard({
  required DateTime now,
  required Map<Office, List<Visit>> visits,
  required Map<Office, List<Appointment>> agenda,
}) {
  WallCall? current;
  final next = <Office, List<int>>{};
  for (final MapEntry(key: office, value: day) in visits.entries) {
    for (final v in day) {
      final at = v.admittedAt;
      if (v.status == VisitStatus.withHost &&
          at != null &&
          now.difference(at) < wallCallFor &&
          (current == null || at.isAfter(current.visit.admittedAt!))) {
        current = (visit: v, ticket: ticketOf(v, day), office: office);
      }
    }
    final waiting = [
      for (final v in day)
        if (v.status == VisitStatus.waiting) v,
    ]..sort((a, b) => a.rank.compareTo(b.rank));
    next[office] = [for (final v in waiting.take(4)) ticketOf(v, day)];
  }
  final programme = [
    for (final list in agenda.values)
      for (final a in list)
        if (a.onWall && a.isActive && a.end.isAfter(now)) a,
  ]..sort((a, b) => a.start.compareTo(b.start));
  return (current: current, next: next, programme: programme);
}

/// The lobby's TV: full screen, French and Arabic side by side, no names of
/// visitors (calls are by ticket number). Opened from the Menu by a
/// reception account; Android back or the faint corner button leaves it.
class WallScreen extends ConsumerStatefulWidget {
  const WallScreen({super.key});

  @override
  ConsumerState<WallScreen> createState() => _WallScreenState();
}

class _WallScreenState extends ConsumerState<WallScreen> {
  bool _dates = false;
  String? _lastCall;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    Future.wait([
      initializeDateFormatting('fr'),
      initializeDateFormatting('ar'),
    ]).then((_) {
      if (mounted) setState(() => _dates = true);
    }).ignore();
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _togglePin() async {
    final on = !WallStart.enabled;
    await WallStart.set(on);
    if (!mounted) return;
    setState(() {});
    final l = AppLocalizations.of(context);
    toast(
      context,
      on ? l.wallOpenAtStartOn : l.wallOpenAtStartOff,
      icon: PhosphorIconsBold.pushPin,
    );
  }

  bool get _wallOnly =>
      ref.read(currentUserProvider).value?.role == Role.wallScreen;

  /// The TV's own account cannot leave the wall by mistake: back does
  /// nothing, and the corner button signs out after a confirmation.
  Future<void> _signOut() async {
    final l = AppLocalizations.of(context);
    final yes = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => FormDialog(
        title: l.wallSignOutTitle,
        icon: PhosphorIconsBold.signOut,
        maxWidth: 460,
        actions: [
          PillButton(
            label: l.cancel,
            kind: PillKind.ghost,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          PillButton(
            label: l.signOut,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
        child: Text(l.wallSignOutBody),
      ),
    );
    if (yes ?? false) await ref.read(authRepositoryProvider).signOut();
  }

  void _leave() {
    if (_wallOnly) return;
    if (!navHistory.back()) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider)();
    final offices = [
      Office.minister,
      if (ref.watch(moduleOnProvider(AppModule.sgOffice))) Office.sg,
    ];
    final board = wallBoard(
      now: now,
      visits: {
        for (final o in offices)
          o: ref.watch(officeVisitsProvider(o.hostId)).value ?? const [],
      },
      agenda: {
        for (final o in offices)
          o: ref.watch(officeAgendaProvider(o.hostId)).value ?? const [],
      },
    );
    // A new number: one call chime, as in a bank or a clinic.
    final call = board.current?.visit.id;
    if (call != null && call != _lastCall) {
      final first = _lastCall == null && board.current != null;
      _lastCall = call;
      if (!first ||
          now.difference(board.current!.visit.admittedAt!) <
              const Duration(seconds: 30)) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => ref.read(announcerProvider).chime(Tone.call),
        );
      }
    }

    final wallOnly =
        ref.watch(currentUserProvider).value?.role == Role.wallScreen;
    return BackButtonListener(
      onBackButtonPressed: () async {
        _leave();
        return true;
      },
      child: Scaffold(
        backgroundColor: Palette.midnight,
        body: DaylightBackground(
          clock: ref.watch(clockProvider),
          child: Stack(
            children: [
              // One 1280 × 720 design, scaled to any screen of the lobby.
              Positioned.fill(
                child: FittedBox(
                  child: SizedBox(
                    width: 1280,
                    height: 720,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: _Board(now: now, board: board, dates: _dates),
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                top: Space.s,
                end: Space.s,
                child: SafeArea(
                  child: Opacity(
                    opacity: .35,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (wallOnly)
                          IconButton(
                            tooltip: AppLocalizations.of(context).wallSignOut,
                            onPressed: _signOut,
                            icon: Icon(
                              PhosphorIconsBold.signOut,
                              color: Palette.muted,
                            ),
                          )
                        else ...[
                          IconButton(
                            tooltip: AppLocalizations.of(context)
                                .wallOpenAtStart,
                            isSelected: WallStart.enabled,
                            onPressed: _togglePin,
                            icon: Icon(
                              PhosphorIconsBold.pushPin,
                              color: Palette.muted,
                            ),
                            selectedIcon: Icon(
                              PhosphorIconsFill.pushPin,
                              color: Palette.gold,
                            ),
                          ),
                          IconButton(
                            tooltip: AppLocalizations.of(context).wallExit,
                            onPressed: _leave,
                            icon: Icon(
                              PhosphorIconsBold.x,
                              color: Palette.muted,
                            ),
                          ),
                        ],
                      ],
                    ),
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

AppLocalizations get _fr => lookupAppLocalizations(const Locale('fr'));
AppLocalizations get _ar => lookupAppLocalizations(const Locale('ar'));

String _hm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String _officeFr(Office o) =>
    o == Office.sg ? _fr.wallOfficeSg : _fr.wallOfficeMinister;
String _officeAr(Office o) =>
    o == Office.sg ? _ar.wallOfficeSg : _ar.wallOfficeMinister;

/// Arabic text in the bilingual board.
class _Ar extends StatelessWidget {
  const _Ar(
    this.text, {
    required this.size,
    this.color,
    this.maxLines,
    this.align,
  });
  final String text;
  final double size;
  final Color? color;
  final int? maxLines;

  /// Left in the board's columns, so both languages start on one edge.
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
    textAlign: align,
    textDirection: TextDirection.rtl,
    style: TextStyle(
      fontFamily: Fonts.arabic,
      fontSize: size,
      height: 1.5,
      color: color ?? Palette.text,
    ),
  );
}

class _Fr extends StatelessWidget {
  const _Fr(
    this.text, {
    required this.size,
    this.color,
    this.serif = false,
    this.weight,
    this.maxLines,
    this.align,
  });
  final String text;
  final double size;
  final Color? color;
  final bool serif;
  final FontWeight? weight;
  final int? maxLines;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: maxLines,
    textAlign: align,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
    style: TextStyle(
      fontFamily: serif ? Fonts.serif : Fonts.sans,
      fontSize: size,
      height: 1.25,
      fontWeight: weight,
      color: color ?? Palette.text,
      fontFeatures: [FontFeature.liningFigures()],
    ),
  );
}

class _Board extends ConsumerWidget {
  const _Board({required this.now, required this.board, required this.dates});
  final DateTime now;
  final ({
    WallCall? current,
    Map<Office, List<int>> next,
    List<Appointment> programme,
  })
  board;
  final bool dates;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final hijri = ref.watch(hijriTodayProvider);
    final day = DateTime(now.year, now.month, now.day);
    final events = ref.watch(protocolOfDayProvider(day));
    String date(String locale) {
      if (!dates) return '';
      final t = latinDigits(DateFormat('EEEE d MMMM y', locale).format(now));
      return locale == 'fr' ? t[0].toUpperCase() + t.substring(1) : t;
    }

    return Padding(
      padding: EdgeInsets.all(Space.xl),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The hall's clock and the day.
          SizedBox(
            width: 400,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    BrandMark(size: 56),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Fr(s.ministryFr, size: 21, serif: true, maxLines: 1),
                          _Ar(s.ministryAr, size: 16, color: Palette.gold),
                        ],
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                SizedBox(
                  height: 168,
                  child: FittedBox(
                    alignment: AlignmentDirectional.centerStart,
                    child: _Fr(
                      _hm(now),
                      size: 72,
                      serif: true,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: Space.s),
                _Fr(date('fr'), size: 21),
                _Ar(date('ar'), size: 18, color: Palette.muted),
                if (hijri != null) ...[
                  const SizedBox(height: Space.s),
                  _Fr(
                    hijriLabel(hijri, ar: false),
                    size: 16,
                    color: Palette.gold,
                  ),
                  _Ar(
                    hijriLabel(hijri, ar: true),
                    size: 16,
                    color: Palette.gold,
                  ),
                ],
                for (final e in events.take(1)) ...[
                  const SizedBox(height: Space.m),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.m,
                      vertical: Space.sm,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Radii.field),
                      color: Palette.surface,
                      border: Border.all(color: Palette.border),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          protocolIcon(e.day.kind),
                          color: Palette.gold,
                          size: 24,
                        ),
                        const SizedBox(width: Space.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Fr(
                                protocolTitle(_fr, e.day, false),
                                size: 16,
                                weight: FontWeight.w600,
                              ),
                              _Ar(protocolTitle(_ar, e.day, true), size: 15),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const Spacer(),
                SizedBox(width: 180, child: Frieze(height: 9, opacity: .55)),
                const SizedBox(height: Space.m),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: _Fr(
                        _fr.wallWelcome,
                        size: 38,
                        serif: true,
                        maxLines: 1,
                      ),
                    ),
                    const SizedBox(width: Space.m),
                    Flexible(
                      child: _Ar(
                        _ar.wallWelcome,
                        size: 24,
                        color: Palette.gold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.xl),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 300, child: _CallCard(call: board.current)),
                const SizedBox(height: Space.l),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 5,
                        child: _Programme(items: board.programme),
                      ),
                      const SizedBox(width: Space.l),
                      Expanded(flex: 4, child: _Next(next: board.next)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Two-language card title: « Programme du jour · برنامج اليوم ».
class _Heading extends StatelessWidget {
  const _Heading(this.fr, this.ar, {this.icon, this.color, this.tone});
  final String fr;
  final String ar;
  final IconData? icon;

  /// The subject's colour; the call's ink band passes [color] instead.
  final BoxTone? tone;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (icon != null) ...[
        if (tone != null)
          ToneIcon(icon!, tone!, size: 48)
        else
          Icon(icon, size: 24, color: color ?? Palette.gold),
        const SizedBox(width: Space.sm),
      ],
      if (tone != null)
        // One language under the other: neither is ever cut.
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Fr(
                fr,
                size: 21,
                color: tone!.ink,
                weight: FontWeight.w700,
                maxLines: 1,
              ),
              _Ar(ar, size: 16, color: tone!.ink, maxLines: 1),
            ],
          ),
        )
      else
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                flex: 3,
                child: _Fr(
                  fr.toUpperCase(),
                  size: 14,
                  color: color ?? Palette.gold,
                  weight: FontWeight.w600,
                  maxLines: 1,
                ),
              ),
              const SizedBox(width: Space.s),
              Flexible(
                flex: 2,
                child: _Ar(
                  ar,
                  size: 15,
                  color: color ?? Palette.gold,
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

class _CallCard extends ConsumerWidget {
  const _CallCard({required this.call});
  final WallCall? call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = call;
    final heads = ref.watch(_headsProvider);
    final shown = [
      Office.minister,
      if (ref.watch(moduleOnProvider(AppModule.sgOffice))) Office.sg,
    ].where(heads.containsKey).toList();
    final head = c == null ? null : heads[c.office];
    Widget patience(bool center) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: Palette.accentSoft,
            shape: BoxShape.circle,
          ),
          child: Icon(
            PhosphorIconsBold.ticket,
            color: Palette.accent,
            size: 32,
          ),
        ),
        const SizedBox(height: Space.m),
        // Whole sentence, never « vous serez appelé par votre num… ».
        _Fr(_fr.wallPatience, size: 24, weight: FontWeight.w600, maxLines: 4),
        const SizedBox(height: Space.s),
        _Ar(
          _ar.wallPatience,
          size: 21,
          color: Palette.muted,
          maxLines: 2,
          align: center ? null : TextAlign.left,
        ),
      ],
    );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOutBack,
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: .94, end: 1.0).animate(a),
          child: child,
        ),
      ),
      child: _CallFrame(
        key: ValueKey(c?.visit.id),
        calling: c != null,
        child: c == null
            ? (heads.isEmpty
                  ? Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(width: 640, child: patience(true)),
                      ),
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, box) => FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: SizedBox(
                                width: box.maxWidth,
                                child: patience(false),
                              ),
                            ),
                          ),
                        ),
                        for (final o in shown) ...[
                          const SizedBox(width: Space.l),
                          SizedBox(
                            width: 184,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _ArchPortrait(person: heads[o]!, width: 128),
                                const SizedBox(height: Space.s),
                                _HeadCaption(person: heads[o]!, center: true),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ))
            : Row(
                children: [
                  if (head != null) ...[
                    _ArchPortrait(person: head, width: 152),
                    const SizedBox(width: Space.l),
                  ],
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) => FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: SizedBox(
                          width: box.maxWidth,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Heading(
                                _fr.wallCalling,
                                _ar.wallCalling,
                                icon: PhosphorIconsBold.bellRinging,
                                color: Palette.accentOnInk,
                              ),
                              const SizedBox(height: Space.l),
                              _Fr(
                                _officeFr(c.office),
                                size: 34,
                                weight: FontWeight.w600,
                                color: Palette.onInk,
                                maxLines: 2,
                              ),
                              _Ar(
                                _officeAr(c.office),
                                size: 30,
                                color: Palette.onInk,
                                maxLines: 1,
                              ),
                              const SizedBox(height: Space.m),
                              _Fr(
                                _fr.wallProceed,
                                size: 24,
                                color: Palette.onInk.withValues(alpha: .78),
                                maxLines: 1,
                              ),
                              _Ar(
                                _ar.wallProceed,
                                size: 21,
                                color: Palette.onInk.withValues(alpha: .78),
                                maxLines: 1,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: head == null ? Space.xl : Space.l),
                  // The number, as large as the card allows; it lands with
                  // a small bounce and a gold glow, so eyes in the hall
                  // catch the change.
                  TweenAnimationBuilder<double>(
                    key: ValueKey('n-${c.visit.id}'),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 1200),
                    curve: Curves.easeOut,
                    builder: (context, t, child) => DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Palette.accentOnInk.withValues(
                              alpha: .35 * (1 - t),
                            ),
                            blurRadius: 80,
                            spreadRadius: 20 * (1 - t),
                          ),
                        ],
                      ),
                      child: Transform.scale(
                        scale: 1 + .12 * Curves.elasticIn.transform(1 - t),
                        child: child,
                      ),
                    ),
                    child: SizedBox(
                      width: head == null ? 300 : 200,
                      height: head == null ? 220 : 190,
                      child: FittedBox(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(
                                text: 'N° ',
                                style: TextStyle(fontSize: 30),
                              ),
                              TextSpan(text: '${c.ticket}'),
                            ],
                          ),
                          style: TextStyle(
                            fontFamily: Fonts.serif,
                            fontSize: 72,
                            height: 1,
                            fontWeight: FontWeight.w600,
                            color: Palette.accentOnInk,
                            fontFeatures: [FontFeature.liningFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _Programme extends StatelessWidget {
  const _Programme({required this.items});
  final List<Appointment> items;

  @override
  Widget build(BuildContext context) => GlassCard(
    padding: const EdgeInsets.all(Space.l),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(
          _fr.wallProgramme,
          _ar.wallProgramme,
          icon: PhosphorIconsFill.calendarBlank,
          tone: BoxTone.agenda,
        ),
        const SizedBox(height: Space.m),
        if (items.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Fr(_fr.wallNoProgramme, size: 16, color: Palette.muted),
                  _Ar(_ar.wallNoProgramme, size: 15, color: Palette.muted),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: _Fit(
              children: [
                for (final (i, a) in items.take(4).indexed) ...[
                  if (i > 0) Divider(height: Space.l, color: Palette.line),
                  Row(
                    children: [
                      SizedBox(
                        width: 88,
                        child: _Fr(
                          _hm(a.start),
                          size: 24,
                          weight: FontWeight.w700,
                          color: BoxTone.agenda.ink,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Fr(
                              a.visitorName,
                              size: 21,
                              weight: FontWeight.w600,
                              maxLines: 1,
                            ),
                            if ((a.subject ?? a.organisation) != null)
                              _Fr(
                                a.subject ?? a.organisation!,
                                size: 16,
                                color: Palette.muted,
                                maxLines: 1,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
      ],
    ),
  );
}

class _Next extends ConsumerWidget {
  const _Next({required this.next});
  final Map<Office, List<int>> next;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heads = ref.watch(_headsProvider);
    return GlassCard(
      padding: const EdgeInsets.all(Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Heading(
            _fr.wallNext,
            _ar.wallNext,
            icon: PhosphorIconsFill.armchair,
            tone: BoxTone.waiting,
          ),
          const SizedBox(height: Space.m),
          Expanded(
            child: _Fit(
              children: [
                for (final (k, MapEntry(key: office, value: numbers))
                    in next.entries.indexed) ...[
                  if (k > 0) const SizedBox(height: Space.l),
                  Row(
                    children: [
                      if (heads[office] case final head?) ...[
                        Container(
                          width: 40,
                          height: 40,
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Palette.border),
                          ),
                          child: ClipOval(
                            child: PersonPortrait(
                              name: head.fullName,
                              initials: head.initials,
                              photo: photoProvider(head.photoUrl),
                              radius: 0,
                            ),
                          ),
                        ),
                        const SizedBox(width: Space.s),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Fr(
                              _officeFr(office),
                              size: 16,
                              weight: FontWeight.w600,
                              maxLines: 1,
                            ),
                            _Ar(
                              _officeAr(office),
                              size: 15,
                              color: Palette.muted,
                              maxLines: 1,
                              align: TextAlign.left,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.s),
                  if (numbers.isEmpty)
                    _Fr(_fr.wallNobodyWaiting, size: 15, color: Palette.muted)
                  else
                    Wrap(
                      spacing: Space.s,
                      runSpacing: Space.s,
                      children: [
                        for (final (i, n) in numbers.indexed)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Space.m,
                              vertical: Space.xs,
                            ),
                            // The next one in ink: the number to watch.
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(Radii.field),
                              color: i == 0 ? Palette.ink : Palette.inner,
                            ),
                            constraints: const BoxConstraints(minWidth: 80),
                            child: _Fr(
                              '$n',
                              align: TextAlign.center,
                              size: 30,
                              weight: FontWeight.w600,
                              color: i == 0 ? Palette.onInk : Palette.text,
                            ),
                          ),
                      ],
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The card's rows at their size, or a little smaller when more of them
/// arrive than the TV's card can hold: never cut.
class _Fit extends StatelessWidget {
  const _Fit({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.topStart,
      child: SizedBox(
        width: box.maxWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}

/// The head of each office shown on the wall (Minister, SG), from the
/// directory. Missing when the directory has no such person yet.
final _headsProvider = Provider<Map<Office, Person>>((ref) {
  final people = ref.watch(staffPeopleProvider).value ?? const <Person>[];
  final heads = <Office, Person>{};
  for (final p in people.where((p) => p.active)) {
    final office = switch (p.role) {
      Role.minister => Office.minister,
      Role.secretaryGeneral => Office.sg,
      _ => null,
    };
    if (office != null) heads.putIfAbsent(office, () => p);
  }
  return heads;
});

/// A round-topped arch, like the doorways of the old ksour.
Path _archPath(Size s) {
  final r = s.width / 2;
  return Path()
    ..moveTo(0, s.height)
    ..lineTo(0, r)
    ..arcTo(Rect.fromLTWH(0, 0, s.width, s.width), math.pi, math.pi, false)
    ..lineTo(s.width, s.height)
    ..close();
}

class _ArchClip extends CustomClipper<Path> {
  const _ArchClip();
  @override
  Path getClip(Size size) => _archPath(size);
  @override
  bool shouldReclip(_ArchClip oldClipper) => false;
}

/// Gold double hairline around the arch, brighter at the top.
class _ArchFrame extends CustomPainter {
  const _ArchFrame();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final gold = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Palette.gold,
          Palette.gold,
          Palette.accent.withValues(alpha: 0.4),
        ],
      ).createShader(rect);
    canvas.drawPath(_archPath(size), gold);
    const inset = 7.0;
    canvas.save();
    canvas.translate(inset, inset);
    canvas.drawPath(
      _archPath(Size(size.width - 2 * inset, size.height - 2 * inset)),
      gold
        ..strokeWidth = 1
        ..color = Palette.gold.withValues(alpha: .45),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArchFrame oldDelegate) => false;
}

/// The head's portrait in a gold arch, with a soft glow behind it.
class _ArchPortrait extends StatelessWidget {
  const _ArchPortrait({required this.person, required this.width});
  final Person person;
  final double width;

  @override
  Widget build(BuildContext context) {
    final height = width * 1.3;
    final photo = photoProvider(person.photoUrl);
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.vertical(top: Radius.circular(width / 2)),
          boxShadow: Elevation.card,
        ),
        child: CustomPaint(
          foregroundPainter: const _ArchFrame(),
          child: Padding(
            padding: const EdgeInsets.all(Space.xs),
            child: ClipPath(
              clipper: const _ArchClip(),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (photo != null)
                    Image(
                      image: photo,
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -.5),
                      gaplessPlayback: true,
                    )
                  else
                    PersonPortrait(
                      name: person.fullName,
                      initials: person.initials,
                      radius: 0,
                    ),
                  // A warm light from above and a deep base, so any photo
                  // sits in the night-green of the board.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0, .55, 1],
                        colors: [
                          Palette.accent.withValues(alpha: 0.08),
                          Colors.black.withValues(alpha: 0.0),
                          Palette.page.withValues(alpha: 0.6),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The head's name and title under or beside the arch, in FR and AR.
class _HeadCaption extends StatelessWidget {
  const _HeadCaption({required this.person, this.center = false});
  final Person person;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final align = center ? TextAlign.center : TextAlign.left;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        // The whole name, a little smaller when it is long: never cut.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: _Fr(person.fullName, size: 16, serif: true, maxLines: 1),
        ),
        _Ar(
          person.titleAr,
          size: 14,
          color: Palette.gold,
          maxLines: 1,
          align: align,
        ),
      ],
    );
  }
}

/// The call card's frame: a white box while the hall waits, the ink band
/// (like the « Point du jour » hero) the moment a number is called, so the
/// change reads from across the hall.
class _CallFrame extends StatelessWidget {
  const _CallFrame({super.key, required this.calling, required this.child});
  final bool calling;
  final Widget child;

  @override
  Widget build(BuildContext context) => calling
      ? Container(
          padding: const EdgeInsets.all(Space.xl),
          decoration: BoxDecoration(
            color: Palette.ink,
            borderRadius: BorderRadius.circular(Radii.box),
            boxShadow: Elevation.lifted,
          ),
          child: child,
        )
      : GlassCard(padding: const EdgeInsets.all(Space.xl), child: child);
}
