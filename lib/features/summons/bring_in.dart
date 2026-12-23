import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/speeches.dart';
import '../../app/summons.dart';
import '../../app/staff.dart' show presenceProvider;
import '../staff/staff_ui.dart' show PresenceDot;
import '../../core/photo.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/modal.dart' show isLowScreen, isPhoneWidth;
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import 'summon_ui.dart';

String deskNameOf(AppLocalizations l, Office o) =>
    o == Office.sg ? l.callDeskSg : l.callDeskMinister;

/// « Faire venir »: the head of the office calls their secretariat, the SG
/// or the Directeur de Cabinet with one tap, no form. The button then shows
/// the answer, and takes the call back.
class BringIn extends ConsumerWidget {
  const BringIn({super.key, this.list = false, this.dense = false});

  /// Three on a row even in a small box of the big screen.
  final bool dense;

  /// One under the other, whatever the width (a narrow box).
  final bool list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final targets = ref.watch(callTargetsProvider);
    if (targets.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, box) {
        final gap = isPhoneWidth(context) || dense ? 8.0 : 10.0;
        // Phones: narrow tiles, up to three in one row, so what waits for a
        // decision stays on the first screen.
        final tall =
            box.maxWidth < 150 ||
            (!list && box.maxWidth < 220.0 * targets.length);
        final columns = list
            ? 1
            : tall
            ? math
                  .max(2, targets.length)
                  .clamp(
                    1,
                    (box.maxWidth / (dense ? 90 : 96)).floor().clamp(1, 4),
                  )
            : targets.length;
        final width = ((box.maxWidth - gap * (columns - 1)) / columns)
            .floorToDouble();
        // The tiles of a row share the height of its longest name.
        return Column(
          spacing: gap,
          children: [
            for (var i = 0; i < targets.length; i += columns)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: gap,
                  children: [
                    for (final t in targets.skip(i).take(columns))
                      SizedBox(
                        width: width,
                        child: _Target(
                          key: ValueKey(t.person?.id ?? 'desk'),
                          t,
                          tall: tall,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Target extends ConsumerStatefulWidget {
  const _Target(this.target, {super.key, required this.tall});
  final CallTarget target;
  final bool tall;

  @override
  ConsumerState<_Target> createState() => _TargetState();
}

class _TargetState extends ConsumerState<_Target> {
  bool _sending = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final t = widget.target;
    final p = t.person;
    final desk = deskNameOf(l, t.office);
    // Who it is matters more than their name: the function leads.
    final title = p == null
        ? l.bringInDesk
        : (isArabic(context) ? p.titleAr : p.titleFr);
    final open = (ref.watch(officeSummonsProvider).value ?? const <Summon>[])
        .where((s) => s.isOpen && (p == null ? s.toDesk : s.toPersonId == p.id))
        .firstOrNull;
    final color = open == null
        ? Palette.muted
        : open.status == SummonStatus.coming
        ? Palette.ok
        : Palette.accent;

    Future<void> call() async {
      if (_sending) return;
      setState(() => _sending = true);
      HapticFeedback.heavyImpact();
      try {
        await ref.read(summonServiceProvider).call(p, deskName: desk);
      } finally {
        if (mounted) setState(() => _sending = false);
      }
    }

    final status = open == null
        ? (widget.tall || isLowScreen(context) ? l.bringInShort : l.bringInHint)
        : summonStatusName(l, open);
    final presence = p == null
        ? null
        : ref.watch(presenceProvider).value?[p.id];
    final face = p == null
        ? IconBadge(
            AppIcons.desk,
            iconSize: 20,
            size: widget.tall
                ? 32
                : isPhoneWidth(context)
                ? 44
                : 40,
          )
        : Stack(
            clipBehavior: Clip.none,
            children: [
              GoldAvatar(
                initials: p.initials,
                size: widget.tall ? 32 : 44,
                photo: photoProvider(p.photoUrl),
              ),
              if (presence != null)
                PositionedDirectional(
                  end: -2,
                  bottom: -2,
                  child: PresenceDot(presence),
                ),
            ],
          );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: widget.tall ? 3 : 2,
          overflow: TextOverflow.ellipsis,
          style: text.titleSmall?.copyWith(
            fontSize: widget.tall ? null : 15,
            fontWeight: Weights.name,
            height: 1.3,
          ),
        ),
        // Narrow tiles: the bell says « call », words come with an answer.
        if (!widget.tall || open != null)
          Semantics(
            liveRegion: open != null,
            child: Text(
              status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(
                height: widget.tall ? null : smallLine(context),
                color: open == null
                    ? Palette.muted
                    : Color.lerp(color, Palette.text, .25),
                fontWeight: open == null ? FontWeight.w400 : FontWeight.w600,
              ),
            ),
          ),
      ],
    );
    final action = open == null
        ? SizedBox.square(
            dimension: 32,
            child: Center(
              child: _sending
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(AppIcons.bellRinging, size: 20, color: Palette.text),
            ),
          )
        : IconButton(
            tooltip: l.bringInCancel,
            onPressed: () => ref.read(summonServiceProvider).withdraw(open),
            icon: Icon(AppIcons.x, size: 18, color: Palette.text),
          );
    return Pressable(
      radius: Radii.inner,
      onTap: open == null && !_sending ? call : null,
      semanticLabel: open == null ? l.bringInPerson(title) : '$title, $status',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        constraints: BoxConstraints(minHeight: widget.tall ? 72 : 78),
        // Narrow: the action sits in the corner, so that its 48 px fit.
        padding: widget.tall
            ? EdgeInsets.fromLTRB(11, 12, 11, isPhoneWidth(context) ? 11.1 : 12)
            : EdgeInsetsDirectional.fromSTEB(15, 13, 10, 13),
        decoration: cardDecoration(
          context,
          borderColor: open == null ? null : color,
          borderWidth: open == null ? 1 : 1.5,
        ),
        child: widget.tall
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      face,
                      // Its 48 px run into the corner of the tile.
                      open == null
                          ? Bleed(end: 6, child: action)
                          : Bleed(vertical: 8, end: Space.sm, child: action),
                    ],
                  ),
                  const SizedBox(height: Space.sm),
                  words,
                ],
              )
            : Row(
                children: [
                  face,
                  const SizedBox(width: Space.sm),
                  Expanded(child: words),
                  action,
                ],
              ),
      ),
    );
  }
}
