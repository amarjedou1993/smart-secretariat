import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/phosphor.dart';

import '../../app/providers.dart';
import '../../core/photo.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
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

/// The staff directory: categorized, searchable photo cards.
class DirectoryScreen extends ConsumerStatefulWidget {
  const DirectoryScreen({super.key});

  @override
  ConsumerState<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends ConsumerState<DirectoryScreen> {
  final _search = TextEditingController();
  String? _category; // null = all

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
    final groups = [
      for (final c in categories)
        if (visible.any((p) => p.categoryId == c.id))
          (c, visible.where((p) => p.categoryId == c.id).toList()),
    ];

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
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _Chip(
                    label: l.allCategories,
                    count: matching.length,
                    selected: _category == null,
                    onTap: () => setState(() => _category = null),
                  ),
                  for (final c in categories)
                    _Chip(
                      label: ar ? c.nameAr : c.nameFr,
                      count: matching.where((p) => p.categoryId == c.id).length,
                      selected: _category == c.id,
                      onTap: () => setState(
                        () => _category = _category == c.id ? null : c.id,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (loading)
            const SliverPadding(
              padding: EdgeInsets.only(top: Space.l),
              sliver: SliverToBoxAdapter(
                child: SkeletonList(count: 5, height: 104),
              ),
            )
          else if (visible.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      PhosphorIconsLight.userFocus,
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
          for (final (cat, members) in groups) ...[
            SliverPadding(
              padding: const EdgeInsets.only(top: Space.xl, bottom: Space.m),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        ar ? cat.nameAr : cat.nameFr,
                        style: text.headlineSmall,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Palette.gold.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '${members.length}',
                        style: const TextStyle(
                          color: Palette.gold,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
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
                    mainAxisExtent: cell * 1.08 + (w < 600 ? 78 : 92),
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
          ],
          SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.paddingOf(context).bottom + Space.xl,
            ),
          ),
          // Room for the floating phone bar.
          SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.paddingOf(context).bottom + Space.xl,
            ),
          ),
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
                    ? const LinearGradient(
                        colors: [Color(0xFFE9CD7C), Palette.gold],
                      )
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
                  const SizedBox(width: 10),
                  Container(
                    constraints: const BoxConstraints(minWidth: 26),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      color: selected
                          ? const Color(0x33000000)
                          : Palette.selected,
                    ),
                    child: Text(
                      '$count',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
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
            SizedBox(height: phone ? 10 : 12),
            NameText(
              person.fullName,
              style: (phone ? text.titleMedium : text.titleLarge)?.copyWith(
                fontWeight: phone ? FontWeight.w600 : null,
              ),
            ),
            const SizedBox(height: 2),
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
      color: const Color(0xE6F2EDE1),
      borderRadius: BorderRadius.circular(99),
      boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 8)],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(PhosphorIconsFill.phone, size: 13, color: Palette.night),
        const SizedBox(width: 5),
        Text(
          extension,
          style: const TextStyle(
            fontSize: 12,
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
  Widget content(BuildContext context) => SingleChildScrollView(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          height: photo != null ? 420 : 340,
          child: PersonPortrait(
            name: person.fullName,
            initials: person.initials,
            photo: photo,
            radius: 0,
            initialsAlignment: const Alignment(0, -.62),
            child: Stack(
              children: [
                // The photo melts into the sheet, so the name sits on calm
                // dark ground under the face, never over it.
                if (photo != null)
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0, .5, .78, 1],
                          colors: [
                            Color(0x00000000),
                            Color(0x00000000),
                            Color(0xD90B2C22),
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
                    decoration: const BoxDecoration(
                      color: Color(0x66000000),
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
                          shadows: const [
                            Shadow(color: Color(0x99000000), blurRadius: 12),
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
                  icon: PhosphorIconsLight.bank,
                  label: l.directorateLabel,
                  value: ar ? directorate.nameAr : directorate.nameFr,
                ),
              if (person.office != null)
                _Fact(
                  icon: PhosphorIconsLight.door,
                  label: l.officeLabel,
                  value: person.office!,
                ),
              if (person.extension != null)
                _Fact(
                  icon: PhosphorIconsLight.phone,
                  label: l.extensionLabel,
                  value: person.extension!,
                ),
              Padding(
                padding: const EdgeInsets.only(top: Space.l),
                child: SummonButton(person: person),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  if (phone) {
    return showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Palette.surfaceLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .92,
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: SafeArea(top: false, child: content(context)),
        ),
      ),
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
      decoration: const BoxDecoration(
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
                const SizedBox(height: 2),
                Text(value, style: text.titleMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
