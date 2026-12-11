import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart';
import '../../app/reception.dart' show minuteProvider;
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';

const _online = Color(0xFF7FD1A5);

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

    return AppShell(
      location: '/admin/devices',
      title: l.navDevices,
      subtitle: l.devicesSubtitle,
      actions: [
        PillButton(
          label: l.addTablet,
          icon: const Icon(PhosphorIconsLight.plus, size: 20),
          onPressed: () => context.go('/admin/accounts'),
        ),
      ],
      child: ListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          if (failedEmpty(async))
            LoadError(onRetry: () => ref.invalidate(devicesProvider))
          else if (async.isLoading && !async.hasValue)
            const SkeletonList(count: 3, height: 120)
          else if (devices.isEmpty)
            EmptyState(
              icon: PhosphorIconsLight.deviceTablet,
              message: '${l.devicesEmpty}\n${l.devicesHint}',
              art: EmptyArt.night,
            )
          else ...[
            Reveal(
              child: _Summary(online: online, total: devices.length),
            ),
            const SizedBox(height: Space.l),
            LayoutBuilder(
              builder: (context, box) {
                final cols = box.maxWidth >= 1100
                    ? 3
                    : (box.maxWidth >= 680 ? 2 : 1);
                final w = (box.maxWidth - Space.m * (cols - 1)) / cols;
                return Wrap(
                  spacing: Space.m,
                  runSpacing: Space.m,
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
            const SizedBox(height: Space.l),
            Row(
              children: [
                const Icon(
                  PhosphorIconsLight.info,
                  size: 16,
                  color: Palette.muted,
                ),
                const SizedBox(width: Space.s),
                Expanded(child: Text(l.devicesHint, style: text.bodySmall)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.online, required this.total});
  final int online;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final all = online == total;
    final color = all ? _online : Palette.alert;
    return GlassCard(
      padding: const EdgeInsets.all(Space.card),
      child: Row(
        children: [
          IconBadge(PhosphorIconsLight.deviceTablet, color: color, size: 48),
          const SizedBox(width: Space.m),
          Expanded(
            child: Text(l.devicesOnline(online, total), style: text.titleLarge),
          ),
          // One segment per device: green when live.
          for (var i = 0; i < total; i++)
            Container(
              width: 12,
              height: 12,
              margin: const EdgeInsetsDirectional.only(start: Space.xs),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < online ? _online : Palette.stroke,
                border: Border.all(color: i < online ? _online : Palette.ghost),
              ),
            ),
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
    final since = _since(context, l, d.lastSeen, now);
    return Container(
      padding: const EdgeInsets.all(Space.card),
      decoration: boxed(
        context,
        BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(
            color: on ? Palette.stroke : Palette.alert.withValues(alpha: .45),
          ),
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [
              Color.alphaBlend(
                color.withValues(alpha: .08),
                Palette.surfaceTop,
              ),
              Palette.surfaceLow,
            ],
          ),
          boxShadow: Elevation.card,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _TabletGlyph(on: on),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NameText(d.name, style: text.titleMedium),
                    Text(roleName(l, d.role), style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          Pill(
            label: on ? l.deviceOnline : l.deviceOffline(since),
            icon: on ? PhosphorIconsFill.circle : PhosphorIconsLight.wifiSlash,
            color: color,
          ),
          const SizedBox(height: Space.m),
          const Divider(height: 1, color: Palette.stroke),
          const SizedBox(height: Space.sm),
          if (d.platform != null)
            _Fact(icon: PhosphorIconsLight.androidLogo, text: d.platform!),
          _Fact(
            icon: PhosphorIconsLight.gitCommit,
            text: l.deviceVersion(d.version ?? '?'),
          ),
          if (d.locale != null)
            _Fact(
              icon: PhosphorIconsLight.translate,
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

/// A small tablet with a status light; the light breathes while online.
class _TabletGlyph extends StatelessWidget {
  const _TabletGlyph({required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) {
    final color = on ? _online : Palette.alert;
    return SizedBox(
      width: 52,
      height: 52,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          IconBadge(
            PhosphorIconsLight.deviceTablet,
            color: on ? Palette.gold : Palette.muted,
            size: 52,
          ),
          PositionedDirectional(
            end: 0,
            bottom: 2,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                border: Border.all(color: Palette.night, width: 2),
                boxShadow: on
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: .6),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.xs),
    child: Row(
      children: [
        Icon(icon, size: 16, color: Palette.muted),
        const SizedBox(width: Space.s),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    ),
  );
}
