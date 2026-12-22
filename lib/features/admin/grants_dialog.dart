import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart' show moduleOnProvider;
import '../../app/providers.dart';
import '../../app/speeches.dart';
import '../../core/office_text.dart';
import '../../core/refusal.dart';
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart' show toast;

/// « Autorisations »: what the super-admin entrusts to one member of staff,
/// for the Minister's office and the SG's.
Future<void> showGrants(BuildContext context, Person person) =>
    showAppDialog<void>(
      context: context,
      builder: (_) => _GrantsDialog(person: person),
    );

final _allGrantsProvider = StreamProvider.autoDispose(
  (ref) => ref.watch(grantRepositoryProvider).watchAll(),
);

class _GrantsDialog extends ConsumerStatefulWidget {
  const _GrantsDialog({required this.person});
  final Person person;

  @override
  ConsumerState<_GrantsDialog> createState() => _GrantsDialogState();
}

class _GrantsDialogState extends ConsumerState<_GrantsDialog> {
  Set<Grant>? _edited;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final all = ref.watch(_allGrantsProvider);
    final grants = _edited ?? all.value?[widget.person.id] ?? const <Grant>{};
    final offices = [
      Office.minister,
      if (ref.watch(moduleOnProvider(AppModule.sgOffice))) Office.sg,
    ];

    Future<void> save() async {
      setState(() => _busy = true);
      await ref
          .read(speechServiceProvider)
          .saveGrants(widget.person, grants)
          .whenRefused(() {
            if (mounted) setState(() => _busy = false);
          });
      HapticFeedback.mediumImpact();
      if (!context.mounted) return;
      Navigator.of(context).pop();
      toast(context, l.grantsSaved, icon: PhosphorIconsBold.shieldCheck);
    }

    return FormDialog(
      title: l.grantsTitle,
      icon: PhosphorIconsBold.shieldCheck,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.save,
          onPressed: _busy || _edited == null ? null : save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.grantsFor(isolate(widget.person.fullName)),
            style: text.bodyMedium,
          ),
          for (final o in offices) ...[
            const SizedBox(height: Space.m),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Palette.inner,
                borderRadius: BorderRadius.circular(Radii.inner),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.m,
                  vertical: Space.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(headOf(l, o), style: text.titleSmall),
                    for (final (p, icon, title, hint) in [
                      (
                        Permission.protocol,
                        PhosphorIconsBold.flag,
                        l.grantProtocol,
                        l.grantProtocolHint,
                      ),
                      (
                        Permission.speeches,
                        PhosphorIconsBold.microphoneStage,
                        l.grantSpeeches,
                        l.grantSpeechesHint,
                      ),
                    ])
                      Material(
                        type: MaterialType.transparency,
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: Icon(icon, color: Palette.text),
                          title: Text(title, style: text.titleSmall),
                          subtitle: Text(hint, style: text.bodySmall),
                          value: grants.contains(Grant(p, o)),
                          onChanged: !all.hasValue || _busy
                              ? null
                              : (on) => setState(() {
                                  final g = Grant(p, o);
                                  _edited = on
                                      ? {...grants, g}
                                      : grants.difference({g});
                                }),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
