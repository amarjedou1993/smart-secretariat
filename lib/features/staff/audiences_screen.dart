import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/staff.dart';
import '../../core/photo.dart';
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/animated_items.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/split.dart';
import '../../core/widgets/ornaments.dart';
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
    final answered = [
      for (final r in all)
        if (r.status != AudienceStatus.pending) r,
    ];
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
                    PageHeading(
                      SectionHeading(
                        label: l.toDecide,
                        count: pending.length,
                        tone: BoxTone.instructions,
                        icon: PhosphorIconsFill.handWaving,
                      ),
                    ),
                    const SizedBox(height: Space.m),
                    if (failedEmpty(async))
                      LoadError(
                        onRetry: () => ref.invalidate(audiencesProvider),
                      )
                    else if (loading)
                      const SkeletonList(count: 3, height: 168)
                    else if (pending.isEmpty)
                      EmptyState(
                        icon: PhosphorIconsBold.checkCircle,
                        message: l.noPendingAudiences,
                        art: EmptyArt.night,
                      ),
                    AnimatedItems(
                      gap: Space.m,
                      children: [
                        for (var i = 0; i < pending.length; i++)
                          Reveal(
                            key: ValueKey(pending[i].id),
                            index: i,
                            child: SplitSelectable(
                              id: pending[i].id,
                              child: AudienceCard(
                                request: pending[i],
                                decider: true,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (answered.isNotEmpty) ...[
                      SizedBox(height: Space.l),
                      PageHeading(
                        SectionHeading(
                          label: l.answered,
                          count: answered.length,
                          tone: BoxTone.done,
                          icon: PhosphorIconsFill.checkCircle,
                        ),
                      ),
                      SizedBox(height: Space.m),
                      ShowMore<AudienceRequest>(
                        items: answered,
                        keyOf: (r) => r.id,
                        builder: (context, r, _) => Padding(
                          padding: EdgeInsets.only(bottom: Space.m),
                          child: SplitSelectable(
                            id: r.id,
                            child: AudienceCard(request: r, decider: true),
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
    return Padding(
      padding: EdgeInsets.only(bottom: Space.l),
      child: GlassCard(
        highlight: true,
        padding: EdgeInsets.all(Space.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconBadge(PhosphorIconsBold.camera, size: 40),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Text(l.photosToApprove, style: text.titleLarge),
                ),
              ],
            ),
            const SizedBox(height: Space.m),
            for (final r in requests)
              Padding(
                padding: const EdgeInsets.only(top: Space.s),
                child: Row(
                  children: [
                    GoldAvatar(
                      initials: '',
                      size: 56,
                      photo: photoProvider(r.photo),
                    ),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.personName, style: text.titleMedium),
                          Text(
                            when(context, r.requestedAt),
                            style: text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    PillButton(
                      label: l.reject,
                      kind: PillKind.ghost,
                      height: 40,
                      onPressed: () => service.rejectPhoto(r),
                    ),
                    const SizedBox(width: Space.s),
                    PillButton(
                      label: l.approve,
                      height: 40,
                      icon: const Icon(PhosphorIconsBold.check, size: 16),
                      onPressed: () => service.approvePhoto(r),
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
