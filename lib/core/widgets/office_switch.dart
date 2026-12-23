import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart' show moduleOnProvider;
import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../theme/tokens.dart';
import 'boxes.dart';
import 'segmented.dart';

/// « Ministre | Secrétaire général »: which office the screens show. Only
/// for those who work for both (super-admin, reception); hidden otherwise.
class OfficeSwitch extends ConsumerWidget {
  const OfficeSwitch({super.key, this.label, this.height});
  final double? height;

  /// A caption above, such as « Pour qui ? » in the visitor form.
  final String? label;

  /// Members of staff work for neither office's desk: nothing to switch.
  static bool shows(WidgetRef ref) {
    final role = ref.watch(currentUserProvider.select((u) => u.value?.role));
    return role != null &&
        role.office == null &&
        role.canReceiveVisitors &&
        ref.watch(moduleOnProvider(AppModule.sgOffice));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!shows(ref)) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final office = ref.watch(officeProvider);
    final pill = Segmented<Office>(
      height: height,
      value: office,
      segments: [
        Segment(Office.minister, l.officeMinister),
        Segment(Office.sg, l.officeSgShort),
      ],
      onChanged: (o) => ref.read(officeProvider.notifier).set(o),
    );
    final caption = label;
    if (caption == null) return pill;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormLabel(caption),
        const SizedBox(height: Space.s),
        pill,
      ],
    );
  }
}
