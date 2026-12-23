import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/boxes.dart';

import '../../core/theme/app_icons.dart';

import '../../app/admin.dart';
import '../../app/providers.dart';
import '../../core/widgets/app_menu.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/theme/tokens.dart';
import '../../core/validation.dart';
import '../../core/photo.dart';
import '../../core/widgets/select.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import 'grants_dialog.dart';
import '../reception/reception_ui.dart' show EmptyState, toast;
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
    final q = _search.text.trim().toLowerCase();
    final accounts = (ref.watch(_accountsProvider).value ?? const <Account>[])
        .where(
          (a) =>
              q.isEmpty ||
              a.displayName.toLowerCase().contains(q) ||
              (a.email ?? '').contains(q),
        )
        .toList();
    final phone = isPhoneWidth(context) || isLowScreen(context);
    final tools = [
      SearchField(
        controller: _search,
        hint: l.filterSearchAccounts,
        width: isRoomyScreen(context) ? 420 : 340,
        onChanged: (_) => setState(() {}),
      ),
      PillButton(
        label: l.addAccount,
        icon: const Icon(AppIcons.plus, size: 20),
        onPressed: () => showCreateAccount(context, ref),
      ),
    ];

    return AppShell(
      location: '/admin/accounts',
      title: l.accountsTitle,
      subtitle: l.accountsSubtitle,
      actions: phone ? const [] : tools,
      child: PageListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          if (phone) PageTools(tools),
          if (accounts.isEmpty)
            EmptyState(
              roomy: true,
              icon: AppIcons.usersThree,
              message: l.noResults,
            )
          else
            Container(
              decoration: cardDecoration(context),
              clipBehavior: Clip.antiAlias,
              child: BoxLevel(
                level: 1,
                rows: true,
                child: ShowMore<Account>(
                  key: ValueKey(q),
                  items: accounts,
                  pageSize: 20,
                  builder: (context, a, i) => GroupedItem(
                    index: i,
                    child: _AccountRow(account: a),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _KindPill extends StatelessWidget {
  const _KindPill(this.kind);
  final AccountKind kind;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tablet = kind == AccountKind.device;
    return Pill(
      label: (tablet ? l.accountKindDevice : l.accountKindDashboard).replaceAll(
        '\n',
        ' ',
      ),
      icon: tablet ? AppIcons.deviceTablet : AppIcons.desktop,
      color: Palette.accent,
      plain: !tablet,
    );
  }
}

class _RoleSelect extends ConsumerWidget {
  const _RoleSelect(this.account);
  final Account account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final a = account;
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
  }
}

class _AccountMenu extends ConsumerWidget {
  const _AccountMenu(this.account);
  final Account account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final a = account;
    final isMe = a.uid == ref.watch(currentUserProvider).value?.uid;
    // On the ministry's server: a new code, PIN or password.
    final keys = ref.watch(accountRepositoryProvider) is AccountKeys;
    if (isMe && !keys) {
      return Text(l.accountYou, style: Theme.of(context).textTheme.bodySmall);
    }
    final person = _personOf(ref, a);
    final code = a.enrolmentCode;
    return AppMenu(
      items: [
        if (code != null)
          AppMenuItem(
            label: l.copyCode,
            icon: AppIcons.copy,
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: code));
              if (context.mounted) toast(context, l.codeCopied);
            },
          ),
        if (keys)
          AppMenuItem(
            label: l.accountKeys,
            icon: AppIcons.key,
            onTap: () => showAppDialog<void>(
              context: context,
              builder: (_) => _KeysDialog(account: a),
            ),
          ),
        if (person != null && a.role.onlyMySpace)
          AppMenuItem(
            label: l.grantsTitle,
            icon: AppIcons.key,
            onTap: () => showGrants(context, person),
          ),
        if (!isMe)
          AppMenuItem(
            label: l.revoke,
            icon: AppIcons.userMinus,
            destructive: true,
            onTap: () => _confirmRevoke(context, ref, a),
          ),
      ],
      builder: (context, toggle) => IconButton(
        tooltip: l.moreActions,
        icon: Icon(AppIcons.dotsThree, color: Palette.muted),
        onPressed: toggle,
      ),
    );
  }
}

/// One account: who, how they sign in, their role (at the end of the line
/// where the page has room for it).
class _AccountRow extends ConsumerWidget {
  const _AccountRow({required this.account});
  final Account account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final a = account;
    final isMe = a.uid == ref.watch(currentUserProvider).value?.uid;
    final wide = !isPhoneWidth(context);
    final role = isMe
        ? Text(
            roleLabel(l, a.role),
            style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          )
        : _RoleSelect(a);
    return Padding(
      padding: isPhoneWidth(context)
          ? const EdgeInsetsDirectional.fromSTEB(13, 13, 7, 11.5)
          : const EdgeInsetsDirectional.fromSTEB(17, 11, 7, 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: GoldAvatar(initials: a.initials, size: 40),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          NameText(
                            a.displayName,
                            maxLines: 2,
                            style: text.titleMedium?.copyWith(fontSize: 15),
                          ),
                          if (a.email != null)
                            Text(
                              a.email!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    if (wide) ...[
                      const SizedBox(width: Space.m),
                      SizedBox(width: 220, child: role),
                      const SizedBox(width: Space.s),
                    ],
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: _AccountMenu(a),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: EdgeInsets.only(
                    top: isRoomyScreen(context)
                        ? 10
                        : wide
                        ? 8
                        : 10,
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 30),
                  child: _KindPill(a.kind),
                ),
                if (a.enrolmentCode case final code?) ...[
                  const SizedBox(height: Space.s),
                  SelectableText(
                    code,
                    style: text.titleMedium?.copyWith(
                      fontSize: 14,
                      letterSpacing: 2.8,
                      fontWeight: FontWeight.w700,
                      color: Palette.accent,
                    ),
                  ),
                ],
                if (!wide) ...[
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 12, end: 56),
                    child: role,
                  ),
                ],
              ],
            ),
          ),
        ],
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
  final ok = await showAppAlert<bool>(
    context: context,
    title: l.revoke,
    message: l.revokeConfirm(a.displayName),
    actions: [AlertAction(l.revoke, true, destructive: true)],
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
      icon: AppIcons.key,
      maxWidth: 460,
      actions: [
        PillButton(
          label: l.close,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.save,
          busy: _busy,
          onPressed: _busy || _secret.text.isEmpty ? null : _reset,
        ),
      ],
      child: FormStack(
        children: [
          if (_device) ...[
            if (_code != null) ...[
              SelectableText(
                _code!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 38,
                  letterSpacing: 10,
                  color: Palette.muted,
                ),
              ),
              Text(
                l.enrolmentHelp,
                textAlign: TextAlign.center,
                style: text.bodyMedium,
              ),
            ],
            PillButton(
              label: l.newEnrolmentCode,
              icon: const Icon(AppIcons.deviceTablet, size: 18),
              busy: _busy,
              onPressed: _busy ? null : _newCode,
            ),
          ],
          TextField(
            controller: _secret,
            obscureText: !_device,
            keyboardType: _device ? TextInputType.number : null,
            maxLength: _device ? 4 : 128,
            onChanged: (_) => setState(() => _error = null),
            decoration: InputDecoration(
              label: FieldLabel(_device ? l.newPin : l.newPassword),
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

/// The window « Créer un compte », also behind « Ajouter une tablette ».
Future<void> showCreateAccount(BuildContext context, WidgetRef ref) =>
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
                color: Palette.muted,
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
        child: FormStack(
          children: [
            Segmented<AccountKind>(
              segments: [
                Segment(
                  AccountKind.device,
                  l.accountKindDevice.replaceAll('\n', ' '),
                  icon: AppIcons.deviceTablet,
                ),
                Segment(
                  AccountKind.dashboard,
                  // Two lines on a phone, one where there is room.
                  isPhoneWidth(context)
                      ? l.accountKindDashboard
                      : l.accountKindDashboard.replaceAll('\n', ' '),
                  icon: AppIcons.desktop,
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
            FieldGroup(
              children: [
                if (!_noPerson)
                  AppSelect<String?>(
                    label: l.personLabel,
                    initialValue: _personId,
                    options: [
                      if (_kind == AccountKind.dashboard)
                        SelectOption(value: null, label: l.noneOption),
                      for (final p in people)
                        SelectOption(
                          value: p.id,
                          label: p.fullName,
                          subtitle:
                              Localizations.localeOf(context).languageCode ==
                                  'ar'
                              ? p.titleAr
                              : p.titleFr,
                          leading: GoldAvatar(
                            initials: p.initials,
                            size: 40,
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
                AppSelect<Role>(
                  key: ValueKey(_role),
                  label: l.roleLabel,
                  initialValue: _role,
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
              ],
            ),
            if (_kind == AccountKind.device) ...[
              FieldGroup(
                children: [
                  TextFormField(
                    controller: _pin,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 4,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      label: FieldLabel(l.pinLabel),
                      counterText: '',
                    ),
                    validator: (v) =>
                        (v == null || !RegExp(r'^\d{4}$').hasMatch(v))
                        ? l.pinFormat
                        : null,
                  ),
                ],
              ),
            ],
            if (_kind == AccountKind.dashboard) ...[
              FieldGroup(
                children: [
                  TextFormField(
                    controller: _name,
                    decoration: InputDecoration(
                      label: FieldLabel(l.displayNameLabel),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? l.errDisplayName
                        : null,
                  ),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: InputDecoration(
                      label: FieldLabel(l.emailLabel),
                    ),
                    validator: (v) => emailError(l, v),
                  ),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration: InputDecoration(
                      label: FieldLabel(l.temporaryPasswordLabel),
                    ),
                    validator: (v) => (v == null || v.isEmpty)
                        ? l.errPasswordEmpty
                        : v.length < 8
                        ? l.weakPassword
                        : null,
                  ),
                ],
              ),
            ],
            if (_error != null) ...[
              Text(
                _error!(l),
                style: text.bodySmall?.copyWith(color: Palette.alert),
              ),
            ],
          ],
        ),
      );
    }

    return FormDialog(
      title: _created == null ? l.addAccount : l.accountsTitle,
      icon: _created == null ? AppIcons.userPlus : AppIcons.sealCheck,
      maxWidth: 560,
      actions: [
        if (_created == null)
          PillButton(
            label: l.save,
            busy: _busy,
            onPressed: _busy ? null : () => _save(people),
          ),
      ],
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
