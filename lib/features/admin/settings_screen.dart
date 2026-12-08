import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart';
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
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
  int _reminder = 15;
  bool _voice = true;
  Set<AppModule> _off = const {};
  bool _tried = false;
  bool _busy = false;

  void _load(AppSettings s, bool ar) {
    _base = s;
    _fr.text = s.ministryFr;
    _ar.text = s.ministryAr;
    _rooms = s.rooms.isNotEmpty ? [...s.rooms] : defaultRooms(ar);
    _reminder = s.reminderMinutes;
    _voice = s.voice;
    _off = {...s.modulesOff};
  }

  AppSettings get _draft => AppSettings(
    ministryFr: _fr.text.trim(),
    ministryAr: _ar.text.trim(),
    rooms: _rooms,
    reminderMinutes: _reminder,
    voice: _voice,
    modulesOff: _off,
  );

  bool get _dirty {
    final b = _base;
    if (b == null) return false;
    final d = _draft;
    return d.ministryFr != b.ministryFr ||
        d.ministryAr != b.ministryAr ||
        d.reminderMinutes != b.reminderMinutes ||
        d.voice != b.voice ||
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
    if (_fr.text.trim().isEmpty || _ar.text.trim().isEmpty) return;
    setState(() => _busy = true);
    final s = _draft;
    await ref.read(settingsServiceProvider).save(s);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _busy = false;
      _base = s;
    });
    toast(
      context,
      AppLocalizations.of(context).settingsSaved,
      icon: PhosphorIconsLight.checkCircle,
    );
  }

  Set<AppModule> get _on => {
    for (final m in AppModule.values)
      if (!_off.contains(m)) m,
  };

  void _setPack(ModulePack p) {
    HapticFeedback.selectionClick();
    setState(
      () => _off = {
        for (final m in AppModule.values)
          if (!p.on.contains(m)) m,
      },
    );
  }

  void _toggle(AppModule m, bool on) {
    HapticFeedback.selectionClick();
    setState(() => _off = on ? ({..._off}..remove(m)) : {..._off, m});
  }

  /// Packs in one tap, then one switch per module; the core is named so
  /// nobody wonders where the agenda went.
  Widget _modules(AppLocalizations l, TextTheme text) {
    final pack = ModulePack.of(_on);
    final rows = <(AppModule, IconData, String, String)>[
      (
        AppModule.folders,
        PhosphorIconsLight.signature,
        l.navFolders,
        l.moduleFoldersBody,
      ),
      (
        AppModule.audiences,
        PhosphorIconsLight.handWaving,
        l.navAudiences,
        l.moduleAudiencesBody,
      ),
      (
        AppModule.instructions,
        PhosphorIconsLight.clipboardText,
        l.navInstructions,
        l.moduleInstructionsBody,
      ),
      (
        AppModule.meetings,
        PhosphorIconsLight.usersFour,
        l.navMeetings,
        l.moduleMeetingsBody,
      ),
      (
        AppModule.brief,
        PhosphorIconsLight.sunHorizon,
        l.navBrief,
        l.moduleBriefBody,
      ),
      (
        AppModule.organs,
        PhosphorIconsLight.buildings,
        l.organsTitle,
        l.moduleOrgansBody,
      ),
      (
        AppModule.sgOffice,
        PhosphorIconsLight.userCircleGear,
        l.moduleSgOffice,
        l.moduleSgOfficeBody,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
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
            const Icon(
              PhosphorIconsLight.lockSimple,
              size: 16,
              color: Palette.muted,
            ),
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
      actions: [
        AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: dirty ? 1 : .45,
          child: PillButton(
            label: l.save,
            icon: const Icon(PhosphorIconsLight.checkCircle, size: 20),
            onPressed: dirty && !_busy ? _save : null,
          ),
        ),
      ],
      child: ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + Space.xl,
        ),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  section(
                    icon: PhosphorIconsLight.squaresFour,
                    title: l.settingsModules,
                    hint: l.settingsModulesHint,
                    children: [_modules(l, text)],
                  ),
                  const SizedBox(height: Space.l),
                  section(
                    index: 1,
                    icon: PhosphorIconsLight.bank,
                    title: l.settingsMinistry,
                    hint: l.settingsMinistryHint,
                    children: [
                      TextField(
                        controller: _fr,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: l.ministryFrLabel,
                          errorText: frMissing ? l.errMinistryName : null,
                        ),
                      ),
                      const SizedBox(height: Space.m),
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
                  const SizedBox(height: Space.l),
                  section(
                    index: 2,
                    icon: PhosphorIconsLight.usersFour,
                    title: l.settingsMeetings,
                    children: [
                      Text(l.roomsLabel, style: text.labelSmall),
                      Text(l.roomsHint, style: text.bodySmall),
                      const SizedBox(height: Space.sm),
                      Wrap(
                        spacing: Space.s,
                        runSpacing: Space.s,
                        children: [
                          for (final r in _rooms)
                            InputChip(
                              avatar: const Icon(
                                PhosphorIconsLight.mapPin,
                                size: 16,
                              ),
                              label: Text(r),
                              deleteIcon: const Icon(
                                PhosphorIconsLight.x,
                                size: 14,
                              ),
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
                          prefixIcon: const Icon(
                            PhosphorIconsLight.mapPin,
                            size: 20,
                          ),
                          suffixIcon: IconButton(
                            tooltip: l.addRoom,
                            onPressed: _room.text.trim().isEmpty
                                ? null
                                : _addRoom,
                            icon: const Icon(
                              PhosphorIconsLight.plusCircle,
                              color: Palette.gold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.l),
                      Text(l.reminderLabel, style: text.labelSmall),
                      const SizedBox(height: Space.s),
                      Wrap(
                        spacing: Space.s,
                        runSpacing: Space.s,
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
                  const SizedBox(height: Space.l),
                  section(
                    index: 3,
                    icon: PhosphorIconsLight.speakerHigh,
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
