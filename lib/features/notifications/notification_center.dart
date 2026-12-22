import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../app/staff.dart';
import '../../core/photo.dart';
import '../../core/theme/phosphor.dart';
import '../../core/office_text.dart' show instructionName;
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../agenda/agenda_screen.dart' show showAppointmentDetails;
import 'sound_settings.dart';
import '../reception/alerts.dart' show noticeText;
import '../reception/reception_ui.dart';

/// The notification centre: what needs a decision (photos, audience
/// requests, finished instructions) and what changed (agenda notices).
/// A tap goes straight to the thing; a read notice leaves the list; a
/// handled request leaves it by itself.
///
/// Wide screens: a panel that drops from the bell, the page stays usable.
/// Phones: its own page, with the back arrow.

enum NotifKind { photo, audience, instruction, notice }

class NotifItem {
  const NotifItem({
    required this.id,
    required this.kind,
    required this.time,
    this.notice,
    this.photo,
    this.audience,
    this.instruction,
  });
  final String id;
  final NotifKind kind;
  final DateTime time;
  final Notice? notice;
  final PhotoRequest? photo;
  final AudienceRequest? audience;
  final Instruction? instruction;

  bool get toHandle => kind != NotifKind.notice;
}

/// Everything the signed-in person should see, newest first.
final notificationsProvider = Provider<List<NotifItem>>((ref) {
  final role = ref.watch(currentUserProvider).value?.role;
  if (role == null) return const [];
  return [
    if (role.canManageDirectory)
      for (final p in ref.watch(photoRequestsProvider).value ?? const [])
        NotifItem(
          id: 'photo-${p.personId}',
          kind: NotifKind.photo,
          time: p.requestedAt,
          photo: p,
        ),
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
    for (final n in ref.watch(noticesProvider).value ?? const <Notice>[])
      if (!n.read)
        NotifItem(
          id: 'notice-${n.id}',
          kind: NotifKind.notice,
          time: n.createdAt,
          notice: n,
        ),
  ]..sort((a, b) => b.time.compareTo(a.time));
});

/// Who has a bell: everyone but the lobby's screen. The sounds of the
/// alerts are chosen there.
bool hasNotifications(Role? role) => role != null && role != Role.wallScreen;

/// Bell in the page header. Wide: toggles the drop-down panel. Phone:
/// opens the notifications page.
class NoticeBell extends ConsumerStatefulWidget {
  const NoticeBell({super.key});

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
      context.go('/notifications');
      return;
    }
    setState(() => _panel.isShowing ? _panel.hide() : _panel.show());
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
            icon: count > 0
                ? PhosphorIconsBold.bellRinging
                : PhosphorIconsBold.bell,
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
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 420,
          constraints: BoxConstraints(
            maxHeight: (height - 120).clamp(320, 640),
          ),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Palette.card,
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: Palette.cardBorder),
            boxShadow: Elevation.lifted,
          ),
          child: NotificationList(onDone: onDone, dense: true),
        ),
      ),
    );
  }
}

/// The notifications page on phones.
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
          child: const NotificationList(),
        ),
      ),
    );
  }
}

/// Header, "to handle" and "new" sections, or the calm empty scene.
class NotificationList extends ConsumerWidget {
  const NotificationList({super.key, this.onDone, this.dense = false});

  /// Called before leaving for the thing tapped (closes the panel).
  final VoidCallback? onDone;
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final items = ref.watch(notificationsProvider);
    final toHandle = items.where((i) => i.toHandle).toList();
    final news = items.where((i) => !i.toHandle).toList();
    final pad = dense ? Space.card : 0.0;
    final now = ref.watch(minuteProvider);
    final today = DateUtils.dateOnly(now);
    final byDay = <DateTime, List<NotifItem>>{};
    for (final i in [...news]..sort((a, b) => b.time.compareTo(a.time))) {
      byDay.putIfAbsent(DateUtils.dateOnly(i.time), () => []).add(i);
    }

    Widget section(String label, List<NotifItem> list) => Padding(
      padding: EdgeInsets.fromLTRB(
        dense ? pad : Space.xs,
        Space.m,
        pad,
        Space.s,
      ),
      child: Row(
        children: [
          Text(
            label.toUpperCase(),
            style: text.labelSmall?.copyWith(
              color: Palette.muted,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(width: Space.s),
          Text('${list.length}', style: text.labelSmall),
        ],
      ),
    );

    // The page (not the bell panel): each group is one white box with
    // rows split by inset hairlines, like Apple Mail; headings sit above.
    Widget group(List<Widget> rows) {
      if (dense) return Column(children: rows);
      return Container(
        margin: const EdgeInsets.only(bottom: Space.s),
        padding: const EdgeInsets.symmetric(vertical: Space.xs),
        decoration: cardDecoration(context),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (k, r) in rows.indexed) ...[
              if (k > 0)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 80),
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: Palette.border,
                  ),
                ),
              r,
            ],
          ],
        ),
      );
    }

    final body = <Widget>[
      if (toHandle.isNotEmpty) ...[
        section(l.notifToHandle, toHandle),
        group([
          for (final i in toHandle)
            _NotifRow(item: i, onDone: onDone, inset: dense ? pad : Space.m),
        ]),
      ],
      if (news.isNotEmpty) ...[
        section(l.notifNew, news),
        // By day, newest first: Aujourd'hui, Hier, then the date.
        for (final day in byDay.keys) ...[
          if (byDay.length > 1 || day != today)
            Padding(
              padding: EdgeInsets.fromLTRB(
                dense ? pad : Space.xs,
                Space.s,
                pad,
                Space.xs,
              ),
              child: Text(
                dayHeading(context, l, day, now),
                style: text.bodySmall?.copyWith(color: Palette.muted),
              ),
            ),
          group([
            for (final i in byDay[day]!)
              // Swipe a news line away once read, as in a phone inbox.
              SwipeAction(
                key: ValueKey('notif-${i.notice?.id ?? i.time}'),
                enabled: !dense && i.notice != null,
                label: l.markRead,
                icon: PhosphorIconsBold.checks,
                onSwipe: () =>
                    ref.read(receptionProvider).markNoticeRead(i.notice!),
                child: _NotifRow(
                  item: i,
                  onDone: onDone,
                  inset: dense ? pad : Space.m,
                  grouped: true,
                ),
              ),
          ]),
        ],
      ],
    ];

    final read = news.isEmpty
        ? null
        : TextButton.icon(
            onPressed: () async {
              HapticFeedback.selectionClick();
              final service = ref.read(receptionProvider);
              for (final i in news) {
                await service.markNoticeRead(i.notice!);
              }
            },
            icon: const Icon(PhosphorIconsBold.checks, size: 18),
            label: Text(l.markAllRead),
            style: TextButton.styleFrom(foregroundColor: Palette.link),
          );
    final header = Padding(
      padding: EdgeInsets.fromLTRB(pad, dense ? Space.card : 0, pad, 0),
      child: dense
          ? Row(
              children: [
                Expanded(child: Text(l.notices, style: text.headlineSmall)),
                ?read,
                const _SoundsButton(iconOnly: true),
              ],
            )
          // On a narrow phone, or in large letters, one under the other.
          : Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [const _SoundsButton(), ?read],
            ),
    );

    if (items.isEmpty) {
      return SingleChildScrollView(
        padding: EdgeInsets.all(dense ? Space.card : 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (dense) ...[
                  Expanded(child: Text(l.notices, style: text.headlineSmall)),
                  const _SoundsButton(iconOnly: true),
                ] else
                  const _SoundsButton(),
              ],
            ),
            const SizedBox(height: Space.m),
            EmptyState(
              icon: PhosphorIconsBold.bell,
              message: l.notifAllClear,
              art: EmptyArt.night,
            ),
          ],
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        Flexible(
          child: ListView(
            shrinkWrap: dense,
            padding: EdgeInsets.only(
              bottom: dense ? Space.s : pageEndPadding(context),
            ),
            children: body,
          ),
        ),
      ],
    );
  }
}

/// « Sons des alertes ».
class _SoundsButton extends StatelessWidget {
  const _SoundsButton({this.iconOnly = false});
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const icon = Icon(PhosphorIconsBold.speakerHigh, size: 18);
    void open() => showSoundSettings(context);
    return iconOnly
        ? IconButton(
            tooltip: l.soundsTitle,
            onPressed: open,
            color: Palette.text,
            icon: icon,
          )
        : TextButton.icon(
            onPressed: open,
            icon: icon,
            label: Text(l.soundsTitle),
            style: TextButton.styleFrom(
              foregroundColor: Palette.link,
              minimumSize: const Size(48, 48),
            ),
          );
  }
}

class _NotifRow extends ConsumerWidget {
  const _NotifRow({
    required this.item,
    required this.onDone,
    this.inset = 0,
    this.grouped = false,
  });

  /// Under a day heading: the time alone is enough.
  final bool grouped;
  final NotifItem item;
  final VoidCallback? onDone;
  final double inset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final now = ref.watch(minuteProvider);
    final people = {
      for (final p in ref.watch(staffPeopleProvider).value ?? const <Person>[])
        p.id: p,
    };
    final i = item;

    final (
      Widget lead,
      String title,
      String? body,
      Color tint,
    ) = switch (i.kind) {
      NotifKind.photo => (
        GoldAvatar(
          initials: '',
          size: 48,
          photo: photoProvider(i.photo!.photo),
        ),
        l.notifPhoto(i.photo!.personName),
        l.photoPending,
        Palette.gold,
      ),
      NotifKind.audience => (
        _face(people[i.audience!.fromPersonId], i.audience!.fromName),
        i.audience!.isMeeting
            ? l.notifMeetingRequest(i.audience!.fromName)
            : l.notifAudience(i.audience!.fromName),
        i.audience!.subject,
        i.audience!.urgent ? Palette.alert : Palette.gold,
      ),
      NotifKind.instruction => (
        _face(people[i.instruction!.toPersonId], i.instruction!.toName),
        l.notifInstructionDone(i.instruction!.toName),
        instructionName(l, i.instruction!),
        Palette.accent,
      ),
      NotifKind.notice => (
        IconBadge(
          switch (i.notice!.kind) {
            NoticeKind.cancelled => PhosphorIconsBold.calendarX,
            NoticeKind.delegated => PhosphorIconsBold.arrowBendUpRight,
            NoticeKind.rescheduled => PhosphorIconsBold.clockClockwise,
            NoticeKind.added => PhosphorIconsBold.calendarPlus,
            NoticeKind.speechAdded => PhosphorIconsBold.filePdf,
            NoticeKind.speechMissing => PhosphorIconsBold.fileDashed,
          },
          color: i.notice!.urgent || i.notice!.kind == NoticeKind.speechMissing
              ? Palette.urgent
              : i.notice!.kind == NoticeKind.delegated
              ? Palette.gold
              : Palette.accent,
          size: 48,
        ),
        noticeText(context, i.notice!),
        i.notice!.note,
        i.notice!.kind == NoticeKind.delegated ? Palette.gold : Palette.accent,
      ),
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

    final service = ref.read(staffServiceProvider);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: inset == 0 ? 0 : Space.s),
      child: Pressable(
        radius: Radii.field,
        onTap: open,
        semanticLabel: title,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: inset == 0 ? 0 : Space.sm,
            vertical: Space.sm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              lead,
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NameText(
                      title,
                      maxLines: 3,
                      style: text.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    if (body != null) ...[
                      const SizedBox(height: Space.xs),
                      NameText(body, maxLines: 2, style: text.bodySmall),
                    ],
                    const SizedBox(height: Space.xs),
                    Text(
                      grouped && !DateUtils.isSameDay(i.time, now)
                          ? hm(context, i.time)
                          : _ago(context, l, i.time, now),
                      style: text.labelMedium?.copyWith(color: tint),
                    ),
                    if (i.kind == NotifKind.photo) ...[
                      const SizedBox(height: Space.s),
                      Row(
                        children: [
                          PillButton(
                            label: l.approve,
                            height: 36,
                            icon: const Icon(PhosphorIconsBold.check, size: 16),
                            onPressed: () => service.approvePhoto(i.photo!),
                          ),
                          const SizedBox(width: Space.s),
                          PillButton(
                            label: l.reject,
                            kind: PillKind.ghost,
                            height: 36,
                            onPressed: () => service.rejectPhoto(i.photo!),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: Space.s),
              Padding(
                padding: const EdgeInsets.only(top: Space.s),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tint,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _face(Person? p, String name) => GoldAvatar(
    initials:
        p?.initials ??
        name
            .split(' ')
            .where((w) => w.isNotEmpty)
            .take(2)
            .map((w) => w[0])
            .join(),
    size: 48,
    photo: photoProvider(p?.photoUrl),
  );
}

String _ago(
  BuildContext context,
  AppLocalizations l,
  DateTime t,
  DateTime now,
) {
  final d = now.difference(t);
  if (d.inMinutes < 1) return l.justNow;
  if (d.inMinutes < 60) return l.minutesAgo(d.inMinutes);
  if (DateUtils.isSameDay(t, now)) return hm(context, t);
  return latinDigits(dayAndTime(context, t));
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
