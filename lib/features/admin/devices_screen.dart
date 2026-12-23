import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart';
import '../../app/reception.dart' show minuteProvider;
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';

Color get _online => Palette.ok;

/// Super-admin: the office tablets, live. Each one reports every minute
/// while the app is open; a post that goes quiet stands out.
class DevicesScreen extends ConsumerWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final now = ref.watch(minuteProvider);
    final async = ref.watch(devicesProvider);
    final devices = async.value ?? const <DeviceStatus>[];
    final online = devices.where((d) => d.isOnline(now)).length;
    // Quiet ones first: they are the ones to look at.
    final sorted = [...devices]
      ..sort((a, b) {
        final ao = a.isOnline(now), bo = b.isOnline(now);
        if (ao != bo) return ao ? 1 : -1;
        return a.name.compareTo(b.name);
      });

    final phone = isPhoneWidth(context);
    final add = PillButton(
      label: l.addTablet,
      icon: const Icon(AppIcons.plus, size: 20),
      onPressed: () => context.go('/admin/accounts'),
    );

    return AppShell(
      location: '/admin/devices',
      title: l.navDevices,
      subtitle: l.devicesSubtitle,
      actions: phone ? const [] : [add],
      child: PageListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          if (phone) PageTools([add]),
          if (failedEmpty(async))
            LoadError(onRetry: () => ref.invalidate(devicesProvider))
          else if (async.isLoading && !async.hasValue)
            const SkeletonList(count: 3, height: 120)
          else if (devices.isEmpty)
            EmptyState(icon: AppIcons.deviceTablet, message: l.devicesEmpty)
          else ...[
            HeadingLine(
              SectionHeading(
                label: l.adminDevicesOnline,
                tone: BoxTone.waiting,
                icon: AppIconsFill.deviceTablet,
                trailing: Text(
                  l.devicesOfTotal(online, devices.length),
                  style: text.titleSmall?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: Palette.muted,
                  ),
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, box) {
                final cols = box.maxWidth >= 1100
                    ? 3
                    : (box.maxWidth >= 680 ? 2 : 1);
                final w = (box.maxWidth - Space.m * (cols - 1)) / cols;
                return Wrap(
                  spacing: Space.m,
                  runSpacing: isPhoneWidth(context) ? 14 : Space.m,
                  children: [
                    for (var i = 0; i < sorted.length; i++)
                      SizedBox(
                        width: w,
                        child: Reveal(
                          index: i + 1,
                          child: _DeviceCard(device: sorted[i], now: now),
                        ),
                      ),
                  ],
                );
              },
            ),
            const Padding(padding: EdgeInsets.only(top: 14)),
            PageHint(l.devicesHint, icon: AppIcons.info),
          ],
        ],
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.device, required this.now});
  final DeviceStatus device;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final d = device;
    final on = d.isOnline(now);
    final color = on ? _online : Palette.alert;
    final ago = now.difference(d.lastSeen).inMinutes;
    final since = _since(context, l, d.lastSeen, now);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 19),
      decoration: cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(
                d.role == Role.wallScreen
                    ? AppIcons.television
                    : AppIcons.deviceTablet,
                size: 40,
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NameText(
                      d.name,
                      style: text.titleMedium?.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: Space.xs),
                    Text(
                      roleName(l, d.role),
                      style: text.bodySmall?.copyWith(height: 1.25),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          Pill(
            label: on
                ? '${l.deviceOnline} · ${l.minutesAgo(ago < 1 ? 1 : ago).toLowerCase()}'
                : l.deviceOffline(since),
            icon: on ? AppIconsFill.circle : AppIcons.wifiSlash,
            color: color,
          ),
          const SizedBox(height: Space.m),
          Divider(height: 1, color: Palette.stroke),
          const Padding(padding: EdgeInsets.only(top: 7)),
          if (d.platform != null)
            _Fact(icon: AppIcons.androidLogo, text: d.platform!),
          _Fact(
            icon: AppIcons.gitCommit,
            text: l.deviceVersion(d.version ?? '?'),
          ),
          if (d.locale != null)
            _Fact(
              icon: AppIcons.translate,
              text: d.locale == 'ar' ? 'العربية' : 'Français',
            ),
        ],
      ),
    );
  }

  static String _since(
    BuildContext context,
    AppLocalizations l,
    DateTime t,
    DateTime now,
  ) {
    if (DateUtils.isSameDay(t, now)) return hm(context, t);
    return dayAndTime(context, t);
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 7),
    child: Row(
      children: [
        Icon(icon, size: 16, color: Palette.muted),
        const Padding(padding: EdgeInsets.only(left: 5)),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
            strutStyle: const StrutStyle(
              fontSize: 13,
              height: 1.4,
              forceStrutHeight: true,
            ),
          ),
        ),
      ],
    ),
  );
}
