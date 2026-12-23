import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/staff.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/boxes.dart';
import '../../core/widgets/modal.dart' show isPhoneWidth;
import '../../l10n/app_localizations.dart';

Color get availableColor => Palette.ok;
Color get unavailableColor => Palette.alert;

/// "Disponible / Indisponible": the minister flips it with one tap, no
/// reason asked. Everyone who handles visitors sees it, read-only.
/// Hidden for people who have nothing to do with visitors.
class MinisterAvailability extends ConsumerWidget {
  const MinisterAvailability({
    super.key,
    this.large = false,
    this.head = false,
  });

  /// Beside the round buttons at the top of a phone's home.
  final bool head;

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
    final top = head && !canSwitch;
    final h = top || (head && canSwitch)
        ? 40.0
        : large || canSwitch
        ? 44.0
        : isPhoneWidth(context)
        ? 34.0
        : 36.0;

    final disc = top
        ? 32.0
        : large
        ? 28.0
        : 25.0;

    final pill = AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Motion.out,
      height: h,
      padding: EdgeInsetsDirectional.only(
        start: large ? Space.s : 5,
        end: canSwitch
            ? (head && isPhoneWidth(context) ? 5 : 14)
            : top
            ? 18
            : 14,
      ),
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
            width: disc,
            height: disc,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            child: Icon(
              available ? AppIcons.check : AppIcons.minus,
              size: top || large ? 16 : 14,
              color: Palette.onStatus,
            ),
          ),
          const Padding(padding: EdgeInsets.only(left: 9)),
          Flexible(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              // A narrow phone or large text: smaller, never cut.
              child: FittedBox(
                key: ValueKey(available),
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: top ? 13 : 14,
                    fontWeight: FontWeight.w600,
                    color: Palette.text,
                  ),
                ),
              ),
            ),
          ),
          if (canSwitch) ...[
            const Padding(padding: EdgeInsets.only(left: 9)),
            AppSwitch(value: available),
          ],
        ],
      ),
    );

    if (!canSwitch) {
      return Semantics(label: label, child: pill);
    }
    return Bleed(
      vertical: isPhoneWidth(context) ? 2 : 0,
      child: Tooltip(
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
              child: Align(
                widthFactor: 1,
                heightFactor: 1,
                child: Padding(
                  padding: EdgeInsets.only(top: head ? 2 : 0),
                  child: pill,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
