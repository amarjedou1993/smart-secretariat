import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/calls.dart' show callControllerProvider;
import '../calls/call_ui.dart' show CallButton;
import '../../app/structure.dart';
import '../../core/theme/app_icons.dart';

import '../../app/providers.dart';
import '../../core/photo.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../app/meetings.dart' show organsProvider;
import '../organs/organs_ui.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart' show EmptyState, LoadError, failedEmpty;
import '../summons/summon_ui.dart';
import '../../app/staff.dart' show presenceProvider;
import '../staff/staff_ui.dart';
import '../../core/widgets/modal.dart';

final _peopleProvider = StreamProvider<List<Person>>(
  (ref) => ref.watch(directoryRepositoryProvider).watchPeople(),
);
final _categoriesProvider = StreamProvider<List<StaffCategory>>(
  (ref) => ref.watch(directoryRepositoryProvider).watchCategories(),
);
final _directoratesProvider = StreamProvider<List<Directorate>>(
  (ref) => ref.watch(directoryRepositoryProvider).watchDirectorates(),
);

/// Lower-case and strip French accents so "aichetou" finds "Aïchetou".
String foldForSearch(String s) {
  const from = 'àâäáãèéêëìíîïòóôöõùúûüçñÿ';
  const to = 'aaaaaeeeeiiiiooooouuuucny';
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = from.indexOf(ch);
    b.write(i >= 0 ? to[i] : ch);
  }
  return b.toString();
}

/// True when every word of [query] appears in the person's name, titles or
/// directorate (any order, accents ignored).
bool matchesPerson(
  Person p,
  String query,
  Map<String, Directorate> directorates,
) {
  final q = foldForSearch(query)
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty);
  if (q.isEmpty) return true;
  final d = directorates[p.directorateId];
  final hay = foldForSearch(
    [
      p.fullName,
      p.titleFr,
      p.titleAr,
      d?.nameFr ?? '',
      d?.nameAr ?? '',
    ].join(' '),
  );
  return q.every(hay.contains);
}

/// The same search over a post nobody holds yet: its title and directorate.
bool matchesPost(OpenPost o, String query) {
  final hay = foldForSearch(
    [
      o.post.titleFr,
      o.post.titleAr,
      o.directorate.nameFr,
      o.directorate.nameAr,
    ].join(' '),
  );
  return foldForSearch(query)
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .every(hay.contains);
}

int _seats(Iterable<OpenPost> posts) => posts.fold(0, (n, o) => n + o.seats);

/// The posts of a category still without a name, in one quiet box under the
/// portraits: what the ministry has to confirm, never a person to call.
class _OpenPosts extends StatelessWidget {
  const _OpenPosts({required this.posts});
  final List<OpenPost> posts;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return BoxSection(
      rows: true,
      heading: ToneTitle(
        label: l.postsToConfirm(_seats(posts)),
        tone: BoxTone.past,
        icon: AppIconsFill.userCirclePlus,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShowMore<OpenPost>(
            items: posts,
            pageSize: 4,
            builder: (context, o, i) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: Space.m,
                    endIndent: Space.m,
                    color: Palette.line,
                  ),
                _ContactRow(
                  open: true,
                  avatar: SizedBox(
                    width: 32,
                    child: Icon(
                      AppIcons.userCircleDashed,
                      size: 28,
                      color: Palette.muted,
                    ),
                  ),
                  title: ar ? o.post.titleAr : o.post.titleFr,
                  detail: ar ? o.directorate.nameAr : o.directorate.nameFr,
                  trailing: o.seats > 1
                      ? Text(
                          '× ${o.seats}',
                          textDirection: TextDirection.ltr,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Palette.muted,
                              ),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Where a row's hairline starts: under the name, past the portrait.
const _rowIndent = Space.m + 48 + Space.sm;

/// One line of the directory, as in Apple Contacts: a round portrait, the
/// name, the function, and what can be done at the end.
class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.avatar,
    required this.title,
    this.detail,
    this.status,
    this.trailing,
    this.onTap,
    this.semanticLabel,
    this.open = false,
  });

  /// A post nobody holds: a small icon, and lines a little further apart.
  final bool open;
  final Widget avatar;
  final String title;
  final String? detail;
  final Widget? status;
  final Widget? trailing;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // The lines of a row as the web measures them, tenths included.
    final drift = lineDrift(context, [
      (15, open ? 1.35 : 1.25),
      if (detail != null) (13, open ? 1.45 : 1.35),
      if (status != null) (13, 1.35),
    ]);
    final row = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        17,
        Space.sm,
        open ? 17 : 9,
        Space.sm +
            drift -
            (open && isPhoneWidth(context) ? .3 : 0) -
            (open ? arabicWide(context, .8, 1) : 0),
      ),
      child: Row(
        children: [
          Expanded(
            // The button at the end speaks for itself.
            child: ExcludeSemantics(
              excluding: semanticLabel != null,
              child: Row(
                children: [
                  avatar,
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isolate(title),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium?.copyWith(
                            fontSize: 15,
                            height: open ? 1.35 : 1.25,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (detail != null)
                          Padding(
                            padding: EdgeInsetsDirectional.only(
                              end: isRoomyScreen(context) ? 3 : 0,
                            ),
                            child: Text(
                              detail!,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                height: open ? null : 1.35,
                              ),
                            ),
                          ),
                        if (status != null) ...[
                          const SizedBox(height: 4),
                          status!,
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: Space.s), trailing!],
        ],
      ),
    );
    if (onTap == null) return MergeSemantics(child: row);
    return Semantics(
      button: true,
      container: true,
      label: semanticLabel,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}

/// A rank's colour and icon, from the subjects the app already uses.
(BoxTone, IconData) _rankTone(String id) => switch (id) {
  'sg' => (BoxTone.folders, AppIconsFill.sealCheck),
  'director' => (BoxTone.people, AppIconsFill.usersThree),
  'deputy' => (BoxTone.progress, AppIconsFill.usersFour),
  'adviser' => (BoxTone.instructions, AppIconsFill.chatsCircle),
  'mission' => (BoxTone.agenda, AppIconsFill.airplaneTilt),
  'inspection' => (BoxTone.waiting, AppIconsFill.shieldCheck),
  _ => (BoxTone.people, AppIconsFill.briefcase),
};

/// A rank of the directory: its box with its title, then one line per
/// person. Built as slivers, so a long ministry scrolls smoothly. Wide
/// screens set the lines in two or three columns.
class _RankBox extends StatelessWidget {
  const _RankBox({
    required this.title,
    required this.tone,
    required this.icon,
    required this.count,
    required this.length,
    required this.itemBuilder,
  });
  final String title;
  final BoxTone tone;
  final IconData icon;
  final int count;
  final int length;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    final w = _PageWidth.of(context);
    final cols = w >= 1100 ? 3 : (w >= 640 ? 2 : 1);
    final rows = (length / cols).ceil();
    Widget cell(int i) =>
        i < length ? itemBuilder(context, i) : const SizedBox.shrink();
    Widget line(int r) => cols == 1
        ? cell(r)
        : Row(
            children: [
              for (var c = 0; c < cols; c++)
                Expanded(child: cell(r * cols + c)),
            ],
          );
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              Space.m,
              Space.s,
              Space.m,
              isPhoneWidth(context) ? 18 : 12,
            ),
            child: ToneTitle(
              label: title,
              tone: tone,
              icon: icon,
              trailing: BoxCount(count),
            ),
          ),
        ),
        DecoratedSliver(
          decoration: cardDecoration(context),
          sliver: SliverPadding(
            // The box's own hairline.
            padding: const EdgeInsets.symmetric(vertical: 1),
            sliver: SliverList.builder(
              itemCount: rows,
              itemBuilder: (context, r) => Material(
                type: MaterialType.transparency,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (r == 0)
                      line(r)
                    else
                      Hairline(
                        indent: cols == 1 ? _rowIndent : Space.m,
                        child: line(r),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The width the ranks share, measured once for the page: asked inside the
/// scrolling, every rank was built again at each frame.
class _PageWidth extends InheritedWidget {
  const _PageWidth({required this.width, required super.child});
  final double width;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PageWidth>()!.width;

  @override
  bool updateShouldNotify(_PageWidth old) => old.width != width;
}

/// The staff directory: categorized, searchable photo cards.
class DirectoryScreen extends ConsumerStatefulWidget {
  const DirectoryScreen({super.key});

  @override
  ConsumerState<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends ConsumerState<DirectoryScreen> {
  final _search = TextEditingController();
  String? _category; // null = all, _organs = bodies under supervision
  static const _organs = '__organs';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final peopleAsync = ref.watch(_peopleProvider);
    final loading = peopleAsync.isLoading && !peopleAsync.hasValue;
    final people = peopleAsync.value ?? const <Person>[];
    final categories =
        ref.watch(_categoriesProvider).value ?? const <StaffCategory>[];
    final directorates = {
      for (final d
          in ref.watch(_directoratesProvider).value ?? const <Directorate>[])
        d.id: d,
    };

    final query = _search.text;
    // The minister heads the ministry and is not one of the staff cards.
    final matching = people
        .where((p) => p.role != Role.minister)
        .where((p) => matchesPerson(p, query, directorates))
        .toList();
    final visible = matching
        .where((p) => _category == null || p.categoryId == _category)
        .toList();
    final q = query.trim().toLowerCase();
    final organs = [
      for (final o in ref.watch(organsProvider).value ?? const <Organ>[])
        if (o.active &&
            (q.isEmpty ||
                '${o.nameFr} ${o.nameAr} ${o.shortName ?? ''} ${o.headName ?? ''}'
                    .toLowerCase()
                    .contains(q)))
          o,
    ];
    // Posts of the official organigramme that nobody holds yet.
    final openPosts = [
      for (final o in ref.watch(openPostsProvider))
        if (matchesPost(o, query)) o,
    ];
    final showOrgans =
        organs.isNotEmpty &&
        (_category == _organs || (q.isNotEmpty && _category == null));
    final groups = [
      if (_category != _organs)
        for (final c in categories)
          if (_category == null || _category == c.id)
            if (visible.any((p) => p.categoryId == c.id) ||
                openPosts.any((o) => o.post.categoryId == c.id))
              (
                c,
                visible.where((p) => p.categoryId == c.id).toList(),
                openPosts.where((o) => o.post.categoryId == c.id).toList(),
              ),
    ];
    int inCategory(String id) =>
        matching.where((p) => p.categoryId == id).length +
        _seats(openPosts.where((o) => o.post.categoryId == id));

    return AppShell(
      location: '/directory',
      title: l.directoryTitle,
      subtitle: l.directorySubtitle,
      actions: [
        SearchField(
          controller: _search,
          hint: l.searchHint,
          tall: true,
          width: 520,
          onChanged: (_) => setState(() {}),
        ),
      ],
      child: LayoutBuilder(
        builder: (context, box) => _PageWidth(
          width: box.maxWidth,
          child: PageScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.only(
                  top: isRoomyScreen(context)
                      ? 2.6
                      : isPhoneWidth(context)
                      ? 0
                      : 3.3,
                ),
                sliver: SliverToBoxAdapter(
                  child: FadingRow(
                    children: [
                      _Chip(
                        label: l.allCategories,
                        count: matching.length + _seats(openPosts),
                        selected: _category == null,
                        onTap: () => setState(() => _category = null),
                      ),
                      if ((ref.watch(organsProvider).value ?? const [])
                          .isNotEmpty)
                        _Chip(
                          label: l.organsTitle,
                          count: organs.length,
                          selected: _category == _organs,
                          onTap: () => setState(
                            () => _category = _category == _organs
                                ? null
                                : _organs,
                          ),
                        ),
                      for (final c in categories)
                        _Chip(
                          label: ar ? c.nameAr : c.nameFr,
                          count: inCategory(c.id),
                          selected: _category == c.id,
                          onTap: () => setState(
                            () => _category = _category == c.id ? null : c.id,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (failedEmpty(peopleAsync))
                SliverPadding(
                  padding: const EdgeInsets.only(top: Space.l),
                  sliver: SliverToBoxAdapter(
                    child: LoadError(
                      onRetry: () => ref.invalidate(_peopleProvider),
                    ),
                  ),
                )
              else if (loading)
                const SliverPadding(
                  padding: EdgeInsets.only(top: Space.l),
                  sliver: SliverToBoxAdapter(
                    child: SkeletonList(count: 5, height: 104),
                  ),
                )
              else if (groups.isEmpty && !showOrgans)
                SliverPadding(
                  padding: EdgeInsets.only(top: isPhoneWidth(context) ? 9 : 11),
                  sliver: SliverToBoxAdapter(
                    child: EmptyState(
                      roomy: true,
                      icon: AppIcons.userFocus,
                      message: l.noResults,
                    ),
                  ),
                ),
              for (final (cat, members, open) in groups) ...[
                if (members.isNotEmpty)
                  SliverPadding(
                    padding: EdgeInsets.only(
                      top: isPhoneWidth(context) ? 20 : 14,
                    ),
                    sliver: _RankBox(
                      title: ar ? cat.nameAr : cat.nameFr,
                      tone: _rankTone(cat.id).$1,
                      icon: _rankTone(cat.id).$2,
                      count: members.length + _seats(open),
                      length: members.length,
                      itemBuilder: (context, i) => PersonCard(
                        person: members[i],
                        directorate: directorates[members[i].directorateId],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.only(
                      top: isPhoneWidth(context) ? 20 : 14,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: GroupTitle(
                        ar ? cat.nameAr : cat.nameFr,
                        count: _seats(open),
                      ),
                    ),
                  ),
                if (open.isNotEmpty)
                  SliverPadding(
                    padding: EdgeInsets.only(
                      top: members.isEmpty
                          ? 16
                          : (isPhoneWidth(context) ? 14 : 20),
                    ),
                    sliver: SliverToBoxAdapter(child: _OpenPosts(posts: open)),
                  ),
              ],
              if (showOrgans && !loading)
                SliverPadding(
                  padding: EdgeInsets.only(
                    top: isPhoneWidth(context) ? 20 : 14,
                  ),
                  sliver: _RankBox(
                    title: l.organsTitle,
                    tone: BoxTone.waiting,
                    icon: AppIconsFill.buildings,
                    count: organs.length,
                    length: organs.length,
                    itemBuilder: (context, i) {
                      final o = organs[i];
                      return _ContactRow(
                        avatar: OrganMonogram(organ: o, size: 48),
                        title: o.name(ar),
                        detail: [
                          if (o.headName != null) isolate(o.headName!),
                          l.organPeople(o.people.length),
                        ].join(' · '),
                        trailing: const _Chevron(),
                        semanticLabel: o.name(ar),
                        onTap: () => showOrganSheet(context, o),
                      );
                    },
                  ),
                ),
              SliverToBoxAdapter(
                child: SizedBox(height: pageEndPadding(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: Space.s),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(99),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                heightFactor: 1,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 42,
                  alignment: Alignment.center,
                  padding: const EdgeInsetsDirectional.only(start: 19, end: 9),
                  decoration: BoxDecoration(
                    color: selected ? Palette.ink : Palette.card,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          color: selected ? Palette.onInk : Palette.text,
                          fontSize: 14,
                          height: 1.2,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: Space.sm),
                      Container(
                        constraints: const BoxConstraints(minWidth: 26),
                        height: 26,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 7),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          color: selected
                              ? Color.lerp(
                                  Palette.ink,
                                  Palette.callBottom.first,
                                  .34,
                                )
                              : Palette.inner,
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(
                            color: selected ? Palette.onInk : Palette.text,
                            fontSize: 13,
                            height: 1.2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: Space.s),
    child: Icon(
      Directionality.of(context) == TextDirection.rtl
          ? AppIcons.caretLeft
          : AppIcons.caretRight,
      size: 16,
      color: Palette.placeholder,
    ),
  );
}

/// One person in their rank's box: portrait, name, function, whether they
/// are there, and a call button for those who may call.
class PersonCard extends ConsumerWidget {
  const PersonCard({super.key, required this.person, this.directorate});

  final Person person;
  final Directorate? directorate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final presence = ref.watch(
      presenceProvider.select((m) => m.value?[person.id]),
    );
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final title = ar ? person.titleAr : person.titleFr;
    final call = CallButton.shows(ref, person);
    return _ContactRow(
      avatar: GoldAvatar(
        initials: person.initials,
        photo: photoProvider(person.photoUrl),
        size: 48,
      ),
      title: person.fullName,
      detail: title,
      status: presence == null ? null : _PresenceLine(presence),
      trailing: call
          ? IconButton(
              tooltip: '${l.callAction} ${person.fullName}',
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              padding: EdgeInsets.zero,
              onPressed: () => _call(ref, person),
              icon: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Palette.okSoft,
                ),
                child: Icon(AppIconsFill.phone, size: 18, color: Palette.ok),
              ),
            )
          : const _Chevron(),
      semanticLabel: [
        person.fullName,
        title,
        if (presence != null) presenceName(l, presence),
      ].join(', '),
      onTap: () => showPersonDetails(context, person, directorate),
    );
  }
}

void _call(WidgetRef ref, Person p) => ref
    .read(callControllerProvider.notifier)
    .call(line: p.id, name: p.fullName);

/// « ● Au bureau » under a name: a dot and a word, no pill.
class _PresenceLine extends StatelessWidget {
  const _PresenceLine(this.presence);
  final Presence presence;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: presenceColor(presence),
        ),
      ),
      const SizedBox(width: Space.s),
      Flexible(
        child: Text(
          presenceName(AppLocalizations.of(context), presence),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            height: 1.35,
            fontWeight: FontWeight.w600,
            color: presenceColor(presence),
          ),
        ),
      ),
    ],
  );
}

/// The person's card, as in Apple Contacts: a large round portrait, the
/// name, the round actions, then the facts in white boxes.
Future<void> showPersonDetails(
  BuildContext context,
  Person person,
  Directorate? directorate,
) => showDetailSheet<void>(
  context: context,
  maxWidth: 460,
  child: _PersonDetails(person: person, directorate: directorate),
);

class _PersonDetails extends ConsumerWidget {
  const _PersonDetails({required this.person, this.directorate});
  final Person person;
  final Directorate? directorate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    // Availability, live: worth knowing before summoning.
    final presence = ref.watch(presenceProvider).value?[person.id];
    final d = directorate;
    final summon = SummonButton.shows(ref, person);
    final call = CallButton.shows(ref, person);
    return SingleChildScrollView(
      padding: detailPadding(context).copyWith(top: Space.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            // A white ring round the portrait.
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Palette.card,
                boxShadow: [BoxShadow(color: Palette.edge, spreadRadius: 1)],
              ),
              child: GoldAvatar(
                initials: person.initials,
                photo: photoProvider(person.photoUrl),
                size: 106,
                letters: 32,
                semanticLabel: person.fullName,
              ),
            ),
          ),
          const Padding(padding: EdgeInsets.only(top: 17.5)),
          Text(
            isolate(person.fullName),
            textAlign: TextAlign.center,
            style: text.headlineMedium?.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: Space.xs),
          Text(
            ar ? person.titleAr : person.titleFr,
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(fontSize: 15, color: Palette.muted),
          ),
          if (presence != null) ...[
            const SizedBox(height: Space.sm),
            Center(child: PresencePill(presence)),
          ],
          if (summon || call) ...[
            const SizedBox(height: Space.m),
            Row(
              children: [
                if (call)
                  Expanded(
                    child: _ActionTile(
                      icon: AppIconsFill.phone,
                      label: l.callAction,
                      tone: BoxTone.done,
                      onTap: () {
                        Navigator.of(context).maybePop();
                        _call(ref, person);
                      },
                    ),
                  ),
                if (call && summon) const SizedBox(width: Space.sm),
                if (summon)
                  Expanded(
                    child: _ActionTile(
                      icon: AppIconsFill.megaphoneSimple,
                      label: l.summon,
                      tone: BoxTone.instructions,
                      onTap: () async {
                        final sent = await showSummonDialog(context, person);
                        if (sent && context.mounted) {
                          Navigator.of(context).maybePop();
                        }
                      },
                    ),
                  ),
              ],
            ),
          ],
          if (d != null ||
              person.office != null ||
              person.extension != null) ...[
            const SizedBox(height: Space.m),
            DetailBox(
              rows: [
                if (d != null)
                  DetailFact(
                    label: l.directorateLabel,
                    value: ar ? d.nameAr : d.nameFr,
                  ),
                if (person.office != null)
                  DetailFact(label: l.officeLabel, value: person.office!),
                if (person.extension != null)
                  DetailFact(label: l.extensionLabel, value: person.extension!),
              ],
            ),
          ],
          if (d != null && d.services.isNotEmpty) ...[
            const SizedBox(height: Space.m),
            DetailBox(
              title: l.servicesTitle,
              count: d.services.length,
              rows: [
                for (final s in d.services)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 11,
                    ),
                    child: Text(
                      ar ? s.nameAr : s.nameFr,
                      style: text.bodyLarge?.copyWith(
                        fontSize: 15,
                        height: readLine(context),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A white tile with a coloured icon over its word.
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.tone,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final BoxTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    radius: Radii.inner,
    onTap: onTap,
    semanticLabel: label,
    child: ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: cardDecoration(context)
            .copyWith(borderRadius: BorderRadius.circular(Radii.inner)),
        child: Column(
          children: [
            Icon(icon, size: 24, color: tone.ink),
            const SizedBox(height: Space.xs),
            Text(
              label,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: tone.ink,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Makes a person's avatar or name open their card, wherever it appears
/// (summons, instructions, audiences): a face always leads to the person.
class PersonTap extends ConsumerWidget {
  const PersonTap({super.key, required this.person, required this.child});
  final Person? person;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = person;
    if (p == null) return child;
    return Semantics(
      button: true,
      label: p.fullName,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () async {
            final dirs = await ref
                .read(directoryRepositoryProvider)
                .watchDirectorates()
                .first;
            if (!context.mounted) return;
            await showPersonDetails(
              context,
              p,
              dirs.where((d) => d.id == p.directorateId).firstOrNull,
            );
          },
          // At least a thumb wide, even around a small portrait.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(widthFactor: 1, heightFactor: 1, child: child),
          ),
        ),
      ),
    );
  }
}
