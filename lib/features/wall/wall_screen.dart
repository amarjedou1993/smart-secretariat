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
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart' show latinDigits;
import '../../core/widgets/modal.dart' show AlertAction, showAppAlert;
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
      icon: AppIcons.pushPin,
    );
  }

  bool get _wallOnly =>
      ref.read(currentUserProvider).value?.role == Role.wallScreen;

  /// The TV's own account cannot leave the wall by mistake: back does
  /// nothing, and the corner button signs out after a confirmation.
  Future<void> _signOut() async {
    final l = AppLocalizations.of(context);
    final yes = await showAppAlert<bool>(
      context: context,
      title: l.wallSignOutTitle,
      message: l.wallSignOutBody,
      actions: [AlertAction(l.signOut, true, main: true)],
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
              // One design for a TV 1280 wide (842 when it hangs upright),
              // drawn larger or smaller to fill any screen of the hall.
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final upright = box.maxWidth <= box.maxHeight;
                    final k = upright
                        ? (box.maxWidth / 842).clamp(.625, 1.5)
                        : math.min(box.maxWidth / 1280, box.maxHeight / 720);
                    final size = Size(box.maxWidth / k, box.maxHeight / k);
                    return FittedBox(
                      child: SizedBox.fromSize(
                        size: size,
                        child: MediaQuery(
                          data: MediaQuery.of(context).copyWith(
                            size: size,
                            textScaler: TextScaler.noScaling,
                          ),
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: _Board(
                              now: now,
                              board: board,
                              dates: _dates,
                              upright: upright,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              PositionedDirectional(
                top: 0,
                end: 0,
                child: SafeArea(
                  child: Opacity(
                    opacity: .6,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (wallOnly)
                          IconButton(
                            tooltip: AppLocalizations.of(context).wallSignOut,
                            onPressed: _signOut,
                            icon: Icon(AppIcons.signOut, color: Palette.muted),
                          )
                        else ...[
                          IconButton(
                            tooltip: AppLocalizations.of(context)
                                .wallOpenAtStart,
                            isSelected: WallStart.enabled,
                            onPressed: _togglePin,
                            icon: Icon(AppIcons.pushPin, color: Palette.muted),
                            selectedIcon: Icon(
                              AppIconsFill.pushPin,
                              color: Palette.brand,
                            ),
                          ),
                          IconButton(
                            tooltip: AppLocalizations.of(context).wallExit,
                            onPressed: _leave,
                            icon: Icon(AppIcons.x, color: Palette.muted),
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
    this.align = TextAlign.left,
    this.weight = FontWeight.w500,
  });
  final String text;
  final double size;
  final Color? color;
  final int? maxLines;
  final FontWeight weight;

  /// Left in the board's columns, so both languages start on one edge.
  final TextAlign align;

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
      fontWeight: weight,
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
  const _Board({
    required this.now,
    required this.board,
    required this.dates,
    this.upright = false,
  });
  final DateTime now;
  final ({
    WallCall? current,
    Map<Office, List<int>> next,
    List<Appointment> programme,
  })
  board;
  final bool dates;

  /// A screen hung upright: one box under the other.
  final bool upright;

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

    final brand = Row(
      spacing: 20,
      children: [
        const AppMonogram(size: 55),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Fr(s.ministryFr, size: 20, weight: FontWeight.w600, maxLines: 2),
              _Ar(s.ministryAr, size: 17, color: Palette.muted),
            ],
          ),
        ),
      ],
    );
    // The hall's clock and the day.
    final clock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 138,
          child: FittedBox(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              _hm(now),
              style: TextStyle(
                fontFamily: Fonts.serif,
                // Drawn to the height above.
                fontSize: 72,
                height: 1,
                letterSpacing: -3.2,
                fontWeight: FontWeight.w600,
                color: Palette.text,
                fontFeatures: const [
                  FontFeature.liningFigures(),
                  FontFeature.tabularFigures(),
                ],
              ),
            ),
          ),
        ),
        const Padding(padding: EdgeInsets.only(top: 11)),
        _Fr(date('fr'), size: 22, weight: FontWeight.w600),
        _Ar(date('ar'), size: 22, color: Palette.muted),
        if (hijri != null) ...[
          const SizedBox(height: Space.sm),
          _Fr(hijriLabel(hijri, ar: false), size: 17, weight: FontWeight.w500),
          _Ar(hijriLabel(hijri, ar: true), size: 17),
        ],
        for (final e in events.take(1)) ...[
          const Padding(padding: EdgeInsets.only(top: 22)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.inner),
              color: Palette.card,
              border: boxEdge(),
            ),
            child: Row(
              spacing: 14,
              children: [
                Icon(protocolIcon(e.day.kind), color: Palette.accent, size: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Fr(
                        protocolTitle(_fr, e.day, false),
                        size: 16,
                        weight: FontWeight.w600,
                      ),
                      _Ar(
                        protocolTitle(_ar, e.day, true),
                        size: 16,
                        weight: FontWeight.w600,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
    final welcome = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        spacing: 22,
        children: [
          _Fr(_fr.wallWelcome, size: 36, serif: true, weight: FontWeight.w500),
          _Ar(_ar.wallWelcome, size: 28, weight: FontWeight.w500),
        ],
      ),
    );
    final call = _CallCard(call: board.current, upright: upright);
    final programme = _Programme(items: board.programme, upright: upright);
    final next = _Next(next: board.next, upright: upright);

    if (upright) {
      return ListView(
        padding: const EdgeInsets.all(32),
        children: [
          brand,
          const SizedBox(height: Space.xl),
          clock,
          const SizedBox(height: Space.xl),
          welcome,
          const SizedBox(height: Space.xl2),
          call,
          const Padding(padding: EdgeInsets.only(top: 22)),
          programme,
          const Padding(padding: EdgeInsets.only(top: 22)),
          next,
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 32,
        children: [
          SizedBox(
            width: 392,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [brand, clock, welcome],
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 22,
              children: [
                SizedBox(height: 296, child: call),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 22,
                    children: [
                      Expanded(flex: 5, child: programme),
                      Expanded(flex: 4, child: next),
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

/// A white box of the board.
class _Box extends StatelessWidget {
  const _Box({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 27, vertical: 24),
    decoration: BoxDecoration(
      color: Palette.card,
      borderRadius: BorderRadius.circular(28),
      border: boxEdge(),
    ),
    child: child,
  );
}

/// A box's title, one language under the other: neither is ever cut.
class _Heading extends StatelessWidget {
  const _Heading(this.fr, this.ar, {required this.icon, required this.tone});
  final String fr;
  final String ar;
  final IconData icon;
  final BoxTone tone;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 13,
    children: [
      ToneIcon(icon, tone, size: 48),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Fr(
              fr,
              size: 22,
              color: tone.ink,
              weight: FontWeight.w700,
              maxLines: 1,
            ),
            _Ar(
              ar,
              size: 18,
              color: tone.ink,
              weight: FontWeight.w500,
              maxLines: 1,
            ),
          ],
        ),
      ),
    ],
  );
}

class _CallCard extends ConsumerWidget {
  const _CallCard({required this.call, required this.upright});
  final WallCall? call;
  final bool upright;

  Widget _patience(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: Palette.accentSoft,
          shape: BoxShape.circle,
        ),
        child: Icon(AppIcons.ticket, color: Palette.accent, size: 32),
      ),
      const Padding(padding: EdgeInsets.only(top: 18)),
      // Whole sentence, never « vous serez appelé par votre num… ».
      _Fr(_fr.wallPatience, size: 22, weight: FontWeight.w600, maxLines: 4),
      const SizedBox(height: Space.xs),
      _Ar(_ar.wallPatience, size: 20, color: Palette.muted, maxLines: 3),
    ],
  );

  Widget _calling(BuildContext context, WallCall c) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        spacing: 13,
        children: [
          Icon(AppIcons.bellRinging, size: 22, color: Palette.accentOnHero),
          Flexible(
            child: Text(
              _fr.wallCalling.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                letterSpacing: 1.3,
                fontWeight: FontWeight.w700,
                color: Palette.accentOnHero,
              ),
            ),
          ),
          Flexible(
            child: _Ar(
              _ar.wallCalling,
              size: 16,
              color: Palette.accentOnHero,
              weight: FontWeight.w700,
              maxLines: 1,
            ),
          ),
        ],
      ),
      const Padding(padding: EdgeInsets.only(top: 18)),
      _Fr(
        _officeFr(c.office),
        size: 32,
        weight: FontWeight.w600,
        color: Palette.onHero,
        maxLines: 2,
      ),
      _Ar(
        _officeAr(c.office),
        size: 28,
        color: Palette.onHero,
        weight: FontWeight.w600,
        maxLines: 1,
      ),
      const Padding(padding: EdgeInsets.only(top: 14)),
      _Fr(_fr.wallProceed, size: 20, color: _onHeroSoft, maxLines: 1),
      _Ar(_ar.wallProceed, size: 20, color: _onHeroSoft, maxLines: 1),
    ],
  );

  static Color get _onHeroSoft => Palette.onHero.withValues(alpha: .78);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = call;
    final heads = ref.watch(_headsProvider);
    final shown = [
      Office.minister,
      if (ref.watch(moduleOnProvider(AppModule.sgOffice))) Office.sg,
    ].where(heads.containsKey).toList();
    final head = c == null ? null : heads[c.office];
    // The words shrink a little rather than run out of the box.
    Widget fitted(Widget child) => LayoutBuilder(
      builder: (context, box) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: SizedBox(width: box.maxWidth, child: child),
      ),
    );
    final figures = [
      for (final o in shown)
        SizedBox(
          width: 184,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 184,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _HeadPortrait(person: heads[o]!),
                  const Padding(padding: EdgeInsets.only(top: 13)),
                  _Fr(
                    heads[o]!.titleFr,
                    size: 15,
                    weight: FontWeight.w600,
                    align: TextAlign.center,
                    maxLines: 2,
                  ),
                  _Ar(
                    heads[o]!.titleAr,
                    size: 15,
                    color: Palette.muted,
                    align: TextAlign.center,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
          ),
        ),
    ];
    final Widget inside;
    if (c == null) {
      inside = upright
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 32,
              children: [
                _patience(context),
                if (figures.isNotEmpty)
                  Center(child: Wrap(spacing: 32, children: figures)),
              ],
            )
          : Row(
              spacing: 32,
              children: [
                Expanded(child: fitted(_patience(context))),
                ...figures,
              ],
            );
    } else {
      final portrait = head == null
          ? null
          : ClipOval(
              child: SizedBox.square(
                dimension: 154,
                child: PersonPortrait(
                  name: head.fullName,
                  initials: head.initials,
                  photo: photoProvider(head.photoUrl),
                  radius: 0,
                ),
              ),
            );
      final ticket = _Ticket(c);
      inside = upright
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 32,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [?portrait, ticket],
                ),
                _calling(context, c),
              ],
            )
          : Row(
              spacing: 32,
              children: [
                ?portrait,
                Expanded(child: fitted(_calling(context, c))),
                ticket,
              ],
            );
    }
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
        child: inside,
      ),
    );
  }
}

/// The number, as large as the card allows; it lands with a small bounce
/// and a gold glow, so eyes in the hall catch the change.
class _Ticket extends StatelessWidget {
  const _Ticket(this.call);
  final WallCall call;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey('n-${call.visit.id}'),
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 1200),
    curve: Curves.easeOut,
    builder: (context, t, child) => DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Palette.accentOnHero.withValues(alpha: .35 * (1 - t)),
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
      height: 136,
      child: FittedBox(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'N° ',
                style: TextStyle(fontSize: 20, color: Palette.accentOnHero),
              ),
              TextSpan(text: '${call.ticket}'),
            ],
          ),
          style: TextStyle(
            fontFamily: Fonts.serif,
            // Drawn to the height above.
            fontSize: 72,
            height: 1,
            letterSpacing: -2.9,
            fontWeight: FontWeight.w600,
            color: Palette.onHero,
            fontFeatures: const [FontFeature.liningFigures()],
          ),
        ),
      ),
    ),
  );
}

class _Programme extends StatelessWidget {
  const _Programme({required this.items, required this.upright});
  final List<Appointment> items;
  final bool upright;

  @override
  Widget build(BuildContext context) => _Box(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(
          _fr.wallProgramme,
          _ar.wallProgramme,
          icon: AppIconsFill.calendarBlank,
          tone: BoxTone.agenda,
        ),
        const Padding(padding: EdgeInsets.only(top: 14)),
        if (items.isEmpty) ...[
          _Fr(_fr.wallNoProgramme, size: 17, color: Palette.muted),
          _Ar(_ar.wallNoProgramme, size: 17, color: Palette.muted),
        ] else
          _Fit(
            upright: upright,
            children: [
              for (final (i, a) in items.take(4).indexed) ...[
                if (i > 0) Divider(height: 1, color: Palette.line),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 97,
                        child: _Fr(
                          _hm(a.start),
                          size: 26,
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
                              size: 19,
                              weight: FontWeight.w600,
                              maxLines: 2,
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
                ),
              ],
            ],
          ),
      ],
    ),
  );
}

class _Next extends ConsumerWidget {
  const _Next({required this.next, required this.upright});
  final Map<Office, List<int>> next;
  final bool upright;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heads = ref.watch(_headsProvider);
    return _Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Heading(
            _fr.wallNext,
            _ar.wallNext,
            icon: AppIconsFill.armchair,
            tone: BoxTone.waiting,
          ),
          const Padding(padding: EdgeInsets.only(top: 14)),
          _Fit(
            upright: upright,
            children: [
              for (final (k, MapEntry(key: office, value: numbers))
                  in next.entries.indexed) ...[
                if (k > 0) const Padding(padding: EdgeInsets.only(top: 21)),
                Row(
                  spacing: 11,
                  children: [
                    if (heads[office] case final head?)
                      ClipOval(
                        child: SizedBox.square(
                          dimension: 38,
                          child: PersonPortrait(
                            name: head.fullName,
                            initials: head.initials,
                            photo: photoProvider(head.photoUrl),
                            radius: 0,
                          ),
                        ),
                      ),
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
                            size: 14,
                            color: Palette.muted,
                            weight: FontWeight.w500,
                            maxLines: 1,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Padding(padding: EdgeInsets.only(top: 10)),
                if (numbers.isEmpty) ...[
                  _Fr(_fr.wallNobodyWaiting, size: 17, color: Palette.muted),
                  _Ar(_ar.wallNobodyWaiting, size: 17, color: Palette.muted),
                ] else
                  Wrap(
                    spacing: 10,
                    runSpacing: Space.s,
                    children: [
                      for (final (i, n) in numbers.indexed)
                        Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 11),
                          constraints: const BoxConstraints(minWidth: 73),
                          // The next one in blue: the number to watch.
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: i == 0 ? Palette.ink : Palette.inner,
                          ),
                          child: Center(
                            widthFactor: 1,
                            child: _Fr(
                              '$n',
                              size: 28,
                              weight: FontWeight.w600,
                              color: i == 0 ? Palette.onInk : Palette.text,
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// The card's rows at their size, or a little smaller when more of them
/// arrive than the TV's card can hold: never cut. An upright screen lets
/// the box grow.
class _Fit extends StatelessWidget {
  const _Fit({required this.children, required this.upright});
  final List<Widget> children;
  final bool upright;

  @override
  Widget build(BuildContext context) {
    final rows = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    if (upright) return rows;
    return Expanded(
      child: LayoutBuilder(
        builder: (context, box) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.topStart,
          child: SizedBox(width: box.maxWidth, child: rows),
        ),
      ),
    );
  }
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

/// The head's portrait under an arch, as a niche of the ministry's hall: an
/// ink line around it, a gold one at its foot.
class _HeadPortrait extends StatelessWidget {
  const _HeadPortrait({required this.person});
  final Person person;

  static BorderRadius _arch(double r) =>
      BorderRadius.vertical(top: Radius.circular(r));

  @override
  Widget build(BuildContext context) {
    final photo = photoProvider(person.photoUrl);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(2.4, 2.4, 2.4, 0),
          decoration: BoxDecoration(
            color: Palette.brand,
            borderRadius: _arch(80),
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(3.2, 3.2, 3.2, 3.2),
            decoration: BoxDecoration(
              color: Palette.card,
              borderRadius: _arch(77),
            ),
            child: ClipRRect(
              borderRadius: _arch(74),
              child: SizedBox(
                width: 128,
                height: 170,
                child: photo != null
                    ? Image(
                        image: photo,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      )
                    : PersonPortrait(
                        name: person.fullName,
                        initials: person.initials,
                        radius: 0,
                      ),
              ),
            ),
          ),
        ),
        Container(width: 139, height: 2.4, color: Palette.accent),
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
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 288),
    padding: const EdgeInsets.symmetric(horizontal: 35, vertical: 25),
    decoration: BoxDecoration(
      color: calling ? null : Palette.card,
      gradient: calling
          ? LinearGradient(
              colors: [
                Palette.hero,
                Color.lerp(Palette.hero, Palette.onHero, .14)!,
              ],
            )
          : null,
      borderRadius: BorderRadius.circular(28),
      border: calling ? null : boxEdge(),
    ),
    child: child,
  );
}
