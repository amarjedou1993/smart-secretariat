import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/phosphor.dart';

import '../../app/admin.dart';
import '../../app/providers.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/theme/tokens.dart';
import '../../core/validation.dart';
import '../../core/photo.dart';
import '../../core/widgets/select.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import 'grants_dialog.dart';
import '../reception/reception_ui.dart' show toast;
import '../../l10n/app_localizations.dart';
import '../../core/widgets/modal.dart';

final _accountsProvider = StreamProvider<List<Account>>(
  (ref) => ref.watch(accountRepositoryProvider).watchAll(),
);
final _peopleProvider = StreamProvider<List<Person>>(
  (ref) => ref.watch(directoryRepositoryProvider).watchPeople(),
);

String roleLabel(AppLocalizations l, Role r) => roleName(l, r);

/// Super-admin only: who can sign in, on which kind of device, with which role.
class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final q = _search.text.trim().toLowerCase();
    final accounts = (ref.watch(_accountsProvider).value ?? const <Account>[])
        .where(
          (a) =>
              q.isEmpty ||
              a.displayName.toLowerCase().contains(q) ||
              (a.email ?? '').contains(q),
        )
        .toList();
    final me = ref.watch(currentUserProvider).value;

    return AppShell(
      location: '/admin/accounts',
      title: l.accountsTitle,
      subtitle: l.accountsSubtitle,
      actions: [
        SearchField(
          controller: _search,
          hint: l.filterSearchAccounts,
          width: 340,
          onChanged: (_) => setState(() {}),
        ),
        PillButton(
          label: l.addAccount,
          icon: const Icon(PhosphorIconsBold.plus, size: 20),
          onPressed: () => _showCreate(context, ref),
        ),
      ],
      child: Padding(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        child: TableFrame(
          columns: [
            TCol(l.colPerson, flex: isPhoneWidth(context) ? 7 : 4),
            TCol(l.colType, flex: 3, minWidth: 700),
            TCol(l.colCode, flex: 2, minWidth: 900),
            TCol(l.colRole, flex: 3, minWidth: 520),
            TCol(l.colActions, flex: isPhoneWidth(context) ? 2 : 1, end: true),
          ],
          rowCount: accounts.length,
          // Phones hide the role column: a tap on the row changes it.
          onTapRow: isPhoneWidth(context)
              ? (r) {
                  final a = accounts[r];
                  if (a.uid == me?.uid) return;
                  showAppDialog<void>(
                    context: context,
                    builder: (dialogContext) => FormDialog(
                      title: a.displayName,
                      icon: PhosphorIconsBold.identificationBadge,
                      maxWidth: 460,
                      actions: [
                        if (_personOf(ref, a) case final p?
                            when a.role.onlyMySpace)
                          PillButton(
                            label: l.grantsTitle,
                            kind: PillKind.outline,
                            onPressed: () {
                              Navigator.of(dialogContext).pop();
                              showGrants(context, p);
                            },
                          ),
                        PillButton(
                          label: l.revoke,
                          kind: PillKind.ghost,
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            _confirmRevoke(context, ref, a);
                          },
                        ),
                      ],
                      child: AppSelect<Role>(
                        label: l.roleLabel,
                        initialValue: a.role,
                        icon: PhosphorIconsBold.identificationBadge,
                        options: [
                          for (final r in Role.values)
                            SelectOption(value: r, label: roleLabel(l, r)),
                        ],
                        onChanged: (r) => _setRole(ref, a, r),
                      ),
                    ),
                  );
                }
              : null,
          empty: Text(
            l.noResults,
            style: text.bodyMedium?.copyWith(color: Palette.muted),
          ),
          cell: (context, r, c) {
            final a = accounts[r];
            final isMe = a.uid == me?.uid;
            switch (c) {
              case 0:
                return Row(
                  children: [
                    GoldAvatar(initials: a.initials, size: 44),
                    const SizedBox(width: Space.m),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            a.displayName,
                            style: text.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (a.email != null)
                            Text(
                              a.email!,
                              style: text.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              case 1:
                return a.kind == AccountKind.device
                    ? Pill(
                        label: l.accountKindDevice,
                        icon: PhosphorIconsBold.deviceTablet,
                        color: Palette.accent,
                      )
                    : Pill(
                        label: l.accountKindDashboard,
                        icon: PhosphorIconsBold.desktop,
                        color: Palette.muted,
                      );
              case 2:
                if (a.enrolmentCode == null) {
                  return Text('—', style: text.bodySmall);
                }
                return SelectableText(
                  a.enrolmentCode!,
                  style: text.titleMedium?.copyWith(
                    letterSpacing: 4,
                    fontWeight: FontWeight.w700,
                    color: Palette.accent,
                  ),
                );
              case 3:
                if (isMe) {
                  return Text(roleLabel(l, a.role), style: text.bodyMedium);
                }
                return AppSelect<Role>(
                  key: ValueKey('role-${a.uid}-${a.role.name}'),
                  label: l.roleLabel,
                  dense: true,
                  initialValue: a.role,
                  options: [
                    for (final r in Role.values)
                      SelectOption(value: r, label: roleLabel(l, r)),
                  ],
                  onChanged: (r) => _setRole(ref, a, r),
                );
              default:
                // On the ministry's server: a new code, PIN or password.
                final keys =
                    ref.watch(accountRepositoryProvider) is AccountKeys;
                if (isMe && !keys) {
                  return const SizedBox.square(dimension: kMinTouch);
                }
                final person = _personOf(ref, a);
                return MenuAnchor(
                  menuChildren: [
                    if (keys)
                      MenuItemButton(
                        leadingIcon: const Icon(
                          PhosphorIconsBold.key,
                          size: 18,
                        ),
                        onPressed: () => showAppDialog<void>(
                          context: context,
                          builder: (_) => _KeysDialog(account: a),
                        ),
                        child: Text(l.accountKeys),
                      ),
                    if (person != null && a.role.onlyMySpace)
                      MenuItemButton(
                        leadingIcon: const Icon(
                          PhosphorIconsBold.shieldCheck,
                          size: 18,
                        ),
                        onPressed: () => showGrants(context, person),
                        child: Text(l.grantsTitle),
                      ),
                    if (!isMe)
                      MenuItemButton(
                        leadingIcon: Icon(
                          PhosphorIconsBold.userMinus,
                          size: 18,
                          color: Palette.urgent,
                        ),
                        onPressed: () => _confirmRevoke(context, ref, a),
                        child: Text(
                          l.revoke,
                          style: TextStyle(color: Palette.urgent),
                        ),
                      ),
                  ],
                  builder: (context, menu, _) => IconButton(
                    tooltip: l.moreActions,
                    icon: Icon(
                      PhosphorIconsBold.dotsThree,
                      color: Palette.muted,
                    ),
                    onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                  ),
                );
            }
          },
        ),
      ),
    );
  }
}

Person? _personOf(WidgetRef ref, Account a) => a.personId == null
    ? null
    : (ref.watch(_peopleProvider).value ?? const <Person>[])
          .where((p) => p.id == a.personId)
          .firstOrNull;

Future<void> _confirmRevoke(
  BuildContext context,
  WidgetRef ref,
  Account a,
) async {
  final l = AppLocalizations.of(context);
  final ok = await showAppDialog<bool>(
    context: context,
    barrierColor: Palette.scrim,
    builder: (context) => FormDialog(
      title: l.revoke,
      icon: PhosphorIconsBold.userMinus,
      maxWidth: 460,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        PillButton(
          label: l.revoke,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
      child: Text(
        l.revokeConfirm(a.displayName),
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    ),
  );
  if (ok ?? false) {
    await ref.read(accountRepositoryProvider).revoke(a.uid);
    ref.read(auditProvider).record(AuditAction.accountRevoked, a.displayName);
  }
}

/// On the ministry's server, where no e-mail can be sent: a new code for a
/// tablet, a new PIN or password for someone who forgot theirs.
class _KeysDialog extends ConsumerStatefulWidget {
  const _KeysDialog({required this.account});
  final Account account;

  @override
  ConsumerState<_KeysDialog> createState() => _KeysDialogState();
}

class _KeysDialogState extends ConsumerState<_KeysDialog> {
  final _secret = TextEditingController();
  late String? _code = widget.account.enrolmentCode;
  // Kept as a lookup, not a sentence, so it follows a language switch.
  String Function(AppLocalizations)? _error;
  bool _busy = false;

  bool get _device => widget.account.kind == AccountKind.device;

  @override
  void dispose() {
    _secret.dispose();
    super.dispose();
  }

  Future<void> _do(Future<void> Function(AccountKeys keys) action) async {
    final keys = ref.read(accountRepositoryProvider) as AccountKeys;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action(keys);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(
        () => _error = switch (e.code) {
          'weak-password' => (l) => l.weakPassword,
          'weak-pin' => (l) => l.weakPin,
          'network' => (l) => l.networkError,
          _ => (l) => l.refusedOther,
        },
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _newCode() => _do((keys) async {
    final a = await keys.newEnrolmentCode(widget.account.uid);
    if (mounted) setState(() => _code = a.enrolmentCode);
  });

  Future<void> _reset() => _do((keys) async {
    await keys.resetSecret(widget.account.uid, _secret.text);
    if (!mounted) return;
    Navigator.of(context).pop();
    toast(context, AppLocalizations.of(context).secretReset);
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return FormDialog(
      title: widget.account.displayName,
      icon: PhosphorIconsBold.key,
      maxWidth: 460,
      actions: [
        PillButton(
          label: l.close,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.save,
          onPressed: _busy || _secret.text.isEmpty ? null : _reset,
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_device) ...[
            if (_code != null) ...[
              SelectableText(
                _code!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 38,
                  letterSpacing: 10,
                  color: Palette.gold,
                ),
              ),
              Text(
                l.enrolmentHelp,
                textAlign: TextAlign.center,
                style: text.bodyMedium,
              ),
              const SizedBox(height: Space.m),
            ],
            PillButton(
              label: l.newEnrolmentCode,
              icon: const Icon(PhosphorIconsBold.deviceTablet, size: 18),
              onPressed: _busy ? null : _newCode,
            ),
            const SizedBox(height: Space.l),
          ],
          TextField(
            controller: _secret,
            obscureText: !_device,
            keyboardType: _device ? TextInputType.number : null,
            maxLength: _device ? 4 : 128,
            onChanged: (_) => setState(() => _error = null),
            decoration: InputDecoration(
              labelText: _device ? l.newPin : l.newPassword,
              counterText: '',
              errorText: _error?.call(l),
              errorMaxLines: 3,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _showCreate(BuildContext context, WidgetRef ref) =>
    showAppDialog<void>(
      context: context,
      barrierColor: Palette.scrim,
      builder: (_) => const _CreateAccountDialog(),
    );

class _CreateAccountDialog extends ConsumerStatefulWidget {
  const _CreateAccountDialog();

  @override
  ConsumerState<_CreateAccountDialog> createState() =>
      _CreateAccountDialogState();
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
  // Kept as a lookup, not a sentence, so it follows a language switch.
  String Function(AppLocalizations)? _error;
  bool _busy = false;
  Account? _created;

  /// The lobby's TV is nobody from the directory: no person to pick.
  bool get _noPerson => _role == Role.wallScreen;

  @override
  void dispose() {
    for (final c in [_pin, _name, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(List<Person> people) async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final repo = ref.read(accountRepositoryProvider);
    try {
      final Account created;
      if (_kind == AccountKind.device) {
        final l = AppLocalizations.of(context);
        final person = _noPerson
            ? Person(
                id: 'wall-${DateTime.now().millisecondsSinceEpoch}',
                fullName: l.roleWallScreen,
                titleFr: l.roleWallScreen,
                titleAr: l.roleWallScreen,
                categoryId: '',
                role: Role.wallScreen,
                canBeSummoned: false,
              )
            : people.firstWhere((p) => p.id == _personId);
        created = await repo.createDeviceAccount(
          person: person,
          role: _role,
          pin: _pin.text,
        );
      } else {
        created = await repo.createDashboardAccount(
          displayName: _name.text.trim(),
          role: _role,
          email: _email.text,
          password: _password.text,
          personId: _noPerson ? null : _personId,
        );
      }
      ref
          .read(auditProvider)
          .record(
            AuditAction.accountCreated,
            created.displayName,
            detail: created.kind.name,
          );
      setState(() => _created = created);
    } on AuthFailure catch (e) {
      setState(
        () => _error = switch (e.code) {
          'email-in-use' => (l) => l.emailInUse,
          'weak-password' => (l) => l.weakPassword,
          'weak-pin' => (l) => l.weakPin,
          'invalid-email' => (l) => l.invalidEmail,
          'network' => (l) => l.networkError,
          _ => (l) => l.accountFailed,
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
              style: TextStyle(
                fontSize: 38,
                letterSpacing: 10,
                color: Palette.gold,
              ),
            ),
            const SizedBox(height: Space.s),
            Text(
              l.enrolmentHelp,
              textAlign: TextAlign.center,
              style: text.bodyMedium,
            ),
          ] else
            Text(a.email ?? '', style: text.titleMedium),
          const SizedBox(height: Space.l),
          PillButton(
            label: l.close,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    } else {
      body = Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Segmented<AccountKind>(
              segments: [
                Segment(
                  AccountKind.device,
                  l.accountKindDevice,
                  icon: PhosphorIconsBold.deviceTablet,
                ),
                Segment(
                  AccountKind.dashboard,
                  l.accountKindDashboard,
                  icon: PhosphorIconsBold.desktop,
                ),
              ],
              value: _kind,
              onChanged: (k) => setState(() {
                _kind = k;
                _role = _kind == AccountKind.device
                    ? Role.minister
                    : Role.secretariat;
              }),
            ),
            const SizedBox(height: Space.l),
            if (!_noPerson) ...[
              AppSelect<String?>(
                label: l.personLabel,
                initialValue: _personId,
                icon: PhosphorIconsBold.userCircle,
                searchHint: l.searchHint,
                options: [
                  if (_kind == AccountKind.dashboard)
                    SelectOption(value: null, label: l.noneOption),
                  for (final p in people)
                    SelectOption(
                      value: p.id,
                      label: p.fullName,
                      subtitle:
                          Localizations.localeOf(context).languageCode == 'ar'
                          ? p.titleAr
                          : p.titleFr,
                      leading: GoldAvatar(
                        initials: p.initials,
                        size: 36,
                        photo: photoProvider(p.photoUrl),
                      ),
                    ),
                ],
                validator: (v) =>
                    _kind == AccountKind.device && !_noPerson && v == null
                    ? l.errDevicePerson
                    : null,
                onChanged: (v) => setState(() {
                  _personId = v;
                  final p = people.where((p) => p.id == v).firstOrNull;
                  if (p != null) {
                    _role = p.role;
                    if (_name.text.isEmpty) _name.text = p.fullName;
                  }
                }),
              ),
              const SizedBox(height: Space.m),
            ],
            AppSelect<Role>(
              key: ValueKey(_role),
              label: l.roleLabel,
              initialValue: _role,
              icon: PhosphorIconsBold.identificationBadge,
              options: [
                for (final r in Role.values)
                  SelectOption(value: r, label: roleLabel(l, r)),
              ],
              onChanged: (r) => setState(() {
                _role = r;
                if (_noPerson) {
                  _personId = null;
                  _name.text = l.roleWallScreen;
                }
              }),
            ),
            const SizedBox(height: Space.m),
            if (_kind == AccountKind.device)
              TextFormField(
                controller: _pin,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: l.pinLabel,
                  counterText: '',
                ),
                validator: (v) => (v == null || !RegExp(r'^\d{4}$').hasMatch(v))
                    ? l.pinFormat
                    : null,
              )
            else ...[
              TextFormField(
                controller: _name,
                decoration: InputDecoration(labelText: l.displayNameLabel),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? l.errDisplayName : null,
              ),
              const SizedBox(height: Space.m),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: InputDecoration(labelText: l.emailLabel),
                validator: (v) => emailError(l, v),
              ),
              const SizedBox(height: Space.m),
              TextFormField(
                controller: _password,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: l.temporaryPasswordLabel,
                ),
                validator: (v) => (v == null || v.isEmpty)
                    ? l.errPasswordEmpty
                    : v.length < 8
                    ? l.weakPassword
                    : null,
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: Space.s),
              Text(
                _error!(l),
                style: text.bodySmall?.copyWith(color: Palette.alert),
              ),
            ],
            const SizedBox(height: Space.l),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                PillButton(
                  label: l.cancel,
                  kind: PillKind.ghost,
                  onPressed: () => Navigator.of(context).pop(),
                ),
                PillButton(
                  label: l.save,
                  onPressed: _busy ? null : () => _save(people),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return FormDialog(
      title: _created == null ? l.addAccount : l.accountsTitle,
      icon: _created == null
          ? PhosphorIconsBold.userPlus
          : PhosphorIconsBold.sealCheck,
      maxWidth: 560,
      child: body,
    );
  }
}

Future<void> _setRole(WidgetRef ref, Account a, Role r) async {
  await ref.read(accountRepositoryProvider).setRole(a.uid, r);
  ref
      .read(auditProvider)
      .record(AuditAction.roleChanged, a.displayName, detail: r.name);
}
