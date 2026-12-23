import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/calls.dart';
import '../../app/providers.dart';
import '../../app/staff.dart' show staffPeopleProvider;
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/keypad.dart';
import '../../core/widgets/modal.dart' show isLowScreen;
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

/// The digits that spell [word] on a keypad: « Ahmed » is 24633.
String padDigits(String word) {
  const plain = {
    'À': 'A', 'Â': 'A', 'Ä': 'A', 'Ç': 'C', 'É': 'E', 'È': 'E', 'Ê': 'E', //
    'Ë': 'E', 'Î': 'I', 'Ï': 'I', 'Ô': 'O', 'Ö': 'O', 'Ù': 'U', 'Û': 'U',
    'Ü': 'U',
  };
  final out = StringBuffer();
  for (final raw in word.toUpperCase().split('')) {
    final c = plain[raw] ?? raw;
    for (final MapEntry(:key, :value) in keyLetters.entries) {
      if (value.contains(c)) out.write(key);
    }
  }
  return out.toString();
}

/// Who [typed] may be: first the one whose extension it is, then those whose
/// extension begins with it, then those whose name it spells.
List<Person> padMatches(List<Person> people, String typed) {
  if (typed.isEmpty) return const [];
  final exact = <Person>[], begins = <Person>[], spells = <Person>[];
  for (final p in people) {
    final ext = p.extension?.replaceAll(RegExp(r'\D'), '') ?? '';
    if (ext == typed) {
      exact.add(p);
    } else if (ext.isNotEmpty && ext.startsWith(typed)) {
      begins.add(p);
    } else if (typed.length > 1 &&
        p.fullName.split(' ').any((w) => padDigits(w).startsWith(typed))) {
      spells.add(p);
    }
  }
  return [...exact, ...begins, ...spells];
}

/// The keypad of « Appels »: a colleague by extension number, or by the
/// letters of their name, as on an iPhone.
class CallKeypad extends ConsumerStatefulWidget {
  const CallKeypad({super.key, this.head});

  /// Stands over the number (the switch between « Appels » and the keypad).
  final Widget? head;

  @override
  ConsumerState<CallKeypad> createState() => _CallKeypadState();
}

class _CallKeypadState extends ConsumerState<CallKeypad> {
  String _typed = '';

  void _type(String d) {
    if (_typed.length < 12) setState(() => _typed += d);
  }

  void _erase() {
    if (_typed.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _typed = _typed.substring(0, _typed.length - 1));
  }

  void _call(Person p) {
    HapticFeedback.mediumImpact();
    ref
        .read(callControllerProvider.notifier)
        .call(line: p.id, name: p.fullName);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final me = ref.watch(currentUserProvider).value?.personId;
    final people = [
      for (final p in ref.watch(staffPeopleProvider).value ?? const <Person>[])
        if (p.active && p.id != me) p,
    ];
    final found = padMatches(people, _typed);
    // The green key calls only when there is no doubt about who answers.
    final sure =
        found.length == 1 ||
            (found.isNotEmpty &&
                found.first.extension?.replaceAll(RegExp(r'\D'), '') == _typed)
        ? found.first
        : null;

    final low = isLowScreen(context);
    // The keys shrink on a short phone, so the green one stays above the tab
    // bar: what is left under the number and the names, shared by five rows.
    final media = MediaQuery.of(context);
    final room = media.size.height - media.viewPadding.vertical;
    final size = low ? 50.0 : ((room - 444) / 5).clamp(56.0, 72.0);
    final gap = low ? 8.0 : (media.size.height * .016).clamp(8.0, 14.0);

    final number = SizedBox(
      height: 48,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _typed.isEmpty ? l.callKeypadHint : _typed,
            textDirection: _typed.isEmpty ? null : TextDirection.ltr,
            style: _typed.isEmpty
                ? text.bodyLarge?.copyWith(fontSize: 16, color: Palette.muted)
                : TextStyle(
                    fontFamily: Fonts.sans,
                    fontSize: 38,
                    height: 1.1,
                    fontWeight: FontWeight.w500,
                    color: Palette.text,
                  ),
          ),
        ),
      ),
    );

    final people3 = found.take(sure == null ? 3 : 1).toList();
    final who = _typed.isEmpty
        ? const SizedBox.shrink()
        : people3.isEmpty
        ? Text(
            l.callKeypadNone,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: Palette.muted),
          )
        // One line that slides, so the keys never move under the finger.
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final p in people3)
                  TextButton(
                    onPressed: () => _call(p),
                    child: Text(
                      p.extension == null
                          ? p.fullName
                          : '${isolate(p.fullName)} · ${p.extension}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(color: Palette.link),
                    ),
                  ),
              ],
            ),
          );

    Widget row(List<Widget> keys) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, k) in keys.indexed) ...[
          if (i > 0) SizedBox(width: low ? Space.m : Space.l),
          SizedBox.square(dimension: size, child: k),
        ],
      ],
    );
    Widget digit(String d) => PadKey(d, size: size, onTap: () => _type(d));

    final call = Semantics(
      button: true,
      enabled: sure != null,
      label: sure == null ? l.callAction : '${l.callAction} · ${sure.fullName}',
      excludeSemantics: true,
      child: Material(
        color: sure == null ? Palette.innerHigh : Palette.callGreen,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: sure == null ? null : () => _call(sure),
          child: Icon(
            AppIconsFill.phone,
            size: size * .42,
            color: sure == null ? Palette.muted : Palette.callText,
          ),
        ),
      ),
    );
    final erase = _typed.isEmpty
        ? const SizedBox.shrink()
        : IconButton(
            tooltip: l.deletePinDigit,
            onPressed: _erase,
            icon: Icon(AppIcons.backspace, size: 26, color: Palette.text),
          );

    // Digits keep their phone order in Arabic too.
    final pad = Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final r in const ['123', '456', '789']) ...[
            row([for (final d in r.split('')) digit(d)]),
            Padding(padding: EdgeInsets.only(top: gap)),
          ],
          if (low)
            row([erase, digit('0'), call])
          else ...[
            row([const SizedBox.shrink(), digit('0'), const SizedBox.shrink()]),
            Padding(padding: EdgeInsets.only(top: gap)),
            row([const SizedBox.shrink(), call, erase]),
          ],
        ],
      ),
    );

    return Focus(
      autofocus: true,
      onKeyEvent: (_, e) {
        if (e is KeyUpEvent) return KeyEventResult.ignored;
        final c = e.character;
        if (c != null && RegExp(r'^\d$').hasMatch(c)) {
          _type(c);
        } else if (e.logicalKey == LogicalKeyboardKey.backspace) {
          _erase();
        } else if (e.logicalKey == LogicalKeyboardKey.enter && sure != null) {
          _call(sure);
        } else {
          return KeyEventResult.ignored;
        }
        return KeyEventResult.handled;
      },
      child: low
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      if (widget.head != null) ...[
                        widget.head!,
                        const SizedBox(height: Space.l),
                      ],
                      number,
                      who,
                    ],
                  ),
                ),
                const SizedBox(width: Space.l),
                Expanded(child: Center(child: pad)),
              ],
            )
          : Column(
              children: [
                if (widget.head != null) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: widget.head,
                  ),
                  const SizedBox(height: Space.l),
                ],
                number,
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Center(heightFactor: 1, child: who),
                ),
                const SizedBox(height: Space.sm),
                pad,
              ],
            ),
    );
  }
}
