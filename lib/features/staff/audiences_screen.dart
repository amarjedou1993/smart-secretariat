import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/cleared.dart';
import '../../app/reception.dart' show minuteProvider;
import '../../app/staff.dart';
import '../folders/folders_screen.dart' show waitedFor;
import '../../core/widgets/swipe.dart';
import '../../core/widgets/boxes.dart';
import '../../core/widgets/modal.dart' show isPhoneWidth;
import '../../core/photo.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/animated_items.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/split.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';
import 'staff_ui.dart';

/// Audience requests from staff, for the minister and the secretariat:
/// the ones to decide first, then the ones already answered.
class AudiencesScreen extends ConsumerWidget {
  const AudiencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(audiencesProvider);
    final loading = async.isLoading && !async.hasValue;
    final all = async.value ?? const <AudienceRequest>[];
    final pending =
        [
          for (final r in all)
            if (r.status == AudienceStatus.pending) r,
        ]..sort((a, b) {
          if (a.urgent != b.urgent) return a.urgent ? -1 : 1;
          return a.createdAt.compareTo(b.createdAt);
        });
    final answered = ref
        .watch(clearedProvider)
        .keep(
          all.where((r) => r.status != AudienceStatus.pending),
          Clearable.answer,
        );
    return AppShell(
      location: '/audiences',
      title: l.audiencesTitle,
      subtitle: l.audiencesSubtitle,
      child: SplitPane(
        detailTop: Space.xl,
        initial: pending.isNotEmpty
            ? SplitDetail(
                pending.first.id,
                (_) => audiencePane(pending.first, decider: true),
              )
            : answered.isNotEmpty
            ? SplitDetail(
                answered.first.id,
                (_) => audiencePane(answered.first, decider: true),
              )
            : null,
        list: PageListView(
          padding: EdgeInsets.only(bottom: pageEndPadding(context)),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HeadingLine(
                      SectionHeading(
                        label: l.toDecide,
                        count: pending.length,
                        tone: BoxTone.instructions,
                        icon: AppIconsFill.handWaving,
                      ),
                    ),
                    if (failedEmpty(async))
                      LoadError(
                        onRetry: () => ref.invalidate(audiencesProvider),
                      )
                    else if (loading)
                      const SkeletonList(count: 3, height: 168)
                    else if (pending.isEmpty)
                      EmptyState(
                        bare: true,
                        icon: AppIcons.handWaving,
                        message: l.noPendingAudiences,
                      ),
                    AnimatedItems(
                      gap: 14,
                      children: [
                        for (var i = 0; i < pending.length; i++)
                          SplitSelectable(
                            key: ValueKey(pending[i].id),
                            id: pending[i].id,
                            child: AudienceCard(
                              request: pending[i],
                              decider: true,
                            ),
                          ),
                      ],
                    ),
                    if (answered.isNotEmpty) ...[
                      SizedBox(
                        height: groupGap(context) - (pending.isEmpty ? 0 : 14),
                      ),
                      HeadingLine(
                        SectionHeading(
                          label: l.answered,
                          count: answered.length,
                          tone: BoxTone.done,
                          icon: AppIconsFill.checkCircle,
                        ),
                      ),
                      ShowMore<AudienceRequest>(
                        items: answered,
                        keyOf: (r) => r.id,
                        builder: (context, r, _) => SwipeRow(
                          clear: Clearable.answer(r),
                          free: true,
                          radius: Radii.card,
                          gapBelow: 14,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: SplitSelectable(
                              id: r.id,
                              child: AudienceCard(request: r, decider: true),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Portraits sent by staff, waiting for the secretariat. Hidden when empty.
class PhotoApprovals extends ConsumerWidget {
  const PhotoApprovals({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final requests = ref.watch(photoRequestsProvider).value ?? [];
    if (requests.isEmpty) return SizedBox.shrink();
    final service = ref.read(staffServiceProvider);
    final people = {
      for (final p in ref.watch(staffPeopleProvider).value ?? const <Person>[])
        p.id: p,
    };
    final now = ref.watch(minuteProvider);
    return Padding(
      padding: EdgeInsets.only(bottom: isPhoneWidth(context) ? 14 : 20),
      child: BoxSection(
        rows: true,
        heading: SectionHeading(
          label: l.photosToApprove,
          count: requests.length,
          tone: BoxTone.instructions,
          icon: AppIcons.camera,
        ),
        child: RowGrid(
          children: [
            for (final r in requests)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    GoldAvatar(
                      initials: '',
                      size: 84,
                      letters: 22,
                      photo: photoProvider(r.photo),
                    ),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          NameText(
                            r.personName,
                            maxLines: 2,
                            style: text.titleMedium?.copyWith(fontSize: 15),
                          ),
                          Text(
                            facts([
                              ?switch (people[r.personId]) {
                                final p? =>
                                  isArabic(context) ? p.titleAr : p.titleFr,
                                _ => null,
                              },
                              waitedFor(l, now.difference(r.requestedAt)),
                            ]),
                            style: text.bodySmall?.copyWith(height: 1.4),
                          ),
                          const Padding(padding: EdgeInsets.only(top: 10)),
                          Bleed(
                            vertical: 4,
                            child: Wrap(
                              spacing: Space.s,
                              children: [
                                PillButton(
                                  label: l.approve,
                                  height: 40,
                                  icon: const Icon(AppIcons.check, size: 18),
                                  onPressed: () => service.approvePhoto(r),
                                ),
                                PillButton(
                                  label: l.reject,
                                  kind: PillKind.ghost,
                                  height: 40,
                                  icon: const Icon(AppIcons.x, size: 18),
                                  onPressed: () => service.rejectPhoto(r),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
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
