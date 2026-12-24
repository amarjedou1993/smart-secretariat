import 'dart:math' as math;

import '../../app/cleared.dart';
import '../../core/widgets/swipe.dart';
import '../../core/office_text.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_icons.dart';

import '../../app/providers.dart';
import '../../app/admin.dart' show moduleOnProvider;
import '../../app/reception.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_menu.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../core/widgets/urgency.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../agenda/appointment_editor.dart';
import '../../app/staff.dart';
import 'availability.dart';
import 'reception_ui.dart';
import 'register_visitor.dart';
import '../../core/photo.dart';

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
            icon: const Icon(AppIcons.userPlus, size: 20),
            height: 48,
            onPressed: () => showRegisterVisitor(context),
          ),
      ],
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth >= 760) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(child: _Queue(header: true)),
                const Padding(padding: EdgeInsetsDirectional.only(end: 38)),
                SizedBox(
                  width: math.max(290, (box.maxWidth - 38) / 3.36),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.only(bottom: pageEndPadding(context)),
                    child: Column(
                      children: [
                        _WithMinister(),
                        Padding(
                          padding: EdgeInsets.only(
                            top: isRoomyScreen(context) ? 25.4 : 24,
                          ),
                        ),
                        _Received(),
                        Padding(
                          padding: EdgeInsets.only(
                            top: isRoomyScreen(context) ? 25.4 : 24,
                          ),
                        ),
                        _Expected(),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }
          return _Queue(
            header: true,
            leading: [
              const _WithMinister(),
              SizedBox(height: groupGap(context)),
            ],
            trailing: [
              const _Received(),
              SizedBox(height: groupGap(context)),
              const _Expected(),
            ],
          );
        },
      ),
    );
  }
}

/// The waiting queue, put in another order by drag.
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
        (role?.isPrincipal ?? false) || (role?.canReceiveVisitors ?? false);
    final touch = switch (Theme.of(context).platform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      _ => false,
    };

    return PageScrollView(
      slivers: [
        for (final w in leading) SliverToBoxAdapter(child: w),
        // Boxed look: the queue sits in one box, its cards inside it.
        if (header)
          SliverToBoxAdapter(
            child: HeadingLine(
              SectionHeading(
                tone: BoxTone.waiting,
                icon: AppIconsFill.armchair,
                label: l.waitingNow,
                count: waiting.length,
              ),
            ),
          ),
        _queueBox(context, [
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
                  roomy: true,
                  icon: AppIcons.armchair,
                  message: l.emptyQueue,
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
                          color: Colors.black.withValues(alpha: 0.33),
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
                final card = GroupedItem(
                  index: i,
                  child: VisitCard(
                    visit: v,
                    position: i + 1,
                    onUp: canReorder && i > 0
                        ? () => ref
                              .read(receptionProvider)
                              .move(waiting, i, i - 1)
                        : null,
                    onDown: canReorder && i < waiting.length - 1
                        ? () => ref
                              .read(receptionProvider)
                              .move(waiting, i, i + 1)
                        : null,
                    dragHandle: canReorder && waiting.length > 1
                        ? ReorderableDragStartListener(
                            index: i,
                            child: MouseRegion(
                              cursor: SystemMouseCursors.grab,
                              child: Padding(
                                padding: isPhoneWidth(context)
                                    ? const EdgeInsetsDirectional.fromSTEB(
                                        16,
                                        11,
                                        5,
                                        11,
                                      )
                                    : const EdgeInsetsDirectional.fromSTEB(
                                        20,
                                        Space.s,
                                        Space.s,
                                        Space.s,
                                      ),
                                child: Icon(
                                  AppIcons.dotsSixVertical,
                                  color: Palette.muted,
                                ),
                              ),
                            ),
                          )
                        : null,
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
          SliverToBoxAdapter(child: SizedBox(height: groupGap(context))),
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
    this.onUp,
    this.onDown,
  });

  final Visit visit;
  final int position;

  /// One place earlier or later in the queue, without dragging.
  final VoidCallback? onUp;
  final VoidCallback? onDown;
  final Widget? dragHandle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final v = visit;
    final category = ref.watch(visitorCategoryMapProvider)[v.categoryId];

    final now = ref.watch(minuteProvider);
    final role = ref.watch(currentUserProvider).value?.role;
    final waited = now.difference(v.arrivedAt);
    final long = waited.inMinutes >= 30;
    final first = position == 1;
    final service = ref.read(receptionProvider);

    final menu = AppMenu(
      items: [
        if (onUp != null)
          AppMenuItem(label: l.moveUp, icon: AppIcons.arrowUp, onTap: onUp!),
        if (onDown != null)
          AppMenuItem(
            label: l.moveDown,
            icon: AppIcons.arrowDown,
            onTap: onDown!,
          ),
        if (role?.canManageAgenda ?? false)
          AppMenuItem(
            label: l.giveAppointment,
            icon: AppIcons.calendarPlus,
            onTap: () => showAppointmentEditor(
              context,
              fromVisit: v,
              start: DateTime(now.year, now.month, now.day + 1, 9),
            ),
          ),
        AppMenuItem(
          label: l.visitorLeft,
          icon: AppIcons.signOut,
          destructive: true,
          onTap: () => service.leave(v),
        ),
      ],
      builder: (context, toggle) => IconButton(
        tooltip: MaterialLocalizations.of(context).showMenuTooltip,
        icon: Icon(AppIcons.dotsThree, color: Palette.muted),
        onPressed: toggle,
      ),
    );

    // The row shows the essentials; a tap grows it into a sheet with
    // everything (purpose, appointment, every action).
    Widget openable(Widget card) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => showVisitSheet(context, v, position),
      child: card,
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
            gradient: LinearGradient(colors: [Palette.ink, Palette.ink]),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(AppIcons.signIn, color: Palette.onInk),
              const SizedBox(width: 12),
              Text(
                l.admit,
                style: TextStyle(
                  color: Palette.onInk,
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
              decoration: cardDecoration(context),
              clipBehavior: Clip.antiAlias,
              child: Container(
                padding: isPhoneWidth(context)
                    ? const EdgeInsetsDirectional.fromSTEB(13, 14, 9, 14)
                    : EdgeInsetsDirectional.fromSTEB(
                        17,
                        17,
                        9,
                        isRoomyScreen(context) ? 15.7 : 16.3,
                      ),
                // Who, from where, how long. One action at most.
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        _Position(
                          position: position,
                          highlight: first,
                          photo: v.photo,
                        ),
                        Padding(
                          padding: EdgeInsetsDirectional.only(
                            end: isPhoneWidth(context) ? 11 : 14,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              NameText(
                                v.visitorName,
                                maxLines: 2,
                                style: text.titleMedium?.copyWith(
                                  fontSize: isPhoneWidth(context) ? 15 : 18,
                                  height: headLine(context, 1.2),
                                  fontWeight: Weights.name,
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.only(
                                  top: isPhoneWidth(context) ? 3 : 1.5,
                                ),
                              ),
                              Padding(
                                padding: EdgeInsetsDirectional.only(
                                  end: isRoomyScreen(context) ? 2 : 0,
                                ),
                                child: Text.rich(
                                  TextSpan(
                                    text: [
                                      if (v.organisation != null)
                                        isolate(v.organisation!),
                                      categoryName(
                                        context,
                                        category,
                                        detail: v.categoryDetail,
                                      ),
                                    ].join(' · '),
                                    children: [
                                      if (v.delegation.isNotEmpty)
                                        WidgetSpan(
                                          alignment:
                                              PlaceholderAlignment.middle,
                                          child: _Companions(
                                            v.delegation.length,
                                          ),
                                        ),
                                    ],
                                  ),
                                  // Two lines: a long organisation
                                  // would otherwise be cut mid-word.
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodySmall?.copyWith(
                                    color: first
                                        ? Palette.accent
                                        : Palette.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: EdgeInsetsDirectional.only(
                            end: isPhoneWidth(context) ? 8 : 14,
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              duration(l, waited),
                              style: text.titleMedium?.copyWith(
                                fontSize: 16,
                                height: 1.4,
                                color: long ? Palette.alert : Palette.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              hm(context, v.arrivedAt),
                              style: text.bodySmall?.copyWith(
                                height: 1.4,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        dragHandle ?? const SizedBox(width: Space.s),
                      ],
                    ),
                    if (first) ...[
                      const Padding(padding: EdgeInsets.only(top: 14)),
                      // The next visitor: one big, thumb-sized action.
                      Row(
                        children: [
                          Expanded(
                            child: PillButton(
                              label: l.admit,
                              height: isPhoneWidth(context) ? 48 : 52,
                              icon: const Icon(AppIcons.signIn, size: 20),
                              onPressed: () {
                                HapticFeedback.mediumImpact();
                                service.admit(v);
                              },
                            ),
                          ),
                          if (!isPhoneWidth(context))
                            const SizedBox(width: Space.xs),
                          menu,
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How many come with a visitor: « +2 » beside the category.
class _Companions extends StatelessWidget {
  const _Companions(this.count);
  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).delegationCount(count),
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsetsDirectional.only(start: Space.s),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.usersThree, size: 16, color: Palette.muted),
          const SizedBox(width: Space.xs),
          Text(
            '+$count',
            textDirection: TextDirection.ltr,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Palette.muted, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );
}

/// Everything about one waiting visitor, with every action.
Future<void> showVisitSheet(
  BuildContext context,
  Visit initial,
  int position,
) => showAppDialog<void>(
  context: context,
  builder: (_) => SheetFrame(
    maxWidth: 460,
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
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetHeader(title: isolate(v.visitorName)),
            Flexible(
              child: _VisitDetails(visit: v, position: waiting.indexOf(v) + 1),
            ),
          ],
        );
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

    return SingleChildScrollView(
      padding: isPhoneWidth(context)
          ? detailPadding(context).copyWith(bottom: 14.5)
          : detailPadding(context).copyWith(bottom: 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: Space.s),
          if (v.photo != null) ...[
            Center(
              child: GoldAvatar(
                initials: '',
                size: 96,
                letters: 26,
                photo: photoProvider(v.photo),
              ),
            ),
            const SizedBox(height: Space.m),
          ],
          Wrap(
            alignment: v.photo == null
                ? WrapAlignment.start
                : WrapAlignment.center,
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              CategoryPill(category: category, detail: v.categoryDetail),
              if (v.urgent) const UrgentPill(),
              if (appointment != null)
                Pill(
                  label: l.appointmentAt(hm(context, appointment.start)),
                  icon: AppIcons.calendarCheck,
                  color: Palette.text,
                )
              else
                Pill(label: l.withoutAppointment, plain: true),
            ],
          ),
          const SizedBox(height: Space.m),
          DetailBox(
            rows: [
              DetailFact(
                label: l.arrivedAt(hm(context, v.arrivedAt)),
                value: duration(l, waited),
                tint: long ? Palette.alert : null,
              ),
              if (_ticket(ref, v) case final n?)
                DetailFact(label: 'N°', value: '$n')
              else
                DetailFact(
                  label: l.queuePosition(position),
                  value: '$position',
                ),
              if (v.organisation != null)
                DetailFact(
                  label: l.organisationLabel,
                  value: isolate(v.organisation!),
                ),
              if (v.purpose != null)
                DetailFact(label: l.subjectLabel, value: isolate(v.purpose!)),
            ],
          ),
          if (v.delegation.isNotEmpty) ...[
            const SizedBox(height: Space.m),
            DetailBox(
              title: l.delegation,
              count: v.delegation.length,
              rows: [
                for (final m in v.delegation)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.m,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(isolate(m.name), style: text.bodyLarge),
                        if (m.title != null)
                          Text(isolate(m.title!), style: text.bodySmall),
                      ],
                    ),
                  ),
              ],
            ),
          ],
          Padding(
            padding: EdgeInsets.only(top: isPhoneWidth(context) ? 26 : 30),
          ),
          StackedButtons(slim: true, [
            PillButton(
              label: l.admit,
              icon: const Icon(AppIcons.signIn, size: 18),
              onPressed: () {
                HapticFeedback.mediumImpact();
                service.admit(v);
              },
            ),
            if (role?.canManageAgenda ?? false)
              PillButton(
                label: l.giveAppointment,
                kind: PillKind.outline,
                icon: const Icon(AppIcons.calendarPlus, size: 18),
                onPressed: () {
                  Navigator.of(context).pop();
                  showAppointmentEditor(
                    context,
                    fromVisit: v,
                    start: DateTime(now.year, now.month, now.day + 1, 9),
                  );
                },
              ),
            PillButton(
              label: l.visitorLeft,
              kind: PillKind.ghost,
              onPressed: () => service.leave(v),
            ),
          ]),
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
    // Mockup: the next one in an ink disc, the others in a thin ring.
    final number = Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: highlight ? Palette.ink : null,
        border: highlight ? null : Border.all(color: Palette.edge),
      ),
      child: Text(
        '$position',
        style: TextStyle(
          fontFamily: Fonts.sans,
          fontSize: 19,
          fontWeight: FontWeight.w600,
          height: 1,
          color: highlight ? Palette.onInk : Palette.text,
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
                color: highlight ? Palette.ink : Palette.surfaceHigh,
                border: Border.all(color: Palette.night, width: 2),
              ),
              child: Text(
                '$position',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: highlight ? Palette.onInk : Palette.gold,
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
  return DecoratedSliver(
    decoration: cardDecoration(context),
    sliver: SliverPadding(
      // The place of the frame.
      padding: const EdgeInsets.symmetric(vertical: 1),
      sliver: BoxLevel(
        level: BoxLevel.of(context) + 1,
        rows: true,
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
    final canSwitch =
        ref.watch(currentUserProvider).value?.role.isPrincipal ?? false;

    return AnimatedSize(
      clipBehavior: Clip.none,
      duration: const Duration(milliseconds: 320),
      curve: Motion.out,
      alignment: Alignment.topCenter,
      child: Container(
        width: double.infinity,
        decoration: cardDecoration(context),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(17, 17, 17, 17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The switch drops below the label when the column is
                  // narrow, rather than squeezing either.
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: Space.s,
                      runSpacing: 10,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _LiveDot(active: busy),
                            const Padding(
                              padding: EdgeInsetsDirectional.only(end: 10),
                            ),
                            Flexible(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  inside.length > 1
                                      ? '${l.withMinister(head)} · ${inside.length}'
                                      : l.withMinister(head),
                                  style: titleTracking(
                                    context,
                                    text.titleMedium?.copyWith(
                                      fontSize: boxTitleSize(context),
                                      letterSpacing: isArabic(context)
                                          ? 0
                                          : -.022 * boxTitleSize(context),
                                      height: headLine(context, 1.25),
                                      fontWeight: FontWeight.w700,
                                    ),
                                    -.02,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Bleed(
                          vertical: isPhoneWidth(context) || !canSwitch ? 0 : 2,
                          child: const MinisterAvailability(),
                        ),
                      ],
                    ),
                  ),
                  // Phones: the green or red pill already says it.
                  if (busy || !isPhoneWidth(context))
                    SizedBox(height: isPhoneWidth(context) ? Space.m : 10),
                  if (!busy && isPhoneWidth(context))
                    const SizedBox.shrink()
                  else if (!busy)
                    Seat(
                      upright: 2.5,
                      big: 2.5,
                      child: Text(
                        available
                            ? l.nobodyWithMinister(head)
                            : l.ministerUnavailableLine(head),
                        style: text.titleLarge?.copyWith(
                          fontSize: 18,
                          height: readLine(context),
                          fontWeight: FontWeight.w500,
                          color: available ? Palette.muted : unavailableColor,
                        ),
                      ),
                    )
                  else
                    for (var i = 0; i < inside.length; i++) ...[
                      if (i > 0)
                        Padding(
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
      icon: const Icon(AppIcons.check, size: 18),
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
              style: text.bodyMedium?.copyWith(color: Palette.text),
            ),
          ),
        const SizedBox(height: Space.s + 4),
        Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            CategoryPill(category: category, detail: visit.categoryDetail),
            if (visit.urgent) const UrgentPill(),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.clock, size: 16, color: Palette.muted),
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
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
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
        ref
            .watch(clearedProvider)
            .keep(
              (ref.watch(todayVisitsProvider).value ?? const <Visit>[]).where(
                (v) =>
                    v.status == VisitStatus.done ||
                    v.status == VisitStatus.left,
              ),
              Clearable.visit,
            )
          ..sort(
            (a, b) => (b.admittedAt ?? b.arrivedAt).compareTo(
              a.admittedAt ?? a.arrivedAt,
            ),
          );
    final received = visits.where((v) => v.status == VisitStatus.done).length;

    return BoxSection(
      rows: true,
      heading: SectionHeading(
        label: l.receivedToday,
        size: isPhoneWidth(context) ? null : 18,
        count: received,
        tone: BoxTone.done,
        icon: AppIconsFill.checkCircle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (visits.isEmpty)
            _Frame(child: _NoneYet(AppIcons.usersThree, l.receivedNone))
          else
            _Frame(
              child: ShowMore<Visit>(
                items: visits,
                builder: (context, _, i) => Hairline(
                  shown: i > 0,
                  indent: 17,
                  endIndent: Space.m,
                  child: SwipeRow(
                    clear: Clearable.visit(visits[i]),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.m,
                        vertical: 13,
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
                  ),
                ),
              ),
            ),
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
        h == 0
            ? l.minutesShort(m)
            : isArabic(context)
            ? '$h س${m == 0 ? '' : ' $m'}'
            : '$h h ${m.toString().padLeft(2, '0')}',
      );
    }

    return BoxSection(
      rows: true,
      heading: SectionHeading(
        label: l.expectedToday,
        size: isPhoneWidth(context) ? null : 18,
        count: next.length,
        tone: BoxTone.agenda,
        icon: AppIconsFill.calendarBlank,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Frame(
            child: next.isEmpty
                ? _NoneYet(AppIcons.sunHorizon, l.expectedNone, low: true)
                : Column(
                    children: [
                      for (var i = 0; i < next.length && i < 6; i++)
                        Hairline(
                          shown: i > 0,
                          indent: 17,
                          endIndent: Space.m,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              17,
                              i == 0 && isPhoneWidth(context) ? 14 : 13,
                              17,
                              (isPhoneWidth(context)
                                      ? (i == 0 ? 12.2 : 13)
                                      : (i == next.length - 1 || i == 5)
                                      ? 13.4
                                      : 13) +
                                  lineDrift(context, [
                                    (15, readLine(context)),
                                    if (i == 0) (13, readLine(context)),
                                  ]) -
                                  arabicWide(context, .3),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  hm(context, next[i].start),
                                  style: text.titleSmall?.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsetsDirectional.only(
                                    end: isPhoneWidth(context)
                                        ? 16
                                        : isRoomyScreen(context)
                                        ? 11
                                        : 13.5,
                                  ),
                                ),
                                Icon(
                                  categoryIcon(categories[next[i].categoryId]),
                                  size: 18,
                                  color: categoryColor(
                                    categories[next[i].categoryId],
                                  ),
                                ),
                                const SizedBox(width: Space.sm),
                                // The countdown sits under the name, so a
                                // long name is never cut for it.
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      NameText(
                                        next[i].visitorName,
                                        style: text.bodyMedium?.copyWith(
                                          fontSize: 15,
                                        ),
                                      ),
                                      if (i == 0)
                                        Text(
                                          until(next[i].start),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: text.bodySmall?.copyWith(
                                            color: Palette.text,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// The visitor's number of the day, when the wall screen is on.
int? _ticket(WidgetRef ref, Visit v) =>
    ref.watch(moduleOnProvider(AppModule.wall))
    ? ref.watch(ticketsProvider)[v.id]
    : null;

/// One quiet line where a short list has nothing yet.
class _NoneYet extends StatelessWidget {
  const _NoneYet(this.icon, this.words, {this.low = false});

  /// The slimmer line of the coming visitors.
  final bool low;
  final IconData icon;
  final String words;

  @override
  Widget build(BuildContext context) => Padding(
    padding: low && isPhoneWidth(context)
        ? const EdgeInsetsDirectional.fromSTEB(19, 13, 19, 13)
        : EdgeInsetsDirectional.fromSTEB(
            isPhoneWidth(context) ? 27 : 31,
            isPhoneWidth(context) ? 21 : 24.5,
            19,
            isPhoneWidth(context) ? 21 : 25.5,
          ),
    child: Row(
      spacing: 14,
      children: [
        Icon(icon, size: 20, color: Palette.muted),
        Expanded(
          child: Text(
            words,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontSize: 15, color: Palette.muted),
          ),
        ),
      ],
    ),
  );
}
