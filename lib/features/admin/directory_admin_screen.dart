import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/boxes.dart';

import '../../core/theme/phosphor.dart';

import '../../app/admin.dart';
import '../../app/providers.dart';
import '../../app/structure.dart';
import '../../core/photo.dart';
import '../staff/audiences_screen.dart' show PhotoApprovals;
import '../../core/widgets/app_shell.dart';
import '../directory/directory_screen.dart' show matchesPerson;
import '../../core/theme/tokens.dart';
import '../../core/widgets/select.dart';
import '../../core/widgets/ui.dart';
import '../../core/refusal.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../../core/widgets/modal.dart';

final _allPeopleProvider = StreamProvider<List<Person>>(
  (ref) =>
      ref.watch(directoryRepositoryProvider).watchPeople(includeInactive: true),
);
final _categoriesProvider = StreamProvider<List<StaffCategory>>(
  (ref) => ref.watch(directoryRepositoryProvider).watchCategories(),
);
final _directoratesProvider = StreamProvider<List<Directorate>>(
  (ref) => ref.watch(directoryRepositoryProvider).watchDirectorates(),
);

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
/// simple: one table, one form, no technical words.
class DirectoryAdminScreen extends ConsumerStatefulWidget {
  const DirectoryAdminScreen({super.key});

  @override
  ConsumerState<DirectoryAdminScreen> createState() =>
      _DirectoryAdminScreenState();
}

class _DirectoryAdminScreenState extends ConsumerState<DirectoryAdminScreen> {
  int _tab = 0;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cats =
        ref.watch(_categoriesProvider).value ?? const <StaffCategory>[];
    return AppShell(
      location: '/admin/directory',
      title: l.navManageDirectory,
      subtitle: l.manageSubtitle,
      actions: [
        SizedBox(
          width: 300,
          child: Segmented<int>(
            segments: [
              Segment(0, l.peopleTab, icon: PhosphorIconsBold.usersThree),
              Segment(1, l.categoriesTab, icon: PhosphorIconsBold.squaresFour),
            ],
            value: _tab,
            onChanged: (v) => setState(() => _tab = v),
          ),
        ),
        if (_tab == 0)
          SearchField(
            controller: _search,
            hint: l.filterSearchPeople,
            width: 340,
            onChanged: (_) => setState(() {}),
          ),
        if (_tab == 0)
          PillButton(
            label: l.addPerson,
            icon: Icon(PhosphorIconsBold.plus, size: 20),
            onPressed: () => showPersonEditor(context, ref, null),
          )
        else
          PillButton(
            label: l.addCategory,
            icon: Icon(PhosphorIconsBold.plus, size: 20),
            onPressed: () => _showCategoryEditor(
              context,
              ref,
              null,
              cats.isEmpty ? 0 : cats.last.order + 1,
            ),
          ),
      ],
      child: Padding(
        padding: EdgeInsets.only(bottom: Space.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PhotoApprovals(),
            Expanded(
              child: _tab == 0
                  ? _PeopleTable(query: _search.text)
                  : const _CategoriesTable(),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeopleTable extends ConsumerWidget {
  const _PeopleTable({required this.query});
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final categories = {
      for (final c
          in ref.watch(_categoriesProvider).value ?? const <StaffCategory>[])
        c.id: c,
    };
    final directorates = {
      for (final d
          in ref.watch(_directoratesProvider).value ?? const <Directorate>[])
        d.id: d,
    };
    final people = (ref.watch(_allPeopleProvider).value ?? const <Person>[])
        .where((p) => matchesPerson(p, query, directorates))
        .toList();
    final repo = ref.read(directoryRepositoryProvider);

    return TableFrame(
      columns: [
        TCol(l.colPerson, flex: 4),
        TCol(l.colCategory, flex: 2, minWidth: 720),
        TCol(l.colDirectorate, flex: 3, minWidth: 980),
        TCol(l.colStatus, flex: 2, minWidth: 560),
        TCol(l.colActions, flex: 1, end: true),
      ],
      rowCount: people.length,
      empty: Text(
        l.noResults,
        style: text.bodyMedium?.copyWith(color: Palette.muted),
      ),
      onTapRow: (r) => showPersonEditor(context, ref, people[r]),
      cell: (context, r, c) {
        final p = people[r];
        switch (c) {
          case 0:
            return Opacity(
              opacity: p.active ? 1 : .55,
              child: Row(
                children: [
                  GoldAvatar(
                    initials: p.initials,
                    size: 48,
                    photo: photoProvider(p.photoUrl),
                  ),
                  const SizedBox(width: Space.m),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        NameText(p.fullName, style: text.titleMedium),
                        Text(
                          ar ? p.titleAr : p.titleFr,
                          style: text.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          case 1:
            final cat = categories[p.categoryId];
            return Pill(
              label: cat == null ? '—' : (ar ? cat.nameAr : cat.nameFr),
            );
          case 2:
            final d = directorates[p.directorateId];
            return Text(
              d == null ? '—' : (ar ? d.nameAr : d.nameFr),
              style: text.bodySmall,
              maxLines: 2,
            );
          case 3:
            return Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(99),
                onTap: () {
                  if (p.active) {
                    ref
                        .read(auditProvider)
                        .record(AuditAction.personArchived, p.fullName);
                  }
                  repo.setActive(p.id, !p.active);
                },
                child: Pill(
                  label: p.active ? l.statusVisible : l.statusHidden,
                  icon: p.active
                      ? PhosphorIconsBold.eye
                      : PhosphorIconsBold.eyeSlash,
                  color: p.active ? Palette.ok : Palette.muted,
                  filled: p.active,
                ),
              ),
            );
          default:
            return IconButton(
              tooltip: l.edit,
              icon: Icon(PhosphorIconsBold.pencilSimple, color: Palette.gold),
              onPressed: () => showPersonEditor(context, ref, p),
            );
        }
      },
    );
  }
}

class _CategoriesTable extends ConsumerWidget {
  const _CategoriesTable();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final cats =
        ref.watch(_categoriesProvider).value ?? const <StaffCategory>[];
    final people = ref.watch(_allPeopleProvider).value ?? const <Person>[];
    final repo = ref.read(directoryRepositoryProvider);

    Future<void> swap(int i, int j) async {
      final a = cats[i], b = cats[j];
      await repo.saveCategory(
        StaffCategory(
          id: a.id,
          nameFr: a.nameFr,
          nameAr: a.nameAr,
          order: b.order,
        ),
      );
      await repo.saveCategory(
        StaffCategory(
          id: b.id,
          nameFr: b.nameFr,
          nameAr: b.nameAr,
          order: a.order,
        ),
      );
    }

    return TableFrame(
      columns: [
        TCol(l.nameFrLabel, flex: 3),
        TCol(l.nameArLabel, flex: 3, minWidth: 640),
        TCol(l.peopleTab, flex: 2, minWidth: 520),
        TCol(l.colActions, flex: 3, end: true),
      ],
      rowCount: cats.length,
      onTapRow: (r) =>
          _showCategoryEditor(context, ref, cats[r], cats[r].order),
      cell: (context, i, col) {
        final c = cats[i];
        final count = people.where((p) => p.categoryId == c.id).length;
        return switch (col) {
          0 => Text(c.nameFr, style: text.titleMedium),
          1 => Text(
            c.nameAr,
            style: text.titleMedium?.copyWith(fontFamily: Fonts.arabic),
            textDirection: TextDirection.rtl,
          ),
          2 => Text(l.peopleCount(count), style: text.bodySmall),
          _ => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: l.moveUp,
                icon: Icon(PhosphorIconsBold.arrowUp, color: Palette.gold),
                onPressed: i == 0 ? null : () => swap(i, i - 1),
              ),
              IconButton(
                tooltip: l.moveDown,
                icon: Icon(PhosphorIconsBold.arrowDown, color: Palette.gold),
                onPressed: i == cats.length - 1 ? null : () => swap(i, i + 1),
              ),
              IconButton(
                tooltip: l.edit,
                icon: Icon(PhosphorIconsBold.pencilSimple, color: Palette.gold),
                onPressed: () => _showCategoryEditor(context, ref, c, c.order),
              ),
              IconButton(
                tooltip: l.deleteCategory,
                icon: Icon(PhosphorIconsBold.trash, color: Palette.alert),
                onPressed: () {
                  if (count > 0) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(l.categoryInUse)));
                  } else {
                    repo.deleteCategory(c.id);
                  }
                },
              ),
            ],
          ),
        };
      },
    );
  }
}

/// Add or edit one person. [person] null = new person.
Future<void> showPersonEditor(
  BuildContext context,
  WidgetRef ref,
  Person? person,
) => showAppDialog<void>(
  context: context,
  barrierColor: Palette.scrim,
  builder: (_) => _PersonEditor(person: person),
);

class _PersonEditor extends ConsumerStatefulWidget {
  const _PersonEditor({required this.person});

  final Person? person;

  @override
  ConsumerState<_PersonEditor> createState() => _PersonEditorState();
}

class _PersonEditorState extends ConsumerState<_PersonEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.person?.fullName);
  late final _titleFr = TextEditingController(text: widget.person?.titleFr);
  late final _titleAr = TextEditingController(text: widget.person?.titleAr);
  late final _office = TextEditingController(text: widget.person?.office);
  late final _extension = TextEditingController(text: widget.person?.extension);
  late String? _category = widget.person?.categoryId;
  late String? _directorate = widget.person?.directorateId;
  late String? _post = widget.person?.postId;
  late String? _photo = widget.person?.photoUrl;
  // Kept as a lookup, not a sentence, so it follows a language switch.
  String Function(AppLocalizations)? _photoError;
  late bool _withSg = widget.person?.attachedTo == Office.sg.hostId;
  bool _busy = false;

  bool get _adviser =>
      (widget.person?.role ??
          (_category == null ? null : roleForCategory(_category!))) ==
      Role.adviser;

  /// The official post brings its own words, category and directorate.
  void _choosePost(OpenPost? p) => setState(() {
    _post = p?.post.id;
    if (p == null) return;
    _titleFr.text = p.post.titleFr;
    _titleAr.text = p.post.titleAr;
    _category = p.post.categoryId;
    _directorate = p.directorate.id;
  });

  @override
  void dispose() {
    for (final c in [_name, _titleFr, _titleAr, _office, _extension]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final uri = await pickPortrait();
      if (uri != null) {
        setState(() {
          _photo = uri;
          _photoError = null;
        });
      }
    } on FormatException {
      setState(() => _photoError = (l) => l.photoError);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final old = widget.person;
    String? opt(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    final person = Person(
      id: old?.id ?? 'p-${DateTime.now().millisecondsSinceEpoch}',
      fullName: _name.text.trim(),
      titleFr: _titleFr.text.trim(),
      titleAr: _titleAr.text.trim(),
      categoryId: _category!,
      role: old?.role ?? roleForCategory(_category!),
      directorateId: _directorate,
      postId: _post,
      photoUrl: _photo,
      office: opt(_office),
      extension: opt(_extension),
      canBeSummoned: old?.canBeSummoned ?? true,
      active: old?.active ?? true,
      attachedTo: _adviser && _withSg ? Office.sg.hostId : null,
      version: old?.version,
    );
    await ref.read(directoryRepositoryProvider).savePerson(person).whenRefused(
      () {
        if (mounted) setState(() => _busy = false);
      },
    );
    ref.read(auditProvider).record(AuditAction.personSaved, person.fullName);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final categories =
        ref.watch(_categoriesProvider).value ?? const <StaffCategory>[];
    final directorates =
        ref.watch(_directoratesProvider).value ?? const <Directorate>[];
    // The posts still free, and the one this person already holds.
    final posts = openPosts(directorates, [
      for (final p in ref.watch(_allPeopleProvider).value ?? const <Person>[])
        if (p.id != widget.person?.id) p,
    ]);
    // Each field says what it is missing.
    String? Function(String?) need(String message) =>
        (v) => (v == null || v.trim().isEmpty) ? message : null;
    final initials = Person(
      id: '',
      fullName: _name.text,
      titleFr: '',
      titleAr: '',
      categoryId: '',
      role: Role.adviser,
    ).initials;

    return Form(
      key: _form,
      child: FormDialog(
        title: widget.person == null ? l.addPerson : l.editPerson,
        icon: widget.person == null
            ? PhosphorIconsBold.userPlus
            : PhosphorIconsBold.pencilSimple,
        maxWidth: 620,
        actions: [
          PillButton(
            label: l.cancel,
            kind: PillKind.ghost,
            onPressed: () => Navigator.of(context).pop(),
          ),
          PillButton(
            label: l.save,
            icon: const Icon(PhosphorIconsBold.check, size: 18),
            onPressed: _busy ? null : _save,
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                GoldAvatar(
                  initials: initials.isEmpty ? '?' : initials,
                  size: 104,
                  photo: photoProvider(_photo),
                ),
                const SizedBox(width: Space.l),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _name.text.isEmpty ? l.fullNameLabel : _name.text,
                        style: text.titleLarge,
                        maxLines: 2,
                      ),
                      const SizedBox(height: Space.s),
                      Wrap(
                        spacing: Space.s,
                        runSpacing: Space.s,
                        children: [
                          PillButton(
                            label: l.choosePhoto,
                            kind: PillKind.outline,
                            height: 42,
                            icon: const Icon(
                              PhosphorIconsBold.camera,
                              size: 18,
                            ),
                            onPressed: _pickPhoto,
                          ),
                          if (_photo != null)
                            PillButton(
                              label: l.removePhoto,
                              kind: PillKind.ghost,
                              height: 42,
                              onPressed: () => setState(() => _photo = null),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_photoError != null) ...[
              const SizedBox(height: Space.s),
              Text(
                _photoError!(l),
                style: text.bodySmall?.copyWith(color: Palette.alert),
              ),
            ],
            const SizedBox(height: Space.l),
            TextFormField(
              controller: _name,
              decoration: InputDecoration(
                labelText: l.fullNameLabel,
                prefixIcon: const Icon(
                  PhosphorIconsBold.identificationBadge,
                  size: 20,
                ),
              ),
              validator: need(l.errFullName),
              onChanged: (_) => setState(() {}),
            ),
            if (posts.isNotEmpty) ...[
              const SizedBox(height: Space.m),
              AppSelect<String?>(
                label: l.postLabel,
                initialValue: _post,
                icon: PhosphorIconsBold.treeStructure,
                searchHint: l.searchHint,
                options: [
                  SelectOption(value: null, label: l.noneOption),
                  for (final p in posts)
                    SelectOption(
                      value: p.post.id,
                      label: ar ? p.post.titleAr : p.post.titleFr,
                    ),
                ],
                onChanged: (v) =>
                    _choosePost(posts.where((p) => p.post.id == v).firstOrNull),
              ),
            ],
            const SizedBox(height: Space.m),
            FieldGroup(
              children: [
                TextFormField(
                  controller: _titleFr,
                  decoration: InputDecoration(labelText: l.titleFrLabel),
                  validator: need(l.errTitleFr),
                ),
                TextFormField(
                  controller: _titleAr,
                  textDirection: TextDirection.rtl,
                  decoration: InputDecoration(labelText: l.titleArLabel),
                  validator: need(l.errTitleAr),
                ),
              ],
            ),
            const SizedBox(height: Space.m),
            Row(
              children: [
                Expanded(
                  child: AppSelect<String?>(
                    key: ValueKey('category-$_post'),
                    label: l.categoryLabel,
                    initialValue: _category,
                    icon: PhosphorIconsBold.tag,
                    options: [
                      for (final c in categories)
                        SelectOption(
                          value: c.id,
                          label: ar ? c.nameAr : c.nameFr,
                        ),
                    ],
                    validator: need(l.errCategory),
                    onChanged: (v) => setState(() => _category = v),
                  ),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: AppSelect<String?>(
                    key: ValueKey('directorate-$_post'),
                    label: l.directorateLabel,
                    initialValue: _directorate,
                    icon: PhosphorIconsBold.buildings,
                    searchHint: l.searchHint,
                    options: [
                      SelectOption(value: null, label: l.noneOption),
                      for (final d in directorates)
                        SelectOption(
                          value: d.id,
                          label: ar ? d.nameAr : d.nameFr,
                        ),
                    ],
                    onChanged: (v) => setState(() => _directorate = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.m),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _office,
                    decoration: InputDecoration(
                      labelText: l.officeLabel,
                      prefixIcon: const Icon(PhosphorIconsBold.door, size: 20),
                    ),
                  ),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: TextFormField(
                    controller: _extension,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: l.extensionLabel,
                      prefixIcon: const Icon(PhosphorIconsBold.phone, size: 20),
                    ),
                  ),
                ),
              ],
            ),
            if (_adviser && ref.watch(moduleOnProvider(AppModule.sgOffice)))
              Padding(
                padding: const EdgeInsets.only(top: Space.s),
                child: Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _withSg,
                    onChanged: (v) => setState(() => _withSg = v),
                    secondary: Icon(
                      PhosphorIconsBold.userCircleGear,
                      color: Palette.text,
                    ),
                    title: Text(l.attachedSg, style: text.titleSmall),
                    subtitle: Text(l.attachedSgHint, style: text.bodySmall),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showCategoryEditor(
  BuildContext context,
  WidgetRef ref,
  StaffCategory? cat,
  int order,
) {
  final fr = TextEditingController(text: cat?.nameFr);
  final arName = TextEditingController(text: cat?.nameAr);
  final form = GlobalKey<FormState>();
  return showAppDialog<void>(
    context: context,
    barrierColor: Palette.scrim,
    builder: (context) {
      final l = AppLocalizations.of(context);
      String? Function(String?) need(String message) =>
          (v) => (v == null || v.trim().isEmpty) ? message : null;
      return Form(
        key: form,
        child: FormDialog(
          title: cat == null ? l.addCategory : l.editCategory,
          icon: PhosphorIconsBold.squaresFour,
          maxWidth: 480,
          actions: [
            PillButton(
              label: l.cancel,
              kind: PillKind.ghost,
              onPressed: () => Navigator.of(context).pop(),
            ),
            PillButton(
              label: l.save,
              icon: const Icon(PhosphorIconsBold.check, size: 18),
              onPressed: () async {
                if (!form.currentState!.validate()) return;
                await ref
                    .read(directoryRepositoryProvider)
                    .saveCategory(
                      StaffCategory(
                        id:
                            cat?.id ??
                            'c-${DateTime.now().millisecondsSinceEpoch}',
                        nameFr: fr.text.trim(),
                        nameAr: arName.text.trim(),
                        order: order,
                      ),
                    );
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
          ],
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FieldGroup(
                children: [
                  TextFormField(
                    controller: fr,
                    decoration: InputDecoration(labelText: l.nameFrLabel),
                    validator: need(l.errNameFr),
                  ),
                  TextFormField(
                    controller: arName,
                    textDirection: TextDirection.rtl,
                    decoration: InputDecoration(labelText: l.nameArLabel),
                    validator: need(l.errNameAr),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
