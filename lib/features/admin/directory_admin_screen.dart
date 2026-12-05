import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/photo.dart';
import '../../core/theme/daylight.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

final _allPeopleProvider = StreamProvider<List<Person>>((ref) => ref.watch(directoryRepositoryProvider).watchPeople(includeInactive: true));
final _categoriesProvider = StreamProvider<List<StaffCategory>>((ref) => ref.watch(directoryRepositoryProvider).watchCategories());
final _directoratesProvider = StreamProvider<List<Directorate>>((ref) => ref.watch(directoryRepositoryProvider).watchDirectorates());

/// Default role for a person filed under a directory category.
Role roleForCategory(String categoryId) => switch (categoryId) {
  'sg' => Role.secretaryGeneral,
  'director' => Role.director,
  'deputy' => Role.deputyDirector,
  'mission' => Role.chargeDeMission,
  _ => Role.adviser,
};

/// Dashboard space where the secretariat and the super-admin keep the
/// directory up to date: people, photos and categories. Kept deliberately
/// simple: one list, one form, no technical words.
class DirectoryAdminScreen extends ConsumerWidget {
  const DirectoryAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: DaylightBackground(
          clock: ref.watch(clockProvider),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Space.m, Space.l, Space.m, 0),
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
                          Expanded(
                            child: Text(l.manageDirectory, style: text.headlineMedium, overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.m),
                      TabBar(
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
                        indicatorColor: Palette.gold,
                        labelColor: Palette.gold,
                        unselectedLabelColor: Palette.muted,
                        dividerColor: Palette.line,
                        tabs: [
                          Tab(text: l.peopleTab),
                          Tab(text: l.categoriesTab),
                        ],
                      ),
                      const SizedBox(height: Space.m),
                      const Expanded(
                        child: Material(
                          type: MaterialType.transparency,
                          child: TabBarView(children: [_PeopleTab(), _CategoriesTab()]),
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

class _PeopleTab extends ConsumerWidget {
  const _PeopleTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final people = ref.watch(_allPeopleProvider).value ?? const <Person>[];
    final categories = {for (final c in ref.watch(_categoriesProvider).value ?? const <StaffCategory>[]) c.id: c};
    final repo = ref.read(directoryRepositoryProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PillButton(label: l.addPerson, icon: const Icon(Icons.add, size: 20), onPressed: () => showPersonEditor(context, ref, null)),
        const SizedBox(height: Space.m),
        Expanded(
          child: ListView.separated(
            itemCount: people.length,
            separatorBuilder: (_, _) => const Divider(color: Palette.line, height: 1),
            itemBuilder: (context, i) {
              final p = people[i];
              final cat = categories[p.categoryId];
              return Opacity(
                opacity: p.active ? 1 : .5,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: Space.xs),
                  leading: GoldAvatar(initials: p.initials, size: 48, photo: photoProvider(p.photoUrl)),
                  title: Text(p.fullName, style: text.titleMedium),
                  subtitle: Text(
                    [ar ? p.titleAr : p.titleFr, if (cat != null) (ar ? cat.nameAr : cat.nameFr)].join(' · '),
                    style: text.bodySmall?.copyWith(color: Palette.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Tooltip(
                        message: l.activeLabel,
                        child: Switch(value: p.active, activeThumbColor: Palette.gold, onChanged: (v) => repo.setActive(p.id, v)),
                      ),
                      IconButton(
                        tooltip: l.edit,
                        icon: const Icon(Icons.edit_outlined, color: Palette.gold),
                        onPressed: () => showPersonEditor(context, ref, p),
                      ),
                    ],
                  ),
                  onTap: () => showPersonEditor(context, ref, p),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Add or edit one person. [person] null = new person.
Future<void> showPersonEditor(BuildContext context, WidgetRef ref, Person? person) => showDialog<void>(
  context: context,
  barrierColor: const Color(0xCC03130E),
  builder: (_) => _PersonEditor(person: person, ref: ref),
);

class _PersonEditor extends StatefulWidget {
  const _PersonEditor({required this.person, required this.ref});

  final Person? person;
  final WidgetRef ref;

  @override
  State<_PersonEditor> createState() => _PersonEditorState();
}

class _PersonEditorState extends State<_PersonEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.person?.fullName);
  late final _titleFr = TextEditingController(text: widget.person?.titleFr);
  late final _titleAr = TextEditingController(text: widget.person?.titleAr);
  late final _office = TextEditingController(text: widget.person?.office);
  late final _extension = TextEditingController(text: widget.person?.extension);
  late String? _category = widget.person?.categoryId;
  late String? _directorate = widget.person?.directorateId;
  late String? _photo = widget.person?.photoUrl;
  String? _photoError;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _titleFr, _titleAr, _office, _extension]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final l = AppLocalizations.of(context);
    try {
      final uri = await pickPortrait();
      if (uri != null) {
        setState(() {
          _photo = uri;
          _photoError = null;
        });
      }
    } on FormatException {
      setState(() => _photoError = l.photoError);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final old = widget.person;
    String? opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final person = Person(
      id: old?.id ?? 'p-${DateTime.now().millisecondsSinceEpoch}',
      fullName: _name.text.trim(),
      titleFr: _titleFr.text.trim(),
      titleAr: _titleAr.text.trim(),
      categoryId: _category!,
      role: old?.role ?? roleForCategory(_category!),
      directorateId: _directorate,
      photoUrl: _photo,
      office: opt(_office),
      extension: opt(_extension),
      canBeSummoned: old?.canBeSummoned ?? true,
      active: old?.active ?? true,
    );
    await widget.ref.read(directoryRepositoryProvider).savePerson(person);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final categories = widget.ref.watch(_categoriesProvider).value ?? const <StaffCategory>[];
    final directorates = widget.ref.watch(_directoratesProvider).value ?? const <Directorate>[];
    String? required(String? v) => (v == null || v.trim().isEmpty) ? l.requiredField : null;
    final initials = Person(id: '', fullName: _name.text, titleFr: '', titleAr: '', categoryId: '', role: Role.adviser).initials;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(Space.m),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: GlassCard(
          highlight: true,
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.person == null ? l.addPerson : l.editPerson, style: text.headlineSmall),
                  const SizedBox(height: Space.l),
                  Row(
                    children: [
                      GoldAvatar(initials: initials, size: 96, photo: photoProvider(_photo)),
                      const SizedBox(width: Space.l),
                      Expanded(
                        child: Wrap(
                          spacing: Space.s,
                          runSpacing: Space.s,
                          children: [
                            PillButton(label: l.choosePhoto, kind: PillKind.outline, height: 44, onPressed: _pickPhoto),
                            if (_photo != null)
                              PillButton(
                                label: l.removePhoto,
                                kind: PillKind.ghost,
                                height: 44,
                                onPressed: () => setState(() => _photo = null),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (_photoError != null) ...[
                    const SizedBox(height: Space.s),
                    Text(_photoError!, style: text.bodySmall?.copyWith(color: Palette.alert)),
                  ],
                  const SizedBox(height: Space.m),
                  TextFormField(
                    controller: _name,
                    decoration: InputDecoration(labelText: l.fullNameLabel),
                    validator: required,
                    onChanged: (_) => setState(() {}),
                  ),
                  TextFormField(
                    controller: _titleFr,
                    decoration: InputDecoration(labelText: l.titleFrLabel),
                    validator: required,
                  ),
                  TextFormField(
                    controller: _titleAr,
                    textDirection: TextDirection.rtl,
                    decoration: InputDecoration(labelText: l.titleArLabel),
                    validator: required,
                  ),
                  const SizedBox(height: Space.s),
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: InputDecoration(labelText: l.categoryLabel),
                    dropdownColor: Palette.night,
                    isExpanded: true,
                    items: [for (final c in categories) DropdownMenuItem(value: c.id, child: Text(ar ? c.nameAr : c.nameFr))],
                    validator: required,
                    onChanged: (v) => setState(() => _category = v),
                  ),
                  DropdownButtonFormField<String?>(
                    initialValue: _directorate,
                    decoration: InputDecoration(labelText: l.directorateLabel),
                    dropdownColor: Palette.night,
                    isExpanded: true,
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.noneOption)),
                      for (final d in directorates) DropdownMenuItem(value: d.id, child: Text(ar ? d.nameAr : d.nameFr)),
                    ],
                    onChanged: (v) => setState(() => _directorate = v),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _office,
                          decoration: InputDecoration(labelText: l.officeLabel),
                        ),
                      ),
                      const SizedBox(width: Space.m),
                      Expanded(
                        child: TextFormField(
                          controller: _extension,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(labelText: l.extensionLabel),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.l),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: Space.s,
                    runSpacing: Space.s,
                    children: [
                      PillButton(label: l.cancel, kind: PillKind.ghost, onPressed: () => Navigator.of(context).pop()),
                      PillButton(label: l.save, onPressed: _busy ? null : _save),
                    ],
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

class _CategoriesTab extends ConsumerWidget {
  const _CategoriesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final cats = ref.watch(_categoriesProvider).value ?? const <StaffCategory>[];
    final people = ref.watch(_allPeopleProvider).value ?? const <Person>[];
    final repo = ref.read(directoryRepositoryProvider);

    Future<void> swap(int i, int j) async {
      final a = cats[i], b = cats[j];
      await repo.saveCategory(StaffCategory(id: a.id, nameFr: a.nameFr, nameAr: a.nameAr, order: b.order));
      await repo.saveCategory(StaffCategory(id: b.id, nameFr: b.nameFr, nameAr: b.nameAr, order: a.order));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PillButton(
          label: l.addCategory,
          icon: const Icon(Icons.add, size: 20),
          onPressed: () => _showCategoryEditor(context, ref, null, cats.isEmpty ? 0 : cats.last.order + 1),
        ),
        const SizedBox(height: Space.m),
        Expanded(
          child: ListView.separated(
            itemCount: cats.length,
            separatorBuilder: (_, _) => const Divider(color: Palette.line, height: 1),
            itemBuilder: (context, i) {
              final c = cats[i];
              final count = people.where((p) => p.categoryId == c.id).length;
              return ListTile(
                title: Text(c.nameFr, style: text.titleMedium),
                subtitle: Text('${c.nameAr} · ${l.peopleCount(count)}', style: text.bodySmall?.copyWith(color: Palette.muted)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: l.moveUp,
                      icon: const Icon(Icons.arrow_upward, color: Palette.gold),
                      onPressed: i == 0 ? null : () => swap(i, i - 1),
                    ),
                    IconButton(
                      tooltip: l.moveDown,
                      icon: const Icon(Icons.arrow_downward, color: Palette.gold),
                      onPressed: i == cats.length - 1 ? null : () => swap(i, i + 1),
                    ),
                    IconButton(
                      tooltip: l.edit,
                      icon: const Icon(Icons.edit_outlined, color: Palette.gold),
                      onPressed: () => _showCategoryEditor(context, ref, c, c.order),
                    ),
                    IconButton(
                      tooltip: l.deleteCategory,
                      icon: const Icon(Icons.delete_outline, color: Palette.alert),
                      onPressed: () {
                        if (count > 0) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.categoryInUse)));
                        } else {
                          repo.deleteCategory(c.id);
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

Future<void> _showCategoryEditor(BuildContext context, WidgetRef ref, StaffCategory? cat, int order) {
  final fr = TextEditingController(text: cat?.nameFr);
  final arName = TextEditingController(text: cat?.nameAr);
  final form = GlobalKey<FormState>();
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xCC03130E),
    builder: (context) {
      final l = AppLocalizations.of(context);
      String? required(String? v) => (v == null || v.trim().isEmpty) ? l.requiredField : null;
      return Dialog(
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: GlassCard(
            highlight: true,
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(cat == null ? l.addCategory : l.editCategory, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: Space.m),
                  TextFormField(
                    controller: fr,
                    decoration: InputDecoration(labelText: l.nameFrLabel),
                    validator: required,
                  ),
                  TextFormField(
                    controller: arName,
                    textDirection: TextDirection.rtl,
                    decoration: InputDecoration(labelText: l.nameArLabel),
                    validator: required,
                  ),
                  const SizedBox(height: Space.l),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: Space.s,
                    children: [
                      PillButton(label: l.cancel, kind: PillKind.ghost, onPressed: () => Navigator.of(context).pop()),
                      PillButton(
                        label: l.save,
                        onPressed: () async {
                          if (!form.currentState!.validate()) return;
                          await ref
                              .read(directoryRepositoryProvider)
                              .saveCategory(
                                StaffCategory(
                                  id: cat?.id ?? 'c-${DateTime.now().millisecondsSinceEpoch}',
                                  nameFr: fr.text.trim(),
                                  nameAr: arName.text.trim(),
                                  order: order,
                                ),
                              );
                          if (context.mounted) Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
