import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../app/staff.dart';
import '../../core/theme/app_icons.dart';
import '../../core/office_text.dart' show instructionName;
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../agenda/agenda_screen.dart' show showAppointmentDetails;
import '../folders/folders_screen.dart' show waitedFor;
import 'sound_settings.dart';
import '../reception/alerts.dart' show noticeText;
import '../reception/reception_ui.dart';

/// The notification centre: what needs a decision (audience requests,
/// finished instructions, photos), then what changed (agenda notices, the
/// new ones in bold). A tap goes straight to the thing.
///
/// A panel under the bell, on every screen; a page of its own when the
/// phone's own notification opens it.

enum NotifKind { photo, audience, instruction, notice }

class NotifItem {
  const NotifItem({
    required this.id,
    required this.kind,
    required this.time,
    this.fresh = true,
    this.notice,
    this.photo,
    this.audience,
    this.instruction,
  });
  final String id;
  final NotifKind kind;
  final DateTime time;

  /// Not seen yet, or still to handle.
  final bool fresh;
  final Notice? notice;
  final PhotoRequest? photo;
  final AudienceRequest? audience;
  final Instruction? instruction;
}

/// Everything for the signed-in person: what waits for an answer first,
/// then the last notices, newest first.
final notificationFeedProvider = Provider<List<NotifItem>>((ref) {
  final role = ref.watch(currentUserProvider).value?.role;
  if (role == null) return const [];
  final notices = [...ref.watch(noticesProvider).value ?? const <Notice>[]]
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return [
    if (role.handlesAudiences) ...[
      for (final a in ref.watch(pendingAudiencesProvider))
        NotifItem(
          id: 'audience-${a.id}',
          kind: NotifKind.audience,
          time: a.createdAt,
          audience: a,
        ),
      for (final i in ref.watch(instructionsProvider).value ?? const [])
        if (i.status == InstructionStatus.done)
          NotifItem(
            id: 'instruction-${i.id}',
            kind: NotifKind.instruction,
            time: i.updatedAt ?? i.createdAt,
            instruction: i,
          ),
    ],
    if (role.canManageDirectory)
      for (final p in ref.watch(photoRequestsProvider).value ?? const [])
        NotifItem(
          id: 'photo-${p.personId}',
          kind: NotifKind.photo,
          time: p.requestedAt,
          photo: p,
        ),
    for (final n in notices.take(30))
      NotifItem(
        id: 'notice-${n.id}',
        kind: NotifKind.notice,
        time: n.createdAt,
        fresh: !n.read,
        notice: n,
      ),
  ];
});

/// What the bell counts.
final notificationsProvider = Provider<List<NotifItem>>(
  (ref) => [
    for (final i in ref.watch(notificationFeedProvider))
      if (i.fresh) i,
  ],
);

/// Who has a bell: everyone but the lobby's screen. The sounds of the
/// alerts are chosen there.
bool hasNotifications(Role? role) => role != null && role != Role.wallScreen;

/// Bell in the page header: opens the panel under it.
class NoticeBell extends ConsumerStatefulWidget {
  const NoticeBell({super.key, this.bare = false});
  final bool bare;

  @override
  ConsumerState<NoticeBell> createState() => _NoticeBellState();
}

class _NoticeBellState extends ConsumerState<NoticeBell> {
  final _panel = OverlayPortalController();
  final _link = LayerLink();
  final _group = Object();

  void _toggle() {
    HapticFeedback.selectionClick();
    if (isPhoneWidth(context)) {
      _openOnPhone();
      return;
    }
    setState(() => _panel.isShowing ? _panel.hide() : _panel.show());
  }

  /// Phones: as wide as the page, and Android's back closes it.
  Future<void> _openOnPhone() {
    final bell = context.findRenderObject()! as RenderBox;
    final top = bell.localToGlobal(Offset(0, bell.size.height)).dy + Space.s;
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 220),
      transitionBuilder: (context, t, _, child) => FadeTransition(
        opacity: t,
        child: ScaleTransition(
          scale: Tween(
            begin: .96,
            end: 1.0,
          ).animate(CurvedAnimation(parent: t, curve: Curves.easeOutCubic)),
          alignment: AlignmentDirectional.topEnd.resolve(
            Directionality.of(context),
          ),
          child: child,
        ),
      ),
      pageBuilder: (context, _, _) {
        final screen = MediaQuery.sizeOf(context);
        return Padding(
          padding: EdgeInsets.fromLTRB(Space.m, top, Space.m, Space.m),
          child: Align(
            alignment: Alignment.topCenter,
            child: _Panel(
              maxHeight: screen.height * .7,
              child: NotificationList(
                onDone: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        );
      },
    );
  }

  void _close() {
    if (_panel.isShowing) setState(_panel.hide);
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(currentUserProvider).value?.role;
    if (!hasNotifications(role)) return const SizedBox.shrink();
    // Already on the notifications page: no bell pointing to itself.
    if (GoRouter.maybeOf(context)?.state.uri.path == '/notifications') {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    final count = ref.watch(notificationsProvider).length;
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _panel,
        overlayChildBuilder: (_) => Positioned(
          left: 0,
          top: 0,
          child: CompositedTransformFollower(
            link: _link,
            showWhenUnlinked: false,
            targetAnchor: rtl ? Alignment.bottomLeft : Alignment.bottomRight,
            followerAnchor: rtl ? Alignment.topLeft : Alignment.topRight,
            offset: const Offset(0, 12),
            child: TapRegion(
              groupId: _group,
              onTapOutside: (_) => _close(),
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.escape): _close,
                },
                child: Focus(
                  autofocus: true,
                  child: _DropPanel(
                    alignment: rtl ? Alignment.topLeft : Alignment.topRight,
                    onDone: _close,
                  ),
                ),
              ),
            ),
          ),
        ),
        child: TapRegion(
          groupId: _group,
          child: RoundIconButton(
            bare: widget.bare,
            icon: AppIcons.bellRinging,
            tooltip: l.notifCount(count),
            badge: count,
            onPressed: _toggle,
          ),
        ),
      ),
    );
  }
}

/// The drop-down card under the bell.
class _DropPanel extends StatelessWidget {
  const _DropPanel({required this.alignment, required this.onDone});
  final Alignment alignment;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.scale(
          scale: .96 + .04 * t,
          alignment: alignment,
          child: child,
        ),
      ),
      child: SizedBox(
        width: 400,
        child: _Panel(
          maxHeight: (height - 120).clamp(320, 640),
          child: NotificationList(onDone: onDone),
        ),
      ),
    );
  }
}

/// The white card that floats under the bell.
class _Panel extends StatelessWidget {
  const _Panel({required this.maxHeight, required this.child});
  final double maxHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Palette.card,
        borderRadius: BorderRadius.circular(Radii.menu),
        border: Border.all(color: Palette.edge),
        boxShadow: Elevation.lifted,
      ),
      child: child,
    ),
  );
}

/// The same list as a page, where the phone's own notification leads.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AppShell(
      location: '/notifications',
      title: l.notices,
      // A readable column on wide screens rather than a line across.
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: PageListView(
            padding: EdgeInsets.only(bottom: pageEndPadding(context)),
            children: [
              Container(
                decoration: cardDecoration(context),
                clipBehavior: Clip.antiAlias,
                child: const NotificationList(page: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The title, the rows, then the way to the sounds.
class NotificationList extends ConsumerWidget {
  const NotificationList({super.key, this.onDone, this.page = false});

  /// Called before leaving for the thing tapped (closes the panel).
  final VoidCallback? onDone;

  /// On a page: its header says the title, and the page scrolls.
  final bool page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final items = ref.watch(notificationFeedProvider);
    final unread = [
      for (final i in items)
        if (i.fresh && i.notice != null) i.notice!,
    ];

    final readAll = unread.isEmpty
        ? null
        : LinkButton(
            label: l.markAllRead,
            icon: AppIcons.checks,
            onPressed: () async {
              HapticFeedback.selectionClick();
              final service = ref.read(receptionProvider);
              for (final n in unread) {
                await service.markNoticeRead(n);
              }
            },
          );
    final rows = items.isEmpty
        ? <Widget>[EmptyState(icon: AppIcons.bell, message: l.notifAllClear)]
        : [
            for (final i in items)
              // Swipe a new notice away once read, as in a phone inbox.
              SwipeAction(
                key: ValueKey(i.id),
                enabled: i.notice != null && i.fresh,
                label: l.markRead,
                icon: AppIcons.checks,
                onSwipe: () =>
                    ref.read(receptionProvider).markNoticeRead(i.notice!),
                child: _NotifRow(item: i, onDone: onDone),
              ),
          ];

    // Inside the panel or its page: nothing draws a box of its own.
    return BoxLevel(
      level: 1,
      rows: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!page || readAll != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                Space.m,
                Space.xs,
                Space.s,
                0,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: Row(
                  children: [
                    if (!page)
                      Semantics(
                        header: true,
                        child: Text(
                          l.notices,
                          style: text.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    if (!page) const Spacer(),
                    if (readAll != null)
                      page
                          ? Expanded(
                              child: Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: readAll,
                              ),
                            )
                          : readAll,
                  ],
                ),
              ),
            ),
          if (page)
            ...rows
          else
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: rows,
              ),
            ),
          Divider(height: 1, thickness: 1, color: Palette.border),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.s,
                vertical: Space.xs,
              ),
              child: LinkButton(
                label: l.soundsTitle,
                icon: AppIcons.speakerHigh,
                onPressed: () => showSoundSettings(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The drawing and the colour of a notice, the same as on the web.
(IconData, Color) _lookOf(NotifItem i) => switch (i.kind) {
  NotifKind.audience => (
    AppIcons.handWaving,
    i.audience!.urgent ? Palette.urgent : Palette.info,
  ),
  NotifKind.instruction => (AppIcons.clipboardText, Palette.ok),
  NotifKind.photo => (AppIcons.camera, Palette.accent),
  NotifKind.notice => switch (i.notice!.kind) {
    NoticeKind.added => (AppIcons.plusCircle, Palette.ok),
    NoticeKind.rescheduled => (AppIcons.arrowsLeftRight, Palette.accent),
    NoticeKind.cancelled => (AppIcons.calendarX, Palette.urgent),
    NoticeKind.delegated => (AppIcons.paperPlaneTilt, Palette.info),
    NoticeKind.speechAdded => (AppIcons.filePdf, Palette.ok),
    NoticeKind.speechMissing => (AppIcons.fileDashed, Palette.urgent),
  },
};

class _NotifRow extends ConsumerWidget {
  const _NotifRow({required this.item, required this.onDone});
  final NotifItem item;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final now = ref.watch(minuteProvider);
    final i = item;
    final (icon, color) = _lookOf(i);
    final words = switch (i.kind) {
      NotifKind.photo => l.notifPhoto(i.photo!.personName),
      NotifKind.audience =>
        i.audience!.isMeeting
            ? l.notifMeetingRequest(i.audience!.fromName)
            : l.notifAudience(i.audience!.fromName),
      NotifKind.instruction =>
        '${l.notifInstructionDone(i.instruction!.toName)} · '
            '${instructionName(l, i.instruction!)}',
      NotifKind.notice => noticeText(context, i.notice!),
    };

    Future<void> open() async {
      HapticFeedback.selectionClick();
      final router = GoRouter.of(context);
      switch (i.kind) {
        case NotifKind.photo:
          onDone?.call();
          router.go('/admin/directory');
        case NotifKind.audience:
          onDone?.call();
          router.go('/audiences');
        case NotifKind.instruction:
          onDone?.call();
          router.go('/instructions');
        case NotifKind.notice:
          await _openNotice(context, ref, i.notice!, onDone);
      }
    }

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.m,
              vertical: Space.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconBadge(icon, color: color, size: 40),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NameText(
                        words,
                        maxLines: 4,
                        style: text.bodyLarge?.copyWith(
                          fontSize: 15,
                          height: 1.4,
                          color: Palette.text,
                          fontWeight: i.fresh
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      Text(
                        waitedFor(l, now.difference(i.time)),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A notice about an appointment: mark it read, then open that appointment.
Future<void> _openNotice(
  BuildContext context,
  WidgetRef ref,
  Notice n,
  VoidCallback? onDone,
) async {
  final service = ref.read(receptionProvider);
  // Handed over by the minister: mark it read and open the page that
  // handles it.
  if (n.kind == NoticeKind.delegated || n.kind.isSpeech) {
    await service.markNoticeRead(n);
    if (!context.mounted) return;
    final router = GoRouter.of(context);
    onDone?.call();
    router.go(n.link ?? (n.kind.isSpeech ? '/speeches' : '/'));
    return;
  }
  final canEdit =
      ref.read(currentUserProvider).value?.role.canManageAgenda ?? false;
  final id = n.appointmentId;
  final day = n.to ?? n.from;
  Appointment? a;
  if (id != null && day != null) {
    final start = DateTime(day.year, day.month, day.day);
    final list = await ref
        .read(agendaRepositoryProvider)
        .watchRange(
          ref.read(hostIdProvider),
          start,
          start.add(const Duration(days: 1)),
        )
        .first;
    a = list.where((x) => x.id == id).firstOrNull;
  }
  await service.markNoticeRead(n);
  if (!context.mounted) return;
  final nav = Navigator.of(context, rootNavigator: true);
  onDone?.call();
  if (a != null) await showAppointmentDetails(nav.context, a, canEdit: canEdit);
}
