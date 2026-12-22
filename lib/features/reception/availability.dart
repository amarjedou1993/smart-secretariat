import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/staff.dart';
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../l10n/app_localizations.dart';

Color get availableColor => Palette.ok;
Color get unavailableColor => Palette.alert;

/// "Disponible / Indisponible": the minister flips it with one tap, no
/// reason asked. Everyone who handles visitors sees it, read-only.
/// Hidden for people who have nothing to do with visitors.
class MinisterAvailability extends ConsumerWidget {
  const MinisterAvailability({super.key, this.large = false});

  /// Taller switch, for the waiting room card.
  final bool large;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(currentUserProvider.select((u) => u.value?.role));
    if (role == null || !role.seesVisitors) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final available = ref.watch(ministerAvailableProvider);
    final canSwitch = role.isPrincipal;
    final color = available ? availableColor : unavailableColor;
    final label = available ? l.ministerAvailable : l.ministerUnavailable;
    final h = large ? 44.0 : 36.0;

    final pill = AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      height: h,
      padding: EdgeInsetsDirectional.only(start: 6, end: canSwitch ? 6 : 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        // Soft tint, no frame: the dot and the switch carry the colour,
        // the words stay in ink so they read in Ivoire and Nuit alike.
        color: available ? Palette.okSoft : Palette.urgentSoft,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            width: h - 12,
            height: h - 12,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            child: Icon(
              available ? PhosphorIconsBold.check : PhosphorIconsBold.minus,
              size: large ? 16 : 14,
              color: Palette.onInk,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                key: ValueKey(available),
                style: TextStyle(
                  fontSize: large ? 15 : 13,
                  fontWeight: FontWeight.w600,
                  color: Palette.text,
                ),
              ),
            ),
          ),
          if (canSwitch) ...[
            const SizedBox(width: 12),
            _MiniSwitch(on: available, color: color),
          ],
        ],
      ),
    );

    if (!canSwitch) {
      return Semantics(label: label, child: pill);
    }
    return Tooltip(
      message: l.availabilityHint,
      child: Semantics(
        button: true,
        toggled: available,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.mediumImpact();
            ref.read(staffServiceProvider).setMinisterAvailable(!available);
          },
          // The pill stays slim; its tap area is a full thumb high.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Align(widthFactor: 1, heightFactor: 1, child: pill),
          ),
        ),
      ),
    );
  }
}

class _MiniSwitch extends StatelessWidget {
  const _MiniSwitch({required this.on, required this.color});
  final bool on;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 240),
    width: 38,
    height: 22,
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(99),
      // A full colour track when on, as on the phone's own switches, so
      // its state never reads as "off".
      color: on ? color : Palette.innerHigh,
      border: Border.all(color: on ? color : Palette.border),
    ),
    child: AnimatedAlign(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutBack,
      alignment: on
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // A white knob on the green track, as on the phone's own switch.
          color: on ? Palette.onInk : Palette.card,
          boxShadow: Elevation.floating,
        ),
      ),
    ),
  );
}
