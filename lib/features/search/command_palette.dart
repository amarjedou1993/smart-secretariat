import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/speeches.dart' show entrustedPagesProvider;
import '../../app/folders.dart';
import '../../app/meetings.dart';
import '../../app/providers.dart';
import '../../app/staff.dart';
import '../../core/photo.dart';
import '../../core/theme/app_icons.dart';
import '../../core/office_text.dart' show instructionName;
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../app/admin.dart' show modulesOffProvider;
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../directory/directory_screen.dart' show showPersonDetails;
import '../folders/folders_screen.dart' show showFolderSheet;
import '../meetings/meetings_screen.dart' show showMeetingSheet;
import '../reception/reception_ui.dart' show EmptyState, dayAndTime;
import '../staff/instructions_screen.dart' show showInstructionSheet;
import '../staff/staff_ui.dart' show showAudienceSheet;

/// Ctrl+K (⌘K on a Mac) anywhere in the signed-in app opens the search.
class CommandPaletteHost extends StatefulWidget {
  const CommandPaletteHost({super.key, required this.child});
  final Widget child;

  @override
  State<CommandPaletteHost> createState() => _CommandPaletteHostState();
}

class _CommandPaletteHostState extends State<CommandPaletteHost> {
  bool _open = false;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent e) {
    if (e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.keyK) {
      return false;
    }
    final k = HardwareKeyboard.instance;
    if (!k.isControlPressed && !k.isMetaPressed) return false;
    if (_open || !mounted) return true;
    _show();
    return true;
  }

  Future<void> _show() async {
    _open = true;
    await showCommandPalette(context);
    _open = false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// [text]: already typed, or spoken.
Future<void> showCommandPalette(BuildContext context, {String text = ''}) =>
    showAppDialog<void>(
      context: context,
      builder: (_) => _Palette(text: text),
    );

/// The search field at the top of the sidebar: says the shortcut.
class SearchLauncher extends StatelessWidget {
  const SearchLauncher({super.key, this.menu = false});

  /// On the phone's menu: no keyboard shortcut.
  final bool menu;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mac = Theme.of(context).platform == TargetPlatform.macOS;
    return Pressable(
      radius: 24,
      semanticLabel: l.searchButton,
      onTap: () {
        if (!menu) {
          showCommandPalette(context);
          return;
        }
        // The menu leaves first, so that a result opens in full view.
        final root = Navigator.of(context, rootNavigator: true);
        Navigator.of(context).pop();
        showCommandPalette(root.context);
      },
      child: ExcludeSemantics(
        child: Container(
          // On the side menu, drawn 44 high in the finger's 48.
          height: 44,
          margin: const EdgeInsets.symmetric(vertical: 2),
          padding: const EdgeInsetsDirectional.fromSTEB(14, 0, 14, 0),
          decoration: BoxDecoration(
            color: Palette.card,
            border: Border.all(color: Palette.edge),
            borderRadius: BorderRadius.circular(Radii.chip),
          ),
          child: Row(
            children: [
              Icon(AppIcons.magnifyingGlass, size: 18, color: Palette.muted),
              const Padding(padding: EdgeInsetsDirectional.only(end: 10)),
              Expanded(
                child: Text(
                  l.searchButton,
                  style: TextStyle(fontSize: 14, color: Palette.muted),
                ),
              ),
              if (!menu) _Key(mac ? '⌘ K' : 'Ctrl K'),
            ],
          ),
        ),
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: Palette.surfaceHigh,
      borderRadius: BorderRadius.circular(7),
    ),
    child: Text(
      label,
      textDirection: TextDirection.ltr,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: Palette.muted,
      ),
    ),
  );
}

/// One result: what it is, and what opening it does.
class _Hit {
  _Hit({
    required this.group,
    required this.title,
    required this.open,
    this.subtitle,
    this.icon,
    required this.tone,
    this.photo,
    this.initials,
    this.terms = '',
  });
  final String group;
  final String title;
  final String? subtitle;
  final IconData? icon;
  final BoxTone tone;
  final String? photo;
  final String? initials;

  /// Extra words it answers to (title and subtitle always count).
  final String terms;
  final void Function(BuildContext context) open;
}

/// Lower case, without the accents a person may not type.
String _fold(String s) {
  const from = 'àâäáãçéèêëíìîïñóòôöõúùûüÿœ';
  const to = 'aaaaaceeeeiiiinooooouuuuyo';
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = from.indexOf(ch);
    b.write(i < 0 ? ch : to[i]);
  }
  return b.toString();
}

class _Palette extends ConsumerStatefulWidget {
  const _Palette({this.text = ''});
  final String text;

  @override
  ConsumerState<_Palette> createState() => _PaletteState();
}

class _PaletteState extends ConsumerState<_Palette> {
  late final _query = TextEditingController(text: widget.text);
  final _scroll = ScrollController();
  int _cursor = 0;

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  List<_Hit> _all(AppLocalizations l, bool ar) {
    final role = ref.watch(currentUserProvider).value?.role;
    final now = ref.watch(clockProvider)();
    final dests = navFor(
      l,
      role,
      off: ref.watch(modulesOffProvider),
      entrusted: ref.watch(entrustedPagesProvider),
    );
    final people = (role?.seesDirectory ?? false)
        ? ref.watch(staffPeopleProvider).value ?? const <Person>[]
        : const <Person>[];
    final dirs = {
      for (final d
          in ref.watch(folderDirectoratesProvider).value ??
              const <Directorate>[])
        d.id: d,
    };
    final folders = ref.watch(foldersProvider).value ?? const <SignFolder>[];
    final meetings = ref.watch(visibleMeetingsProvider);
    final instructions =
        ref.watch(instructionsProvider).value ?? const <Instruction>[];
    final audiences =
        ref.watch(audiencesProvider).value ?? const <AudienceRequest>[];

    void go(BuildContext c, String path, [void Function(BuildContext)? then]) {
      final router = GoRouter.of(c);
      final root = Navigator.of(c, rootNavigator: true);
      final host = root.context;
      root.pop();
      router.go(path);
      if (then != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (host.mounted) then(host);
        });
      }
    }

    return [
      for (final d in dests)
        _Hit(
          group: l.searchGroupPages,
          title: d.label,
          icon: d.selectedIcon,
          tone: toneOfPage(d.path),
          open: (c) => go(c, d.path),
        ),
      for (final f in folders)
        if (f.status != FolderStatus.handedBack)
          _Hit(
            group: l.searchGroupFolders,
            title: f.subject,
            subtitle: f.fromName(ar),
            icon: AppIconsFill.signature,
            tone: toneOfPage('/folders'),
            terms: '${f.fromNameFr} ${f.fromNameAr}',
            open: (c) => go(c, '/folders', (h) => showFolderSheet(h, f)),
          ),
      for (final r in audiences)
        if (r.status == AudienceStatus.pending)
          _Hit(
            group: l.searchGroupAudiences,
            title: r.subject,
            subtitle: r.fromName,
            icon: AppIconsFill.handWaving,
            tone: toneOfPage('/audiences'),
            open: (c) => go(
              c,
              '/audiences',
              (h) => showAudienceSheet(h, r, decider: true),
            ),
          ),
      for (final m in meetings)
        if (!m.cancelled &&
            !m.start.isBefore(now.subtract(const Duration(days: 7))))
          _Hit(
            group: l.searchGroupMeetings,
            title: m.title,
            subtitle: dayAndTime(context, m.start),
            icon: AppIconsFill.usersFour,
            tone: toneOfPage('/meetings'),
            open: (c) => go(c, '/meetings', (h) => showMeetingSheet(h, m)),
          ),
      for (final i in instructions)
        if (i.isOpen || i.status == InstructionStatus.done)
          _Hit(
            group: l.searchGroupInstructions,
            title: instructionName(l, i),
            subtitle: i.toName,
            icon: AppIconsFill.clipboardText,
            tone: toneOfPage('/instructions'),
            open: (c) => go(
              c,
              '/instructions',
              (h) => showInstructionSheet(h, i, decider: true),
            ),
          ),
      for (final p in people)
        if (p.active && p.role != Role.minister)
          _Hit(
            group: l.searchGroupPeople,
            title: p.fullName,
            subtitle: ar ? p.titleAr : p.titleFr,
            icon: AppIconsFill.usersThree,
            tone: toneOfPage('/directory'),
            photo: p.photoUrl,
            initials: p.initials,
            terms:
                '${p.titleFr} ${p.titleAr} ${dirs[p.directorateId]?.nameFr ?? ''} '
                '${dirs[p.directorateId]?.nameAr ?? ''} ${p.extension ?? ''}',
            open: (c) {
              final root = Navigator.of(c, rootNavigator: true);
              final host = root.context;
              root.pop();
              showPersonDetails(host, p, dirs[p.directorateId]);
            },
          ),
    ];
  }

  List<_Hit> _filter(List<_Hit> all, AppLocalizations l) {
    final q = _fold(_query.text.trim());
    if (q.isEmpty) {
      return [
        for (final h in all)
          if (h.group == l.searchGroupPages) h,
      ];
    }
    final words = q.split(RegExp(r'\s+'));
    final hits = [
      for (final h in all)
        if (words.every(
          (w) => _fold('${h.title} ${h.subtitle ?? ''} ${h.terms}').contains(w),
        ))
          h,
    ];
    // Titles that start with the query first, group order kept.
    hits.sort((a, b) {
      final sa = _fold(a.title).startsWith(q) ? 0 : 1;
      final sb = _fold(b.title).startsWith(q) ? 0 : 1;
      return sa - sb;
    });
    final order = <String>[];
    for (final h in hits) {
      if (!order.contains(h.group)) order.add(h.group);
    }
    return [
      for (final g in order)
        for (final h in hits.take(40))
          if (h.group == g) h,
    ];
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e, List<_Hit> hits) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (e.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() => _cursor = (_cursor + 1).clamp(0, hits.length - 1));
      _reveal();
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() => _cursor = (_cursor - 1).clamp(0, hits.length - 1));
      _reveal();
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.enter && hits.isNotEmpty) {
      hits[_cursor.clamp(0, hits.length - 1)].open(context);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _reveal() {
    final ctx = _rowKeys[_cursor]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 120),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 120),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    }
  }

  final _rowKeys = <int, GlobalKey>{};

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ar = isArabic(context);
    final hits = _filter(_all(l, ar), l);
    if (_cursor >= hits.length) _cursor = hits.isEmpty ? 0 : hits.length - 1;
    final phone = isPhoneWidth(context);
    // One white box for each kind of thing found, its name above.
    final groups = <String, List<int>>{};
    for (final (i, h) in hits.indexed) {
      groups.putIfAbsent(h.group, () => []).add(i);
    }
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            Space.m,
            phone ? 14 : Space.sm,
            phone ? 14 : Space.sm,
            phone ? 7 : Space.s,
          ),
          child: Row(
            children: [
              Expanded(
                child: Focus(
                  onKeyEvent: (n, e) => _onKey(n, e, hits),
                  child: SearchField(
                    controller: _query,
                    hint: l.searchHint,
                    tall: true,
                    trim: .5,
                    autofocus: true,
                    width: double.infinity,
                    onChanged: (_) => setState(() => _cursor = 0),
                  ),
                ),
              ),
              const Padding(padding: EdgeInsetsDirectional.only(end: 10)),
              const SheetClose(),
            ],
          ),
        ),
        Flexible(
          child: ListView(
            controller: _scroll,
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, 20),
            children: [
              if (hits.isEmpty)
                EmptyState(
                  bare: true,
                  icon: AppIcons.magnifyingGlass,
                  message: l.searchNoResult(_query.text.trim()),
                ),
              for (final g in groups.entries)
                DetailBox(
                  title: g.key,
                  small: true,
                  indent: 57,
                  rows: [
                    for (final i in g.value)
                      _Row(
                        key: _rowKeys.putIfAbsent(i, GlobalKey.new),
                        hit: hits[i],
                        on: i == _cursor,
                        onHover: () => setState(() => _cursor = i),
                        onTap: () => hits[i].open(context),
                      ),
                  ],
                ),
            ],
          ),
        ),
        if (!phone)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.l,
              Space.s,
              Space.l,
              Space.m,
            ),
            child: Row(
              children: [
                const _Key('↑ ↓'),
                const SizedBox(width: Space.s),
                _Hint(l.searchKeysChoose),
                const SizedBox(width: Space.m),
                const _Key('↵'),
                const SizedBox(width: Space.s),
                _Hint(l.searchKeysOpen),
                const SizedBox(width: Space.m),
                const _Key('Esc'),
                const SizedBox(width: Space.s),
                _Hint(l.searchKeysClose),
              ],
            ),
          ),
      ],
    );
    return SheetFrame(
      maxWidth: 640,
      handle: false,
      child: phone || hits.isEmpty
          ? body
          // One height: the window never jumps while results change.
          : SizedBox(
              height: (MediaQuery.sizeOf(context).height * .7).clamp(320, 640),
              child: body,
            ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(fontSize: 13, color: Palette.muted));
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.hit,
    required this.on,
    required this.onHover,
    required this.onTap,
  });
  final _Hit hit;
  final bool on;
  final VoidCallback onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final h = hit;
    final text = Theme.of(context).textTheme;
    return MouseRegion(
      onEnter: (_) => onHover(),
      child: Semantics(
        button: true,
        selected: on,
        child: Material(
          color: on ? Palette.text.withValues(alpha: .05) : Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(
                horizontal: 17,
                vertical: Space.s,
              ),
              child: Row(
                children: [
                  if (h.photo != null)
                    GoldAvatar(
                      initials: h.initials ?? '',
                      size: 28,
                      photo: photoProvider(h.photo),
                    )
                  else
                    ToneIcon(h.icon ?? AppIconsFill.usersThree, h.tone),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        NameText(h.title, style: text.bodyLarge),
                        if (h.subtitle != null && h.subtitle!.isNotEmpty)
                          Text(
                            h.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall,
                          ),
                      ],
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
