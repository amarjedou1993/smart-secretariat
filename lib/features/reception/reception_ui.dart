export '../../core/widgets/pickers.dart' show pickDateTime;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/phosphor.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

/// Small helpers shared by the agenda and the waiting room.

/// Colour of a visitor category, from its alert style: gold for special
/// guests (diplomats, VIP), warm sand for priority, sage for the others.
Color categoryColor(VisitorCategory? c) => switch (c?.alert) {
  AlertStyle.special => Palette.violet,
  AlertStyle.priority => Palette.accent,
  _ => Palette.muted,
};

IconData categoryIcon(VisitorCategory? c) => switch (c?.alert) {
  AlertStyle.special => PhosphorIconsBold.crown,
  AlertStyle.priority => PhosphorIconsBold.flag,
  _ => PhosphorIconsBold.user,
};

bool isArabic(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

/// [detail]: what was typed when « Autre » was chosen.
String categoryName(
  BuildContext context,
  VisitorCategory? c, {
  String? detail,
}) => c == null ? '' : detail ?? (isArabic(context) ? c.nameAr : c.nameFr);

String _locale(BuildContext context) =>
    Localizations.localeOf(context).languageCode;

/// "09:30".
String hm(BuildContext context, DateTime t) =>
    latinDigits(DateFormat.Hm(_locale(context)).format(t));

/// "09:00 – 09:45", kept left-to-right inside Arabic text.
String hmRange(BuildContext context, DateTime from, DateTime to) =>
    '\u2066${hm(context, from)} – ${hm(context, to)}\u2069';

/// "lun. 7 déc." / "الاثنين 7 ديسمبر".
String shortDay(BuildContext context, DateTime t) =>
    latinDigits(DateFormat.MMMEd(_locale(context)).format(t));

/// "lun. 7 déc., 09:30".
String dayAndTime(BuildContext context, DateTime t) =>
    '${shortDay(context, t)}${_locale(context) == 'ar' ? '، ' : ', '}'
    '${hm(context, t)}';

/// "12 min", "1 h 05".
String duration(AppLocalizations l, Duration d) {
  final m = d.inMinutes;
  if (m < 60) return l.minutesShort(m < 0 ? 0 : m);
  final h = m ~/ 60;
  final rest = (m % 60).toString().padLeft(2, '0');
  return l.hoursMinutes(h, rest);
}

String statusLabel(AppLocalizations l, Appointment a, DateTime now) =>
    switch (a.status) {
      AppointmentStatus.done => l.statusDone,
      AppointmentStatus.cancelled => l.statusCancelled,
      AppointmentStatus.scheduled =>
        !now.isBefore(a.start) && now.isBefore(a.end)
            ? l.statusNow
            : l.statusUpcoming,
    };

/// Coloured label of a visitor category.
class CategoryPill extends StatelessWidget {
  const CategoryPill({super.key, required this.category, this.detail});
  final VisitorCategory? category;

  /// Typed for « Autre »: shown instead of the category's name.
  final String? detail;

  @override
  Widget build(BuildContext context) => Pill(
    label: categoryName(context, category, detail: detail),
    color: categoryColor(category),
    icon: categoryIcon(category),
    filled: category?.alert == AlertStyle.special,
  );
}

/// « Autre »: who the visitor is, typed when the category asks for it.
class CategoryDetailField extends StatelessWidget {
  const CategoryDetailField({super.key, required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Space.m),
      child: TextFormField(
        controller: controller,
        maxLength: 200,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: l.categoryDetailLabel,
          hintText: l.categoryDetailHint,
          counterText: '',
        ),
        validator: (v) =>
            (v == null || v.trim().isEmpty) ? l.categoryDetailLabel : null,
      ),
    );
  }
}

/// Round icon button with a gold hairline, used in toolbars.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badge,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Small gold counter in the corner, hidden when null or 0.
  final int? badge;

  @override
  Widget build(BuildContext context) {
    // One node for screen readers: a button named by its tooltip, even
    // when a menu anchor wraps it.
    final button = Semantics(
      button: true,
      enabled: onPressed != null,
      label: tooltip,
      excludeSemantics: true,
      onTap: onPressed,
      child: Tooltip(
        message: tooltip,
        excludeFromSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Palette.border),
                color: Palette.card,
              ),
              child: Icon(
                icon,
                size: 22,
                color: onPressed == null ? Palette.muted : Palette.text,
              ),
            ),
          ),
        ),
      ),
    );
    if ((badge ?? 0) == 0) return button;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        PositionedDirectional(
          top: -2,
          end: -2,
          child: Container(
            constraints: const BoxConstraints(minWidth: 20),
            height: 20,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Palette.urgent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Palette.page, width: 2),
            ),
            child: Text(
              '$badge',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Palette.onInk,
                height: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Muted message shown in an empty list, with a soft icon.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.art,
    this.action,
    this.onAction,
  });
  final IconData icon;
  final String message;

  /// One optional way out, e.g. « Réessayer ».
  final String? action;
  final VoidCallback? onAction;

  /// Adds a meaning badge to the illustration (see empty_art.dart).
  final EmptyArt? art;

  @override
  Widget build(BuildContext context) {
    // First line reads as the title, the rest as a hint.
    final lines = message.split('\n');
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: Space.l,
        vertical: Space.xl,
      ),
      // Inside a box: a soft grey inner area, no second frame.
      decoration: cardDecoration(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          EmptySpot(icon: icon, art: art),
          const SizedBox(height: Space.l),
          Text(
            lines.first,
            textAlign: TextAlign.center,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (lines.length > 1) ...[
            const SizedBox(height: 8),
            Text(
              lines.skip(1).join('\n'),
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(
                color: Palette.muted,
                height: 1.45,
              ),
            ),
          ],
          if (action != null && onAction != null) ...[
            const SizedBox(height: Space.l),
            PillButton(
              label: action!,
              kind: PillKind.outline,
              height: 44,
              icon: const Icon(PhosphorIconsBold.arrowClockwise, size: 18),
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

/// Shown instead of a list when it could not be read (server unreachable,
/// access refused), so an empty page never pretends there is nothing.
class LoadError extends StatelessWidget {
  const LoadError({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EmptyState(
      icon: PhosphorIconsBold.cloudSlash,
      message: l.loadError,
      action: l.retry,
      onAction: onRetry,
    );
  }
}

/// True when [v] failed and has nothing to show.
bool failedEmpty(AsyncValue<Object?> v) => v.hasError && !v.hasValue;

/// Section title with a count, used in side columns.
class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.label,
    this.count,
    this.trailing,
    this.tone,
    this.icon,
  });
  final String label;
  final int? count;
  final Widget? trailing;

  /// On phones the title takes this colour, after [icon].
  final BoxTone? tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (tone != null && icon != null && tonedTitles(context)) {
      return ToneTitle(
        label: label,
        tone: tone!,
        icon: icon!,
        trailing:
            trailing ??
            (count == null
                ? null
                : Text(
                    '$count',
                    style: text.titleSmall?.copyWith(color: Palette.muted),
                  )),
      );
    }
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: isInnerBox(context)
                      ? boxTitleStyle(context)
                      : text.titleLarge,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: Space.s),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: lookQuiet ? Palette.innerHigh : Palette.selected,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$count',
                    style: text.labelMedium?.copyWith(
                      color: lookQuiet ? Palette.muted : Palette.gold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: Space.m),
          Flexible(child: trailing!),
        ],
      ],
    );
  }
}

/// A short word that something was done: a white capsule above the tabs,
/// as Apple's.
void toast(BuildContext context, String message, {IconData? icon}) {
  final width = MediaQuery.sizeOf(context).width;
  final phone = width < 600;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: EdgeInsets.fromLTRB(
          phone ? 16 : (width - 440) / 2,
          0,
          phone ? 16 : (width - 440) / 2,
          Space.m,
        ),
        content: Center(
          heightFactor: 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 18, 10),
            decoration: BoxDecoration(
              color: Scheme.current.isDark ? Palette.inner : Palette.card,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Palette.edge),
              boxShadow: Elevation.lifted,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon ?? PhosphorIconsFill.checkCircle,
                  size: 22,
                  color: Palette.accent,
                ),
                const SizedBox(width: Space.sm),
                Flexible(
                  child: Text(
                    message,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Palette.text,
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

/// A confirmation that something was done, with a way back: a floating
/// card with a coloured icon, a title, what it was about, and an action.
void showActionToast(
  ScaffoldMessengerState messenger, {
  required IconData icon,
  required Color color,
  required String title,
  String? body,
  String? action,
  VoidCallback? onAction,
}) {
  final context = messenger.context;
  final width = MediaQuery.sizeOf(context).width;
  final phone = width < 600;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 6),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        width: phone ? null : 440,
        margin: phone
            ? EdgeInsets.fromLTRB(
                12,
                0,
                12,
                MediaQuery.paddingOf(context).bottom + 78,
              )
            : null,
        content: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: Scheme.current.isDark ? Palette.inner : Palette.card,
            border: Border.all(color: Palette.edge),
            boxShadow: Elevation.lifted,
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: .18),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Palette.text,
                      ),
                    ),
                    if (body != null)
                      Text(
                        body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: Palette.muted),
                      ),
                  ],
                ),
              ),
              if (action != null && onAction != null)
                TextButton.icon(
                  onPressed: () {
                    messenger.hideCurrentSnackBar();
                    onAction();
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: Palette.gold,
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  icon: const Icon(
                    PhosphorIconsBold.arrowCounterClockwise,
                    size: 16,
                  ),
                  label: Text(action),
                ),
            ],
          ),
        ),
      ),
    );
}

/// A day heading for lists grouped by day: "Aujourd'hui", "Hier", then
/// "lundi 7 décembre".
String dayHeading(
  BuildContext context,
  AppLocalizations l,
  DateTime day,
  DateTime now,
) {
  final today = DateUtils.dateOnly(now);
  final d = DateUtils.dateOnly(day);
  if (d == today) return l.auditToday;
  if (d == today.subtract(const Duration(days: 1))) return l.auditYesterday;
  return latinDigits(DateFormat.MMMMEEEEd(_locale(context)).format(d));
}
