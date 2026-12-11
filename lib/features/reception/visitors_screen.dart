import '../../core/office_text.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/phosphor.dart';

import '../../app/providers.dart';
import '../../app/admin.dart' show moduleOnProvider;
import '../../app/reception.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../agenda/appointment_editor.dart';
import '../../app/staff.dart';
import 'availability.dart';
import 'reception_ui.dart';
import 'register_visitor.dart';
import '../../core/photo.dart';
import '../protocol/protocol_ui.dart';

/// The waiting room: visitors in the order they will be received, who is
/// with the minister now, and who was received today.
class VisitorsScreen extends ConsumerWidget {
  const VisitorsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final role = ref.watch(currentUserProvider).value?.role;
    final canRegister = role?.canReceiveVisitors ?? false;

    return AppShell(
      location: '/visitors',
      title: l.visitorsTitle,
      subtitle: l.visitorsSubtitle,
      actions: [
        if (canRegister)
          PillButton(
            label: l.registerVisitor,
            icon: const Icon(PhosphorIconsLight.userPlus, size: 20),
            height: 44,
            onPressed: () => showRegisterVisitor(context),
          ),
      ],
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth >= 980) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(child: _Queue(header: true)),
                const SizedBox(width: Space.l),
                SizedBox(
                  width: box.maxWidth >= 1250 ? 400 : 320,
                  child: SingleChildScrollView(
                    // Starts level with the first visitor card, under the
                    // queue's heading row.
                    padding: EdgeInsets.only(
                      top: Space.xl,
                      bottom: pageEndPadding(context),
                    ),
                    child: Column(
                      children: [
                        _WithMinister(),
                        SizedBox(height: Space.l),
                        _Received(),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }
          return const _Queue(
            header: true,
            leading: [
              _WithMinister(),
              SizedBox(height: Space.l),
            ],
            trailing: [
              SizedBox(height: Space.l),
              _Received(),
            ],
          );
        },
      ),
    );
  }
}

/// The waiting queue. The minister and the secretariat reorder it by drag.
class _Queue extends ConsumerWidget {
  const _Queue({
    this.header = false,
    this.leading = const [],
    this.trailing = const [],
  });

  final bool header;
  final List<Widget> leading;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final waiting = ref.watch(waitingVisitsProvider);
    final visitsAsync = ref.watch(todayVisitsProvider);
    final loading = visitsAsync.isLoading && !visitsAsync.hasValue;
    final role = ref.watch(currentUserProvider).value?.role;
    final canReorder =
        (role?.isPrincipal ?? false) ||
        (role?.isDesk ?? false) ||
        role == Role.superAdmin;
    final touch = switch (Theme.of(context).platform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      _ => false,
    };

    return CustomScrollView(
      slivers: [
        for (final w in leading) SliverToBoxAdapter(child: w),
        // Boxed look: the queue sits in one box, its cards inside it.
        _queueBox(context, [
          if (header)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: Space.m),
                child: SectionHeading(
                  label: l.waitingNow,
                  count: waiting.length,
                  trailing:
                      canReorder &&
                          waiting.length > 1 &&
                          MediaQuery.sizeOf(context).width >= 600
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              PhosphorIconsLight.arrowsDownUp,
                              size: 16,
                              color: Palette.muted,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                l.dragToReorder,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        )
                      : null,
                ),
              ),
            ),
          if (failedEmpty(visitsAsync))
            SliverToBoxAdapter(
              child: _Frame(
                child: LoadError(
                  onRetry: () => ref.invalidate(todayVisitsProvider),
                ),
              ),
            )
          else if (loading)
            const SliverToBoxAdapter(child: SkeletonList(count: 3, height: 120))
          else if (waiting.isEmpty)
            SliverToBoxAdapter(
              child: _Frame(
                child: EmptyState(
                  icon: PhosphorIconsLight.couch,
                  message: l.emptyQueue,
                  art: EmptyArt.tea,
                ),
              ),
            )
          else
            SliverReorderableList(
              itemCount: waiting.length,
              onReorderItem: (from, to) {
                HapticFeedback.selectionClick();
                ref.read(receptionProvider).move(waiting, from, to);
              },
              proxyDecorator: (child, index, animation) => AnimatedBuilder(
                animation: animation,
                builder: (context, child) => Transform.scale(
                  scale: 1 + .02 * Curves.easeOut.transform(animation.value),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0x55000000),
                          blurRadius: 30 * animation.value,
                          offset: Offset(0, 12 * animation.value),
                        ),
                      ],
                    ),
                    child: child,
                  ),
                ),
                child: Material(type: MaterialType.transparency, child: child),
              ),
              itemBuilder: (context, i) {
                final v = waiting[i];
                final card = Padding(
                  padding: const EdgeInsets.only(bottom: Space.m),
                  child: Reveal(
                    index: i,
                    child: VisitCard(
                      visit: v,
                      position: i + 1,
                      dragHandle: canReorder && !touch && waiting.length > 1
                          ? ReorderableDragStartListener(
                              index: i,
                              child: const MouseRegion(
                                cursor: SystemMouseCursors.grab,
                                child: Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Icon(
                                    PhosphorIconsLight.dotsSixVertical,
                                    color: Palette.muted,
                                  ),
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                );
                return KeyedSubtree(
                  key: ValueKey(v.id),
                  child: canReorder && touch
                      ? ReorderableDelayedDragStartListener(
                          index: i,
                          child: card,
                        )
                      : card,
                );
              },
            ),
        ]),
        if (lookBoxed)
          const SliverToBoxAdapter(child: SizedBox(height: Space.l)),
        for (final w in trailing) SliverToBoxAdapter(child: w),
        const SliverToBoxAdapter(child: SizedBox(height: Space.l)),
        // Room for the floating phone bar.
        SliverToBoxAdapter(child: SizedBox(height: pageEndPadding(context))),
      ],
    );
  }
}

/// One waiting visitor.
class VisitCard extends ConsumerWidget {
  const VisitCard({
    super.key,
    required this.visit,
    required this.position,
    this.dragHandle,
  });

  final Visit visit;
  final int position;
  final Widget? dragHandle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final v = visit;
    final category = ref.watch(visitorCategoryMapProvider)[v.categoryId];
    final color = categoryColor(category);
    final now = ref.watch(minuteProvider);
    final role = ref.watch(currentUserProvider).value?.role;
    final appointment = v.appointmentId == null
        ? null
        : (ref.watch(todayAgendaProvider).value ?? const <Appointment>[])
              .where((a) => a.id == v.appointmentId)
              .firstOrNull;
    final waited = now.difference(v.arrivedAt);
    final long = waited.inMinutes >= 30;
    final first = position == 1;
    final service = ref.read(receptionProvider);

    final menu = PopupMenuButton<String>(
      tooltip: MaterialLocalizations.of(context).showMenuTooltip,
      icon: const Icon(PhosphorIconsLight.dotsThree, color: Palette.muted),
      onSelected: (value) {
        switch (value) {
          case 'appointment':
            showAppointmentEditor(
              context,
              fromVisit: v,
              start: DateTime(now.year, now.month, now.day + 1, 9),
            );
          case 'left':
            service.leave(v);
        }
      },
      itemBuilder: (context) => [
        if (role?.canManageAgenda ?? false)
          PopupMenuItem(
            value: 'appointment',
            child: ListTile(
              leading: const Icon(
                PhosphorIconsLight.calendarDots,
                color: Palette.gold,
              ),
              title: Text(l.giveAppointment),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        PopupMenuItem(
          value: 'left',
          child: ListTile(
            leading: const Icon(
              PhosphorIconsLight.signOut,
              color: Palette.muted,
            ),
            title: Text(l.visitorLeft),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );

    final admit = PillButton(
      label: l.admit,
      kind: first ? PillKind.gold : PillKind.outline,
      height: 42,
      icon: const Icon(PhosphorIconsLight.signIn, size: 18),
      onPressed: () {
        HapticFeedback.mediumImpact();
        service.admit(v);
      },
    );

    final waitedLabel = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              PhosphorIconsLight.clock,
              size: 16,
              color: long ? Palette.alert : Palette.muted,
            ),
            const SizedBox(width: 8),
            Text(
              duration(l, waited),
              style: text.titleMedium?.copyWith(
                color: long ? Palette.alert : Palette.text,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(l.arrivedAt(hm(context, v.arrivedAt)), style: text.bodySmall),
        if (_ticket(ref, v) case final n?)
          Text(
            l.wallTicket(n),
            style: text.labelMedium?.copyWith(color: Palette.gold),
          ),
      ],
    );

    // Phones: the card shows the essentials; a tap grows it into a sheet
    // with everything (purpose, appointment, every action).
    Widget openable(Widget card) => !isPhoneWidth(context)
        ? card
        : cardHero(
            tag: 'visit-${v.id}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => showVisitSheet(context, v, position),
              child: card,
            ),
          );

    // Swipe towards the reading end to admit, like archiving a mail. The
    // card springs back; the queue updates by itself.
    return Semantics(
      label: v.visitorName,
      child: Dismissible(
        key: ValueKey('swipe-${v.id}'),
        direction: DismissDirection.startToEnd,
        dismissThresholds: const {DismissDirection.startToEnd: .35},
        confirmDismiss: (_) async {
          HapticFeedback.mediumImpact();
          await service.admit(v);
          return false;
        },
        background: Container(
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsetsDirectional.only(start: 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            gradient: const LinearGradient(
              colors: [Palette.gold, Color(0xFFEFD488)],
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(PhosphorIconsBold.signIn, color: Palette.night),
              const SizedBox(width: 12),
              Text(
                l.admit,
                style: const TextStyle(
                  color: Palette.night,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
        child: openable(
          Semantics(
            container: true,
            label: '${l.queuePosition(position)}, ${v.visitorName}',
            child: Container(
              decoration: boxed(
                context,
                BoxDecoration(
                  borderRadius: BorderRadius.circular(Radii.card),
                  border: Border.all(
                    color: first
                        ? Palette.gold.withValues(alpha: .75)
                        : Palette.stroke,
                    width: first ? 1.3 : 1,
                  ),
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: [
                      Color.alphaBlend(
                        color.withValues(alpha: first ? .16 : .07),
                        Palette.surfaceTop,
                      ),
                      Palette.surfaceLow,
                    ],
                  ),
                  boxShadow: [
                    ...Elevation.card,
                    if (first)
                      BoxShadow(
                        color: Palette.gold.withValues(alpha: .16),
                        blurRadius: 30,
                      ),
                  ],
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: LayoutBuilder(
                builder: (context, box) {
                  final narrow = box.maxWidth < 700;
                  final identity = Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Position(
                        position: position,
                        highlight: first,
                        photo: v.photo,
                      ),
                      const SizedBox(width: Space.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (first)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  l.queueFirst.toUpperCase(),
                                  style: text.labelSmall?.copyWith(
                                    color: Palette.gold,
                                  ),
                                ),
                              ),
                            Text(
                              isolate(v.visitorName),
                              style: text.headlineSmall?.copyWith(fontSize: 21),
                            ),
                            if (v.organisation != null)
                              Text(
                                isolate(v.organisation!),
                                style: text.bodyMedium?.copyWith(
                                  color: Palette.gold,
                                ),
                              ),
                            const SizedBox(height: Space.s),
                            Wrap(
                              spacing: Space.s,
                              runSpacing: 6,
                              children: [
                                CategoryPill(category: category),
                                if (appointment != null)
                                  Pill(
                                    label: l.appointmentAt(
                                      hm(context, appointment.start),
                                    ),
                                    icon: PhosphorIconsLight.calendarCheck,
                                    color: Palette.text,
                                  )
                                else
                                  Pill(
                                    label: l.withoutAppointment,
                                    color: Palette.muted,
                                  ),
                                if (v.delegation.isNotEmpty)
                                  Pill(
                                    label: l.delegationCount(
                                      v.delegation.length,
                                    ),
                                    icon: PhosphorIconsLight.usersThree,
                                  ),
                              ],
                            ),
                            if (v.purpose != null) ...[
                              const SizedBox(height: Space.s),
                              NameText(
                                v.purpose!,
                                maxLines: 2,
                                style: text.bodySmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  );
                  return Container(
                    // Category colour as a slim edge on the reading side.
                    decoration: BoxDecoration(
                      border: BorderDirectional(
                        start: BorderSide(color: color, width: 4),
                      ),
                    ),
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      Space.m + 2,
                      Space.m + 2,
                      Space.s,
                      Space.m + 2,
                    ),
                    child: narrow
                        // Phones: who, from where, how long. One action at most.
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  _Position(
                                    position: position,
                                    highlight: first,
                                    photo: v.photo,
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (first)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 2,
                                            ),
                                            child: Text(
                                              l.queueFirst.toUpperCase(),
                                              style: text.labelSmall?.copyWith(
                                                color: Palette.gold,
                                              ),
                                            ),
                                          ),
                                        NameText(
                                          v.visitorName,
                                          maxLines: 2,
                                          style: text.titleLarge?.copyWith(
                                            fontSize: 21,
                                            height: 1.2,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          [
                                            if (v.organisation != null)
                                              isolate(v.organisation!),
                                            categoryName(context, category),
                                          ].join('  ·  '),
                                          // Two lines: a long organisation
                                          // would otherwise be cut mid-word.
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: text.bodySmall?.copyWith(
                                            color: color,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        duration(l, waited),
                                        style: text.titleMedium?.copyWith(
                                          color: long
                                              ? Palette.alert
                                              : Palette.text,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        hm(context, v.arrivedAt),
                                        style: text.bodySmall,
                                      ),
                                    ],
                                  ),
                                  ?dragHandle,
                                ],
                              ),
                              if (first) ...[
                                const SizedBox(height: Space.m),
                                // The next visitor: one big, thumb-sized action.
                                Row(
                                  children: [
                                    Expanded(
                                      child: PillButton(
                                        label: l.admit,
                                        height: 52,
                                        icon: const Icon(
                                          PhosphorIconsBold.signIn,
                                          size: 20,
                                        ),
                                        onPressed: () {
                                          HapticFeedback.mediumImpact();
                                          service.admit(v);
                                        },
                                      ),
                                    ),
                                    menu,
                                  ],
                                ),
                              ],
                            ],
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(child: identity),
                              const SizedBox(width: Space.m),
                              waitedLabel,
                              const SizedBox(width: Space.l),
                              admit,
                              menu,
                              ?dragHandle,
                            ],
                          ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Everything about one waiting visitor, with every action.
Future<void> showVisitSheet(
  BuildContext context,
  Visit initial,
  int position,
) => showCardSheet<void>(
  context: context,
  tag: 'visit-${initial.id}',
  builder: (context, tag) => SheetFrame(
    heroTag: tag,
    maxWidth: 480,
    child: Consumer(
      builder: (context, ref, _) {
        final waiting = ref.watch(waitingVisitsProvider);
        final v = waiting.where((x) => x.id == initial.id).firstOrNull;
        if (v == null) {
          // Admitted or gone: nothing left to act on here.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) Navigator.of(context).maybePop();
          });
          return const SizedBox(height: 120);
        }
        return _VisitDetails(visit: v, position: waiting.indexOf(v) + 1);
      },
    ),
  ),
);

class _VisitDetails extends ConsumerWidget {
  const _VisitDetails({required this.visit, required this.position});
  final Visit visit;
  final int position;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final v = visit;
    final category = ref.watch(visitorCategoryMapProvider)[v.categoryId];
    final color = categoryColor(category);
    final now = ref.watch(minuteProvider);
    final role = ref.watch(currentUserProvider).value?.role;
    final service = ref.read(receptionProvider);
    final appointment = v.appointmentId == null
        ? null
        : (ref.watch(todayAgendaProvider).value ?? const <Appointment>[])
              .where((a) => a.id == v.appointmentId)
              .firstOrNull;
    final waited = now.difference(v.arrivedAt);
    final long = waited.inMinutes >= 30;

    Widget fact(IconData icon, String label, String value, {Color? tint}) =>
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(Space.sm),
            decoration: BoxDecoration(
              color: const Color(0x14F2EDE1),
              borderRadius: BorderRadius.circular(Radii.field),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 18, color: tint ?? Palette.gold),
                const SizedBox(height: Space.s),
                Text(
                  value,
                  style: text.titleMedium?.copyWith(
                    color: tint ?? Palette.text,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(label, style: text.bodySmall),
              ],
            ),
          ),
        );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.card, 32, Space.card, Space.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _Position(
                position: position,
                highlight: position == 1,
                photo: v.photo,
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isolate(v.visitorName),
                      style: text.headlineSmall?.copyWith(height: 1.2),
                    ),
                    if (v.organisation != null)
                      Text(
                        isolate(v.organisation!),
                        style: text.bodyMedium?.copyWith(color: Palette.gold),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              CategoryPill(category: category),
              if (appointment != null)
                Pill(
                  label: l.appointmentAt(hm(context, appointment.start)),
                  icon: PhosphorIconsLight.calendarCheck,
                  color: Palette.text,
                )
              else
                Pill(label: l.withoutAppointment, color: Palette.muted),
            ],
          ),
          const SizedBox(height: Space.m),
          Row(
            children: [
              fact(
                PhosphorIconsLight.clock,
                _arrival(context, ref, l, v),
                duration(l, waited),
                tint: long ? Palette.alert : null,
              ),
              const SizedBox(width: Space.s),
              fact(
                PhosphorIconsLight.usersThree,
                l.queuePosition(position),
                '$position',
                tint: color,
              ),
            ],
          ),
          if (v.purpose != null) ...[
            const SizedBox(height: Space.m),
            Text(isolate(v.purpose!), style: text.bodyLarge),
          ],
          if (v.delegation.isNotEmpty) ...[
            const SizedBox(height: Space.m),
            DelegationList(members: v.delegation),
          ],
          const SizedBox(height: Space.l),
          PillButton(
            label: l.admit,
            height: 52,
            icon: const Icon(PhosphorIconsBold.signIn, size: 20),
            onPressed: () {
              HapticFeedback.mediumImpact();
              service.admit(v);
            },
          ),
          const SizedBox(height: Space.s),
          // Secondary actions stacked full width: long French labels
          // never wrap inside a half-width button.
          if (role?.canManageAgenda ?? false) ...[
            PillButton(
              label: l.giveAppointment,
              kind: PillKind.outline,
              height: 48,
              icon: const Icon(PhosphorIconsLight.calendarDots, size: 18),
              onPressed: () {
                Navigator.of(context).pop();
                showAppointmentEditor(
                  context,
                  fromVisit: v,
                  start: DateTime(now.year, now.month, now.day + 1, 9),
                );
              },
            ),
            const SizedBox(height: Space.s),
          ],
          PillButton(
            label: l.visitorLeft,
            kind: PillKind.ghost,
            height: 48,
            onPressed: () => service.leave(v),
          ),
        ],
      ),
    );
  }
}

class _Position extends StatelessWidget {
  const _Position({
    required this.position,
    required this.highlight,
    this.photo,
  });
  final int position;
  final bool highlight;

  /// The VIP's portrait: it takes the circle, the place in the queue moves
  /// to a small badge.
  final String? photo;

  @override
  Widget build(BuildContext context) {
    final number = Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: highlight
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF0D88E), Palette.gold],
              )
            : null,
        color: highlight ? null : Palette.surfaceHigh,
        border: Border.all(
          color: highlight ? Colors.transparent : Palette.stroke,
        ),
        boxShadow: highlight
            ? const [BoxShadow(color: Color(0x55D4B25A), blurRadius: 18)]
            : null,
      ),
      child: Text(
        '$position',
        style: TextStyle(
          fontFamily: Fonts.serif,
          fontSize: 24,
          height: 1,
          color: highlight ? Palette.night : Palette.gold,
          fontFeatures: const [FontFeature.liningFigures()],
        ),
      ),
    );
    final image = photoProvider(photo);
    if (image == null) return number;
    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Palette.gold, width: 1.6),
              image: DecorationImage(image: image, fit: BoxFit.cover),
            ),
          ),
          PositionedDirectional(
            end: -4,
            bottom: -4,
            child: Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: highlight ? Palette.gold : Palette.surfaceHigh,
                border: Border.all(color: Palette.night, width: 2),
              ),
              child: Text(
                '$position',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: highlight ? Palette.night : Palette.gold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _queueBox(BuildContext context, List<Widget> slivers) {
  if (!lookBoxed) return SliverMainAxisGroup(slivers: slivers);
  final pad = MediaQuery.sizeOf(context).width < 600 ? Space.s : Space.m;
  return DecoratedSliver(
    decoration: cardDecoration(context),
    sliver: SliverPadding(
      padding: EdgeInsets.fromLTRB(pad, pad + Space.xs, pad, 0),
      sliver: BoxLevel(
        level: BoxLevel.of(context) + 1,
        child: SliverMainAxisGroup(slivers: slivers),
      ),
    ),
  );
}

class _Frame extends StatelessWidget {
  const _Frame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: boxed(
      context,
      BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: Palette.stroke),
        gradient: Elevation.fill,
        boxShadow: Elevation.card,
      ),
    ),
    child: child,
  );
}

/// Who is with the minister right now.
class _WithMinister extends ConsumerWidget {
  const _WithMinister();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final visits = ref.watch(todayVisitsProvider).value ?? const <Visit>[];
    final head = headOf(l, ref.watch(officeProvider));
    // Several visitors can be with the minister at once (a delegation).
    final inside =
        visits.where((v) => v.status == VisitStatus.withHost).toList()..sort(
          (a, b) => (a.admittedAt ?? a.arrivedAt).compareTo(
            b.admittedAt ?? b.arrivedAt,
          ),
        );
    final available = ref.watch(ministerAvailableProvider);
    final busy = inside.isNotEmpty;
    final glow = busy
        ? Palette.gold
        : available
        ? Palette.muted
        : unavailableColor;

    return AnimatedSize(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Container(
        width: double.infinity,
        decoration: boxed(
          context,
          BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(
              color: busy
                  ? Palette.gold.withValues(alpha: .7)
                  : available
                  ? Palette.stroke
                  : unavailableColor.withValues(alpha: .45),
            ),
            gradient: Elevation.fill,
            boxShadow: Elevation.card,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            const Positioned.fill(
              child: StarLattice(cell: 30, color: Color(0x12D4B25A)),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const AlignmentDirectional(
                      -.8,
                      -1,
                    ).resolve(Directionality.of(context)),
                    radius: 1.3,
                    colors: [
                      glow.withValues(alpha: .14),
                      const Color(0x000B2D23),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Space.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The switch drops below the label when the column is
                  // narrow, rather than squeezing either.
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: Space.s,
                    runSpacing: Space.s,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _LiveDot(active: busy),
                          const SizedBox(width: Space.s),
                          Flexible(
                            child: Text(
                              inside.length > 1
                                  ? '${l.withMinister(head).toUpperCase()} · ${inside.length}'
                                  : l.withMinister(head).toUpperCase(),
                              style: text.labelSmall?.copyWith(
                                color: Palette.gold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const MinisterAvailability(),
                    ],
                  ),
                  const SizedBox(height: Space.m),
                  if (!busy)
                    Text(
                      available
                          ? l.nobodyWithMinister(head)
                          : l.ministerUnavailableLine(head),
                      style: text.titleLarge?.copyWith(
                        color: available ? Palette.muted : unavailableColor,
                      ),
                    )
                  else
                    for (var i = 0; i < inside.length; i++) ...[
                      if (i > 0)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: Space.m),
                          child: Divider(height: 1, color: Palette.stroke),
                        ),
                      _Inside(visit: inside[i], compact: inside.length > 1),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One visitor with the minister: name, organisation, category, time in,
/// and the button that ends this audience only.
class _Inside extends ConsumerWidget {
  const _Inside({required this.visit, required this.compact});
  final Visit visit;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final category = ref.watch(visitorCategoryMapProvider)[visit.categoryId];
    final now = ref.watch(minuteProvider);
    final since = duration(
      l,
      now.difference(visit.admittedAt ?? visit.arrivedAt),
    );
    final finish = PillButton(
      label: l.finishVisit,
      kind: PillKind.ghost,
      height: compact ? 38 : 44,
      icon: const Icon(PhosphorIconsLight.check, size: 18),
      onPressed: () => ref.read(receptionProvider).finish(visit),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isolate(visit.visitorName),
          style: compact ? text.headlineSmall : text.headlineMedium,
        ),
        if (visit.organisation != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              isolate(visit.organisation!),
              style: text.bodyMedium?.copyWith(color: Palette.gold),
            ),
          ),
        const SizedBox(height: Space.s + 4),
        Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            CategoryPill(category: category),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  PhosphorIconsLight.clock,
                  size: 16,
                  color: Palette.muted,
                ),
                const SizedBox(width: 4),
                Text(since, style: text.bodyMedium),
              ],
            ),
          ],
        ),
        SizedBox(height: compact ? Space.m : Space.l),
        finish,
      ],
    );
  }
}

/// Small breathing dot: gold while someone is with the minister.
class _LiveDot extends StatefulWidget {
  const _LiveDot({required this.active});
  final bool active;

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_LiveDot old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final animate =
        widget.active &&
        !(WidgetsBinding
            .instance
            .platformDispatcher
            .accessibilityFeatures
            .disableAnimations);
    if (animate && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!animate) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.active ? Palette.gold : Palette.muted;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: widget.active
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: .35 + .4 * _c.value),
                      blurRadius: 4 + 8 * _c.value,
                    ),
                  ]
                : null,
          ),
        ),
      ),
    );
  }
}

/// Visitors received (or gone) today.
class _Received extends ConsumerWidget {
  const _Received();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final categories = ref.watch(visitorCategoryMapProvider);
    final visits =
        (ref.watch(todayVisitsProvider).value ?? const <Visit>[])
            .where(
              (v) =>
                  v.status == VisitStatus.done || v.status == VisitStatus.left,
            )
            .toList()
          ..sort(
            (a, b) => (b.admittedAt ?? b.arrivedAt).compareTo(
              a.admittedAt ?? a.arrivedAt,
            ),
          );
    final received = visits.where((v) => v.status == VisitStatus.done).length;

    return BoxSection(
      heading: SectionHeading(label: l.receivedToday, count: received),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (visits.isEmpty)
            _Frame(
              child: Padding(
                padding: const EdgeInsets.all(Space.m),
                child: Row(
                  children: [
                    const Icon(
                      PhosphorIconsLight.coffee,
                      size: 20,
                      color: Palette.muted,
                    ),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Text(
                        l.receivedNone,
                        style: text.bodyMedium?.copyWith(color: Palette.muted),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            _Frame(
              child: ShowMore<Visit>(
                items: visits,
                builder: (context, _, i) => Column(
                  children: [
                    if (i > 0) const Divider(height: 1, color: Palette.line),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.m,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: categoryColor(
                                categories[visits[i].categoryId],
                              ),
                            ),
                          ),
                          const SizedBox(width: Space.m),
                          Expanded(
                            child: Text(
                              visits[i].visitorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyMedium?.copyWith(
                                color: visits[i].status == VisitStatus.left
                                    ? Palette.muted
                                    : Palette.text,
                              ),
                            ),
                          ),
                          if (visits[i].status == VisitStatus.left)
                            Text(l.visitorLeft, style: text.bodySmall)
                          else
                            Text(
                              hm(
                                context,
                                visits[i].admittedAt ?? visits[i].arrivedAt,
                              ),
                              style: text.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: Space.l),
          const _Expected(),
        ],
      ),
    );
  }
}

/// The appointments still to come today: who reception should expect next.
class _Expected extends ConsumerWidget {
  const _Expected();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final now = ref.watch(minuteProvider);
    final categories = ref.watch(visitorCategoryMapProvider);
    final arrived = {
      for (final v in ref.watch(todayVisitsProvider).value ?? const <Visit>[])
        if (v.appointmentId != null) v.appointmentId,
    };
    final next = [
      for (final a
          in ref.watch(todayAgendaProvider).value ?? const <Appointment>[])
        if (a.status == AppointmentStatus.scheduled &&
            a.start.isAfter(now.subtract(const Duration(minutes: 15))) &&
            !arrived.contains(a.id))
          a,
    ]..sort((a, b) => a.start.compareTo(b.start));
    String until(DateTime t) {
      final d = t.difference(now);
      if (d.isNegative) return hm(context, t);
      final h = d.inHours;
      final m = d.inMinutes % 60;
      return l.expectedIn(
        h == 0 ? '$m min' : '$h h ${m.toString().padLeft(2, '0')}',
      );
    }

    return BoxSection(
      heading: SectionHeading(label: l.expectedToday, count: next.length),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Frame(
            child: next.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(Space.m),
                    child: Text(
                      l.expectedNone,
                      style: text.bodyMedium?.copyWith(color: Palette.muted),
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < next.length && i < 6; i++) ...[
                        if (i > 0)
                          const Divider(height: 1, color: Palette.line),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.m,
                            vertical: Space.sm,
                          ),
                          child: Row(
                            children: [
                              Text(
                                hm(context, next[i].start),
                                style: text.titleSmall?.copyWith(
                                  color: i == 0 ? Palette.gold : Palette.text,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(width: Space.sm),
                              Icon(
                                categoryIcon(categories[next[i].categoryId]),
                                size: 16,
                                color: categoryColor(
                                  categories[next[i].categoryId],
                                ),
                              ),
                              const SizedBox(width: Space.s),
                              // The countdown sits under the name, so a
                              // long name is never cut for it.
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    NameText(
                                      next[i].visitorName,
                                      style: text.bodyMedium,
                                    ),
                                    if (i == 0)
                                      Text(
                                        until(next[i].start),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: text.bodySmall?.copyWith(
                                          color: Palette.gold,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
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

/// « Arrivé à 11:46 », with the visitor's ticket number when the lobby's
/// wall screen calls by number.
String _arrival(
  BuildContext context,
  WidgetRef ref,
  AppLocalizations l,
  Visit v,
) {
  final at = l.arrivedAt(hm(context, v.arrivedAt));
  final n = _ticket(ref, v);
  return n == null ? at : '$at · ${l.wallTicket(n)}';
}

/// The visitor's number of the day, when the wall screen is on.
int? _ticket(WidgetRef ref, Visit v) =>
    ref.watch(moduleOnProvider(AppModule.wall))
    ? ref.watch(ticketsProvider)[v.id]
    : null;
