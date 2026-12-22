import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../calls/call_ui.dart' show CallButton;
import '../../app/structure.dart';
import '../../core/theme/phosphor.dart';

import '../../app/providers.dart';
import '../../core/photo.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../app/meetings.dart' show organsProvider;
import '../organs/organs_ui.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart' show LoadError, failedEmpty;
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
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.m, Space.m, Space.m, Space.s),
      decoration: cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ToneTitle(
            label: l.postsToConfirm(_seats(posts)),
            tone: BoxTone.past,
            icon: PhosphorIconsFill.userCirclePlus,
          ),
          const SizedBox(height: Space.xs),
          ShowMore<OpenPost>(
            items: posts,
            pageSize: 4,
            builder: (context, o, i) => MergeSemantics(
              child: Column(
                children: [
                  if (i > 0) Divider(height: 1, color: Palette.line),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Space.sm),
                    child: Row(
                      children: [
                        Icon(
                          PhosphorIconsBold.userCircleDashed,
                          size: 32,
                          color: Palette.muted,
                        ),
                        const SizedBox(width: Space.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ar ? o.post.titleAr : o.post.titleFr,
                                style: text.titleMedium,
                              ),
                              Text(
                                ar
                                    ? o.directorate.nameAr
                                    : o.directorate.nameFr,
                                style: text.bodySmall?.copyWith(
                                  color: Palette.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (o.seats > 1) ...[
                          const SizedBox(width: Space.s),
                          Text(
                            '× ${o.seats}',
                            textDirection: TextDirection.ltr,
                            style: text.titleSmall?.copyWith(
                              color: Palette.muted,
                            ),
                          ),
                        ],
                      ],
                    ),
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
    final text = Theme.of(context).textTheme;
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
        organs.isNotEmpty && (_category == null || _category == _organs);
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
          width: 520,
          onChanged: (_) => setState(() {}),
        ),
      ],
      child: PageScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: FadingRow(
              children: [
                _Chip(
                  label: l.allCategories,
                  count: matching.length + _seats(openPosts),
                  selected: _category == null,
                  onTap: () => setState(() => _category = null),
                ),
                if (organs.isNotEmpty || _category == _organs)
                  _Chip(
                    label: l.organsTitle,
                    count: organs.length,
                    selected: _category == _organs,
                    onTap: () => setState(
                      () => _category = _category == _organs ? null : _organs,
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
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsBold.userFocus,
                      size: 48,
                      color: Palette.cardBorder,
                    ),
                    const SizedBox(height: Space.m),
                    Text(
                      l.noResults,
                      style: text.bodyLarge?.copyWith(color: Palette.muted),
                    ),
                  ],
                ),
              ),
            ),
          for (final (cat, members, open) in groups) ...[
            SliverPadding(
              padding: const EdgeInsets.only(top: Space.l, bottom: Space.sm),
              sliver: SliverToBoxAdapter(
                child: GroupTitle(
                  ar ? cat.nameAr : cat.nameFr,
                  count: members.length + _seats(open),
                ),
              ),
            ),
            SliverLayoutBuilder(
              builder: (context, box) {
                final w = box.crossAxisExtent;
                final gap = w < 600 ? 14.0 : 22.0;
                final cols = (w / 270).ceil().clamp(2, 6);
                final cell = (w - gap * (cols - 1)) / cols;
                return SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    // The text rows grow with the system text size.
                    mainAxisExtent:
                        cell * 1.08 +
                        MediaQuery.textScalerOf(context)
                            .scale(w < 600 ? 78 : 92),
                    mainAxisSpacing: Space.l,
                    crossAxisSpacing: gap,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => Reveal(
                      index: i,
                      child: PersonCard(
                        person: members[i],
                        directorate: directorates[members[i].directorateId],
                      ),
                    ),
                    childCount: members.length,
                  ),
                );
              },
            ),
            if (open.isNotEmpty)
              SliverPadding(
                padding: EdgeInsets.only(top: members.isEmpty ? 0 : Space.m),
                sliver: SliverToBoxAdapter(child: _OpenPosts(posts: open)),
              ),
          ],
          if (showOrgans && !loading) ...[
            SliverPadding(
              padding: const EdgeInsets.only(top: Space.l, bottom: Space.sm),
              sliver: SliverToBoxAdapter(child: GroupTitle(l.organsTitle)),
            ),
            SliverLayoutBuilder(
              builder: (context, box) {
                final w = box.crossAxisExtent;
                final cols = w >= 1100 ? 3 : (w >= 680 ? 2 : 1);
                return SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    mainAxisExtent:
                        48 + MediaQuery.textScalerOf(context).scale(80),
                    mainAxisSpacing: Space.m,
                    crossAxisSpacing: Space.m,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => Reveal(
                      index: i,
                      child: OrganCard(organ: organs[i]),
                    ),
                    childCount: organs.length,
                  ),
                );
              },
            ),
          ],
          SliverToBoxAdapter(child: SizedBox(height: pageEndPadding(context))),
          // Room for the floating phone bar.
          SliverToBoxAdapter(child: SizedBox(height: pageEndPadding(context))),
        ],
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
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minHeight: kMinTouch),
              padding: const EdgeInsetsDirectional.only(start: 18, end: 8),
              decoration: BoxDecoration(
                gradient: selected
                    ? LinearGradient(colors: [Palette.gold, Palette.gold])
                    : null,
                color: selected ? null : Palette.surface,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color: selected ? Colors.transparent : Palette.stroke,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: Palette.gold.withValues(alpha: .3),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: selected ? Palette.night : Palette.text,
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    constraints: const BoxConstraints(minWidth: 26),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      color: selected
                          ? Colors.black.withValues(alpha: 0.2)
                          : Palette.selected,
                    ),
                    child: Text(
                      '$count',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: selected ? Palette.night : Palette.gold,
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

/// One person, like a listing: a large portrait, then name, function and
/// directorate underneath. No frame: the portrait carries the card.
class PersonCard extends ConsumerWidget {
  const PersonCard({super.key, required this.person, this.directorate});

  final Person person;
  final Directorate? directorate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presence = ref.watch(
      presenceProvider.select((m) => m.value?[person.id]),
    );
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final phone = MediaQuery.sizeOf(context).width < 600;
    return Pressable(
      radius: 22,
      semanticLabel:
          '${person.fullName}, ${ar ? person.titleAr : person.titleFr}',
      onTap: () => showPersonDetails(context, person, directorate),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: Elevation.card,
                ),
                child: personHero(
                  person,
                  child: PersonPortrait(
                    name: person.fullName,
                    initials: person.initials,
                    photo: photoProvider(person.photoUrl),
                    child: Stack(
                      children: [
                        if (person.extension != null)
                          PositionedDirectional(
                            top: 10,
                            end: 10,
                            child: _ExtensionTag(person.extension!),
                          ),
                        if (presence != null)
                          PositionedDirectional(
                            start: 10,
                            bottom: 10,
                            child: _OnPhoto(PresencePill(presence)),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: Space.sm),
            // One line, so every portrait of a row has the same height; the
            // sheet shows a long name in full.
            NameText(
              person.fullName,
              maxLines: 1,
              style: (phone ? text.titleMedium : text.titleLarge)?.copyWith(
                fontWeight: phone ? FontWeight.w600 : null,
                fontSize: phone ? 14 : null,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              ar ? person.titleAr : person.titleFr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(
                color: Palette.gold,
                fontWeight: FontWeight.w500,
                fontSize: phone ? 13 : 14,
              ),
            ),
            if (directorate != null)
              Text(
                ar ? directorate!.nameAr : directorate!.nameFr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}

/// Dark backing so a translucent pill stays readable on a light photo.
class _OnPhoto extends StatelessWidget {
  const _OnPhoto(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Palette.night.withValues(alpha: .82),
      borderRadius: BorderRadius.circular(99),
    ),
    child: child,
  );
}

/// Phone extension on a frosted tag over the portrait.
class _ExtensionTag extends StatelessWidget {
  const _ExtensionTag(this.extension);
  final String extension;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Palette.text.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(99),
      boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 8),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(PhosphorIconsFill.phone, size: 13, color: Palette.night),
        const SizedBox(width: 4),
        Text(
          extension,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Palette.night,
          ),
        ),
      ],
    ),
  );
}

Future<void> showPersonDetails(
  BuildContext context,
  Person person,
  Directorate? directorate,
) {
  final l = AppLocalizations.of(context);
  final text = Theme.of(context).textTheme;
  final ar = Localizations.localeOf(context).languageCode == 'ar';
  final photo = photoProvider(person.photoUrl);
  // On phones the card rises from the bottom like a native sheet; on wider
  // screens it stays a centred card.
  final phone = MediaQuery.sizeOf(context).width < 600;
  // During the opening, the header's texts and the facts arrive once the
  // photo has landed (phone sheet only; the wide dialog has no animation).
  Widget fadeIn(Animation<double>? a, Widget w) => a == null
      ? w
      : FadeTransition(
          opacity: CurvedAnimation(
            parent: a,
            curve: const Interval(.55, 1, curve: Curves.easeOut),
          ),
          child: w,
        );
  Widget rise(Animation<double>? a, Widget w) {
    if (a == null) return w;
    final c = CurvedAnimation(
      parent: a,
      curve: const Interval(.35, 1, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: c,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .12),
          end: Offset.zero,
        ).animate(c),
        child: w,
      ),
    );
  }

  Widget content(
    BuildContext context, [
    Animation<double>? a,
  ]) => SingleChildScrollView(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          height: photo != null ? 420 : 340,
          child: personHero(
            person,
            enabled: a != null,
            child: PersonPortrait(
              name: person.fullName,
              initials: person.initials,
              photo: photo,
              radius: 0,
              initialsAlignment: const Alignment(0, -.62),
              child: fadeIn(
                a,
                Stack(
                  children: [
                    // The photo melts into the sheet, so the name sits on calm
                    // dark ground under the face, never over it.
                    if (photo != null)
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: [0, .5, .78, 1],
                              colors: [
                                Colors.black.withValues(alpha: 0.0),
                                Colors.black.withValues(alpha: 0.0),
                                Palette.card.withValues(alpha: 0.85),
                                Palette.surfaceLow,
                              ],
                            ),
                          ),
                        ),
                      ),
                    PositionedDirectional(
                      top: Space.s,
                      end: Space.s,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.4),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          tooltip: l.close,
                          icon: const Icon(PhosphorIconsBold.x, size: 18),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      start: Space.l,
                      end: Space.l,
                      bottom: Space.l,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isolate(person.fullName),
                            style: text.headlineMedium?.copyWith(
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.6),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ar ? person.titleAr : person.titleFr,
                            style: text.bodyLarge?.copyWith(
                              color: Palette.goldLight,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          // Availability, live: worth knowing before summoning.
                          Consumer(
                            builder: (context, ref, _) {
                              final p = ref
                                  .watch(presenceProvider)
                                  .value?[person.id];
                              if (p == null) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: _OnPhoto(PresencePill(p)),
                              );
                            },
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
        rise(
          a,
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.l,
              Space.m,
              Space.l,
              Space.l,
            ),
            child: Column(
              children: [
                if (directorate != null)
                  _Fact(
                    icon: PhosphorIconsBold.bank,
                    label: l.directorateLabel,
                    value: ar ? directorate.nameAr : directorate.nameFr,
                  ),
                if (person.office != null)
                  _Fact(
                    icon: PhosphorIconsBold.door,
                    label: l.officeLabel,
                    value: person.office!,
                  ),
                if (person.extension != null)
                  _Fact(
                    icon: PhosphorIconsBold.phone,
                    label: l.extensionLabel,
                    value: person.extension!,
                  ),
                _PersonActions(person: person),
              ],
            ),
          ),
        ),
      ],
    ),
  );
  if (phone) {
    // The card's photo grows into the sheet's header (shared element).
    return showHeroSheet<void>(
      context: context,
      builder: (context, a) =>
          _PersonSheet(animation: a, child: content(context, a)),
    );
  }
  return showAppDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(Space.m),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Palette.surfaceLow,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Palette.stroke),
            boxShadow: Elevation.lifted,
          ),
          child: content(context),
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

/// Hero around a person's portrait, so the directory card can grow into
/// the person sheet. The flying photo keeps its rounded corners on the way.
Widget personHero(Person person, {required Widget child, bool enabled = true}) {
  if (!enabled) return child;
  return Hero(
    tag: 'person-${person.id}',
    flightShuttleBuilder: (context, animation, direction, from, to) =>
        AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final t = Curves.easeInOut.transform(animation.value);
            return ClipRRect(
              borderRadius: BorderRadius.lerp(
                BorderRadius.circular(22),
                const BorderRadius.vertical(top: Radius.circular(28)),
                t,
              )!,
              child: PersonPortrait(
                name: person.fullName,
                initials: person.initials,
                photo: photoProvider(person.photoUrl),
                radius: 0,
              ),
            );
          },
        ),
    child: child,
  );
}

/// The phone sheet around the person details: its ground fades in under
/// the flying photo, a handle shows it can be pulled down, and a downward
/// fling closes it.
class _PersonSheet extends StatelessWidget {
  const _PersonSheet({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ground = CurvedAnimation(
      parent: animation,
      curve: const Interval(0, .5, curve: Curves.easeOut),
    );
    const radius = BorderRadius.vertical(top: Radius.circular(28));
    return Align(
      alignment: Alignment.bottomCenter,
      child: GestureDetector(
        onVerticalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) > 400) Navigator.of(context).pop();
        },
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .92,
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: FadeTransition(
                  opacity: ground,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Palette.surfaceLow,
                      borderRadius: radius,
                      boxShadow: Elevation.lifted,
                    ),
                  ),
                ),
              ),
              ClipRRect(
                borderRadius: radius,
                child: Material(
                  type: MaterialType.transparency,
                  child: SafeArea(top: false, child: child),
                ),
              ),
              Positioned(
                top: 10,
                left: 0,
                right: 0,
                child: FadeTransition(
                  opacity: ground,
                  child: Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(99),
                      ),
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

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.stroke)),
      ),
      child: Row(
        children: [
          IconBadge(icon, size: 42),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: text.bodySmall),
                const SizedBox(height: 4),
                Text(value, style: text.titleMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// « Convoquer » and « Appeler » side by side (both short words), or the
/// one the reader may use, full width.
class _PersonActions extends ConsumerWidget {
  const _PersonActions({required this.person});
  final Person person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summon = SummonButton.shows(ref, person);
    final call = CallButton.shows(ref, person);
    if (!summon && !call) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Space.l),
      child: Row(
        children: [
          if (summon) Expanded(child: SummonButton(person: person)),
          if (summon && call) const SizedBox(width: Space.s),
          if (call) Expanded(child: CallButton(person: person)),
        ],
      ),
    );
  }
}
