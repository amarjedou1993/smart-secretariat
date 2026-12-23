import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/modal.dart';
import '../../app/admin.dart';
import '../../app/providers.dart';
import '../../app/reception.dart' show minuteProvider;
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';
import 'audit_screen.dart' show AuditRow;

final _adminAccountsProvider = StreamProvider<List<Account>>(
  (ref) => ref.watch(accountRepositoryProvider).watchAll(),
);

/// Super-administrator's home, as on the web: is everything running, in four
/// figures, then who did what, beside the devices.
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

    final backup = ref.watch(lastBackupProvider).value;

    final pending = accounts.where((a) => a.enrolmentCode != null).length;
    final quiet = devices.where((d) => !d.isOnline(now)).toList();
    final online = devices.length - quiet.length;
    final total = AppModule.values.length;

    final tiles = [
      _figure(
        context,
        icon: AppIconsFill.usersThree,
        tone: BoxTone.progress,
        value: '${accounts.length}',
        label: l.adminActiveAccounts,
        hint: l.adminPendingCodes(pending),
        path: '/admin/accounts',
      ),
      _figure(
        context,
        icon: AppIconsFill.deviceTablet,
        tone: BoxTone.waiting,
        value: '\u2066$online / ${devices.length}\u2069',
        label: l.adminDevicesOnline,
        hint: devices.isEmpty
            ? l.devicesEmpty
            : quiet.isEmpty
            ? l.adminAllOnline
            : quiet.length == 1
            ? l.adminOneOffline(isolate(quiet.first.name))
            : l.adminOffline(quiet.length),
        path: '/admin/devices',
      ),
      _figure(
        context,
        icon: AppIconsFill.toggleRight,
        tone: BoxTone.people,
        value: '\u2066${total - off.length} / $total\u2069',
        label: l.adminModulesOn,
        hint: off.isEmpty
            ? l.adminAllModules
            : l.adminModulesOffCount(off.length),
        path: '/admin/settings',
      ),
      _figure(
        context,
        icon: AppIconsFill.shieldStar,
        tone: BoxTone.done,
        value: backup == null ? '–' : hm(context, backup),
        label: l.adminLastBackup,
        hint: backup == null
            ? l.adminBackupNone
            : DateUtils.isSameDay(backup, now)
            ? l.adminBackupToday
            : dayAndTime(context, backup),
      ),
    ];

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 900;
        final activity = BoxSection(
          rows: true,
          tallHeading: true,
          heading: ToneTitle(
            icon: AppIconsFill.clipboardText,
            tone: BoxTone.instructions,
            label: l.adminRecentActivity,
            trailing: LinkButton(
              label: l.adminFullJournal,
              onPressed: () => context.go('/admin/audit'),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 17),
            child: audit.isEmpty
                ? EmptyState(
                    roomy: true,
                    icon: AppIcons.clipboardText,
                    message: l.auditEmpty,
                  )
                : Column(
                    children: [
                      for (var i = 0; i < audit.length && i < 6; i++) ...[
                        Hairline(
                          shown: i > 0,
                          indent: 0,
                          endIndent: 0,
                          child: AuditRow(entry: audit[i]),
                        ),
                      ],
                    ],
                  ),
          ),
        );
        // Those that went quiet are never left out.
        final order = [...devices.where((d) => d.isOnline(now)), ...quiet];
        final shown = order.sublist(order.length > 5 ? order.length - 5 : 0);
        final deviceBox = BoxSection(
          rows: true,
          heading: ToneTitle(
            icon: AppIconsFill.deviceTablet,
            tone: BoxTone.waiting,
            label: l.navDevices,
            trailing: devices.isEmpty
                ? null
                : Padding(
                    padding: const EdgeInsetsDirectional.only(end: 4),
                    child: Text(
                      '\u2066$online / ${devices.length}\u2069',
                      textDirection: TextDirection.ltr,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: Palette.muted,
                      ),
                    ),
                  ),
          ),
          footer: Padding(
            padding: const EdgeInsets.fromLTRB(17, 13, 17, 17),
            child: PillButton(
              label: l.adminCreateAccount,
              expand: true,
              height: 48,
              fontSize: 15,
              icon: const Icon(AppIcons.plus, size: 18),
              onPressed: () => context.go('/admin/accounts'),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 17),
            child: devices.isEmpty
                ? EmptyState(
                    roomy: true,
                    icon: AppIcons.deviceTablet,
                    message: l.devicesEmpty,
                  )
                : Column(
                    children: [
                      for (var i = 0; i < shown.length; i++) ...[
                        Hairline(
                          shown: i > 0,
                          indent: 0,
                          endIndent: 0,
                          child: _DeviceRow(device: shown[i], now: now),
                        ),
                      ],
                    ],
                  ),
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ToneTileRow(perRow: wide ? 4 : 2, tiles: tiles),
            SizedBox(height: sectionGap(context)),
            if (box.maxWidth >= 720 && MediaQuery.sizeOf(context).width >= 1000)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 16, child: activity),
                  const SizedBox(width: Space.card),
                  Expanded(flex: 10, child: deviceBox),
                ],
              )
            else ...[
              activity,
              SizedBox(height: sectionGap(context, Space.m)),
              deviceBox,
            ],
          ],
        );
      },
    );
  }
}

/// One figure of the system, with the line that explains it.
Widget _figure(
  BuildContext context, {
  required IconData icon,
  required BoxTone tone,
  required String value,
  required String label,
  required String hint,
  String? path,
}) => ToneTile(
  icon: icon,
  tone: tone,
  value: value,
  label: label,
  detail: Padding(
    padding: const EdgeInsetsDirectional.only(end: 7),
    child: Text(
      hint,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(fontSize: 14, height: 1.4, color: Palette.muted),
    ),
  ),
  onTap: path == null ? null : () => context.go(path),
);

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
        padding: EdgeInsets.only(
          top: 10,
          bottom: isRoomyScreen(context) ? 8.5 : 8.9 - arabicAir(context, .6),
        ),
        child: Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on ? Palette.ok : Palette.urgent,
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.name,
                    style: text.titleMedium?.copyWith(
                      fontSize: 14,
                      height: 1.45,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    status,
                    style: text.bodySmall?.copyWith(height: 1.45),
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
