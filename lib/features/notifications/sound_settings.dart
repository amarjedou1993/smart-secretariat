import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/sounds.dart';
import '../../core/announcer.dart';
import '../../core/theme/phosphor.dart';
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
  AlertType.vip => PhosphorIconsBold.crown,
  AlertType.urgent => PhosphorIconsBold.warningCircle,
  AlertType.meeting => PhosphorIconsBold.usersFour,
  AlertType.protocol => PhosphorIconsBold.flag,
  AlertType.summons => PhosphorIconsBold.megaphoneSimple,
  AlertType.call => PhosphorIconsBold.phone,
  AlertType.folder => PhosphorIconsBold.signature,
  AlertType.update => PhosphorIconsBold.bell,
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

/// « Sons des alertes »: one line per kind of alert. A tap opens its
/// sounds; each one plays as it is chosen.
/// Each kind of alert in its subject's colour.
BoxTone _tone(AlertType t) => switch (t) {
  AlertType.vip => BoxTone.people,
  AlertType.urgent => BoxTone.agenda,
  AlertType.meeting => BoxTone.progress,
  AlertType.protocol => BoxTone.waiting,
  AlertType.summons => BoxTone.instructions,
  AlertType.call => BoxTone.done,
  AlertType.folder => BoxTone.folders,
  AlertType.update => BoxTone.past,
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
        child: ChoiceChip(
          avatar: Icon(
            s == silentSound
                ? PhosphorIconsBold.speakerSlash
                : PhosphorIconsBold.speakerHigh,
            size: 16,
            color: on ? Palette.gold : Palette.muted,
          ),
          label: Text(soundName(l, s)),
          selected: on,
          showCheckmark: false,
          selectedColor: Palette.selected,
          side: BorderSide(color: on ? Palette.gold : Palette.line),
          labelStyle: TextStyle(color: on ? Palette.gold : Palette.text),
          onSelected: (_) {
            HapticFeedback.selectionClick();
            final a = ref.read(announcerProvider);
            s == silentSound ? a.stop() : a.play(s);
            ref.read(soundServiceProvider).choose(t, s);
          },
        ),
      );
    }

    return FormDialog(
      title: l.soundsTitle,
      icon: PhosphorIconsBold.speakerHigh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.soundsSubtitle, style: text.bodyMedium),
          const SizedBox(height: Space.m),
          DetailBox(
            indent: Space.m + 32 + Space.sm,
            rows: [
              for (final t in AlertType.values)
                Material(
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
                              horizontal: Space.m,
                              vertical: Space.sm,
                            ),
                            child: Row(
                              children: [
                                ToneIcon(alertTypeIcon(t), _tone(t), size: 32),
                                const SizedBox(width: Space.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        alertTypeName(l, t),
                                        style: text.titleSmall,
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
                                    PhosphorIconsBold.caretDown,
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
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: _open != t
                            ? const SizedBox(width: double.infinity)
                            : Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  Space.m,
                                  0,
                                  Space.m,
                                  Space.m,
                                ),
                                child: Wrap(
                                  spacing: Space.s,
                                  runSpacing: Space.s,
                                  children: [
                                    for (final s in [
                                      ...alertSounds,
                                      silentSound,
                                    ])
                                      choice(t, s),
                                  ],
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
