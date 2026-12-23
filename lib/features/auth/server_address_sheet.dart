import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/server_address.dart';
import '../../core/refusal.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../data/repositories.dart' show ServerFailure;
import '../../l10n/app_localizations.dart';

/// Asked once, by whoever installs the tablet: which server it works with.
Future<void> showServerAddress(BuildContext context) => showAppDialog<void>(
  context: context,
  builder: (_) => const _ServerAddressDialog(),
);

class _ServerAddressDialog extends ConsumerStatefulWidget {
  const _ServerAddressDialog();

  @override
  ConsumerState<_ServerAddressDialog> createState() => _DialogState();
}

class _DialogState extends ConsumerState<_ServerAddressDialog> {
  late final _address = TextEditingController(
    text: ref.read(backendProvider) == Backend.server
        ? '${ref.read(serverAddressProvider)}'
        : '',
  );
  ServerFailure? _error;
  bool _busy = false;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final typed = _address.text.trim();
      final address = typed.isEmpty ? null : await ServerAddress.find(typed);
      await ServerAddress.save(address);
      if (!mounted) return;
      final restart = ref.read(restartProvider);
      Navigator.of(context).pop();
      await restart?.call();
    } on ServerFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FormDialog(
      title: l.serverAddress,
      icon: AppIcons.hardDrives,
      maxWidth: 460,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: _address.text.trim().isEmpty ? l.save : l.serverConnect,
          busy: _busy,
          onPressed: _busy ? null : _connect,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l.serverAddressHelp,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: Space.m),
          TextField(
            controller: _address,
            autofocus: true,
            autocorrect: false,
            keyboardType: TextInputType.url,
            textDirection: TextDirection.ltr,
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _connect(),
            decoration: InputDecoration(
              label: FieldLabel(l.serverAddress),
              hintText: l.serverAddressHint,
              errorMaxLines: 3,
              errorText: switch (_error) {
                null => null,
                ServerFailure(code: 'not-found') => l.serverNotFound,
                ServerFailure(code: 'not-private') => l.serverNotPrivate,
                final e => refusalText(l, e),
              },
            ),
          ),
        ],
      ),
    );
  }
}
