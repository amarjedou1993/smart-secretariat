import '../../core/widgets/office_switch.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/boxes.dart';

import '../../core/theme/app_icons.dart';

import '../../app/providers.dart';
import '../../app/admin.dart' show moduleOnProvider;
import '../../app/reception.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ui.dart';
import '../../core/widgets/urgency.dart';
import '../../core/refusal.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../../app/protocol.dart';
import '../agenda/appointment_editor.dart';
import '../protocol/protocol_ui.dart';
import 'reception_ui.dart';
import '../../core/widgets/modal.dart';

/// Reception registers a visitor who has just arrived. Picking one of
/// today's appointments fills the form.
Future<void> showRegisterVisitor(BuildContext context) => showAppDialog<void>(
  context: context,
  builder: (_) => const _RegisterVisitor(),
);

class _RegisterVisitor extends ConsumerStatefulWidget {
  const _RegisterVisitor();

  @override
  ConsumerState<_RegisterVisitor> createState() => _RegisterVisitorState();
}

class _RegisterVisitorState extends ConsumerState<_RegisterVisitor> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _org = TextEditingController();
  final _purpose = TextEditingController();
  String? _category;
  final _detail = TextEditingController();
  String? _appointmentId;
  bool _categoryError = false;
  bool _saving = false;
  String? _photo;
  List<DelegationMember> _delegation = const [];

  /// VIPs and diplomats get a photo and a delegation list (protocol).
  bool get _vip =>
      ref.read(protocolOnProvider) &&
      ref.read(visitorCategoryMapProvider)[_category]?.alert ==
          AlertStyle.special;

  @override
  void dispose() {
    _name.dispose();
    _org.dispose();
    _purpose.dispose();
    _detail.dispose();
    super.dispose();
  }

  void _useAppointment(Appointment? a) => setState(() {
    _appointmentId = a?.id;
    if (a != null) {
      _name.text = a.visitorName;
      _org.text = a.organisation ?? '';
      _purpose.text = a.subject ?? '';
      _category = a.categoryId.isEmpty ? null : a.categoryId;
      _detail.text = a.categoryDetail ?? '';
      _urgent = a.urgent;
      _categoryError = false;
    }
  });

  /// Organisation and purpose wait behind one tap: a busy desk registers
  /// a visitor with a name and a category.
  bool _more = false;
  bool _urgent = false;

  Future<void> _save() async {
    final valid = _form.currentState!.validate();
    setState(() => _categoryError = _category == null);
    if (!valid || _category == null) return;
    setState(() => _saving = true);
    // The next number of the day, told to the visitor for the wall screen.
    final ticket = (ref.read(todayVisitsProvider).value?.length ?? 0) + 1;
    final wall = ref.read(moduleOnProvider(AppModule.wall));
    final v = await ref
        .read(receptionProvider)
        .registerVisit(
          visitorName: _name.text,
          categoryId: _category!,
          organisation: _org.text,
          purpose: _purpose.text,
          appointmentId: _appointmentId,
          photo: _vip ? _photo : null,
          delegation: _vip ? _delegation : const [],
          categoryDetail: _detail.text,
          urgent: _urgent,
        )
        .whenRefused(() {
          if (mounted) setState(() => _saving = false);
        });
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    Navigator.of(context).pop();
    toast(
      context,
      wall
          ? l.visitorRegisteredTicket(v.ticket ?? ticket)
          : l.visitorRegistered,
      icon: AppIcons.userCheck,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final categories = ref.watch(visitorCategoriesProvider).value ?? const [];
    final visits = ref.watch(todayVisitsProvider).value ?? const <Visit>[];
    final arrived = {for (final v in visits) ?v.appointmentId};
    final expected = [
      for (final a
          in ref.watch(todayAgendaProvider).value ?? const <Appointment>[])
        // Visitors only: nobody comes to the desk for a mission.
        if (a.kind.isVisit && a.isActive && !arrived.contains(a.id)) a,
    ]..sort((a, b) => a.start.compareTo(b.start));

    return FormDialog(
      title: l.registerVisitor,
      icon: AppIcons.userPlus,
      maxWidth: 620,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          height: 46,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          // The title already says what is saved: a short verb on phones.
          label: isPhoneWidth(context) ? l.save : l.registerVisitor,
          height: 46,
          onPressed: _saving ? null : _save,
        ),
      ],
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (ref.watch(currentUserProvider).value?.role.office == null) ...[
              OfficeSwitch(label: l.visitorFor),
              const SizedBox(height: Space.l),
            ],
            if (expected.isNotEmpty) ...[
              FormLabel(l.linkAppointment),
              const SizedBox(height: Space.s),
              Wrap(
                spacing: Space.s,
                runSpacing: chipLines(context),
                children: [
                  for (final a in [null, ...expected])
                    Choice(
                      label: a == null
                          ? l.withoutAppointment
                          : '${hm(context, a.start)} · ${isolate(a.visitorName)}',
                      selected: _appointmentId == a?.id,
                      onSelected: (_) => _useAppointment(a),
                    ),
                ],
              ),
              const SizedBox(height: Space.l),
            ],
            TextFormField(
              controller: _name,
              autofocus: expected.isEmpty && !isPhoneWidth(context),
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: l.visitorNameLabel),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? l.errVisitorName : null,
            ),
            const SizedBox(height: Space.l),
            FormLabel(l.visitorCategoryLabel),
            const SizedBox(height: Space.s),
            CategoryChoice(
              categories: categories,
              selected: _category,
              error: _categoryError,
              onSelected: (id) => setState(() {
                _category = id;
                _categoryError = false;
              }),
            ),
            if (ref.watch(visitorCategoryMapProvider)[_category]?.needsDetail ??
                false)
              CategoryDetailField(controller: _detail),
            const SizedBox(height: Space.l),
            UrgencyChoice(
              urgent: _urgent,
              onChanged: (v) => setState(() => _urgent = v),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child:
                  ref.watch(protocolOnProvider) &&
                      ref.watch(visitorCategoryMapProvider)[_category]?.alert ==
                          AlertStyle.special
                  ? Padding(
                      padding: const EdgeInsets.only(top: Space.l),
                      child: VipFields(
                        photo: _photo,
                        onPhoto: (p) => setState(() => _photo = p),
                        delegation: _delegation,
                        onChanged: (d) => _delegation = d,
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            const SizedBox(height: Space.m),
            _MoreToggle(
              open: _more || _org.text.isNotEmpty || _purpose.text.isNotEmpty,
              label: l.visitorMoreDetails,
              onTap: () => setState(() => _more = !_more),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: (_more || _org.text.isNotEmpty || _purpose.text.isNotEmpty)
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: Space.s),
                        FieldGroup(
                          children: [
                            TextFormField(
                              controller: _org,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: l.organisationLabel,
                              ),
                            ),
                            TextFormField(
                              controller: _purpose,
                              minLines: 1,
                              maxLines: 3,
                              decoration: InputDecoration(
                                labelText: l.purposeLabel,
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

/// « Organisation et motif (facultatif) »: opens the optional fields.
class _MoreToggle extends StatelessWidget {
  const _MoreToggle({
    required this.open,
    required this.label,
    required this.onTap,
  });
  final bool open;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    decoration: cardDecoration(context),
    clipBehavior: Clip.antiAlias,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: Space.m),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              AnimatedRotation(
                turns: open ? .5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(AppIcons.caretDown, size: 18, color: Palette.muted),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
