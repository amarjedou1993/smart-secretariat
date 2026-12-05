import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/theme/daylight.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../../l10n/app_localizations.dart';

final _accountsProvider = StreamProvider<List<Account>>((ref) => ref.watch(accountRepositoryProvider).watchAll());
final _peopleProvider = StreamProvider<List<Person>>((ref) => ref.watch(directoryRepositoryProvider).watchPeople());

String roleLabel(AppLocalizations l, Role r) => switch (r) {
  Role.minister => l.roleMinister,
  Role.secretariat => l.roleSecretariat,
  Role.reception => l.roleReception,
  Role.secretaryGeneral => l.roleSecretaryGeneral,
  Role.director => l.roleDirector,
  Role.deputyDirector => l.roleDeputyDirector,
  Role.adviser => l.roleAdviser,
  Role.chargeDeMission => l.roleChargeDeMission,
  Role.superAdmin => l.roleSuperAdmin,
};

/// Super-admin only: who can sign in, on which kind of device, with which role.
class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final accounts = ref.watch(_accountsProvider).value ?? const <Account>[];
    final me = ref.watch(currentUserProvider).value;

    return Scaffold(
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
                          child: Text(l.accountsTitle, style: text.headlineMedium, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.l),
                    PillButton(label: l.addAccount, icon: const Icon(Icons.add, size: 20), onPressed: () => _showCreate(context, ref)),
                    const SizedBox(height: Space.m),
                    Expanded(
                      child: Material(
                        type: MaterialType.transparency,
                        child: ListView.separated(
                          itemCount: accounts.length,
                          separatorBuilder: (_, _) => const Divider(color: Palette.line, height: 1),
                          itemBuilder: (context, i) {
                            final a = accounts[i];
                            final isMe = a.uid == me?.uid;
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(vertical: Space.xs),
                              leading: GoldAvatar(initials: a.initials, size: 44),
                              title: Text(a.displayName, style: text.titleMedium),
                              subtitle: Text(
                                [
                                  a.kind == AccountKind.device ? l.accountKindDevice : l.accountKindDashboard,
                                  if (a.email != null) a.email!,
                                  if (a.enrolmentCode != null) l.enrolmentCodeIs(a.enrolmentCode!),
                                ].join(' · '),
                                style: text.bodySmall?.copyWith(color: Palette.muted),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  DropdownButton<Role>(
                                    value: a.role,
                                    dropdownColor: Palette.night,
                                    underline: const SizedBox.shrink(),
                                    items: [for (final r in Role.values) DropdownMenuItem(value: r, child: Text(roleLabel(l, r)))],
                                    onChanged: isMe ? null : (r) => ref.read(accountRepositoryProvider).setRole(a.uid, r!),
                                  ),
                                  IconButton(
                                    tooltip: l.revoke,
                                    icon: const Icon(Icons.person_off_outlined, color: Palette.alert),
                                    onPressed: isMe ? null : () => _confirmRevoke(context, ref, a),
                                  ),
                                ],
                              ),
                            );
                          },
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
    );
  }
}

Future<void> _confirmRevoke(BuildContext context, WidgetRef ref, Account a) async {
  final l = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0xCC03130E),
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: GlassCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.revokeConfirm(a.displayName), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: Space.l),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: Space.s,
                children: [
                  PillButton(label: l.cancel, kind: PillKind.ghost, onPressed: () => Navigator.of(context).pop(false)),
                  PillButton(label: l.revoke, onPressed: () => Navigator.of(context).pop(true)),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  if (ok ?? false) await ref.read(accountRepositoryProvider).revoke(a.uid);
}

Future<void> _showCreate(BuildContext context, WidgetRef ref) =>
    showDialog<void>(context: context, barrierColor: const Color(0xCC03130E), builder: (_) => const _CreateAccountDialog());

class _CreateAccountDialog extends ConsumerStatefulWidget {
  const _CreateAccountDialog();

  @override
  ConsumerState<_CreateAccountDialog> createState() => _CreateAccountDialogState();
}

class _CreateAccountDialogState extends ConsumerState<_CreateAccountDialog> {
  final _form = GlobalKey<FormState>();
  AccountKind _kind = AccountKind.device;
  String? _personId;
  Role _role = Role.minister;
  final _pin = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;
  Account? _created;

  @override
  void dispose() {
    for (final c in [_pin, _name, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(List<Person> people) async {
    if (!_form.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    final repo = ref.read(accountRepositoryProvider);
    try {
      final Account created;
      if (_kind == AccountKind.device) {
        final person = people.firstWhere((p) => p.id == _personId);
        created = await repo.createDeviceAccount(person: person, role: _role, pin: _pin.text);
      } else {
        created = await repo.createDashboardAccount(
          displayName: _name.text.trim(),
          role: _role,
          email: _email.text,
          password: _password.text,
          personId: _personId,
        );
      }
      setState(() => _created = created);
    } on AuthFailure catch (e) {
      setState(
        () => _error = switch (e.code) {
          'email-in-use' => l.emailInUse,
          'weak-password' => l.weakPassword,
          'network' => l.networkError,
          _ => l.invalidEmail,
        },
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final people = ref.watch(_peopleProvider).value ?? const <Person>[];
    String? required(String? v) => (v == null || v.trim().isEmpty) ? l.requiredField : null;

    final Widget body;
    if (_created case final a?) {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(a.displayName, style: text.headlineSmall),
          const SizedBox(height: Space.m),
          if (a.enrolmentCode != null) ...[
            SelectableText(
              a.enrolmentCode!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 40, letterSpacing: 10, color: Palette.gold),
            ),
            const SizedBox(height: Space.s),
            Text(l.enrolmentHelp, textAlign: TextAlign.center, style: text.bodyMedium),
          ] else
            Text(a.email ?? '', style: text.titleMedium),
          const SizedBox(height: Space.l),
          PillButton(label: l.close, onPressed: () => Navigator.of(context).pop()),
        ],
      );
    } else {
      body = Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.addAccount, style: text.headlineSmall),
            const SizedBox(height: Space.m),
            SegmentedButton<AccountKind>(
              segments: [
                ButtonSegment(value: AccountKind.device, label: Text(l.accountKindDevice)),
                ButtonSegment(value: AccountKind.dashboard, label: Text(l.accountKindDashboard)),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() {
                _kind = s.first;
                _role = _kind == AccountKind.device ? Role.minister : Role.secretariat;
              }),
            ),
            const SizedBox(height: Space.s),
            DropdownButtonFormField<String?>(
              initialValue: _personId,
              isExpanded: true,
              dropdownColor: Palette.night,
              decoration: InputDecoration(labelText: l.personLabel),
              items: [
                if (_kind == AccountKind.dashboard) DropdownMenuItem(value: null, child: Text(l.noneOption)),
                for (final p in people)
                  DropdownMenuItem(
                    value: p.id,
                    child: Text(p.fullName, overflow: TextOverflow.ellipsis),
                  ),
              ],
              validator: (v) => _kind == AccountKind.device && v == null ? l.requiredField : null,
              onChanged: (v) => setState(() {
                _personId = v;
                final p = people.where((p) => p.id == v).firstOrNull;
                if (p != null) {
                  _role = p.role;
                  if (_name.text.isEmpty) _name.text = p.fullName;
                }
              }),
            ),
            DropdownButtonFormField<Role>(
              key: ValueKey(_role),
              initialValue: _role,
              isExpanded: true,
              dropdownColor: Palette.night,
              decoration: InputDecoration(labelText: l.roleLabel),
              items: [for (final r in Role.values) DropdownMenuItem(value: r, child: Text(roleLabel(l, r)))],
              onChanged: (r) => setState(() => _role = r!),
            ),
            if (_kind == AccountKind.device)
              TextFormField(
                controller: _pin,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: l.pinLabel, counterText: ''),
                validator: (v) => (v == null || !RegExp(r'^\d{4}$').hasMatch(v)) ? l.pinFormat : null,
              )
            else ...[
              TextFormField(
                controller: _name,
                decoration: InputDecoration(labelText: l.displayNameLabel),
                validator: required,
              ),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: InputDecoration(labelText: l.emailLabel),
                validator: (v) => (v == null || !v.contains('@')) ? l.invalidEmail : null,
              ),
              TextFormField(
                controller: _password,
                obscureText: true,
                decoration: InputDecoration(labelText: l.temporaryPasswordLabel),
                validator: (v) => (v == null || v.length < 8) ? l.weakPassword : null,
              ),
            ],
            if (_error != null) ...[const SizedBox(height: Space.s), Text(_error!, style: text.bodySmall?.copyWith(color: Palette.alert))],
            const SizedBox(height: Space.l),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                PillButton(label: l.cancel, kind: PillKind.ghost, onPressed: () => Navigator.of(context).pop()),
                PillButton(label: l.save, onPressed: _busy ? null : () => _save(people)),
              ],
            ),
          ],
        ),
      );
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(Space.m),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: GlassCard(highlight: true, child: SingleChildScrollView(child: body)),
      ),
    );
  }
}
