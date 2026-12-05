import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/theme/daylight.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

/// Temporary landing screen after sign-in. Phase 1 replaces it with the
/// directory (tablet) and the dashboard home (web).
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider).value;
    final clock = ref.watch(clockProvider);
    final now = clock();
    final hhmm = DateFormat.Hm().format(now);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DaylightBackground(
        clock: clock,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.xxl, vertical: Space.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const BrandMark(),
                    const SizedBox(width: 14),
                    Text(l.appName, style: text.headlineSmall),
                    const Spacer(),
                    SunArc(time: now, semanticLabel: l.sunArcLabel(hhmm)),
                    const SizedBox(width: Space.s),
                    Text(hhmm, style: text.titleLarge),
                    const SizedBox(width: Space.m),
                    if (user != null) GoldAvatar(initials: user.initials, size: 40, semanticLabel: user.displayName),
                  ],
                ),
                const Spacer(),
                SectionLabel(l.ministryName, color: Palette.gold),
                const SizedBox(height: Space.s),
                Text(l.welcomeTitle(user?.displayName ?? ''), style: text.displayMedium),
                const SizedBox(height: Space.m),
                Text(l.welcomeBody, style: text.bodyLarge?.copyWith(color: Palette.muted)),
                const SizedBox(height: Space.xl),
                Wrap(
                  spacing: Space.m,
                  runSpacing: Space.m,
                  children: [
                    PillButton(label: l.openDirectory, onPressed: () => context.go('/directory')),
                    if (user?.role.canManageDirectory ?? false)
                      PillButton(label: l.manageDirectory, kind: PillKind.outline, onPressed: () => context.go('/admin/directory')),
                    if (user?.role == Role.superAdmin)
                      PillButton(label: l.manageAccounts, kind: PillKind.outline, onPressed: () => context.go('/admin/accounts')),
                    PillButton(label: l.signOut, kind: PillKind.ghost, onPressed: () => ref.read(authRepositoryProvider).signOut()),
                  ],
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
