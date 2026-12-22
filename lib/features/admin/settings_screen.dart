import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/boxes.dart';

import 'package:go_router/go_router.dart';

import '../../app/admin.dart';
import '../../app/protocol.dart';
import '../../app/reception.dart';
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/pickers.dart' show pickTime;
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../core/refusal.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../meetings/meetings_screen.dart' show defaultRooms;
import '../reception/reception_ui.dart';

/// Super-admin: what holds for the whole installation. Ministry name,
/// meeting places, reminder lead time, spoken announcements. One save.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  AppSettings? _base;
  final _fr = TextEditingController();
  final _ar = TextEditingController();
  final _room = TextEditingController();
  List<String> _rooms = const [];
  int _reminder = 10;
  bool _voice = true;
  Set<AppModule> _off = const {};
  int _prayerStart = 13 * 60 + 30;
  int _prayerEnd = 15 * 60;
  int _hijriAdjust = 0;
  bool _tried = false;
  bool _busy = false;

  /// The section shown (Modules, Protocole, Ministère, Réunions, Voix).
  int _section = 0;

  void _load(AppSettings s, bool ar) {
    _base = s;
    _fr.text = s.ministryFr;
    _ar.text = s.ministryAr;
    _rooms = s.rooms.isNotEmpty ? [...s.rooms] : defaultRooms(ar);
    _reminder = s.reminderMinutes;
    _voice = s.voice;
    _off = {...s.modulesOff};
    _prayerStart = s.prayerStart;
    _prayerEnd = s.prayerEnd;
    _hijriAdjust = s.hijriAdjust;
  }

  /// This page's fields over [base]: what other pages keep there (the
  /// protocol calendar) is never overwritten.
  AppSettings _apply(AppSettings base) => base.copyWith(
    ministryFr: _fr.text.trim(),
    ministryAr: _ar.text.trim(),
    rooms: _rooms,
    reminderMinutes: _reminder,
    voice: _voice,
    modulesOff: _off,
    prayerStart: _prayerStart,
    prayerEnd: _prayerEnd,
    hijriAdjust: _hijriAdjust,
  );

  AppSettings get _draft => _apply(_base ?? const AppSettings());

  bool get _dirty {
    final b = _base;
    if (b == null) return false;
    final d = _draft;
    return d.ministryFr != b.ministryFr ||
        d.ministryAr != b.ministryAr ||
        d.reminderMinutes != b.reminderMinutes ||
        d.voice != b.voice ||
        d.prayerStart != b.prayerStart ||
        d.prayerEnd != b.prayerEnd ||
        d.hijriAdjust != b.hijriAdjust ||
        d.modulesOff.length != b.modulesOff.length ||
        !d.modulesOff.containsAll(b.modulesOff) ||
        _rooms.join('|') !=
            (b.rooms.isNotEmpty ? b.rooms.join('|') : _defaults);
  }

  String get _defaults =>
      defaultRooms(Localizations.localeOf(context).languageCode == 'ar')
          .join('|');

  @override
  void dispose() {
    _fr.dispose();
    _ar.dispose();
    _room.dispose();
    super.dispose();
  }

  void _addRoom() {
    final r = _room.text.trim();
    if (r.isEmpty || _rooms.contains(r)) return;
    HapticFeedback.selectionClick();
    setState(() {
      _rooms = [..._rooms, r];
      _room.clear();
    });
  }

  Future<void> _save() async {
    setState(() => _tried = true);
    if (_fr.text.trim().isEmpty || _ar.text.trim().isEmpty) {
      // Show the section with the missing name.
      setState(() => _section = _off.contains(AppModule.protocol) ? 1 : 2);
      return;
    }
    setState(() => _busy = true);
    final s = _apply(ref.read(settingsProvider));
    await ref.read(settingsServiceProvider).save(s).whenRefused(() {
      if (mounted) setState(() => _busy = false);
    });
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _busy = false;
      _base = s;
    });
    toast(
      context,
      AppLocalizations.of(context).settingsSaved,
      icon: PhosphorIconsBold.checkCircle,
    );
  }

  Set<AppModule> get _on => {
    for (final m in AppModule.values)
      if (!_off.contains(m)) m,
  };

  void _setPack(ModulePack p) => _setModules({
    for (final m in AppModule.values)
      if (!p.on.contains(m)) m,
  });

  void _toggle(AppModule m, bool on) =>
      _setModules(on ? ({..._off}..remove(m)) : {..._off, m});

  /// Module switches wait for « Enregistrer », like every other setting:
  /// nothing reaches the devices by a mistaken tap. Once saved, every
  /// device follows at once.
  void _setModules(Set<AppModule> off) {
    HapticFeedback.selectionClick();
    setState(() => _off = off);
  }

  /// Packs in one tap, then one switch per module; the core is named so
  /// nobody wonders where the agenda went.
  Widget _modules(AppLocalizations l, TextTheme text) {
    final pack = ModulePack.of(_on);
    final rows = <(AppModule, IconData, String, String)>[
      (
        AppModule.folders,
        PhosphorIconsBold.signature,
        l.navFolders,
        l.moduleFoldersBody,
      ),
      (
        AppModule.audiences,
        PhosphorIconsBold.handWaving,
        l.navAudiences,
        l.moduleAudiencesBody,
      ),
      (
        AppModule.instructions,
        PhosphorIconsBold.clipboardText,
        l.navInstructions,
        l.moduleInstructionsBody,
      ),
      (
        AppModule.speeches,
        PhosphorIconsBold.microphoneStage,
        l.moduleSpeeches,
        l.moduleSpeechesBody,
      ),
      (
        AppModule.meetings,
        PhosphorIconsBold.usersFour,
        l.navMeetings,
        l.moduleMeetingsBody,
      ),
      (
        AppModule.brief,
        PhosphorIconsBold.sunHorizon,
        l.navBrief,
        l.moduleBriefBody,
      ),
      (
        AppModule.organs,
        PhosphorIconsBold.buildings,
        l.organsTitle,
        l.moduleOrgansBody,
      ),
      (
        AppModule.sgOffice,
        PhosphorIconsBold.userCircleGear,
        l.moduleSgOffice,
        l.moduleSgOfficeBody,
      ),
      (
        AppModule.performance,
        PhosphorIconsBold.chartBar,
        l.navPerformance,
        l.modulePerformanceBody,
      ),
      (
        AppModule.protocol,
        PhosphorIconsBold.starAndCrescent,
        l.moduleProtocol,
        l.moduleProtocolBody,
      ),
      (
        AppModule.wall,
        PhosphorIconsBold.television,
        l.moduleWall,
        l.moduleWallBody,
      ),
      (AppModule.calls, PhosphorIconsBold.phone, l.navCalls, l.moduleCallsBody),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: Space.s,
          runSpacing: 0,
          children: [
            for (final (p, label) in [
              (ModulePack.essential, l.packEssential),
              (ModulePack.cabinet, l.packCabinet),
              (ModulePack.full, l.packFull),
            ])
              ChoiceChip(
                label: Text(label),
                selected: pack == p,
                showCheckmark: false,
                onSelected: (_) => _setPack(p),
              ),
            if (pack == null)
              ChoiceChip(
                label: Text(l.packCustom),
                selected: true,
                showCheckmark: false,
                onSelected: (_) {},
              ),
          ],
        ),
        const SizedBox(height: Space.m),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(PhosphorIconsBold.lockSimple, size: 16, color: Palette.muted),
            const SizedBox(width: Space.s),
            Expanded(
              child: Text(
                l.moduleCore,
                style: text.bodySmall?.copyWith(color: Palette.muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.s),
        for (final (m, icon, title, body) in rows)
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: !_off.contains(m),
              onChanged: (v) => _toggle(m, v),
              secondary: Icon(icon, color: Palette.gold),
              title: Text(title, style: text.titleMedium),
              subtitle: Text(body, style: text.bodySmall),
            ),
          ),
      ],
    );
  }

  Future<void> _pickTime(bool start) async {
    final m = start ? _prayerStart : _prayerEnd;
    final t = await pickTime(
      context,
      initial: TimeOfDay(hour: m ~/ 60, minute: m % 60),
      title: start
          ? AppLocalizations.of(context).prayerFrom
          : AppLocalizations.of(context).prayerTo,
    );
    if (t == null) return;
    final v = t.hour * 60 + t.minute;
    setState(() {
      if (start) {
        _prayerStart = v;
        if (_prayerEnd <= v) _prayerEnd = v + 60;
      } else if (v > _prayerStart) {
        _prayerEnd = v;
      }
    });
  }

  /// Friday prayer hours, Hijri shift (with today's result) and the way to
  /// the protocol calendar.
  Widget _protocol(AppLocalizations l, TextTheme text) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final now = ref.watch(minuteProvider);
    String time(int m) =>
        '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
    Widget timeField(String label, int m, bool start) => Expanded(
      child: InkWell(
        onTap: () => _pickTime(start),
        borderRadius: BorderRadius.circular(Radii.field),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: const Icon(PhosphorIconsBold.clock, size: 20),
          ),
          child: Text(time(m)),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(PhosphorIconsBold.mosque, color: Palette.gold),
            const SizedBox(width: Space.s),
            Expanded(child: Text(l.fridayPrayer, style: text.titleMedium)),
          ],
        ),
        const SizedBox(height: Space.sm),
        Row(
          children: [
            timeField(l.prayerFrom, _prayerStart, true),
            const SizedBox(width: Space.s),
            timeField(l.prayerTo, _prayerEnd, false),
          ],
        ),
        const SizedBox(height: Space.l),
        Row(
          children: [
            Icon(PhosphorIconsBold.moonStars, color: Palette.gold),
            const SizedBox(width: Space.s),
            Expanded(child: Text(l.hijriAdjust, style: text.titleMedium)),
          ],
        ),
        const SizedBox(height: Space.xs),
        Text(
          l.hijriAdjustHint(
            hijriLabel(hijriOf(now, adjust: _hijriAdjust), ar: ar),
          ),
          style: text.bodySmall,
        ),
        const SizedBox(height: Space.sm),
        Wrap(
          spacing: Space.s,
          runSpacing: 0,
          children: [
            for (final d in const [-2, -1, 0, 1, 2])
              ChoiceChip(
                label: Text(
                  d == 0 ? '0' : (d > 0 ? '+$d' : '−${-d}'),
                  textDirection: TextDirection.ltr,
                ),
                selected: _hijriAdjust == d,
                showCheckmark: false,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() => _hijriAdjust = d);
                },
              ),
          ],
        ),
        const SizedBox(height: Space.l),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: PillButton(
            label: l.protocolCalendar,
            kind: PillKind.outline,
            icon: const Icon(PhosphorIconsBold.calendarStar, size: 18),
            onPressed: () => context.go('/admin/protocol'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final current = ref.watch(settingsProvider);
    if (_base == null) {
      _load(current, Localizations.localeOf(context).languageCode == 'ar');
    }
    final dirty = _dirty;

    Widget section({
      required IconData icon,
      required String title,
      String? hint,
      required List<Widget> children,
      int index = 0,
    }) => Reveal(
      index: index,
      child: GlassCard(
        padding: const EdgeInsets.all(Space.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconBadge(icon, size: 40),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.titleLarge),
                      if (hint != null) Text(hint, style: text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.l),
            ...children,
          ],
        ),
      ),
    );

    final frMissing = _tried && _fr.text.trim().isEmpty;
    final arMissing = _tried && _ar.text.trim().isEmpty;

    return AppShell(
      location: '/admin/settings',
      title: l.navSettings,
      subtitle: l.settingsSubtitle,
      child: Builder(
        builder: (context) {
          final parts = <Widget>[
            section(
              icon: PhosphorIconsBold.squaresFour,
              title: l.settingsModules,
              hint: l.settingsModulesHint,
              children: [_modules(l, text)],
            ),
            if (!_off.contains(AppModule.protocol))
              section(
                index: 1,
                icon: PhosphorIconsBold.starAndCrescent,
                title: l.settingsProtocol,
                hint: l.settingsProtocolHint,
                children: [_protocol(l, text)],
              ),
            section(
              index: 1,
              icon: PhosphorIconsBold.bank,
              title: l.settingsMinistry,
              hint: l.settingsMinistryHint,
              children: [
                FieldGroup(
                  children: [
                    TextField(
                      controller: _fr,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: l.ministryFrLabel,
                        errorText: frMissing ? l.errMinistryName : null,
                      ),
                    ),
                    TextField(
                      controller: _ar,
                      onChanged: (_) => setState(() {}),
                      textDirection: TextDirection.rtl,
                      decoration: InputDecoration(
                        labelText: l.ministryArLabel,
                        errorText: arMissing ? l.errMinistryName : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            section(
              index: 2,
              icon: PhosphorIconsBold.usersFour,
              title: l.settingsMeetings,
              children: [
                Text(l.roomsLabel, style: text.labelMedium),
                Text(l.roomsHint, style: text.bodySmall),
                const SizedBox(height: Space.sm),
                Wrap(
                  spacing: Space.s,
                  runSpacing: 0,
                  children: [
                    for (final r in _rooms)
                      InputChip(
                        avatar: const Icon(PhosphorIconsBold.mapPin, size: 16),
                        label: Text(r),
                        deleteIcon: const Icon(PhosphorIconsBold.x, size: 14),
                        onDeleted: () => setState(
                          () => _rooms = [
                            for (final x in _rooms)
                              if (x != r) x,
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Space.sm),
                TextField(
                  controller: _room,
                  onSubmitted: (_) => _addRoom(),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: l.roomName,
                    prefixIcon: const Icon(PhosphorIconsBold.mapPin, size: 20),
                    suffixIcon: IconButton(
                      tooltip: l.addRoom,
                      onPressed: _room.text.trim().isEmpty ? null : _addRoom,
                      icon: Icon(
                        PhosphorIconsBold.plusCircle,
                        color: Palette.gold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: Space.l),
                Text(l.reminderLabel, style: text.labelMedium),
                const SizedBox(height: Space.s),
                Wrap(
                  spacing: Space.s,
                  runSpacing: 0,
                  children: [
                    for (final m in const [5, 10, 15, 30])
                      ChoiceChip(
                        label: Text(l.minutesShort(m)),
                        selected: _reminder == m,
                        showCheckmark: false,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _reminder = m);
                        },
                      ),
                  ],
                ),
              ],
            ),
            section(
              index: 3,
              icon: PhosphorIconsBold.speakerHigh,
              title: l.settingsVoice,
              children: [
                Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _voice,
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      setState(() => _voice = v);
                    },
                    title: Text(l.voiceLabel, style: text.titleMedium),
                    subtitle: Text(l.voiceHint, style: text.bodySmall),
                  ),
                ),
              ],
            ),
          ];
          final titles = [
            (PhosphorIconsBold.squaresFour, l.settingsModules),
            if (!_off.contains(AppModule.protocol))
              (PhosphorIconsBold.starAndCrescent, l.settingsProtocol),
            (PhosphorIconsBold.bank, l.settingsMinistry),
            (PhosphorIconsBold.usersFour, l.settingsMeetings),
            (PhosphorIconsBold.speakerHigh, l.settingsVoice),
          ];
          final at = _section.clamp(0, parts.length - 1);
          // One short section at a time, picked from a row of chips that
          // stays on top: no long scroll through every setting. Changes
          // raise a save bar at the bottom, as in native settings.
          return Stack(
            children: [
              Positioned.fill(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: FadingRow(
                          children: [
                            for (final (i, (icon, title)) in titles.indexed)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: Space.s,
                                ),
                                child: ChoiceChip(
                                  avatar: Icon(
                                    icon,
                                    size: 16,
                                    color: i == at
                                        ? Palette.night
                                        : Palette.gold,
                                  ),
                                  label: Text(title),
                                  selected: i == at,
                                  showCheckmark: false,
                                  onSelected: (_) {
                                    HapticFeedback.selectionClick();
                                    setState(() => _section = i);
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.m),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: // The sections stay on top, so the page title does not
                            // fold over them.
                            NotificationListener<ScrollNotification>(
                              key: ValueKey(at),
                              onNotification: (_) => true,
                              child: PageListView(
                                padding: EdgeInsets.only(
                                  bottom: pageEndPadding(context),
                                ),
                                children: [
                                  Center(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 760,
                                      ),
                                      child: parts[at],
                                    ),
                                  ),
                                  // Room for the save bar over the last field.
                                  if (dirty)
                                    const SizedBox(
                                      height: Space.xxl + Space.xl,
                                    ),
                                ],
                              ),
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              PositionedDirectional(
                start: 0,
                end: 0,
                bottom: pageEndPadding(context) - Space.l,
                child: _SaveBar(
                  visible: dirty,
                  busy: _busy,
                  onSave: _save,
                  onDiscard: () => setState(() {
                    _tried = false;
                    _load(
                      ref.read(settingsProvider),
                      Localizations.localeOf(context).languageCode == 'ar',
                    );
                  }),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Unsaved changes: slides up from the bottom with « Annuler » and
/// « Enregistrer », and goes away once saved or undone.
class _SaveBar extends StatelessWidget {
  const _SaveBar({
    required this.visible,
    required this.busy,
    required this.onSave,
    required this.onDiscard,
  });
  final bool visible;
  final bool busy;
  final VoidCallback onSave;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final phone = MediaQuery.sizeOf(context).width < 600;
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 1.4),
        duration: Duration(milliseconds: visible ? 280 : 180),
        curve: visible ? Curves.easeOutBack : Curves.easeInCubic,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: Duration(milliseconds: visible ? 200 : 140),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Container(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  Space.card,
                  Space.sm,
                  Space.sm,
                  Space.sm,
                ),
                decoration: BoxDecoration(
                  color: Palette.surfaceHigh,
                  borderRadius: BorderRadius.circular(Radii.chip),
                  border: Border.all(color: Palette.border),
                  boxShadow: Elevation.lifted,
                ),
                child: Row(
                  children: [
                    if (!phone) ...[
                      Icon(
                        PhosphorIconsBold.info,
                        size: 20,
                        color: Palette.gold,
                      ),
                      const SizedBox(width: Space.s),
                    ],
                    Expanded(
                      child: Text(
                        l.settingsUnsavedShort,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Palette.text,
                        ),
                      ),
                    ),
                    if (!phone) ...[
                      PillButton(
                        label: l.cancel,
                        kind: PillKind.ghost,
                        height: 44,
                        onPressed: busy ? null : onDiscard,
                      ),
                      const SizedBox(width: Space.s),
                    ] else
                      IconButton(
                        tooltip: l.cancel,
                        onPressed: busy ? null : onDiscard,
                        icon: Icon(
                          PhosphorIconsBold.arrowCounterClockwise,
                          color: Palette.muted,
                        ),
                      ),
                    PillButton(
                      label: l.save,
                      height: 44,
                      icon: phone
                          ? null
                          : const Icon(PhosphorIconsBold.checkCircle, size: 20),
                      onPressed: busy ? null : onSave,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
