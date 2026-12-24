import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/boxes.dart';
import '../../core/widgets/modal.dart' show isPhoneWidth;

import '../../app/admin.dart';
import '../../app/protocol.dart';
import '../../app/reception.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/pickers.dart' show pickTime;
import '../../core/widgets/app_shell.dart';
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
    if (_prayerEnd <= _prayerStart) {
      if (!_off.contains(AppModule.protocol)) setState(() => _section = 1);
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
      icon: AppIcons.checkCircle,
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
        AppIcons.signature,
        l.navFolders,
        l.moduleFoldersBody,
      ),
      (
        AppModule.audiences,
        AppIcons.handWaving,
        l.navAudiences,
        l.moduleAudiencesBody,
      ),
      (
        AppModule.instructions,
        AppIcons.clipboardText,
        l.navInstructions,
        l.moduleInstructionsBody,
      ),
      (
        AppModule.meetings,
        AppIcons.usersFour,
        l.navMeetings,
        l.moduleMeetingsBody,
      ),
      (AppModule.brief, AppIcons.sunHorizon, l.navBrief, l.moduleBriefBody),
      (AppModule.organs, AppIcons.buildings, l.organsTitle, l.moduleOrgansBody),
      (
        AppModule.sgOffice,
        AppIcons.userCircleGear,
        l.moduleSgOffice,
        l.moduleSgOfficeBody,
      ),
      (
        AppModule.performance,
        AppIcons.chartBar,
        l.navPerformance,
        l.modulePerformanceBody,
      ),
      (
        AppModule.protocol,
        AppIcons.starAndCrescent,
        l.moduleProtocol,
        l.moduleProtocolBody,
      ),
      (AppModule.wall, AppIcons.television, l.moduleWall, l.moduleWallBody),
      (AppModule.calls, AppIcons.phone, l.navCalls, l.moduleCallsBody),
      (
        AppModule.speeches,
        AppIcons.microphoneStage,
        l.moduleSpeeches,
        l.moduleSpeechesBody,
      ),
      (
        AppModule.spoken,
        AppIcons.microphone,
        l.moduleSpoken,
        l.moduleSpokenBody,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Bleed(
          vertical: Space.xs,
          child: Wrap(
            spacing: Space.s,
            runSpacing: chipLines(context),
            children: [
              for (final (p, label) in [
                (ModulePack.essential, l.packEssential),
                (ModulePack.cabinet, l.packCabinet),
                (ModulePack.full, l.packFull),
              ])
                Choice(
                  label: label,
                  selected: pack == p,
                  onSelected: (_) => _setPack(p),
                ),
              if (pack == null)
                Choice(label: l.packCustom, selected: true, onSelected: (_) {}),
            ],
          ),
        ),
        const Padding(padding: EdgeInsets.only(top: 18)),
        PageHint(l.moduleCore, icon: AppIcons.lockSimple),
        const Padding(padding: EdgeInsets.only(top: 14)),
        DetailBox(
          rows: [
            for (final (m, icon, title, body) in rows)
              Material(
                type: MaterialType.transparency,
                child: SwitchRow(
                  padding: EdgeInsets.fromLTRB(
                    17,
                    12,
                    17,
                    12 +
                        lineDrift(context, [
                          (15, readLine(context)),
                          (13, smallLine(context)),
                        ]) +
                        (isPhoneWidth(context) ? .3 : .22),
                  ),
                  value: !_off.contains(m),
                  onChanged: (v) => _toggle(m, v),
                  secondary: IconBadge(
                    icon,
                    color: _toneOfModule(m).ink,
                    size: 40,
                  ),
                  title: Text(
                    title,
                    style: text.titleMedium?.copyWith(fontSize: 15),
                  ),
                  subtitle: Text(
                    body,
                    style: text.bodySmall?.copyWith(height: smallLine(context)),
                  ),
                ),
              ),
          ],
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
      } else {
        _prayerEnd = v;
      }
    });
  }

  /// Friday prayer hours, then the Hijri shift with today's result.
  Widget _protocol(AppLocalizations l, TextTheme text) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final now = ref.watch(minuteProvider);
    String time(int m) =>
        '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
    final wrong = _prayerEnd <= _prayerStart;
    return FormStack(
      children: [
        FormLabel(l.fridayPrayer, group: true),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(
              child: DateTimeField(
                label: l.prayerFrom,
                value: null,
                words: time(_prayerStart),
                onTap: () => _pickTime(true),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DateTimeField(
                    label: l.prayerTo,
                    value: null,
                    words: time(_prayerEnd),
                    error: wrong,
                    onTap: () => _pickTime(false),
                  ),
                  if (wrong)
                    Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Text(
                        l.errEndAfterStart,
                        style: text.bodyMedium?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Palette.alert,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        FormLabel(l.hijriAdjust, group: true),
        ChipLines(
          children: [
            for (final d in const [-2, -1, 0, 1, 2])
              Bleed(
                // A short word: the finger keeps its 48 over the room beside.
                start: d == 0 && isPhoneWidth(context) ? 3 : 0,
                end: d == 0 && isPhoneWidth(context) ? 3 : 0,
                child: Choice(
                  label: d == 0
                      ? '0'
                      : '\u2066${d > 0 ? '+$d' : '−${-d}'}\u2069',
                  selected: _hijriAdjust == d,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _hijriAdjust = d);
                  },
                ),
              ),
          ],
        ),
        Near(
          child: Text(
            l.hijriAdjustHint(
              hijriLabel(hijriOf(now, adjust: _hijriAdjust), ar: ar),
            ),
            style: text.bodyMedium?.copyWith(
              fontSize: 14,
              color: Palette.muted,
            ),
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
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: text.titleMedium?.copyWith(
                    fontSize: 20,
                    height: isArabic(context) ? 1.45 : 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (hint != null) ...[
                const Padding(padding: EdgeInsets.only(top: 2)),
                Text(
                  hint,
                  style: text.bodyMedium?.copyWith(
                    fontSize: 15,
                    color: Palette.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
        const Padding(padding: EdgeInsets.only(top: 14)),
        ...children,
      ],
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
              icon: AppIcons.squaresFour,
              title: l.settingsModules,
              hint: l.settingsModulesHint,
              children: [_modules(l, text)],
            ),
            if (!_off.contains(AppModule.protocol))
              section(
                index: 1,
                icon: AppIcons.starAndCrescent,
                title: l.settingsProtocol,
                hint: l.settingsProtocolHint,
                children: [_protocol(l, text)],
              ),
            section(
              index: 1,
              icon: AppIcons.bank,
              title: l.settingsMinistry,
              hint: l.settingsMinistryHint,
              children: [
                FormStack(
                  children: [
                    TextField(
                      controller: _fr,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        label: FieldLabel(l.ministryFrLabel),
                        errorText: frMissing ? l.errMinistryName : null,
                      ),
                    ),
                    TextField(
                      controller: _ar,
                      onChanged: (_) => setState(() {}),
                      textDirection: TextDirection.rtl,
                      decoration: InputDecoration(
                        label: FieldLabel(l.ministryArLabel),
                        errorText: arMissing ? l.errMinistryName : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            section(
              index: 2,
              icon: AppIcons.usersFour,
              title: l.settingsMeetings,
              children: [
                FormStack(
                  children: [
                    FormLabel(l.roomsLabel),
                    Near(
                      child: Text(
                        l.roomsHint,
                        style: text.bodyMedium?.copyWith(
                          fontSize: 14,
                          color: Palette.muted,
                        ),
                      ),
                    ),
                    DetailBox(
                      rows: [
                        for (final r in _rooms)
                          Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsetsDirectional.only(
                              start: 15,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  AppIcons.mapPin,
                                  size: 17,
                                  color: Palette.text,
                                ),
                                const Padding(
                                  padding: EdgeInsetsDirectional.only(end: 10),
                                ),
                                Expanded(
                                  child: NameText(r, style: text.bodyLarge),
                                ),
                                if (_rooms.length > 1)
                                  IconButton(
                                    tooltip: MaterialLocalizations.of(context)
                                        .deleteButtonTooltip,
                                    onPressed: () => setState(
                                      () => _rooms = [
                                        for (final x in _rooms)
                                          if (x != r) x,
                                      ],
                                    ),
                                    icon: Icon(
                                      AppIcons.x,
                                      size: 16,
                                      color: Palette.muted,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    Row(
                      spacing: 10,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _room,
                            onSubmitted: (_) => _addRoom(),
                            decoration: InputDecoration(
                              label: FieldLabel(l.roomName),
                            ),
                          ),
                        ),
                        PillButton(
                          label: l.boardAdd,
                          kind: PillKind.outline,
                          height: 50,
                          icon: const Icon(AppIcons.plus, size: 18),
                          onPressed: _addRoom,
                        ),
                      ],
                    ),
                    FormLabel(l.reminderLabel),
                    ChipLines(
                      children: [
                        for (final m in const [5, 10, 15, 30])
                          Choice(
                            label: l.minutesShort(m),
                            selected: _reminder == m,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() => _reminder = m);
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            section(
              index: 3,
              icon: AppIcons.speakerHigh,
              title: l.settingsVoice,
              children: [
                SwitchBox(
                  value: _voice,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    setState(() => _voice = v);
                  },
                  title: l.voiceLabel,
                  subtitle: l.voiceHint,
                ),
              ],
            ),
          ];
          final at = _section.clamp(0, parts.length - 1);
          final n = parts.length - 2;
          final titles = [
            (
              at == 0 ? AppIconsFill.squaresFour : AppIcons.squaresFour,
              l.settingsModules,
            ),
            if (!_off.contains(AppModule.protocol))
              (
                at == 1
                    ? AppIconsFill.starAndCrescent
                    : AppIcons.starAndCrescent,
                l.settingsProtocol,
              ),
            (
              at == n - 1 ? AppIconsFill.bank : AppIcons.bank,
              l.settingsMinistry,
            ),
            (
              at == n ? AppIconsFill.usersFour : AppIcons.usersFour,
              l.settingsMeetings,
            ),
            (
              at == n + 1 ? AppIconsFill.speakerHigh : AppIcons.speakerHigh,
              l.settingsVoice,
            ),
          ];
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
                      child: Container(
                        // From the edge of the column below.
                        alignment: AlignmentDirectional.centerStart,
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: Bleed(
                          vertical: Space.xs,
                          child: FadingRow(
                            edge: isPhoneWidth(context) ? Space.m : null,
                            children: [
                              for (final (i, (icon, title)) in titles.indexed)
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: Space.s,
                                  ),
                                  child: Choice(
                                    label: title,
                                    selected: i == at,
                                    onSelected: (_) {
                                      HapticFeedback.selectionClick();
                                      setState(() => _section = i);
                                    },
                                    icon: icon,
                                    section: true,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: isPhoneWidth(context) ? 22 : 22.1),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: // The sections stay on top, so the page title does not
                            // fold over them.
                            UnderBar(
                              key: ValueKey(at),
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
                  border: boxEdge(),
                  boxShadow: Elevation.lifted,
                ),
                child: Row(
                  children: [
                    if (!phone) ...[
                      Icon(AppIcons.info, size: 20, color: Palette.muted),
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
                          AppIcons.arrowCounterClockwise,
                          color: Palette.muted,
                        ),
                      ),
                    PillButton(
                      label: l.save,
                      height: 44,
                      icon: phone
                          ? null
                          : const Icon(AppIcons.checkCircle, size: 20),
                      busy: busy,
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

BoxTone _toneOfModule(AppModule m) => switch (m) {
  AppModule.protocol => BoxTone.agenda,
  AppModule.wall => BoxTone.progress,
  AppModule.calls => BoxTone.done,
  AppModule.speeches => BoxTone.instructions,
  _ => BoxTone.people,
};
