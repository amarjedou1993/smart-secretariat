import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/photo.dart';
import '../../core/widgets/app_shell.dart';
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
    final people = ref.watch(_peopleProvider).value ?? const <Person>[];
    final categories = ref.watch(_categoriesProvider).value ?? const <StaffCategory>[];
    final directorates = {for (final d in ref.watch(_directoratesProvider).value ?? const <Directorate>[]) d.id: d};

    final query = _search.text;
    final matching = people.where((p) => matchesPerson(p, query, directorates)).toList();
    final visible = matching.where((p) => _category == null || p.categoryId == _category).toList();
    final groups = [
      for (final c in categories)
        if (visible.any((p) => p.categoryId == c.id)) (c, visible.where((p) => p.categoryId == c.id).toList()),
    ];

    return AppShell(
      location: '/directory',
      title: l.directoryTitle,
      subtitle: l.directorySubtitle,
      actions: [SearchField(controller: _search, hint: l.searchHint, width: 520, onChanged: (_) => setState(() {}))],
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
                      onTap: () => setState(() => _category = _category == c.id ? null : c.id),
                    ),
                ],
              ),
            ),
          ),
          if (visible.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person_search_outlined, size: 48, color: Palette.cardBorder),
                    const SizedBox(height: Space.m),
                    Text(l.noResults, style: text.bodyLarge?.copyWith(color: Palette.muted)),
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
                    Text(ar ? cat.nameAr : cat.nameFr, style: text.headlineSmall),
                    const SizedBox(width: Space.m),
                    Text('${members.length}', style: text.bodySmall?.copyWith(color: Palette.gold)),
                    const SizedBox(width: Space.m),
                    const Expanded(child: Divider(color: Palette.line)),
                  ],
                ),
              ),
            ),
            SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 300,
                mainAxisExtent: 300,
                mainAxisSpacing: Space.m,
                crossAxisSpacing: Space.m,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) => PersonCard(person: members[i], directorate: directorates[members[i].directorateId]),
                childCount: members.length,
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: Space.xl)),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.count, required this.selected, required this.onTap});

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
                color: selected ? Palette.gold : const Color(0x0DFFFFFF),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: selected ? Palette.gold : Palette.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(color: selected ? Palette.night : Palette.text, fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    constraints: const BoxConstraints(minWidth: 26),
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      color: selected ? const Color(0x33000000) : Palette.selected,
                    ),
                    child: Text(
                      '$count',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? Palette.night : Palette.gold),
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

/// One person: portrait in a gold ring, name, function, directorate.
class PersonCard extends StatefulWidget {
  const PersonCard({super.key, required this.person, this.directorate});

  final Person person;
  final Directorate? directorate;

  @override
  State<PersonCard> createState() => _PersonCardState();
}

class _PersonCardState extends State<PersonCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final person = widget.person;
    final directorate = widget.directorate;
    return Semantics(
      button: true,
      label: '${person.fullName}, ${ar ? person.titleAr : person.titleFr}',
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: () => showPersonDetails(context, person, directorate),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(0, _hover ? -4 : 0, 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.card),
              border: Border.all(color: _hover ? Palette.gold : Palette.line),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x1AD4B25A), Color(0x08FFFFFF), Color(0x03FFFFFF)],
                stops: [0, .45, 1],
              ),
              boxShadow: [if (_hover) const BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 12))],
            ),
            padding: const EdgeInsets.fromLTRB(Space.m, Space.l, Space.m, Space.m),
            child: Column(
              children: [
                GoldAvatar(initials: person.initials, size: 112, photo: photoProvider(person.photoUrl)),
                const SizedBox(height: Space.m),
                Text(
                  person.fullName,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleLarge?.copyWith(fontSize: 22, height: 1.1),
                ),
                const SizedBox(height: 6),
                Text(
                  ar ? person.titleAr : person.titleFr,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(color: Palette.gold, fontSize: 13, height: 1.3),
                ),
                const Spacer(),
                const Divider(color: Palette.line, height: Space.m),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.account_balance_outlined, size: 14, color: Palette.muted),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        directorate == null ? '—' : (ar ? directorate.nameAr : directorate.nameFr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(fontSize: 12),
                      ),
                    ),
                    if (person.extension != null) ...[
                      const SizedBox(width: Space.s),
                      const Icon(Icons.call_outlined, size: 14, color: Palette.muted),
                      const SizedBox(width: 4),
                      Text(person.extension!, style: text.bodySmall?.copyWith(fontSize: 12)),
                    ],
                  ],
                ),
              ],
            ),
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
