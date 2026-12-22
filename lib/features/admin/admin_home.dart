import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart';
import '../../app/providers.dart';
import '../../app/reception.dart' show minuteProvider;
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';
import 'audit_screen.dart' show AuditRow;

final _adminAccountsProvider = StreamProvider<List<Account>>(
  (ref) => ref.watch(accountRepositoryProvider).watchAll(),
);

/// Super-administrator's home, as in the mockup: the state of the system in
/// four figures, then the latest activity beside the devices.
class AdminOverview extends ConsumerWidget {
  const AdminOverview({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(minuteProvider);
    final accounts = ref.watch(_adminAccountsProvider).value ?? const [];
    final devices = ref.watch(devicesProvider).value ?? const [];
    final audit = ref.watch(auditLogProvider).value ?? const [];
    final off = ref.watch(modulesOffProvider);

    final pending = accounts.where((a) => a.enrolmentCode != null).length;
    final online = devices.where((d) => d.isOnline(now)).length;
    final offline = devices.where((d) => !d.isOnline(now)).toList();
    final total = AppModule.values.length;
    final today = audit
        .where(
          (e) =>
              e.at.year == now.year &&
              e.at.month == now.month &&
              e.at.day == now.day,
        )
        .length;

    final stats = [
      (
        PhosphorIconsBold.usersThree,
        '${accounts.length - pending}',
        l.adminActiveAccounts,
        l.adminPendingCodes(pending),
        '/admin/accounts',
      ),
      (
        PhosphorIconsBold.devices,
        '$online / ${devices.length}',
        l.adminDevicesOnline,
        offline.isEmpty
            ? l.adminAllOnline
            : offline.length == 1
            ? l.adminOneOffline(offline.first.name)
            : l.devicesOnline(online, devices.length),
        '/admin/devices',
      ),
      (
        PhosphorIconsBold.toggleRight,
        '${total - off.length} / $total',
        l.adminModulesOn,
        off.isEmpty ? l.adminAllModules : l.adminModulesOffCount(off.length),
        '/admin/settings',
      ),
      (
        PhosphorIconsBold.clipboardText,
        '$today',
        l.adminActionsToday,
        l.adminInJournal,
        '/admin/audit',
      ),
    ];

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 900;
        final cols = box.maxWidth >= 900 ? 4 : 2;
        final tiles = Container(
          padding: const EdgeInsets.all(Space.sm),
          decoration: cardDecoration(context),
          child: BoxLevel.inside(
            context,
            Column(
              children: [
                for (var r = 0; r < stats.length; r += cols) ...[
                  if (r > 0) const SizedBox(height: Space.s),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (
                          var i = r;
                          i < r + cols && i < stats.length;
                          i++
                        ) ...[
                          if (i > r) const SizedBox(width: Space.s),
                          Expanded(
                            child: Reveal(
                              index: 1 + i,
                              child: _AdminStat(
                                icon: stats[i].$1,
                                value: stats[i].$2,
                                label: stats[i].$3,
                                hint: stats[i].$4,
                                onTap: () => context.go(stats[i].$5),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
        final activity = BoxSection(
          heading: _Heading(
            title: l.adminRecentActivity,
            action: l.adminFullJournal,
            onAction: () => context.go('/admin/audit'),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: Space.m),
            decoration: BoxDecoration(
              color: Palette.inner,
              borderRadius: BorderRadius.circular(Radii.inner),
            ),
            child: audit.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(Space.l),
                    child: Text(
                      l.adminNoActivity,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: Palette.muted),
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < audit.length && i < 6; i++) ...[
                        if (i > 0) Divider(height: 1, color: Palette.border),
                        AuditRow(entry: audit[i]),
                      ],
                    ],
                  ),
          ),
        );
        final deviceBox = BoxSection(
          heading: _Heading(
            title: l.navDevices,
            count: devices.isEmpty ? null : '$online / ${devices.length}',
          ),
          footer: Padding(
            padding: const EdgeInsets.only(top: Space.sm),
            child: PillButton(
              label: l.adminCreateAccount,
              expand: true,
              height: 52,
              icon: const Icon(PhosphorIconsBold.plus, size: 18),
              onPressed: () => context.go('/admin/accounts'),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: Space.m),
            decoration: BoxDecoration(
              color: Palette.inner,
              borderRadius: BorderRadius.circular(Radii.inner),
            ),
            child: devices.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: Space.l),
                    child: Text(
                      l.adminNoDevices,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: Palette.muted),
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < devices.length && i < 5; i++) ...[
                        if (i > 0) Divider(height: 1, color: Palette.border),
                        _DeviceRow(device: devices[i], now: now),
                      ],
                    ],
                  ),
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            tiles,
            const SizedBox(height: Space.l),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: Reveal(index: 5, child: activity)),
                  const SizedBox(width: Space.l),
                  Expanded(flex: 2, child: Reveal(index: 6, child: deviceBox)),
                ],
              )
            else ...[
              Reveal(index: 5, child: activity),
              const SizedBox(height: Space.l),
              Reveal(index: 6, child: deviceBox),
            ],
          ],
        );
      },
    );
  }
}

class _AdminStat extends StatelessWidget {
  const _AdminStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.hint,
    required this.onTap,
  });
  final IconData icon;
  final String value;
  final String label;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '$label, $value. $hint',
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            Space.l,
            Space.l,
            Space.l,
            Space.m,
          ),
          decoration: BoxDecoration(
            color: Palette.inner,
            borderRadius: BorderRadius.circular(Radii.inner),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 24, color: Palette.text),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        value,
                        style: text.headlineMedium?.copyWith(
                          fontSize: 38,
                          fontWeight: FontWeight.w500,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.m),
              Text(
                label,
                style: text.titleMedium?.copyWith(fontSize: 18),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: Space.xs),
              Text(
                hint,
                style: text.bodyMedium?.copyWith(color: Palette.muted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.title, this.action, this.onAction, this.count});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final String? count;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: boxTitleStyle(context),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      if (count != null)
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.s,
            vertical: Space.xs,
          ),
          decoration: BoxDecoration(
            color: Palette.inner,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            count!,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: Palette.muted, fontWeight: FontWeight.w600),
          ),
        ),
      if (action != null) LinkButton(label: action!, onPressed: onAction),
    ],
  );
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({required this.device, required this.now});
  final DeviceStatus device;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final on = device.isOnline(now);
    final ago = now.difference(device.lastSeen).inMinutes;
    final status = on
        ? '${l.deviceOnline} · ${l.minutesAgo(ago < 1 ? 1 : ago).toLowerCase()}'
        : l.deviceOffline(hm(context, device.lastSeen));
    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on ? Palette.ok : Palette.urgent,
              ),
            ),
            const SizedBox(width: Space.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.name,
                    style: text.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    status,
                    style: text.bodyMedium?.copyWith(color: Palette.muted),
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
