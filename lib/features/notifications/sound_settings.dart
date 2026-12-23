import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/sounds.dart';
import '../../core/announcer.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

String alertTypeName(AppLocalizations l, AlertType t) => switch (t) {
  AlertType.vip => l.alertVip,
  AlertType.urgent => l.alertUrgent,
  AlertType.meeting => l.alertMeeting,
  AlertType.protocol => l.alertProtocol,
  AlertType.summons => l.alertSummons,
  AlertType.call => l.alertCall,
  AlertType.folder => l.alertFolder,
  AlertType.update => l.alertUpdate,
};

IconData alertTypeIcon(AlertType t) => switch (t) {
  AlertType.vip => AppIcons.crown,
  AlertType.urgent => AppIcons.warningCircle,
  AlertType.meeting => AppIcons.usersFour,
  AlertType.protocol => AppIcons.flag,
  AlertType.summons => AppIcons.megaphoneSimple,
  AlertType.call => AppIcons.phone,
  AlertType.folder => AppIcons.signature,
  AlertType.update => AppIcons.bell,
};

String soundName(AppLocalizations l, String s) => switch (s) {
  'soft' => l.soundSoft,
  'crystal' => l.soundCrystal,
  'marimba' => l.soundMarimba,
  'carillon' => l.soundCarillon,
  'strings' => l.soundStrings,
  'call' => l.soundCall,
  'urgent' => l.soundUrgent,
  _ => l.soundSilent,
};

Future<void> showSoundSettings(BuildContext context) => showAppDialog<void>(
  context: context,
  builder: (_) => const _SoundSettings(),
);

class _SoundSettings extends ConsumerStatefulWidget {
  const _SoundSettings();

  @override
  ConsumerState<_SoundSettings> createState() => _SoundSettingsState();
}

class _SoundSettingsState extends ConsumerState<_SoundSettings> {
  AlertType? _open;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final sounds = ref.watch(soundsProvider);
    final still = MediaQuery.disableAnimationsOf(context);

    Widget choice(AlertType t, String s) {
      final on = sounds[t] == s;
      return Semantics(
        inMutuallyExclusiveGroup: true,
        checked: on,
        child: Choice(
          label: soundName(l, s),
          selected: on,
          onSelected: (_) {
            HapticFeedback.selectionClick();
            final a = ref.read(announcerProvider);
            s == silentSound ? a.stop() : a.play(s);
            ref.read(soundServiceProvider).choose(t, s);
          },
          icon: s == silentSound ? AppIcons.speakerSlash : AppIcons.speakerHigh,
          backgroundColor: Palette.fill,
        ),
      );
    }

    return FormDialog(
      title: l.soundsTitle,
      icon: AppIcons.speakerHigh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TrueLines(
            size: 15,
            height: readLine(context),
            child: Text(
              l.soundsSubtitle,
              style: text.bodyLarge?.copyWith(
                height: readLine(context),
                color: Palette.muted,
              ),
            ),
          ),
          const Padding(padding: EdgeInsets.only(top: 14)),
          for (final (n, t) in AlertType.values.indexed) ...[
            if (n > 0) const SizedBox(height: Space.s),
            Container(
              decoration: cardDecoration(context, tile: true),
              clipBehavior: Clip.antiAlias,
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      button: true,
                      expanded: _open == t,
                      child: InkWell(
                        onTap: () =>
                            setState(() => _open = _open == t ? null : t),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 13,
                          ),
                          child: Row(
                            children: [
                              IconBadge(alertTypeIcon(t), size: 40),
                              const SizedBox(width: Space.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      alertTypeName(l, t),
                                      style: text.titleSmall?.copyWith(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      soundName(l, sounds[t]!),
                                      style: text.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              AnimatedRotation(
                                turns: _open == t ? .5 : 0,
                                duration: Duration(
                                  milliseconds: still ? 0 : 200,
                                ),
                                child: Icon(
                                  AppIcons.caretDown,
                                  size: 18,
                                  color: Palette.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: Duration(milliseconds: still ? 1 : 220),
                      curve: Motion.out,
                      alignment: Alignment.topCenter,
                      child: _open != t
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              padding: const EdgeInsets.fromLTRB(15, 0, 15, 11),
                              child: Wrap(
                                spacing: Space.s,
                                runSpacing: chipLines(context),
                                children: [
                                  for (final s in [...alertSounds, silentSound])
                                    choice(t, s),
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
