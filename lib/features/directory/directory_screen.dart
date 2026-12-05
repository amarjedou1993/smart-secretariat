import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/photo.dart';
import '../../core/theme/daylight.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

final _peopleProvider = StreamProvider<List<Person>>((ref) => ref.watch(directoryRepositoryProvider).watchPeople());
final _categoriesProvider = StreamProvider<List<StaffCategory>>((ref) => ref.watch(directoryRepositoryProvider).watchCategories());
final _directoratesProvider = StreamProvider<List<Directorate>>((ref) => ref.watch(directoryRepositoryProvider).watchDirectorates());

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
bool matchesPerson(Person p, String query, Map<String, Directorate> directorates) {
  final q = foldForSearch(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (q.isEmpty) return true;
  final d = directorates[p.directorateId];
  final hay = foldForSearch([p.fullName, p.titleFr, p.titleAr, d?.nameFr ?? '', d?.nameAr ?? ''].join(' '));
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
    final clock = ref.watch(clockProvider);
    final now = clock();
    final hhmm = DateFormat.Hm().format(now);
    final people = ref.watch(_peopleProvider).value ?? const <Person>[];
    final categories = ref.watch(_categoriesProvider).value ?? const <StaffCategory>[];
    final directorates = {for (final d in ref.watch(_directoratesProvider).value ?? const <Directorate>[]) d.id: d};

    final query = _search.text;
    final visible = people.where((p) => (_category == null || p.categoryId == _category) && matchesPerson(p, query, directorates)).toList();
    final groups = [
      for (final c in categories)
        if (visible.any((p) => p.categoryId == c.id)) (c, visible.where((p) => p.categoryId == c.id).toList()),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DaylightBackground(
        clock: clock,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final pad = box.maxWidth < 600 ? Space.m : Space.xl;
              return CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(pad, Space.l, pad, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              IconButton(
                                tooltip: l.back,
                                onPressed: () => context.go('/'),
                                icon: Icon(ar ? Icons.arrow_forward : Icons.arrow_back, color: Palette.gold),
                              ),
                              const SizedBox(width: Space.s),
                              const BrandMark(size: 26),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Text(l.directoryTitle, style: text.headlineMedium, overflow: TextOverflow.ellipsis),
                              ),
                              const Spacer(),
                              if (box.maxWidth >= 600) ...[
                                SunArc(time: now, semanticLabel: l.sunArcLabel(hhmm)),
                                const SizedBox(width: Space.s),
                              ],
                              Text(hhmm, style: text.titleLarge),
                            ],
                          ),
                          const SizedBox(height: Space.l),
                          TextField(
                            controller: _search,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: l.searchHint,
                              prefixIcon: const Icon(Icons.search, color: Palette.gold),
                              suffixIcon: query.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: l.close,
                                      icon: const Icon(Icons.close, color: Palette.muted),
                                      onPressed: () => setState(_search.clear),
                                    ),
                            ),
                          ),
                          const SizedBox(height: Space.m),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _Chip(label: l.allCategories, selected: _category == null, onTap: () => setState(() => _category = null)),
                                for (final c in categories)
                                  _Chip(
                                    label: ar ? c.nameAr : c.nameFr,
                                    selected: _category == c.id,
                                    onTap: () => setState(() => _category = _category == c.id ? null : c.id),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: Space.s),
                          Text(l.peopleCount(visible.length), style: text.bodySmall?.copyWith(color: Palette.muted)),
                        ],
                      ),
                    ),
                  ),
                  if (visible.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text(l.noResults, style: text.bodyLarge?.copyWith(color: Palette.muted)),
                      ),
                    ),
                  for (final (cat, members) in groups) ...[
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(pad, Space.l, pad, Space.m),
                      sliver: SliverToBoxAdapter(child: SectionLabel(ar ? cat.nameAr : cat.nameFr, color: Palette.gold)),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: pad),
                      sliver: SliverGrid(
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 280,
                          mainAxisExtent: 250,
                          mainAxisSpacing: Space.m,
                          crossAxisSpacing: Space.m,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, i) => PersonCard(person: members[i], directorate: directorates[members[i].directorateId]),
                          childCount: members.length,
                        ),
                      ),
                    ),
                  ],
                  const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: Space.s),
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Radii.chip),
          child: Container(
            constraints: const BoxConstraints(minHeight: kMinTouch),
            padding: const EdgeInsets.symmetric(horizontal: Space.m),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? Palette.selected : null,
              borderRadius: BorderRadius.circular(Radii.chip),
              border: Border.all(color: selected ? Palette.gold : Palette.line),
            ),
            child: Text(label, style: TextStyle(color: selected ? Palette.gold : Palette.text, fontSize: 14)),
          ),
        ),
      ),
    );
  }
}

/// One person: portrait in a gold ring, name, function, directorate.
class PersonCard extends StatelessWidget {
  const PersonCard({super.key, required this.person, this.directorate});

  final Person person;
  final Directorate? directorate;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final photo = photoProvider(person.photoUrl);
    return Semantics(
      button: true,
      label: '${person.fullName}, ${ar ? person.titleAr : person.titleFr}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.card),
        onTap: () => showPersonDetails(context, person, directorate),
        child: GlassCard(
          padding: const EdgeInsets.all(Space.m),
          child: Column(
            children: [
              GoldAvatar(initials: person.initials, size: 96, photo: photo),
              const SizedBox(height: Space.m),
              Text(
                person.fullName,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.titleLarge?.copyWith(height: 1.15),
              ),
              const SizedBox(height: Space.xs),
              Text(
                ar ? person.titleAr : person.titleFr,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(color: Palette.gold),
              ),
              if (directorate != null) ...[
                const Spacer(),
                Text(
                  ar ? directorate!.nameAr : directorate!.nameFr,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(color: Palette.muted, fontSize: 13),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showPersonDetails(BuildContext context, Person person, Directorate? directorate) {
  final l = AppLocalizations.of(context);
  final text = Theme.of(context).textTheme;
  final ar = Localizations.localeOf(context).languageCode == 'ar';
  final photo = photoProvider(person.photoUrl);
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xCC03130E),
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: GlassCard(
          highlight: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GoldAvatar(initials: person.initials, size: 140, photo: photo),
              const SizedBox(height: Space.l),
              Text(person.fullName, textAlign: TextAlign.center, style: text.headlineMedium),
              const SizedBox(height: Space.s),
              Text(
                ar ? person.titleAr : person.titleFr,
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(color: Palette.gold),
              ),
              if (directorate != null) ...[
                const SizedBox(height: Space.xs),
                Text(
                  ar ? directorate.nameAr : directorate.nameFr,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(color: Palette.muted),
                ),
              ],
              if (person.office != null || person.extension != null) ...[
                const SizedBox(height: Space.l),
                const Divider(color: Palette.line),
                const SizedBox(height: Space.s),
                Wrap(
                  spacing: Space.xl,
                  runSpacing: Space.s,
                  alignment: WrapAlignment.center,
                  children: [
                    if (person.office != null) _Fact(label: l.officeLabel, value: person.office!),
                    if (person.extension != null) _Fact(label: l.extensionLabel, value: person.extension!),
                  ],
                ),
              ],
              const SizedBox(height: Space.l),
              PillButton(label: l.close, kind: PillKind.ghost, onPressed: () => Navigator.of(context).pop()),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        SectionLabel(label),
        const SizedBox(height: Space.xs),
        Text(value, style: text.titleMedium),
      ],
    );
  }
}
