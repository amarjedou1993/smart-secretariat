import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/app_menu.dart';
import '../../core/widgets/boxes.dart';

import '../../core/theme/app_icons.dart';

import '../../app/admin.dart';
import '../../app/providers.dart';
import '../../app/structure.dart';
import '../../core/photo.dart';
import '../staff/audiences_screen.dart' show PhotoApprovals;
import '../../core/widgets/app_shell.dart';
import '../directory/directory_screen.dart' show foldForSearch, matchesPerson;
import '../../core/theme/tokens.dart';
import '../../core/widgets/select.dart';
import '../../core/widgets/ui.dart';
import '../../core/refusal.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart' show EmptyState, SectionHeading;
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
    final phone = isPhoneWidth(context);
    final tools = [
      SizedBox(
        width: phone ? 200 : 300,
        child: Segmented<int>(
          segments: [
            Segment(0, l.peopleTab, icon: phone ? null : AppIcons.usersThree),
            Segment(
              1,
              l.categoriesTab,
              icon: phone ? null : AppIcons.squaresFour,
            ),
          ],
          value: _tab,
          onChanged: (v) => setState(() => _tab = v),
        ),
      ),
      if (_tab == 0) ...[
        SearchField(
          controller: _search,
          hint: l.filterSearchPeople,
          // Beside the switch, on the one line of a phone on its side.
          width: isLowScreen(context) ? 160 : 340,
          onChanged: (_) => setState(() {}),
        ),
        PillButton(
          label: l.addPerson,
          icon: const Icon(AppIcons.userPlus, size: 20),
          onPressed: () => showPersonEditor(context, ref, null),
        ),
      ] else
        PillButton(
          label: l.addCategory,
          icon: const Icon(AppIcons.plus, size: 20),
          onPressed: () => _showCategoryEditor(
            context,
            ref,
            null,
            cats.isEmpty ? 0 : cats.last.order + 1,
          ),
        ),
    ];
    return AppShell(
      location: '/admin/directory',
      title: l.navManageDirectory,
      subtitle: l.manageSubtitle,
      actions: phone ? const [] : tools,
      child: phone
          ? PageListView(
              padding: EdgeInsets.only(bottom: pageEndPadding(context)),
              children: [
                const PhotoApprovals(),
                PageTools(tools),
                if (_tab == 0)
                  _PhonePeople(query: _search.text)
                else
                  const _PhoneCategories(),
              ],
            )
          : Padding(
              padding: const EdgeInsets.only(bottom: Space.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const PhotoApprovals(),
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

/// The directory on a phone: everyone in one box, a tap opens the card.
class _PhonePeople extends ConsumerWidget {
  const _PhonePeople({required this.query});
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final directorates = {
      for (final d
          in ref.watch(_directoratesProvider).value ?? const <Directorate>[])
        d.id: d,
    };
    final people =
        [
          for (final p
              in ref.watch(_allPeopleProvider).value ?? const <Person>[])
            if (p.role != Role.minister &&
                matchesPerson(p, query, directorates))
              p,
        ]..sort(
          (a, b) =>
              foldForSearch(a.fullName).compareTo(foldForSearch(b.fullName)),
        );
    return BoxSection(
      rows: true,
      heading: SectionHeading(
        label: l.peopleTab,
        count: people.length,
        tone: BoxTone.people,
        icon: AppIconsFill.usersThree,
      ),
      child: people.isEmpty
          ? EmptyState(icon: AppIcons.usersThree, message: l.noResults)
          : ShowMore<Person>(
              key: ValueKey(query),
              items: people,
              pageSize: 12,
              builder: (context, p, i) => GroupedItem(
                index: i,
                child: InkWell(
                  onTap: () => showPersonEditor(context, ref, p),
                  child: Opacity(
                    opacity: p.active ? 1 : .55,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.m,
                        vertical: Space.sm,
                      ),
                      child: Row(
                        children: [
                          GoldAvatar(
                            initials: p.initials,
                            size: 40,
                            photo: photoProvider(p.photoUrl),
                          ),
                          const SizedBox(width: Space.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                NameText(
                                  p.fullName,
                                  maxLines: 2,
                                  style: text.titleMedium?.copyWith(
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  ar ? p.titleAr : p.titleFr,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: Space.sm),
                          Icon(
                            AppIcons.pencilSimple,
                            size: 18,
                            color: Palette.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _PhoneCategories extends ConsumerWidget {
  const _PhoneCategories();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final cats =
        ref.watch(_categoriesProvider).value ?? const <StaffCategory>[];
    final people = ref.watch(_allPeopleProvider).value ?? const <Person>[];
    return BoxSection(
      rows: true,
      heading: SectionHeading(
        label: l.categoriesTab,
        count: cats.length,
        tone: BoxTone.waiting,
        icon: AppIconsFill.tag,
      ),
      child: Column(
        children: [
          for (final (i, c) in cats.indexed)
            GroupedItem(
              index: i,
              child: InkWell(
                onTap: () => _showCategoryEditor(context, ref, c, c.order),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    Space.m,
                    Space.s,
                    Space.s,
                    Space.s,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.nameFr,
                              textDirection: TextDirection.ltr,
                              style: text.titleMedium?.copyWith(fontSize: 15),
                            ),
                            Text(
                              c.nameAr,
                              textDirection: TextDirection.rtl,
                              style: text.bodySmall?.copyWith(
                                fontFamily: Fonts.arabic,
                              ),
                            ),
                            Text(
                              l.peopleCount(
                                people
                                    .where((p) => p.categoryId == c.id)
                                    .length,
                              ),
                              style: text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      _CategoryMenu(cats: cats, index: i),
                    ],
                  ),
                ),
              ),
            ),
        ],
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
      empty: EmptyState(icon: AppIcons.usersThree, message: l.noResults),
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
                  icon: p.active ? AppIcons.eye : AppIcons.eyeSlash,
                  color: p.active ? Palette.ok : Palette.muted,
                  filled: p.active,
                ),
              ),
            );
          default:
            return IconButton(
              tooltip: l.edit,
              icon: Icon(AppIcons.pencilSimple, color: Palette.gold),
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
          _ => _CategoryMenu(cats: cats, index: i),
        };
      },
    );
  }
}

/// One « … » for the four actions, as in Apple's lists.
class _CategoryMenu extends ConsumerWidget {
  const _CategoryMenu({required this.cats, required this.index});
  final List<StaffCategory> cats;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final repo = ref.read(directoryRepositoryProvider);
    final i = index;
    final c = cats[i];
    final count = (ref.watch(_allPeopleProvider).value ?? const <Person>[])
        .where((p) => p.categoryId == c.id)
        .length;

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

    return AppMenu(
      width: 240,
      items: [
        AppMenuItem(
          label: l.edit,
          icon: AppIcons.pencilSimple,
          onTap: () => _showCategoryEditor(context, ref, c, c.order),
        ),
        if (i > 0)
          AppMenuItem(
            label: l.moveUp,
            icon: AppIcons.arrowUp,
            onTap: () => swap(i, i - 1),
          ),
        if (i < cats.length - 1)
          AppMenuItem(
            label: l.moveDown,
            icon: AppIcons.arrowDown,
            onTap: () => swap(i, i + 1),
          ),
        // A category in use stays: its people would have none.
        if (count == 0)
          AppMenuItem(
            label: l.deleteCategory,
            icon: AppIcons.trash,
            destructive: true,
            gapAbove: true,
            onTap: () => repo.deleteCategory(c.id),
          ),
      ],
      builder: (context, toggle) => IconButton(
        tooltip: l.moreActions,
        onPressed: toggle,
        icon: Icon(AppIcons.dotsThree, color: Palette.text),
      ),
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
  late bool _active = widget.person?.active ?? true;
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
      active: _active,
      attachedTo: _adviser && _withSg ? Office.sg.hostId : null,
      version: old?.version,
    );
    await ref.read(directoryRepositoryProvider).savePerson(person).whenRefused(
      () {
        if (mounted) setState(() => _busy = false);
      },
    );
    ref
        .read(auditProvider)
        .record(
          (old?.active ?? true) && !_active
              ? AuditAction.personArchived
              : AuditAction.personSaved,
          person.fullName,
        );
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
        icon: widget.person == null ? AppIcons.userPlus : AppIcons.pencilSimple,
        maxWidth: 620,
        actions: [
          PillButton(
            label: l.cancel,
            kind: PillKind.ghost,
            onPressed: () => Navigator.of(context).pop(),
          ),
          PillButton(
            label: l.save,
            icon: const Icon(AppIcons.check, size: 18),
            onPressed: _busy ? null : _save,
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Portrait and buttons on one line; two buttons go under it on
            // a phone.
            Wrap(
              spacing: Space.m,
              runSpacing: Space.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (_photo == null && _name.text.trim().isEmpty)
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Palette.innerHigh,
                    ),
                    child: Icon(AppIcons.user, size: 34, color: Palette.text),
                  )
                else
                  GoldAvatar(
                    initials: initials,
                    size: 96,
                    photo: photoProvider(_photo),
                  ),
                Wrap(
                  spacing: Space.s,
                  runSpacing: Space.s,
                  children: [
                    PillButton(
                      label: l.choosePhoto,
                      kind: PillKind.outline,
                      icon: const Icon(AppIcons.camera, size: 18),
                      onPressed: _pickPhoto,
                    ),
                    if (_photo != null)
                      PillButton(
                        label: l.removePhoto,
                        kind: PillKind.ghost,
                        onPressed: () => setState(() => _photo = null),
                      ),
                  ],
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
            FieldGroup(
              children: [
                TextFormField(
                  controller: _name,
                  decoration: InputDecoration(labelText: l.fullNameLabel),
                  validator: need(l.errFullName),
                  onChanged: (_) => setState(() {}),
                ),
                if (posts.isNotEmpty)
                  AppSelect<String?>(
                    label: l.postLabel,
                    initialValue: _post,
                    options: [
                      SelectOption(value: null, label: l.noneOption),
                      for (final p in posts)
                        SelectOption(
                          value: p.post.id,
                          label: ar ? p.post.titleAr : p.post.titleFr,
                        ),
                    ],
                    onChanged: (v) => _choosePost(
                      posts.where((p) => p.post.id == v).firstOrNull,
                    ),
                  ),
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
            FieldGroup(
              children: [
                AppSelect<String?>(
                  key: ValueKey('category-$_post'),
                  label: l.categoryLabel,
                  initialValue: _category,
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
                AppSelect<String?>(
                  key: ValueKey('directorate-$_post'),
                  label: l.directorateLabel,
                  initialValue: _directorate,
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
                TextFormField(
                  controller: _office,
                  decoration: InputDecoration(labelText: l.officeLabel),
                ),
                TextFormField(
                  controller: _extension,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: l.extensionLabel),
                ),
              ],
            ),
            if (_adviser && ref.watch(moduleOnProvider(AppModule.sgOffice)))
              Padding(
                padding: const EdgeInsets.only(top: Space.m),
                child: SwitchBox(
                  value: _withSg,
                  onChanged: (v) => setState(() => _withSg = v),
                  title: l.attachedSg,
                  subtitle: l.attachedSgHint,
                ),
              ),
            if (widget.person != null)
              Padding(
                padding: const EdgeInsets.only(top: Space.m),
                child: SwitchBox(
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                  title: l.statusVisible,
                  subtitle: l.personHideHint,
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
          icon: AppIcons.squaresFour,
          maxWidth: 480,
          actions: [
            PillButton(
              label: l.cancel,
              kind: PillKind.ghost,
              onPressed: () => Navigator.of(context).pop(),
            ),
            PillButton(
              label: l.save,
              icon: const Icon(AppIcons.check, size: 18),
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
