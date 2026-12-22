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
import '../folders/folders_screen.dart'
    show folderPriorityColor, folderPriorityIcon, showFolderSheet;
import '../meetings/meetings_screen.dart' show showMeetingSheet;
import '../reception/reception_ui.dart' show dayAndTime, isArabic;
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

Future<void> showCommandPalette(BuildContext context) =>
    showAppDialog<void>(context: context, builder: (_) => const _Palette());

/// The search field at the top of the sidebar: says the shortcut.
class SearchLauncher extends StatelessWidget {
  const SearchLauncher({super.key, this.menu = false});

  /// On the phone's menu: a white capsule, and no keyboard shortcut.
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
          height: 48,
          padding: const EdgeInsetsDirectional.fromSTEB(14, 0, 8, 0),
          decoration: BoxDecoration(
            color: menu ? Palette.card : Palette.inner,
            border: menu ? Border.all(color: Palette.edge) : null,
            borderRadius: BorderRadius.circular(Radii.chip),
          ),
          child: Row(
            children: [
              Icon(
                AppIcons.magnifyingGlass,
                size: menu ? 18 : 20,
                color: Palette.muted,
              ),
              SizedBox(width: menu ? Space.sm : Space.s),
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
    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: Palette.surfaceHigh,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Palette.cardBorder),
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
    this._color,
    this.photo,
    this.initials,
    this.terms = '',
  });
  final String group;
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? _color;
  Color get color => _color ?? Palette.gold;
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
  const _Palette();

  @override
  ConsumerState<_Palette> createState() => _PaletteState();
}

class _PaletteState extends ConsumerState<_Palette> {
  final _query = TextEditingController();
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
          icon: d.icon,
          open: (c) => go(c, d.path),
        ),
      for (final f in folders)
        if (f.status != FolderStatus.handedBack)
          _Hit(
            group: l.searchGroupFolders,
            title: f.subject,
            subtitle: f.fromName(ar),
            icon: folderPriorityIcon(f.priority),
            color: folderPriorityColor(f.priority),
            terms: '${f.fromNameFr} ${f.fromNameAr}',
            open: (c) => go(c, '/folders', (h) => showFolderSheet(h, f)),
          ),
      for (final r in audiences)
        if (r.status == AudienceStatus.pending)
          _Hit(
            group: l.searchGroupAudiences,
            title: r.subject,
            subtitle: r.fromName,
            icon: r.isMeeting ? AppIcons.usersFour : AppIcons.handWaving,
            color: r.urgent ? Palette.alert : Palette.gold,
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
            icon: AppIcons.usersFour,
            color: Palette.info,
            open: (c) => go(c, '/meetings', (h) => showMeetingSheet(h, m)),
          ),
      for (final i in instructions)
        if (i.isOpen || i.status == InstructionStatus.done)
          _Hit(
            group: l.searchGroupInstructions,
            title: instructionName(l, i),
            subtitle: i.toName,
            icon: AppIcons.clipboardText,
            color: i.isLate(now) ? Palette.alert : Palette.gold,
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
      // Nothing typed: what waits, then the pages.
      final todo = [
        for (final h in all)
          if (h.group == l.searchGroupFolders ||
              h.group == l.searchGroupAudiences)
            h,
      ].take(5);
      return [
        for (final h in todo)
          _Hit(
            group: l.searchToDo,
            title: h.title,
            subtitle: h.subtitle,
            icon: h.icon,
            color: h.color,
            open: h.open,
          ),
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
    final height = MediaQuery.sizeOf(context).height;
    final rows = <Widget>[];
    String? group;
    for (var i = 0; i < hits.length; i++) {
      final h = hits[i];
      if (h.group != group) {
        group = h.group;
        rows.add(
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 16, 12, 8),
            child: Text(
              h.group.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w600,
                color: Palette.placeholder,
              ),
            ),
          ),
        );
      }
      rows.add(
        _Row(
          key: _rowKeys.putIfAbsent(i, GlobalKey.new),
          hit: h,
          on: i == _cursor,
          onHover: () => setState(() => _cursor = i),
          onTap: () => h.open(context),
        ),
      );
    }
    // Pinned from the top: the box never jumps while results change.
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          Space.l,
          (height * .1).clamp(Space.l, 120),
          Space.l,
          Space.l,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 640,
            maxHeight: (height * .7).clamp(320, 640),
          ),
          child: Material(
            color: Palette.surfaceLow,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.card),
              side: Scheme.current.isDark
                  ? BorderSide(color: Palette.boxEdge)
                  : BorderSide.none,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Focus(
                  onKeyEvent: (n, e) => _onKey(n, e, hits),
                  child: TextField(
                    controller: _query,
                    autofocus: true,
                    onChanged: (_) => setState(() => _cursor = 0),
                    style: const TextStyle(fontSize: 18),
                    decoration: InputDecoration(
                      hintText: l.searchHint,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: Space.l,
                        vertical: Space.l,
                      ),
                      prefixIcon: Padding(
                        padding: EdgeInsetsDirectional.only(
                          start: Space.l,
                          end: Space.sm,
                        ),
                        child: Icon(
                          AppIcons.magnifyingGlass,
                          size: 24,
                          color: Palette.gold,
                        ),
                      ),
                    ),
                  ),
                ),
                Divider(height: 1, color: Palette.stroke),
                Flexible(
                  child: hits.isEmpty
                      ? Padding(
                          padding: EdgeInsets.all(Space.xl),
                          child: Text(
                            l.searchNoResult(_query.text.trim()),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Palette.muted),
                          ),
                        )
                      : ListView(
                          controller: _scroll,
                          shrinkWrap: true,
                          padding: EdgeInsets.fromLTRB(
                            Space.s,
                            0,
                            Space.s,
                            Space.s,
                          ),
                          children: rows,
                        ),
                ),
                if (!isPhoneWidth(context)) ...[
                  Divider(height: 1, color: Palette.stroke),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: Space.l,
                      vertical: Space.sm,
                    ),
                    child: Row(
                      children: [
                        _Key('↑ ↓'),
                        SizedBox(width: Space.s),
                        _Hint(l.searchKeysChoose),
                        SizedBox(width: Space.m),
                        _Key('↵'),
                        SizedBox(width: Space.s),
                        _Hint(l.searchKeysOpen),
                        SizedBox(width: Space.m),
                        _Key('Esc'),
                        const SizedBox(width: Space.s),
                        _Hint(l.searchKeysClose),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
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
    return MouseRegion(
      onEnter: (_) => onHover(),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          padding: const EdgeInsets.symmetric(
            horizontal: Space.sm,
            vertical: Space.s,
          ),
          decoration: BoxDecoration(
            color: on ? Palette.gold.withValues(alpha: .12) : null,
            borderRadius: BorderRadius.circular(Radii.field),
          ),
          child: Row(
            children: [
              if (h.photo != null)
                GoldAvatar(
                  initials: h.initials ?? '',
                  size: 36,
                  photo: photoProvider(h.photo),
                )
              else
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: h.color.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(h.icon, size: 20, color: h.color),
                ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NameText(
                      h.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (h.subtitle != null && h.subtitle!.isNotEmpty)
                      Text(
                        h.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: Palette.muted),
                      ),
                  ],
                ),
              ),
              if (on)
                Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? AppIcons.arrowLeft
                      : AppIcons.arrowRight,
                  size: 18,
                  color: Palette.gold,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
