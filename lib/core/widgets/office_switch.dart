import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart' show moduleOnProvider;
import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../theme/phosphor.dart';
import '../theme/tokens.dart';

/// « Ministre | Secrétaire général »: which office the screens show. Only
/// for those who work for both (super-admin, reception); hidden otherwise.
class OfficeSwitch extends ConsumerWidget {
  const OfficeSwitch({super.key, this.label});

  /// A caption above, such as « Pour qui ? » in the visitor form.
  final String? label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(currentUserProvider.select((u) => u.value?.role));
    // Members of staff work for neither office's desk: nothing to switch.
    if (role == null || role.office != null || !role.canReceiveVisitors) {
      return const SizedBox.shrink();
    }
    if (!ref.watch(moduleOnProvider(AppModule.sgOffice))) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    final office = ref.watch(officeProvider);
    Widget option(Office o, IconData icon, String text) {
      final on = office == o;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (on) return;
              HapticFeedback.selectionClick();
              ref.read(officeProvider.notifier).set(o);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: Space.s),
              decoration: BoxDecoration(
                color: on ? Palette.gold : Colors.transparent,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: on ? Palette.night : Palette.muted,
                  ),
                  const SizedBox(width: Space.xs),
                  Flexible(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: on ? Palette.night : Palette.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final pill = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Palette.surface.withValues(alpha: .7),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Palette.stroke),
      ),
      child: Row(
        children: [
          option(Office.minister, PhosphorIconsBold.crown, l.officeMinister),
          option(Office.sg, PhosphorIconsBold.briefcase, l.officeSgShort),
        ],
      ),
    );
    final caption = label;
    if (caption == null) return pill;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(caption, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: Space.s),
        pill,
      ],
    );
  }
}
