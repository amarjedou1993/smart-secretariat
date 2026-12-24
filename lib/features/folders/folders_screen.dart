import '../../app/cleared.dart';
import '../../core/widgets/swipe.dart';
import '../../core/office_text.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/boxes.dart';

import '../../app/folders.dart';
import '../../app/providers.dart';
import '../../app/reception.dart' show hostIdProvider, minuteProvider;
import '../../core/photo.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/animated_items.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/segmented.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/select.dart';
import '../../core/widgets/split.dart';
import '../../core/widgets/pickers.dart';
import '../../core/widgets/ui.dart';
import '../../core/refusal.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';
import '../staff/instructions_screen.dart' show askNote;

// ---- Shared vocabulary ------------------------------------------------------

Color get _normalColor => Palette.muted;
Color get _urgentColor => Palette.accent;
Color get _signedColor => Palette.ok;

Color folderPriorityColor(FolderPriority p) => switch (p) {
  FolderPriority.normal => _normalColor,
  FolderPriority.urgent => _urgentColor,
  FolderPriority.veryUrgent => Palette.alert,
};

IconData folderPriorityIcon(FolderPriority p) => switch (p) {
  FolderPriority.normal => AppIcons.fileText,
  FolderPriority.urgent => AppIcons.lightning,
  FolderPriority.veryUrgent => AppIconsFill.lightning,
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
          for (final f
              in ref.watch(clearedProvider).keep(all, Clearable.folder))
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

    final segments = Segmented<_Tab>(
      height: 50,
      segments: [
        Segment(
          _Tab.toSign,
          [l.foldersToSign, if (waiting.isNotEmpty) waiting.length].join(' · '),
        ),
        Segment(
          _Tab.toHandBack,
          [
            l.foldersToHandBack,
            if (toHandBack.isNotEmpty) toHandBack.length,
          ].join(' · '),
        ),
        Segment(_Tab.done, l.foldersDone),
      ],
      value: _tab,
      onChanged: (v) => setState(() => _tab = v),
    );

    // The most pressing first, each level under its own title. Groups fold
    // away too, when their last folder is dealt with.
    Widget byPriority(List<SignFolder> list, String name) {
      final levels = [
        for (final p in FolderPriority.values.reversed)
          if (list.any((f) => f.priority == p)) p,
      ];
      return AnimatedItems(
        children: [
          for (final p in levels)
            Column(
              key: ValueKey('$name-group-${p.name}'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isPhoneWidth(context) && p == levels.first)
                  const Padding(padding: EdgeInsets.only(top: 10)),
                HeadingLine(
                  _GroupLabel(
                    priority: p,
                    count: list.where((f) => f.priority == p).length,
                  ),
                ),
                _FolderGrid(
                  key: ValueKey('$name-${p.name}'),
                  folders: [
                    for (final f in list)
                      if (f.priority == p) f,
                  ],
                  now: now,
                ),
                // The list leaves 14 of its own under each card.
                Padding(padding: EdgeInsets.only(top: groupGap(context) - 14)),
              ],
            ),
        ],
      );
    }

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
            _DeskSummary(
              waiting: waiting,
              now: now,
              minister: role?.isPrincipal ?? false,
              head: headOfHost(l, host),
              sg: host == Office.sg.hostId,
            ),
          Padding(
            padding: EdgeInsets.only(
              top: !isPhoneWidth(context)
                  ? 25
                  : waiting.isEmpty
                  ? 10
                  : 0,
            ),
          ),
          if (waiting.isEmpty)
            EmptyState(
              roomy: true,
              icon: AppIcons.signature,
              message: role?.isPrincipal ?? false
                  ? l.foldersEmptyMinister
                  : l.foldersEmptyDesk(headOf(l, Office.fromHost(host))),
            )
          else
            byPriority(waiting, 'wait'),
        ],
        _Tab.toHandBack => [
          if (toHandBack.isEmpty)
            EmptyState(
              roomy: true,
              icon: AppIcons.trayArrowDown,
              message: l.foldersEmptyHandBack,
            )
          else
            byPriority(toHandBack, 'back'),
        ],
        _Tab.done => [
          if (done.isEmpty)
            EmptyState(
              roomy: true,
              icon: AppIcons.checks,
              message: l.foldersEmptyDone,
            )
          else
            // One white box, a hairline between the letters.
            Container(
              margin: EdgeInsets.only(top: isPhoneWidth(context) ? 10 : 0),
              decoration: cardDecoration(context),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (i, f) in done.indexed) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        indent: 17,
                        endIndent: 17,
                        color: Palette.line,
                      ),
                    SwipeRow(
                      clear: Clearable.folder(f),
                      child: _DoneRow(folder: f),
                    ),
                  ],
                ],
              ),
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
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isPhoneWidth(context) || !manage ? double.infinity : 440,
          ),
          child: segments,
        ),
        if (manage)
          PillButton(
            label: l.folderNew,
            icon: const Icon(AppIcons.plus, size: 20),
            onPressed: () => showFolderForm(context),
          ),
      ],
      child: SplitPane(
        // Each tab starts on its own first folder.
        key: ValueKey(_tab),
        // Beside a list without a heading the pane starts a little lower.
        detailTop: _tab == _Tab.done ? Space.xl : 0,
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
      padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 17),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: .12),
              border: Border.all(color: accent.withValues(alpha: .45)),
            ),
            child: Seat(
              upright: 2,
              big: 1,
              child: Text(
                '${waiting.length}',
                style: TextStyle(
                  fontFamily: Fonts.serif,
                  fontSize: 26,
                  fontWeight: FontWeight.w500,
                  height: 1,
                  color: accent,
                  fontFeatures: const [FontFeature.liningFigures()],
                ),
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
                  style: text.titleLarge?.copyWith(height: readLine(context)),
                ),
                if (details.isNotEmpty) ...[
                  Text(
                    facts(details),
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
        FolderPriority.normal => AppIconsFill.fileText,
        _ => AppIconsFill.lightning,
      },
      trailing: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.xs),
        child: Text(
          '$count',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontSize: 15, color: Palette.muted),
        ),
      ),
    );
  }
}

class _FolderGrid extends ConsumerWidget {
  const _FolderGrid({super.key, required this.folders, required this.now});
  final List<SignFolder> folders;
  final DateTime now;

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
            ? (sg ? AppIcons.sealCheck : AppIcons.signature)
            : AppIcons.trayArrowDown,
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
        Widget item(int i) => SplitSelectable(
          key: ValueKey(folders[i].id),
          id: folders[i].id,
          child: swipe(folders[i], FolderCard(folder: folders[i], now: now)),
        );
        // One column: a signed or handed-back folder folds away.
        if (cols == 1) {
          return AnimatedItems(
            gap: 14,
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
  const FolderCard({super.key, required this.folder, required this.now});
  final SignFolder folder;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final f = folder;
    final ar = isArabic(context);
    final phone = compactCards(context);
    final role = ref.watch(currentUserProvider).value?.role;
    return Pressable(
      onTap: () => showFolderSheet(context, f),
      semanticLabel: f.subject,
      child: Container(
        // A calm white card like the mockup: the priority speaks in the
        // pill and the kicker above the group, never as a stripe or tint.
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(cardRadius(context)),
          color: Palette.card,
          border: boxEdge(),
          boxShadow: Elevation.card,
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            21,
            21,
            21,
            21 - arabicWide(context, 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PagePhoto(
                    photo: f.photo,
                    width: 54,
                    onTap: f.photo == null
                        ? null
                        : () => showPagePhoto(context, f.photo!),
                  ),
                  const Padding(padding: EdgeInsetsDirectional.only(end: 14)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Its own direction: a French subject on an
                        // Arabic screen ends with "…" on the right.
                        NameText(
                          f.subject,
                          style: text.titleLarge?.copyWith(
                            fontSize: cardTitleSize(context),
                            fontWeight: Weights.name,
                            height: cardTitleHeight(context),
                          ),
                          maxLines: 3,
                        ),
                        Text(
                          f.fromName(ar),
                          style: isPhoneWidth(context)
                              ? text.bodySmall
                              : text.bodySmall?.copyWith(fontSize: 15),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: Space.s),
                        _FolderFacts(folder: f, now: now),
                      ],
                    ),
                  ),
                  if (phone)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 14.5,
                        top: Space.xs,
                      ),
                      child: Icon(
                        ar ? AppIcons.caretLeft : AppIcons.caretRight,
                        size: 18,
                        color: Palette.muted,
                      ),
                    ),
                ],
              ),
              const Padding(padding: EdgeInsets.only(top: 14)),
              if (phone)
                Bleed(
                  vertical: Space.xs,
                  child: FolderActions(folder: f, role: role, compact: true),
                )
              else
                FolderActions(folder: f, role: role),
            ],
          ),
        ),
      ),
    );
  }
}

/// Where a folder stands, on one line. With [due], in its own window: the
/// path below says the rest.
class _FolderFacts extends ConsumerWidget {
  const _FolderFacts({
    required this.folder,
    required this.now,
    this.due = false,
  });
  final SignFolder folder;
  final DateTime now;
  final bool due;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final f = folder;
    final host = ref.watch(hostIdProvider);
    final forwarded = forwardedFrom(f, host);
    final late = f.isLate(now);
    final meta = <(IconData, String, Color)>[
      if (forwarded)
        (
          AppIcons.paperPlaneRight,
          folderStatusName(l, f, viewer: host),
          Palette.muted,
        )
      else if (f.isWaiting && f.dueAt == null && !due)
        // Otherwise the date it is due says enough.
        (
          AppIcons.hourglassMedium,
          l.folderWaitingSince(waitedFor(l, now.difference(f.receivedAt))),
          Palette.muted,
        )
      else if (!f.isWaiting)
        (
          f.status == FolderStatus.returned
              ? AppIcons.arrowUUpLeft
              : AppIcons.check,
          folderStatusName(l, f, viewer: host),
          f.status == FolderStatus.returned ? Palette.accent : Palette.ok,
        ),
      if (f.visaed && !forwarded && !due)
        (AppIcons.sealCheck, l.folderVisaed, Palette.ok),
      if (f.isWanted)
        (
          AppIcons.handArrowUp,
          l.folderWanted(headOfHost(l, f.hostId)),
          Palette.accent,
        ),
      if (f.isWaiting && f.dueAt != null)
        (
          AppIcons.calendarBlank,
          late ? l.folderOverdue : folderDue(context, l, f.dueAt!, now),
          late ? Palette.alert : Palette.muted,
        ),
    ];
    return Wrap(
      spacing: 14,
      runSpacing: Space.xs,
      children: [
        for (final (icon, label, c) in meta)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: c),
              const SizedBox(width: Space.xs + 1),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(
                    color: c,
                    fontWeight: c == Palette.muted ? null : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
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
    final h = width > 80 ? width * 130 / 96 : width * 74 / 54;
    final page = Container(
      width: width,
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(width > 80 ? 10 : 7),
        color: image == null ? Palette.inner : Palette.card,
        border: Border.all(color: Palette.border),
        boxShadow: Elevation.floating,
        image: image == null
            ? null
            : DecorationImage(image: image, fit: BoxFit.cover),
      ),
      child: image == null
          ? Icon(AppIcons.fileText, size: 24, color: Palette.muted)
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

    // The web's own heights: 40 in a card, 50 under a detail.
    final tall = inSheet ? 50.0 : (compact ? 40.0 : 44.0);
    final buttons = <Widget>[];
    if (f.isWaiting && decide) {
      // Every parapheur passes through the SG: approving it and sending it
      // on to the minister is his usual answer; signing is for those within
      // his delegation.
      if (sg) {
        buttons.add(
          PillButton(
            label: l.folderVisa,
            height: tall,
            expand: inSheet,
            icon: const Icon(AppIcons.sealCheck, size: 20),
            onPressed: () {
              close();
              visaFolder(context, ref, f);
            },
          ),
        );
      }
      // The SG gives the visa, the Minister signs.
      if (!sg) {
        buttons.add(
          PillButton(
            label: l.folderSign,
            kind: PillKind.gold,
            height: tall,
            expand: inSheet,
            icon: const Icon(AppIcons.signature, size: 20),
            onPressed: () {
              close();
              signFolder(context, ref, f);
            },
          ),
        );
      }
      if (!compact) {
        if (minister && !f.isWanted) {
          buttons.add(
            PillButton(
              label: l.folderWant,
              kind: PillKind.ghost,
              height: tall,
              expand: inSheet,
              icon: const Icon(AppIcons.handArrowUp, size: 20),
              onPressed: () async {
                HapticFeedback.lightImpact();
                await ref.read(folderServiceProvider).want(f);
                if (!context.mounted) return;
                close();
                toast(context, l.folderWantedSent, icon: AppIcons.handArrowUp);
              },
            ),
          );
        }
        buttons.add(
          PillButton(
            label: l.folderReturn,
            kind: PillKind.ghost,
            height: tall,
            expand: inSheet,
            icon: const Icon(AppIcons.arrowUUpLeft, size: 20),
            onPressed: () async {
              final remark = await askNote(
                context,
                title: l.folderReturnTitle,
                label: l.folderRemarkLabel,
                hint: l.folderRemarkHint,
                icon: AppIcons.arrowUUpLeft,
                action: l.folderReturn,
              );
              if (remark == null) return;
              HapticFeedback.mediumImpact();
              await ref.read(folderServiceProvider).giveBack(f, remark);
              if (context.mounted) close();
            },
          ),
        );
      }
    }
    if (f.isWanted && manage && !compact) {
      buttons.add(
        PillButton(
          label: l.folderBrought,
          kind: PillKind.outline,
          height: tall,
          expand: inSheet,
          icon: const Icon(AppIcons.check, size: 20),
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
          height: tall,
          expand: inSheet,
          icon: const Icon(AppIcons.check, size: 20),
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
          height: tall,
          expand: true,
          icon: const Icon(AppIcons.arrowCounterClockwise, size: 20),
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
          height: tall,
          expand: true,
          icon: const Icon(AppIcons.pencilSimple, size: 20),
          onPressed: () {
            close();
            showFolderForm(context, existing: f);
          },
        ),
      );
    }
    if (buttons.isEmpty) return const SizedBox.shrink();
    if (inSheet) {
      return QuietButtons(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < buttons.length; i++) ...[
              if (i > 0) const Padding(padding: EdgeInsets.only(top: 10)),
              buttons[i],
            ],
          ],
        ),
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
    icon: AppIcons.sealCheck,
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
    icon: AppIcons.signature,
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
    icon: AppIcons.trayArrowDown,
    color: Palette.gold,
    title: l.folderEvHandedBack,
    body: f.subject,
    action: l.undo,
    onAction: () => ref.read(folderRepositoryProvider).save(f),
  );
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
      child: Container(
        constraints: const BoxConstraints(minHeight: 59),
        // The one open in the pane beside the list.
        color: splitSelectedId(context) == f.id
            ? Palette.text.withValues(alpha: .05)
            : null,
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 10),
        child: Row(
          children: [
            Icon(
              signed ? AppIcons.sealCheck : AppIcons.arrowUUpLeft,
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
                    style: text.titleMedium?.copyWith(
                      fontSize: 15,
                      height: readLine(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${f.fromName(isArabic(context))} · '
                    '${dayAndTime(context, f.handedBackAt ?? f.receivedAt)}',
                    style: text.bodySmall?.copyWith(fontSize: 12.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.sm),
            Text(
              signed ? l.folderEvSigned : l.folderEvReturned,
              style: text.bodySmall?.copyWith(fontSize: 12.5),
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
    title: AppLocalizations.of(context).folderDetailTitle,
    maxWidth: 560,
    child: _LiveFolder(initial: initial),
  );
}

/// The pane content beside the split list.
Widget folderPane(SignFolder f) => Padding(
  padding: const EdgeInsets.only(bottom: Space.l),
  child: _LiveFolder(initial: f),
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
    final head = headOfHost(l, f.hostId);
    final events = <(IconData, String, DateTime, Color)>[
      (
        AppIcons.tray,
        l.folderEvReceived(officeName(l, f.receivedBy)),
        f.receivedAt,
        Palette.muted,
      ),
      if (f.visaAt != null)
        (
          AppIcons.sealCheck,
          l.folderEvVisaed(f.visaBy ?? l.headSg),
          f.visaAt!,
          Palette.gold,
        ),
      if (f.wantedAt != null)
        (
          AppIcons.handArrowUp,
          l.folderEvWanted(head),
          f.wantedAt!,
          Palette.gold,
        ),
      if (f.broughtAt != null)
        (AppIcons.check, l.folderEvBrought(head), f.broughtAt!, Palette.gold),
      if (f.decidedAt != null)
        f.status == FolderStatus.returned || f.remark != null
            ? (
                AppIcons.arrowUUpLeft,
                l.folderEvReturned,
                f.decidedAt!,
                _urgentColor,
              )
            : (
                AppIcons.signature,
                l.folderEvSigned,
                f.decidedAt!,
                _signedColor,
              ),
      if (f.handedBackAt != null)
        (AppIcons.check, l.folderEvHandedBack, f.handedBackAt!, Palette.muted),
    ]..sort((a, b) => a.$3.compareTo(b.$3));
    return SingleChildScrollView(
      padding: detailPadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!inDetailPane(context)) const SizedBox(height: Space.s),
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
                    Pill(
                      label: folderPriorityName(l, f.priority),
                      color: folderPriorityColor(f.priority),
                      icon: f.priority == FolderPriority.normal
                          ? null
                          : folderPriorityIcon(f.priority),
                    ),
                    const Padding(padding: EdgeInsets.only(top: 14)),
                    DetailTitle(f.subject),
                    Padding(
                      padding: EdgeInsets.only(
                        top: inDetailPane(context) ? 9.2 : Space.s,
                      ),
                    ),
                    Text(
                      f.fromName(ar),
                      style: text.bodyMedium?.copyWith(
                        fontSize: 15,
                        color: Palette.muted,
                      ),
                    ),
                    if (inDetailPane(context))
                      const Padding(padding: EdgeInsets.only(top: 1.4)),
                    _FolderFacts(folder: f, now: now, due: true),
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
            const SizedBox(height: Space.m),
            DetailBox(
              rows: [DetailFact(label: l.folderRemark(head), value: f.remark!)],
            ),
          ],
          const SizedBox(height: Space.m),
          DetailBox(
            title: l.folderHistory,
            rows: [
              for (final (icon, label, at, _) in events)
                _Event(icon: icon, label: label, at: at),
            ],
          ),
          const Padding(padding: EdgeInsets.only(top: 22)),
          FolderActions(folder: f, role: role, inSheet: true),
        ],
      ),
    );
  }
}

class _Event extends StatelessWidget {
  const _Event({required this.icon, required this.label, required this.at});
  final IconData icon;
  final String label;
  final DateTime at;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        17,
        11,
        17,
        inDetailPane(context) && !isArabic(context) ? 12.1 : 11,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Palette.text),
          const Padding(padding: EdgeInsetsDirectional.only(end: 10)),
          Expanded(
            child: Text(
              label,
              style: text.bodyMedium?.copyWith(
                fontSize: 15,
                height: readLine(context),
              ),
            ),
          ),
          const SizedBox(width: Space.s),
          // Beside a list the column is narrow: the time may take two lines.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 150 + arabicWide(context, 16),
            ),
            child: Text(
              dayAndTime(context, at),
              textAlign: TextAlign.end,
              style: text.bodySmall,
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

  void _setDue(_Due kind) {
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
        due = _due ?? _endOfDay(now.add(const Duration(days: 2)));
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
      icon: AppIcons.signature,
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
      icon: AppIcons.signature,
      maxWidth: 560,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.save,
          icon: const Icon(AppIcons.check, size: 18),
          busy: _busy,
          onPressed: _busy ? null : () => _save(dirs),
        ),
      ],
      child: FormStack(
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
                    Text(
                      l.folderPhoto,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Padding(padding: EdgeInsets.only(top: 3)),
                    Text(
                      _photoError
                          ? l.folderPhotoError
                          : l.folderPhotoHint(
                              headOfHost(l, ref.watch(hostIdProvider)),
                            ),
                      style: text.bodySmall?.copyWith(
                        fontSize: 14,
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
                          height: 48,
                          icon: const Icon(AppIcons.camera, size: 18),
                          onPressed: _takePhoto,
                        ),
                        if (_photo != null)
                          PillButton(
                            label: l.folderPhotoRemove,
                            kind: PillKind.ghost,
                            height: 48,
                            onPressed: () => setState(() => _photo = null),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          FieldGroup(
            children: [
              TextField(
                controller: _subject,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  label: FieldLabel(l.folderSubject),
                  hintText: l.folderSubjectHint,
                  errorText: noSubject ? l.errFolderSubject : null,
                ),
              ),
              AppSelect<String>(
                key: ValueKey('from-${dirs.length}-$noFrom'),
                label: l.folderFrom,
                initialValue: _from,
                options: [
                  for (final d in dirs)
                    SelectOption(value: d.id, label: ar ? d.nameAr : d.nameFr),
                ],
                validator: (_) => noFrom ? l.errFolderFrom : null,
                onChanged: (v) => setState(() => _from = v),
              ),
            ],
          ),
          if (noFrom) ...[
            Text(
              l.errFolderFrom,
              style: text.bodySmall?.copyWith(color: Palette.alert),
            ),
          ],
          FormLabel(l.folderPriority),
          ChipLines(
            children: [
              for (final p in FolderPriority.values)
                Choice(
                  label: folderPriorityName(l, p),
                  selected: _priority == p,
                  onSelected: (_) => setState(() => _priority = p),
                ),
            ],
          ),
          FormLabel(l.folderDue),
          Wrap(
            spacing: Space.s,
            runSpacing: chipLines(context),
            children: [
              for (final (k, label) in [
                (_Due.none, l.folderDueNone),
                (_Due.today, l.folderDueTodayChip),
                (_Due.tomorrow, l.folderDueTomorrow),
                (_Due.week, l.folderDueWeek),
                (_Due.pick, l.folderDuePick),
              ])
                Choice(
                  label: label,
                  selected: _dueKind == k,
                  onSelected: (_) => _setDue(k),
                ),
            ],
          ),
          if (_dueKind == _Due.pick)
            DateTimeField(
              label: l.folderDue,
              value: _due,
              dayOnly: true,
              onTap: () async {
                final t = await pickDueDay(
                  context,
                  title: l.folderDue,
                  initial: _due!,
                  first: now,
                );
                if (t == null) return;
                // The same day keeps the hour it was given.
                if (!DateUtils.isSameDay(t, _due)) setState(() => _due = t);
              },
            ),
          TextField(
            controller: _note,
            minLines: 3,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              alignLabelWithHint: true,
              label: FieldLabel(
                l.folderNote(headOfHost(l, ref.watch(hostIdProvider))),
                area: true,
              ),
              hintText: l.folderNoteHint,
            ),
          ),
        ],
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
        BoxSection(
          rows: true,
          heading: SectionHeading(
            label: l.myFoldersTitle,
            count: open.length,
            tone: BoxTone.folders,
            icon: AppIconsFill.signature,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, f) in open.indexed) ...[
                Hairline(
                  shown: i > 0,
                  child: _MyFolderRow(folder: f),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: sectionGap(context)),
      ],
    );
  }
}

class _MyFolderRow extends StatelessWidget {
  const _MyFolderRow({required this.folder});
  final SignFolder folder;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final f = folder;
    final (label, color) = switch (f.status) {
      FolderStatus.signed => (l.folderStatusSigned, _signedColor),
      FolderStatus.returned => (l.folderStatusReturned, _urgentColor),
      FolderStatus.handedBack => (l.folderStatusHandedBack, Palette.muted),
      _ => (l.folderStatusWaiting(headOfHost(l, f.hostId)), Palette.muted),
    };
    return Pressable(
      onTap: () => showFolderSheet(context, f),
      radius: Radii.field,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          15,
          13,
          15,
          13 + lineDrift(context, const [(15, 1.4), (15, 1.4)]),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Icon(AppIcons.buildings, size: 18, color: Palette.muted),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  NameText(
                    f.subject,
                    maxLines: 3,
                    style: text.titleSmall?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                  if (f.remark?.isNotEmpty ?? false)
                    Text(
                      f.remark!,
                      style: text.bodyMedium?.copyWith(color: Palette.muted),
                    ),
                  Pill(label: label, color: color),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
