import '../../core/office_text.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/folders.dart';
import '../../app/providers.dart';
import '../../app/reception.dart' show hostIdProvider, minuteProvider;
import '../../core/photo.dart';
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/animated_items.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/select.dart';
import '../../core/widgets/split.dart';
import '../../core/widgets/ui.dart';
import '../../core/refusal.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';
import '../staff/instructions_screen.dart' show askNote;

// ---- Shared vocabulary ------------------------------------------------------

Color get _normalColor => Palette.info;
Color get _urgentColor => Palette.accent;
Color get _signedColor => Palette.ok;

Color folderPriorityColor(FolderPriority p) => switch (p) {
  FolderPriority.normal => _normalColor,
  FolderPriority.urgent => _urgentColor,
  FolderPriority.veryUrgent => Palette.alert,
};

IconData folderPriorityIcon(FolderPriority p) => switch (p) {
  FolderPriority.normal => PhosphorIconsBold.fileText,
  FolderPriority.urgent => PhosphorIconsBold.lightning,
  FolderPriority.veryUrgent => PhosphorIconsFill.lightning,
};

String folderPriorityName(AppLocalizations l, FolderPriority p) => switch (p) {
  FolderPriority.normal => l.folderPriorityNormal,
  FolderPriority.urgent => l.folderPriorityUrgent,
  FolderPriority.veryUrgent => l.folderPriorityVeryUrgent,
};

/// Where the folder stands. Seen from the SG's office, a folder the SG
/// approved is « Transmis au Ministre » until it is handed back.
String folderStatusName(AppLocalizations l, SignFolder f, {String? viewer}) {
  if (forwardedFrom(f, viewer)) return l.folderForwarded;
  return switch (f.status) {
    FolderStatus.waiting => l.folderStatusWaiting(headOfHost(l, f.hostId)),
    FolderStatus.signed => l.folderStatusSigned,
    FolderStatus.returned => l.folderStatusReturned,
    FolderStatus.handedBack => l.folderStatusHandedBack,
  };
}

/// The SG approved it and it now belongs to the minister's office.
bool forwardedFrom(SignFolder f, String? viewer) =>
    viewer != null && f.hostId != viewer && f.status != FolderStatus.handedBack;

Color folderStatusColor(FolderStatus s) => switch (s) {
  FolderStatus.waiting => Palette.gold,
  FolderStatus.signed => _signedColor,
  FolderStatus.returned => _urgentColor,
  FolderStatus.handedBack => Palette.muted,
};

/// "45 min", "5 h", "2 jours".
String waitedFor(AppLocalizations l, Duration d) {
  if (d.inMinutes < 60) {
    return l.minutesShort(d.inMinutes < 1 ? 1 : d.inMinutes);
  }
  if (d.inHours < 24) return l.agoHours(d.inHours);
  return l.agoDays(d.inDays);
}

/// "Pour aujourd'hui, 17:00" or "Pour le lun. 9 déc.".
String folderDue(
  BuildContext context,
  AppLocalizations l,
  DateTime due,
  DateTime now,
) {
  final sameDay =
      due.year == now.year && due.month == now.month && due.day == now.day;
  return sameDay
      ? l.folderDueToday(hm(context, due))
      : l.folderDueOn(shortDay(context, due));
}

bool _canManage(Role? r) => (r?.isDesk ?? false) || r == Role.superAdmin;

// ---- Screen -----------------------------------------------------------------

class FoldersScreen extends ConsumerStatefulWidget {
  const FoldersScreen({super.key});

  @override
  ConsumerState<FoldersScreen> createState() => _FoldersScreenState();
}

enum _Tab { toSign, toHandBack, done }

class _FoldersScreenState extends ConsumerState<FoldersScreen> {
  var _tab = _Tab.toSign;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final role = ref.watch(currentUserProvider).value?.role;
    final now = ref.watch(minuteProvider);
    final async = ref.watch(foldersProvider);
    final all = async.value ?? const <SignFolder>[];
    final host = ref.watch(hostIdProvider);
    final waiting = ref.watch(waitingFoldersProvider);
    final toHandBack =
        [
          for (final f in all)
            if (f.toHandBack && f.hostId == host) f,
        ]..sort(
          (a, b) => (b.decidedAt ?? b.receivedAt).compareTo(
            a.decidedAt ?? a.receivedAt,
          ),
        );
    final done =
        [
          for (final f in all)
            if ((f.status == FolderStatus.handedBack &&
                    now.difference(f.handedBackAt ?? f.receivedAt).inDays <=
                        30) ||
                forwardedFrom(f, host))
              f,
        ]..sort(
          (a, b) => (b.handedBackAt ?? b.receivedAt).compareTo(
            a.handedBackAt ?? a.receivedAt,
          ),
        );
    final manage = _canManage(role);
    final wanted = [
      for (final f in waiting)
        if (f.isWanted) f,
    ];

    final segments = Segmented<_Tab>(
      segments: [
        Segment(_Tab.toSign, '${l.foldersToSign} · ${waiting.length}'),
        Segment(
          _Tab.toHandBack,
          '${l.foldersToHandBack} · ${toHandBack.length}',
        ),
        Segment(_Tab.done, l.foldersDone),
      ],
      value: _tab,
      onChanged: (v) => setState(() => _tab = v),
    );

    final List<Widget> body;
    if (failedEmpty(async)) {
      body = [LoadError(onRetry: () => ref.invalidate(foldersProvider))];
    } else if (async.isLoading && !async.hasValue) {
      body = [const SkeletonList(count: 3, height: 140)];
    } else {
      body = switch (_tab) {
        _Tab.toSign => [
          // Phones: the tab already counts them, each card says the rest.
          if (!isPhoneWidth(context))
            Reveal(
              child: _DeskSummary(
                waiting: waiting,
                now: now,
                minister: role?.isPrincipal ?? false,
                head: headOfHost(l, host),
                sg: host == Office.sg.hostId,
              ),
            ),
          if (manage && wanted.isNotEmpty) ...[
            const SizedBox(height: Space.m),
            for (final f in wanted) ...[
              _WantedBanner(folder: f),
              const SizedBox(height: Space.s),
            ],
          ],
          SizedBox(height: isPhoneWidth(context) ? Space.xs : Space.l),
          if (waiting.isEmpty)
            EmptyState(
              icon: PhosphorIconsBold.signature,
              message: role?.isPrincipal ?? false
                  ? l.foldersEmptyMinister
                  : l.foldersEmptyDesk(headOf(l, Office.fromHost(host))),
              art: EmptyArt.tea,
            )
          else
            // Groups fold away too, when their last folder is signed.
            AnimatedItems(
              children: [
                for (final p in FolderPriority.values.reversed)
                  if (waiting.any((f) => f.priority == p))
                    Column(
                      key: ValueKey('group-${p.name}'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _GroupLabel(
                          priority: p,
                          count: waiting.where((f) => f.priority == p).length,
                        ),
                        const SizedBox(height: Space.sm),
                        _FolderGrid(
                          grouped: true,
                          key: ValueKey('wait-${p.name}'),
                          folders: [
                            for (final f in waiting)
                              if (f.priority == p) f,
                          ],
                          now: now,
                        ),
                        const SizedBox(height: Space.l),
                      ],
                    ),
              ],
            ),
        ],
        _Tab.toHandBack => [
          if (toHandBack.isEmpty)
            EmptyState(
              icon: PhosphorIconsBold.trayArrowDown,
              message: l.foldersEmptyHandBack,
              art: EmptyArt.night,
            )
          else
            _FolderGrid(
              key: const ValueKey('back'),
              folders: toHandBack,
              now: now,
            ),
        ],
        _Tab.done => [
          if (done.isEmpty)
            EmptyState(
              icon: PhosphorIconsBold.checks,
              message: l.foldersEmptyDone,
              art: EmptyArt.night,
            )
          else
            ShowMore<SignFolder>(
              items: done,
              builder: (context, f, i) => _DoneRow(folder: f),
            ),
        ],
      };
    }

    final firstShown = switch (_tab) {
      _Tab.toSign => waiting.firstOrNull,
      _Tab.toHandBack => toHandBack.firstOrNull,
      _Tab.done => done.firstOrNull,
    };
    return AppShell(
      location: '/folders',
      title: l.navFolders,
      subtitle: l.foldersSubtitle,
      actions: [
        segments,
        if (manage)
          PillButton(
            label: l.folderNew,
            icon: const Icon(PhosphorIconsBold.plus, size: 20),
            onPressed: () => showFolderForm(context),
          ),
      ],
      child: SplitPane(
        // Each tab starts on its own first folder.
        key: ValueKey(_tab),
        initial: firstShown == null
            ? null
            : SplitDetail(firstShown.id, (_) => folderPane(firstShown)),
        list: PageListView(
          padding: EdgeInsets.only(bottom: pageEndPadding(context)),
          children: body,
        ),
      ),
    );
  }
}

/// The desk at a glance: how many folders, how pressing, the oldest.
class _DeskSummary extends StatelessWidget {
  const _DeskSummary({
    required this.waiting,
    required this.now,
    required this.minister,
    required this.head,
    this.sg = false,
  });
  final List<SignFolder> waiting;
  final DateTime now;
  final String head;

  /// The SG's desk: folders wait for his visa rather than a signature.
  final bool sg;

  /// The minister reads "your signature"; the secretariat "the minister's".
  final bool minister;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final veryUrgent = waiting
        .where((f) => f.priority == FolderPriority.veryUrgent)
        .length;
    final late = waiting.where((f) => f.isLate(now)).length;
    final oldest = waiting.isEmpty
        ? null
        : waiting
              .map((f) => f.receivedAt)
              .reduce((a, b) => a.isBefore(b) ? a : b);
    final accent = veryUrgent > 0 || late > 0 ? Palette.alert : Palette.gold;
    final details = [
      if (veryUrgent > 0) l.foldersVeryUrgentCount(veryUrgent),
      if (late > 0) l.foldersLateCount(late),
      if (oldest != null)
        l.folderWaitingSince(waitedFor(l, now.difference(oldest))),
    ];
    return GlassCard(
      padding: const EdgeInsets.all(Space.card),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: .12),
              border: Border.all(color: accent.withValues(alpha: .45)),
            ),
            child: Text(
              '${waiting.length}',
              style: TextStyle(
                fontFamily: Fonts.serif,
                fontSize: 30,
                height: 1,
                color: Color.lerp(accent, Palette.text, .25),
                fontFeatures: const [FontFeature.liningFigures()],
              ),
            ),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  minister
                      ? (sg
                            ? l.foldersWaitingVisa(waiting.length)
                            : l.foldersWaitingCount(waiting.length))
                      : l.foldersWaitingDesk(head, waiting.length),
                  style: text.titleLarge,
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: Space.xs),
                  Text(
                    details.map(isolate).join(' · '),
                    style: text.bodyMedium?.copyWith(
                      color: veryUrgent > 0 || late > 0
                          ? Palette.alert
                          : Palette.muted,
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

class _GroupLabel extends StatelessWidget {
  const _GroupLabel({required this.priority, required this.count});
  final FolderPriority priority;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ToneTitle(
      label: folderPriorityName(l, priority),
      tone: switch (priority) {
        FolderPriority.veryUrgent => BoxTone.agenda,
        FolderPriority.urgent => BoxTone.instructions,
        FolderPriority.normal => BoxTone.progress,
      },
      icon: switch (priority) {
        FolderPriority.normal => PhosphorIconsFill.fileText,
        _ => PhosphorIconsFill.lightning,
      },
      trailing: Text(
        '$count',
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Palette.muted),
      ),
    );
  }
}

class _FolderGrid extends ConsumerWidget {
  const _FolderGrid({
    super.key,
    required this.folders,
    required this.now,
    this.grouped = false,
  });
  final List<SignFolder> folders;
  final DateTime now;

  /// Under a priority kicker: the cards leave the priority pill out.
  final bool grouped;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final role = ref.watch(currentUserProvider).value?.role;
    final decide = role?.handlesAudiences ?? false;
    final host = ref.watch(hostIdProvider);
    final sg = host == Office.sg.hostId;
    // Phones: swipe to sign a waiting folder (the SG: to approve it and send
    // it on), or to mark one handed back.
    Widget swipe(SignFolder f, Widget card) {
      final mine = f.hostId == host;
      final sign = mine && f.isWaiting && decide;
      final back = mine && f.toHandBack && _canManage(role);
      return SwipeAction(
        key: ValueKey('swipe-${f.id}'),
        label: sign ? (sg ? l.folderVisa : l.folderSign) : l.folderHandBack,
        icon: sign
            ? (sg ? PhosphorIconsBold.sealCheck : PhosphorIconsBold.signature)
            : PhosphorIconsBold.trayArrowDown,
        enabled: (sign || back) && isPhoneWidth(context),
        onSwipe: () => sign
            ? (sg ? visaFolder(context, ref, f) : signFolder(context, ref, f))
            : handBackFolder(context, ref, f),
        child: card,
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final cols = box.maxWidth >= 980 ? 2 : 1;
        final w = (box.maxWidth - Space.m * (cols - 1)) / cols;
        Widget item(int i) => Reveal(
          key: ValueKey(folders[i].id),
          index: i,
          child: SplitSelectable(
            id: folders[i].id,
            child: swipe(
              folders[i],
              FolderCard(folder: folders[i], now: now, showPriority: !grouped),
            ),
          ),
        );
        // One column: a signed or handed-back folder folds away.
        if (cols == 1) {
          return AnimatedItems(
            gap: Space.m,
            children: [for (var i = 0; i < folders.length; i++) item(i)],
          );
        }
        return Wrap(
          spacing: Space.m,
          runSpacing: Space.m,
          children: [
            for (var i = 0; i < folders.length; i++)
              SizedBox(width: w, child: item(i)),
          ],
        );
      },
    );
  }
}

// ---- Card -------------------------------------------------------------------

/// One parapheur. Wide screens show every action; phones keep the card
/// light (one action) and open the rest in a sheet.
class FolderCard extends ConsumerWidget {
  const FolderCard({
    super.key,
    required this.folder,
    required this.now,
    this.showPriority = true,
  });
  final SignFolder folder;
  final DateTime now;

  /// False in the lists grouped by priority.
  final bool showPriority;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final f = folder;
    final ar = isArabic(context);
    final phone = compactCards(context);
    final role = ref.watch(currentUserProvider).value?.role;
    final host = ref.watch(hostIdProvider);
    final forwarded = forwardedFrom(f, host);
    final late = f.isLate(now);
    final color = forwarded
        ? Palette.muted
        : f.isWaiting
        ? folderPriorityColor(f.priority)
        : folderStatusColor(f.status);
    final meta = <(IconData, String, Color)>[
      if (forwarded)
        (
          PhosphorIconsBold.paperPlaneRight,
          folderStatusName(l, f, viewer: host),
          Palette.muted,
        )
      else if (f.isWaiting && phone && f.dueAt != null)
        // The date it is due says enough on a small card.
        ...const <(IconData, String, Color)>[]
      else if (f.isWaiting)
        (
          PhosphorIconsBold.hourglassMedium,
          l.folderWaitingSince(waitedFor(l, now.difference(f.receivedAt))),
          Palette.muted,
        )
      else
        (
          PhosphorIconsBold.checkCircle,
          folderStatusName(l, f, viewer: host),
          folderStatusColor(f.status),
        ),
      if (f.visaed && !forwarded)
        (PhosphorIconsBold.sealCheck, l.folderVisaed, Palette.ok),
      if (f.isWaiting && f.dueAt != null)
        (
          PhosphorIconsBold.calendarBlank,
          late ? l.folderOverdue : folderDue(context, l, f.dueAt!, now),
          late ? Palette.alert : Palette.muted,
        ),
    ];
    return Pressable(
      onTap: () => showFolderSheet(context, f),
      semanticLabel: f.subject,
      child: Container(
        // A calm white card like the mockup: the priority speaks in the
        // pill and the kicker above the group, never as a stripe or tint.
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.card),
          color: Palette.card,
          border: Border.all(
            color: late ? Palette.alert : Palette.edge,
            width: late ? 1.5 : 1,
          ),
          boxShadow: Elevation.card,
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(phone ? Space.m : Space.card),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PagePhoto(
                            photo: f.photo,
                            width: phone ? 56 : 72,
                            onTap: f.photo == null
                                ? null
                                : () => showPagePhoto(context, f.photo!),
                          ),
                          SizedBox(width: phone ? Space.sm : Space.m),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: Space.s,
                                  runSpacing: Space.xs,
                                  children: [
                                    // Under a « Très urgent » kicker the
                                    // card does not say it again.
                                    if (f.isWaiting && showPriority)
                                      Pill(
                                        label: folderPriorityName(
                                          l,
                                          f.priority,
                                        ),
                                        color: color,
                                        icon: folderPriorityIcon(f.priority),
                                      ),
                                    if (f.isWanted)
                                      Pill(
                                        label: l.folderWanted(
                                          headOfHost(l, f.hostId),
                                        ),
                                        color: Palette.gold,
                                        icon: PhosphorIconsBold.handGrabbing,
                                        filled: true,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: Space.s),
                                // Its own direction: a French subject on an
                                // Arabic screen ends with "…" on the right.
                                NameText(
                                  f.subject,
                                  style: text.titleMedium?.copyWith(
                                    height: 1.3,
                                  ),
                                  maxLines: 2,
                                ),
                                const SizedBox(height: Space.xs),
                                Text(
                                  f.fromName(ar),
                                  style: text.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: Space.s),
                                Wrap(
                                  spacing: Space.m,
                                  runSpacing: Space.xs,
                                  children: [
                                    for (final (icon, label, c) in meta)
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(icon, size: 16, color: c),
                                          const SizedBox(width: Space.xs),
                                          Flexible(
                                            child: Text(
                                              label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: text.bodySmall?.copyWith(
                                                color: c,
                                                fontWeight: c == Palette.muted
                                                    ? null
                                                    : FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                                if (f.status == FolderStatus.returned &&
                                    f.remark != null) ...[
                                  const SizedBox(height: Space.s),
                                  _Quote(text: f.remark!),
                                ],
                                if (f.isWaiting &&
                                    f.note != null &&
                                    !phone) ...[
                                  const SizedBox(height: Space.s),
                                  _Quote(text: f.note!),
                                ],
                              ],
                            ),
                          ),
                          if (phone)
                            Padding(
                              padding: const EdgeInsets.only(top: Space.xs),
                              child: Icon(
                                ar
                                    ? PhosphorIconsBold.caretLeft
                                    : PhosphorIconsBold.caretRight,
                                size: 16,
                                color: Palette.muted,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: Space.m),
                      FolderActions(folder: f, role: role, compact: phone),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Quote extends StatelessWidget {
  const _Quote({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsetsDirectional.fromSTEB(
      Space.sm,
      Space.s,
      Space.sm,
      Space.s,
    ),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(Radii.field),
      color: Palette.surfaceHigh.withValues(alpha: .6),
      border: BorderDirectional(
        start: BorderSide(color: Palette.gold, width: 2),
      ),
    ),
    child: Text(
      isolate(text),
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: Palette.text, fontStyle: FontStyle.italic),
    ),
  );
}

/// The thumbnail of the first page, like a sheet of paper on the desk.
class PagePhoto extends StatelessWidget {
  const PagePhoto({
    super.key,
    required this.photo,
    this.width = 72,
    this.onTap,
  });
  final String? photo;
  final double width;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final image = photoProvider(photo);
    final h = width * 1.38;
    final page = Container(
      width: width,
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: image == null ? Palette.surfaceHigh : Palette.card,
        border: Border.all(color: Palette.stroke),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.33),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
        image: image == null
            ? null
            : DecorationImage(image: image, fit: BoxFit.cover),
      ),
      child: image == null
          ? Icon(
              PhosphorIconsBold.fileText,
              size: width * .4,
              color: Palette.ghost,
            )
          : null,
    );
    return onTap == null
        ? page
        : Pressable(
            onTap: onTap,
            radius: 6,
            semanticLabel: AppLocalizations.of(context).folderPhoto,
            child: page,
          );
  }
}

/// The page, full screen, zoomable.
Future<void> showPagePhoto(BuildContext context, String photo) =>
    showAppDialog<void>(
      context: context,
      builder: (context) => GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(Space.l),
            child: InteractiveViewer(
              maxScale: 4,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image(image: photoProvider(photo)!),
              ),
            ),
          ),
        ),
      ),
    );

// ---- Actions ----------------------------------------------------------------

/// What can be done with a folder, for who is looking.
class FolderActions extends ConsumerWidget {
  const FolderActions({
    super.key,
    required this.folder,
    required this.role,
    this.compact = false,
    this.inSheet = false,
  });
  final SignFolder folder;
  final Role? role;

  /// Phone list: only the main action.
  final bool compact;

  /// In the detail sheet: buttons stacked full width.
  final bool inSheet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final f = folder;
    final decide = role?.handlesAudiences ?? false;
    final manage = _canManage(role);
    final minister = role?.isPrincipal ?? false;
    final host = ref.watch(hostIdProvider);
    // Approved by the SG and now at the minister's office: the SG's side
    // only follows it.
    if (f.hostId != host) return const SizedBox.shrink();
    final sg = host == Office.sg.hostId;
    void close() {
      if (inSheet) closeDetail(context);
    }

    final buttons = <Widget>[];
    if (f.isWaiting && decide) {
      // Every parapheur passes through the SG: approving it and sending it
      // on to the minister is his usual answer; signing is for those within
      // his delegation.
      if (sg) {
        buttons.add(
          PillButton(
            label: l.folderVisa,
            height: 44,
            expand: inSheet,
            icon: const Icon(PhosphorIconsBold.sealCheck, size: 20),
            onPressed: () {
              close();
              visaFolder(context, ref, f);
            },
          ),
        );
      }
      if (!sg || !compact) {
        buttons.add(
          PillButton(
            label: l.folderSign,
            kind: sg ? PillKind.outline : PillKind.gold,
            height: 44,
            expand: inSheet,
            icon: const Icon(PhosphorIconsBold.signature, size: 20),
            onPressed: () {
              close();
              signFolder(context, ref, f);
            },
          ),
        );
      }
      if (!compact) {
        buttons.add(
          PillButton(
            label: l.folderReturn,
            kind: PillKind.ghost,
            height: 44,
            expand: inSheet,
            icon: const Icon(PhosphorIconsBold.arrowUUpLeft, size: 20),
            onPressed: () async {
              final remark = await askNote(
                context,
                title: l.folderReturnTitle,
                hint: l.folderRemarkHint,
                icon: PhosphorIconsBold.arrowUUpLeft,
                action: l.folderReturn,
              );
              if (remark == null) return;
              HapticFeedback.mediumImpact();
              await ref.read(folderServiceProvider).giveBack(f, remark);
              if (context.mounted) close();
            },
          ),
        );
        if (minister && !f.isWanted) {
          buttons.add(
            PillButton(
              label: l.folderWant,
              kind: PillKind.ghost,
              height: 44,
              expand: inSheet,
              icon: const Icon(PhosphorIconsBold.handGrabbing, size: 20),
              onPressed: () async {
                HapticFeedback.lightImpact();
                await ref.read(folderServiceProvider).want(f);
                if (!context.mounted) return;
                close();
                toast(
                  context,
                  l.folderWantedSent,
                  icon: PhosphorIconsBold.handGrabbing,
                );
              },
            ),
          );
        }
      }
    }
    if (f.isWanted && manage && !compact) {
      buttons.add(
        PillButton(
          label: l.folderBrought,
          kind: PillKind.outline,
          height: 44,
          expand: inSheet,
          icon: const Icon(PhosphorIconsBold.check, size: 20),
          onPressed: () {
            close();
            ref.read(folderServiceProvider).brought(f);
          },
        ),
      );
    }
    if (f.toHandBack && manage) {
      buttons.add(
        PillButton(
          label: l.folderHandBack,
          height: 44,
          expand: inSheet,
          icon: const Icon(PhosphorIconsBold.trayArrowDown, size: 20),
          onPressed: () {
            close();
            handBackFolder(context, ref, f);
          },
        ),
      );
    }
    if (inSheet && f.toHandBack && decide) {
      buttons.add(
        PillButton(
          label: l.folderReopen,
          kind: PillKind.ghost,
          height: 44,
          expand: true,
          icon: const Icon(PhosphorIconsBold.arrowCounterClockwise, size: 20),
          onPressed: () {
            close();
            ref.read(folderServiceProvider).reopen(f);
          },
        ),
      );
    }
    if (inSheet && manage && f.isWaiting) {
      buttons.add(
        PillButton(
          label: l.edit,
          kind: PillKind.ghost,
          height: 44,
          expand: true,
          icon: const Icon(PhosphorIconsBold.pencilSimple, size: 20),
          onPressed: () {
            close();
            showFolderForm(context, existing: f);
          },
        ),
      );
    }
    if (buttons.isEmpty) return const SizedBox.shrink();
    if (inSheet) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < buttons.length; i++) ...[
            if (i > 0) const SizedBox(height: Space.s),
            buttons[i],
          ],
        ],
      );
    }
    return Wrap(spacing: Space.s, runSpacing: Space.s, children: buttons);
  }
}

/// The SG approves it: it moves on to the minister, with a way back.
Future<void> visaFolder(
  BuildContext context,
  WidgetRef ref,
  SignFolder f,
) async {
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final service = ref.read(folderServiceProvider);
  HapticFeedback.mediumImpact();
  await service.visa(f);
  showActionToast(
    messenger,
    icon: PhosphorIconsBold.sealCheck,
    color: Palette.gold,
    title: l.folderForwarded,
    body: f.subject,
    action: l.undo,
    onAction: () => ref.read(folderRepositoryProvider).save(f),
  );
}

/// Marks it signed, with a way back for a mistaken tap.
Future<void> signFolder(
  BuildContext context,
  WidgetRef ref,
  SignFolder f,
) async {
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final service = ref.read(folderServiceProvider);
  HapticFeedback.mediumImpact();
  await service.sign(f);
  showActionToast(
    messenger,
    icon: PhosphorIconsBold.signature,
    color: _signedColor,
    title: l.folderSign,
    body: f.subject,
    action: l.undo,
    onAction: () => service.reopen(f),
  );
}

Future<void> handBackFolder(
  BuildContext context,
  WidgetRef ref,
  SignFolder f,
) async {
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final service = ref.read(folderServiceProvider);
  HapticFeedback.mediumImpact();
  await service.handBack(f);
  showActionToast(
    messenger,
    icon: PhosphorIconsBold.trayArrowDown,
    color: Palette.gold,
    title: l.folderEvHandedBack,
    body: f.subject,
    action: l.undo,
    onAction: () => ref.read(folderRepositoryProvider).save(f),
  );
}

/// Secretariat: the minister asked for this folder.
class _WantedBanner extends ConsumerWidget {
  const _WantedBanner({required this.folder});
  final SignFolder folder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      padding: EdgeInsets.all(Space.m),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.card),
        color: Palette.card,
        border: Border.all(color: Palette.accent, width: 1.5),
      ),
      child: Row(
        children: [
          IconBadge(PhosphorIconsBold.handGrabbing, size: 40),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.alertFolderWanted(headOfHost(l, folder.hostId)),
                  style: text.titleSmall,
                ),
                Text(
                  folder.subject,
                  style: text.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.s),
          PillButton(
            label: l.folderBrought,
            height: 40,
            icon: const Icon(PhosphorIconsBold.check, size: 18),
            onPressed: () {
              HapticFeedback.lightImpact();
              ref.read(folderServiceProvider).brought(folder);
            },
          ),
        ],
      ),
    );
  }
}

class _DoneRow extends StatelessWidget {
  const _DoneRow({required this.folder});
  final SignFolder folder;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final f = folder;
    final signed = f.decidedAt != null && f.remark == null;
    return Pressable(
      onTap: () => showFolderSheet(context, f),
      radius: Radii.field,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Row(
          children: [
            Icon(
              signed
                  ? PhosphorIconsBold.sealCheck
                  : PhosphorIconsBold.arrowUUpLeft,
              size: 20,
              color: signed ? _signedColor : _urgentColor,
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    f.subject,
                    style: text.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${f.fromName(isArabic(context))} · '
                    '${dayAndTime(context, f.handedBackAt ?? f.receivedAt)}',
                    style: text.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Text(
              signed ? l.folderEvSigned : l.folderEvReturned,
              style: text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

// ---- Detail sheet ---------------------------------------------------------

Future<void> showFolderSheet(BuildContext context, SignFolder initial) async {
  // Wide windows: in the detail pane beside the list.
  if (openDetail(context, initial.id, (_) => folderPane(initial))) return;
  await showDetailSheet<void>(
    context: context,
    maxWidth: 620,
    child: _LiveFolder(initial: initial),
  );
}

/// The pane content beside the split list.
Widget folderPane(SignFolder f) => Padding(
  padding: const EdgeInsets.only(bottom: Space.l),
  child: GlassCard(
    padding: EdgeInsets.zero,
    child: _LiveFolder(initial: f),
  ),
);

/// Shows the folder as it is now.
class _LiveFolder extends ConsumerWidget {
  const _LiveFolder({required this.initial});
  final SignFolder initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f =
        (ref.watch(foldersProvider).value ??
                ref.watch(myFoldersProvider).value ??
                const <SignFolder>[])
            .where((x) => x.id == initial.id)
            .firstOrNull ??
        initial;
    return _FolderDetail(folder: f);
  }
}

class _FolderDetail extends ConsumerWidget {
  const _FolderDetail({required this.folder});
  final SignFolder folder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final f = folder;
    final ar = isArabic(context);
    final now = ref.watch(minuteProvider);
    final role = ref.watch(currentUserProvider).value?.role;
    final host = ref.watch(hostIdProvider);
    final head = headOfHost(l, f.hostId);
    final color = forwardedFrom(f, host)
        ? Palette.muted
        : f.isWaiting
        ? folderPriorityColor(f.priority)
        : folderStatusColor(f.status);
    final events = <(IconData, String, DateTime, Color)>[
      (
        PhosphorIconsBold.tray,
        l.folderEvReceived(officeName(l, f.receivedBy)),
        f.receivedAt,
        Palette.muted,
      ),
      if (f.visaAt != null)
        (
          PhosphorIconsBold.sealCheck,
          l.folderEvVisaed(f.visaBy ?? l.headSg),
          f.visaAt!,
          Palette.gold,
        ),
      if (f.wantedAt != null)
        (
          PhosphorIconsBold.handGrabbing,
          l.folderEvWanted(head),
          f.wantedAt!,
          Palette.gold,
        ),
      if (f.broughtAt != null)
        (
          PhosphorIconsBold.check,
          l.folderEvBrought(head),
          f.broughtAt!,
          Palette.gold,
        ),
      if (f.decidedAt != null)
        f.status == FolderStatus.returned || f.remark != null
            ? (
                PhosphorIconsBold.arrowUUpLeft,
                l.folderEvReturned,
                f.decidedAt!,
                _urgentColor,
              )
            : (
                PhosphorIconsBold.signature,
                l.folderEvSigned,
                f.decidedAt!,
                _signedColor,
              ),
      if (f.handedBackAt != null)
        (
          PhosphorIconsBold.trayArrowDown,
          l.folderEvHandedBack,
          f.handedBackAt!,
          Palette.muted,
        ),
    ]..sort((a, b) => a.$3.compareTo(b.$3));
    return SingleChildScrollView(
      padding: detailPadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PagePhoto(
                photo: f.photo,
                width: 96,
                onTap: f.photo == null
                    ? null
                    : () => showPagePhoto(context, f.photo!),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: Space.s,
                      runSpacing: Space.xs,
                      children: [
                        Pill(
                          label: f.isWaiting && !forwardedFrom(f, host)
                              ? folderPriorityName(l, f.priority)
                              : folderStatusName(l, f, viewer: host),
                          color: color,
                          icon: f.isWaiting
                              ? folderPriorityIcon(f.priority)
                              : null,
                        ),
                        if (f.isLate(now))
                          Pill(
                            label: l.folderOverdue,
                            color: Palette.alert,
                            filled: true,
                          ),
                      ],
                    ),
                    const SizedBox(height: Space.sm),
                    Text(
                      f.subject,
                      style: text.headlineSmall?.copyWith(
                        fontSize: 18,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: Space.xs),
                    Text(
                      f.fromName(ar),
                      style: text.bodyMedium?.copyWith(color: Palette.muted),
                    ),
                    if (f.isWaiting && f.dueAt != null) ...[
                      const SizedBox(height: Space.s),
                      Row(
                        children: [
                          Icon(
                            PhosphorIconsBold.calendarBlank,
                            size: 16,
                            color: f.isLate(now)
                                ? Palette.alert
                                : Palette.muted,
                          ),
                          const SizedBox(width: Space.xs),
                          Expanded(
                            child: Text(
                              folderDue(context, l, f.dueAt!, now),
                              style: text.bodySmall?.copyWith(
                                color: f.isLate(now) ? Palette.alert : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (f.note != null) ...[
            const SizedBox(height: Space.m),
            DetailBox(
              rows: [DetailFact(label: l.folderNoteFrom, value: f.note!)],
            ),
          ],
          if (f.remark != null) ...[
            const SizedBox(height: Space.sm),
            DetailBox(
              rows: [DetailFact(label: l.folderRemark(head), value: f.remark!)],
            ),
          ],
          const SizedBox(height: Space.sm),
          DetailBox(
            title: l.folderHistory,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, 0),
              child: Column(
                children: [
                  for (var i = 0; i < events.length; i++)
                    _Event(
                      icon: events[i].$1,
                      label: events[i].$2,
                      at: events[i].$3,
                      color: events[i].$4,
                      last: i == events.length - 1,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.m),
          FolderActions(folder: f, role: role, inSheet: true),
        ],
      ),
    );
  }
}

class _Event extends StatelessWidget {
  const _Event({
    required this.icon,
    required this.label,
    required this.at,
    required this.color,
    required this.last,
  });
  final IconData icon;
  final String label;
  final DateTime at;
  final Color color;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                Icon(icon, size: 20, color: color),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 1,
                      margin: const EdgeInsets.symmetric(vertical: Space.xs),
                      color: Palette.line,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: Space.s),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: Space.m),
              // The date under the words: both keep their room on a phone.
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(dayAndTime(context, at), style: text.bodySmall),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---- Log form ---------------------------------------------------------------

Future<void> showFolderForm(BuildContext context, {SignFolder? existing}) =>
    showAppDialog<void>(
      context: context,
      barrierColor: Palette.scrim,
      builder: (_) => _FolderForm(existing: existing),
    );

enum _Due { none, today, tomorrow, week, pick }

class _FolderForm extends ConsumerStatefulWidget {
  const _FolderForm({this.existing});
  final SignFolder? existing;

  @override
  ConsumerState<_FolderForm> createState() => _FolderFormState();
}

class _FolderFormState extends ConsumerState<_FolderForm> {
  late final _subject = TextEditingController(text: widget.existing?.subject);
  late final _note = TextEditingController(text: widget.existing?.note);
  late String? _from = widget.existing?.fromDirectorateId;
  late var _priority = widget.existing?.priority ?? FolderPriority.normal;
  late DateTime? _due = widget.existing?.dueAt;
  late var _dueKind = widget.existing?.dueAt == null ? _Due.none : _Due.pick;
  late String? _photo = widget.existing?.photo;
  bool _photoError = false;
  bool _busy = false;
  bool _tried = false;

  @override
  void dispose() {
    _subject.dispose();
    _note.dispose();
    super.dispose();
  }

  DateTime _endOfDay(DateTime d) => DateTime(d.year, d.month, d.day, 17);

  Future<void> _setDue(_Due kind) async {
    final now = ref.read(clockProvider)();
    DateTime? due;
    switch (kind) {
      case _Due.none:
        due = null;
      case _Due.today:
        due = _endOfDay(now);
      case _Due.tomorrow:
        due = _endOfDay(now.add(const Duration(days: 1)));
      case _Due.week:
        // Thursday, the end of the working week in the ministry.
        final toThursday = (DateTime.thursday - now.weekday) % 7;
        due = _endOfDay(now.add(Duration(days: toThursday)));
      case _Due.pick:
        due = await pickDateTime(
          context,
          initial: _due ?? _endOfDay(now.add(const Duration(days: 2))),
          first: now,
        );
        if (due == null) return;
    }
    setState(() {
      _dueKind = kind;
      _due = due;
    });
  }

  Future<void> _takePhoto() async {
    try {
      final p = await capturePage();
      if (p != null) {
        setState(() {
          _photo = p;
          _photoError = false;
        });
      }
    } on FormatException {
      setState(() => _photoError = true);
    }
  }

  Future<void> _save(List<Directorate> dirs) async {
    setState(() => _tried = true);
    if (_subject.text.trim().isEmpty || _from == null) return;
    setState(() => _busy = true);
    final from = dirs.firstWhere((d) => d.id == _from);
    await ref
        .read(folderServiceProvider)
        .log(
          existing: widget.existing,
          subject: _subject.text,
          from: from,
          priority: _priority,
          dueAt: _due,
          photo: _photo,
          note: _note.text,
        )
        .whenRefused(() {
          if (mounted) setState(() => _busy = false);
        });
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    Navigator.of(context).pop();
    toast(
      context,
      widget.existing == null ? l10n.folderNew : l10n.save,
      icon: PhosphorIconsBold.signature,
    );
  }

  AppLocalizations get l10n => AppLocalizations.of(context);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = isArabic(context);
    final dirs =
        ref.watch(folderDirectoratesProvider).value ?? const <Directorate>[];
    final noSubject = _tried && _subject.text.trim().isEmpty;
    final noFrom = _tried && _from == null;
    final now = ref.watch(minuteProvider);
    return FormDialog(
      title: widget.existing == null ? l.folderNew : l.folderEditTitle,
      icon: PhosphorIconsBold.signature,
      maxWidth: 620,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.save,
          icon: const Icon(PhosphorIconsBold.check, size: 18),
          onPressed: _busy ? null : () => _save(dirs),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The page first: one tap with the camera, then the details.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PagePhoto(
                photo: _photo,
                width: 72,
                onTap: _photo == null
                    ? _takePhoto
                    : () => showPagePhoto(context, _photo!),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.folderPhoto, style: text.titleSmall),
                    const SizedBox(height: Space.xs),
                    Text(
                      _photoError
                          ? l.folderPhotoError
                          : l.folderPhotoHint(
                              headOfHost(l, ref.watch(hostIdProvider)),
                            ),
                      style: text.bodySmall?.copyWith(
                        color: _photoError ? Palette.alert : null,
                      ),
                    ),
                    const SizedBox(height: Space.s),
                    Wrap(
                      spacing: Space.s,
                      runSpacing: Space.s,
                      children: [
                        PillButton(
                          label: _photo == null
                              ? l.folderPhotoAdd
                              : l.folderPhotoChange,
                          kind: PillKind.outline,
                          height: 40,
                          icon: const Icon(PhosphorIconsBold.camera, size: 18),
                          onPressed: _takePhoto,
                        ),
                        if (_photo != null)
                          PillButton(
                            label: l.folderPhotoRemove,
                            kind: PillKind.ghost,
                            height: 40,
                            onPressed: () => setState(() => _photo = null),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.l),
          TextField(
            controller: _subject,
            autofocus: widget.existing == null,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l.folderSubject,
              hintText: l.folderSubjectHint,
              errorText: noSubject ? l.errFolderSubject : null,
            ),
          ),
          const SizedBox(height: Space.m),
          AppSelect<String>(
            key: ValueKey('from-${dirs.length}-$noFrom'),
            label: l.folderFrom,
            icon: PhosphorIconsBold.buildings,
            initialValue: _from,
            options: [
              for (final d in dirs)
                SelectOption(value: d.id, label: ar ? d.nameAr : d.nameFr),
            ],
            validator: (_) => noFrom ? l.errFolderFrom : null,
            onChanged: (v) => setState(() => _from = v),
          ),
          if (noFrom) ...[
            const SizedBox(height: Space.xs),
            Text(
              l.errFolderFrom,
              style: text.bodySmall?.copyWith(color: Palette.alert),
            ),
          ],
          const SizedBox(height: Space.l),
          Text(l.folderPriority, style: text.labelSmall),
          const SizedBox(height: Space.s),
          Row(
            children: [
              for (final p in FolderPriority.values) ...[
                if (p != FolderPriority.normal) const SizedBox(width: Space.s),
                Expanded(
                  child: _PriorityChoice(
                    priority: p,
                    selected: _priority == p,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _priority = p);
                    },
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: Space.l),
          Text(l.folderDue, style: text.labelSmall),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              for (final (k, label) in [
                (_Due.none, l.folderDueNone),
                (_Due.today, l.folderDueTodayChip),
                (_Due.tomorrow, l.folderDueTomorrow),
                (_Due.week, l.folderDueWeek),
                (
                  _Due.pick,
                  _dueKind == _Due.pick && _due != null
                      ? folderDue(context, l, _due!, now)
                      : l.folderDuePick,
                ),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _dueKind == k,
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    color: _dueKind == k ? Palette.night : Palette.text,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => _setDue(k),
                ),
            ],
          ),
          const SizedBox(height: Space.l),
          TextField(
            controller: _note,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l.folderNote(headOfHost(l, ref.watch(hostIdProvider))),
              hintText: l.folderNoteHint,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriorityChoice extends StatelessWidget {
  const _PriorityChoice({
    required this.priority,
    required this.selected,
    required this.onTap,
  });
  final FolderPriority priority;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = folderPriorityColor(priority);
    return Pressable(
      radius: 18,
      onTap: onTap,
      semanticLabel: folderPriorityName(l, priority),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: Space.s),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected ? c.withValues(alpha: .18) : Palette.surface,
          border: Border.all(
            color: selected ? c : Palette.stroke,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              folderPriorityIcon(priority),
              color: selected ? c : Palette.muted,
              size: 20,
            ),
            const SizedBox(width: Space.s),
            Flexible(
              child: Text(
                folderPriorityName(l, priority),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: selected ? Palette.text : Palette.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---- Staff: the folders of my directorate ------------------------------

/// In « Mon espace »: where the directorate's folders are. Hidden when there
/// is nothing in progress.
class MyFolders extends ConsumerWidget {
  const MyFolders({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(minuteProvider);
    final open =
        [
          for (final f
              in ref.watch(myFoldersProvider).value ?? const <SignFolder>[])
            if (f.status != FolderStatus.handedBack) f,
        ]..sort((a, b) {
          // Ready to collect first, then by how long they wait.
          if (a.toHandBack != b.toHandBack) return a.toHandBack ? -1 : 1;
          return a.receivedAt.compareTo(b.receivedAt);
        });
    if (open.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Space.l),
        SectionLabel(l.myFoldersTitle),
        const SizedBox(height: Space.sm),
        GlassCard(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.m,
            vertical: Space.s,
          ),
          child: Column(
            children: [
              for (var i = 0; i < open.length; i++) ...[
                if (i > 0) Divider(height: 1, color: Palette.line),
                _MyFolderRow(folder: open[i], now: now),
              ],
            ],
          ),
        ),
        const SizedBox(height: Space.l),
      ],
    );
  }
}

class _MyFolderRow extends StatelessWidget {
  const _MyFolderRow({required this.folder, required this.now});
  final SignFolder folder;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final f = folder;
    final (label, color, icon) = switch (f.status) {
      FolderStatus.signed => (
        l.folderReadyToCollect,
        _signedColor,
        PhosphorIconsBold.sealCheck,
      ),
      FolderStatus.returned => (
        l.folderBackToYou,
        _urgentColor,
        PhosphorIconsBold.arrowUUpLeft,
      ),
      _ => (
        '${l.folderStatusWaiting(headOfHost(l, f.hostId))} · '
            '${waitedFor(l, now.difference(f.receivedAt))}',
        Palette.gold,
        PhosphorIconsBold.hourglassMedium,
      ),
    };
    return Pressable(
      onTap: () => showFolderSheet(context, f),
      radius: Radii.field,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Row(
          children: [
            IconBadge(icon, color: color, size: 40),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    f.subject,
                    style: text.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    label,
                    style: text.bodySmall?.copyWith(color: color),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
