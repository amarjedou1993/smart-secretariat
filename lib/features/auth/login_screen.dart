import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/phosphor.dart';

import '../../app/providers.dart';
import '../../core/theme/daylight.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/validation.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../../l10n/app_localizations.dart';

/// Login. On a tablet or phone assigned to a person: their portrait and a
/// 4-digit PIN pad (mockup "Connexion"). On the web dashboard, or on a device
/// not yet assigned: e-mail and password.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surface = ref.watch(surfaceProvider);
    final profile = ref.watch(deviceProfileProvider);
    final clock = ref.watch(clockProvider);

    final Widget form = switch ((surface, profile)) {
      (Surface.device, AsyncData(value: final DeviceProfile p)) => PinPad(
        profile: p,
      ),
      (Surface.device, AsyncLoading()) => const SizedBox.shrink(),
      (Surface.device, AsyncData(value: null)) => const EnrolForm(),
      _ => const EmailSignInForm(),
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DaylightBackground(
        clock: clock,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth >= 900;
              final brand = _Brand(compact: !wide);
              if (!wide) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.l,
                    vertical: Space.xl,
                  ),
                  child: Column(
                    children: [
                      brand,
                      const SizedBox(height: Space.xl),
                      form,
                    ],
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.xxl,
                  vertical: Space.xl,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: Space.xl,
                        ),
                        child: brand,
                      ),
                    ),
                    const SizedBox(width: 80),
                    Expanded(
                      child: Center(child: SingleChildScrollView(child: form)),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Brand extends ConsumerWidget {
  const _Brand({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Palette.gold.withValues(alpha: .22),
                blurRadius: compact ? 40 : 70,
                spreadRadius: compact ? 2 : 6,
              ),
            ],
          ),
          child: BrandMark(size: compact ? 96 : 150),
        ),
        SizedBox(height: compact ? Space.m : Space.l),
        Text(
          isArabic ? l.appName : 'Smart\nSecretariat',
          textAlign: compact ? TextAlign.center : TextAlign.start,
          style: compact ? text.displayMedium : text.displayLarge,
        ),
        const SizedBox(height: Space.s),
        Text(
          isArabic ? 'Smart Secretariat' : 'الأمانة الذكية',
          textDirection: isArabic ? TextDirection.ltr : TextDirection.rtl,
          style: TextStyle(
            fontFamily: isArabic ? Fonts.serif : Fonts.arabic,
            fontWeight: FontWeight.w300,
            fontSize: 24,
            color: Palette.gold,
          ),
        ),
        const SizedBox(height: Space.m),
        const OrnamentDivider(width: 160),
        const SizedBox(height: Space.m),
        Text(
          l.cabinetOfMinister,
          style: text.bodyMedium?.copyWith(color: Palette.muted),
        ),
        const SizedBox(height: Space.l),
        const LanguageSwitch(),
      ],
    );
  }
}

/// Français | العربية switch, as in the mockup.
class LanguageSwitch extends ConsumerWidget {
  const LanguageSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(localeProvider).languageCode;
    final l = AppLocalizations.of(context);
    Widget option(String code, String label, String family) {
      final on = current == code;
      return Semantics(
        selected: on,
        button: true,
        child: OutlinedButton(
          onPressed: () => ref.read(localeProvider.notifier).set(Locale(code)),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(kMinTouch, 44),
            shape: const StadiumBorder(),
            side: BorderSide(color: on ? Palette.gold : Palette.cardBorder),
            backgroundColor: on ? Palette.selected : Colors.transparent,
            foregroundColor: on ? Palette.text : Palette.muted,
            textStyle: TextStyle(
              fontFamily: family,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          child: Text(label),
        ),
      );
    }

    return Wrap(
      spacing: Space.s,
      children: [
        option('fr', l.languageFrench, Fonts.sans),
        option('ar', l.languageArabic, Fonts.arabic),
      ],
    );
  }
}

/// Portrait, PIN dots and keypad. Signs in automatically at the 4th digit.
class PinPad extends ConsumerStatefulWidget {
  const PinPad({super.key, required this.profile});

  final DeviceProfile profile;

  @override
  ConsumerState<PinPad> createState() => _PinPadState();
}

class _PinPadState extends ConsumerState<PinPad>
    with SingleTickerProviderStateMixin {
  static const length = 4;
  String _pin = '';
  // Kept as a lookup, not a sentence, so it follows a language switch.
  String Function(AppLocalizations)? _error;
  bool _busy = false;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  final _focus = FocusNode();

  @override
  void dispose() {
    _shake.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _type(String digit) async {
    if (_busy || _pin.length >= length) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length == length) await _submit();
  }

  void _erase() {
    if (_busy || _pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .signInWithPin(widget.profile, _pin);
    } on AuthFailure catch (e) {
      HapticFeedback.heavyImpact();
      _shake.forward(from: 0);
      if (!mounted) return;
      setState(() {
        _pin = '';
        _error = switch (e.code) {
          'locked' => (l) => l.pinLocked,
          'network' => (l) => l.networkError,
          'not-authorized' => (l) => l.notAuthorized,
          _ => (l) => l.wrongPin,
        };
      });
      SemanticsService.sendAnnouncement(
        View.of(context),
        _error!(AppLocalizations.of(context)),
        Directionality.of(context),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final ch = event.character;
    if (ch != null && RegExp(r'^[0-9]$').hasMatch(ch)) {
      _type(ch);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _erase();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;

    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GoldAvatar(
            initials: widget.profile.initials,
            size: 96,
            semanticLabel: widget.profile.displayName,
          ),
          const SizedBox(height: Space.s + 2),
          Text(widget.profile.displayName, style: text.headlineMedium),
          const SizedBox(height: Space.xs),
          Text(
            _error?.call(l) ?? l.enterPin,
            style: text.bodySmall?.copyWith(
              color: _error != null ? Palette.alert : Palette.muted,
            ),
          ),
          const SizedBox(height: Space.l),
          AnimatedBuilder(
            animation: _shake,
            builder: (context, child) => Transform.translate(
              offset: Offset(
                math.sin(_shake.value * math.pi * 6) * 10 * (1 - _shake.value),
                0,
              ),
              child: child,
            ),
            child: Semantics(
              label: l.pinDigitsEntered(_pin.length),
              liveRegion: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 12,
                      height: 12,
                      margin: const EdgeInsets.symmetric(horizontal: 9),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < _pin.length
                            ? Palette.gold
                            : Colors.transparent,
                        border: Border.all(color: Palette.gold),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.l + 4),
          // Digits keep their phone-keypad order in Arabic too.
          Directionality(
            textDirection: TextDirection.ltr,
            child: SizedBox(
              width: 3 * 72 + 2 * 28,
              child: GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 28,
                children: [
                  for (final d in ['1', '2', '3', '4', '5', '6', '7', '8', '9'])
                    _Key(label: d, onTap: () => _type(d)),
                  const SizedBox.shrink(),
                  _Key(label: '0', onTap: () => _type('0')),
                  _Key(
                    icon: PhosphorIconsLight.backspace,
                    semantic: l.deletePinDigit,
                    onTap: _erase,
                  ),
                ],
              ),
            ),
          ),
          if (ref.watch(backendProvider) == Backend.fake &&
              const bool.fromEnvironment('DEMO_HINTS', defaultValue: true)) ...[
            const SizedBox(height: Space.m),
            Text(l.demoHint, style: text.bodySmall),
          ],
          const SizedBox(height: Space.s),
          TextButton(
            onPressed: () async {
              await ref.read(authRepositoryProvider).forgetDevice();
              ref.invalidate(deviceProfileProvider);
            },
            child: Text(
              l.notThisPerson,
              style: text.bodySmall?.copyWith(
                color: Palette.muted,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({this.label, this.icon, this.semantic, required this.onTap});

  final String? label;
  final IconData? icon;
  final String? semantic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDigit = label != null;
    return Semantics(
      button: true,
      label: semantic ?? label,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: isDigit ? Elevation.fill : null,
              border: isDigit ? Border.all(color: Palette.stroke) : null,
              boxShadow: isDigit ? Elevation.card : null,
            ),
            alignment: Alignment.center,
            child: isDigit
                ? Text(
                    label!,
                    style: const TextStyle(
                      fontFamily: Fonts.sans,
                      fontSize: 30,
                      fontWeight: FontWeight.w400,
                      color: Palette.text,
                      fontFeatures: [FontFeature.liningFigures()],
                    ),
                  )
                : Icon(icon, color: Palette.muted, size: 22),
          ),
        ),
      ),
    );
  }
}

/// E-mail and password, for the web dashboard.
class EmailSignInForm extends ConsumerStatefulWidget {
  const EmailSignInForm({super.key});

  @override
  ConsumerState<EmailSignInForm> createState() => _EmailSignInFormState();
}

class _EmailSignInFormState extends ConsumerState<EmailSignInForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  // Kept as a lookup, not a sentence, so it follows a language switch.
  String Function(AppLocalizations)? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Say what is missing before asking the server.
    final l0 = AppLocalizations.of(context);
    if (emailError(l0, _email.text) != null) {
      setState(() => _error = (l) => emailError(l, _email.text)!);
      return;
    }
    if (_password.text.isEmpty) {
      setState(() => _error = (l) => l.errPasswordEmpty);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .signInWithEmail(_email.text, _password.text);
    } on AuthFailure catch (e) {
      if (mounted) {
        setState(
          () => _error = switch (e.code) {
            'not-authorized' => (l) => l.notAuthorized,
            'network' => (l) => l.networkError,
            _ => (l) => l.signInError,
          },
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: GlassCard(
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SectionLabel(l.signInTitle, color: Palette.gold),
              const SizedBox(height: Space.s),
              Text(l.signInSubtitle, style: text.bodySmall),
              const SizedBox(height: Space.l),
              TextField(
                controller: _email,
                decoration: InputDecoration(labelText: l.emailLabel),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
                textDirection: TextDirection.ltr,
              ),
              const SizedBox(height: Space.m),
              TextField(
                controller: _password,
                decoration: InputDecoration(labelText: l.passwordLabel),
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) => _submit(),
              ),
              if (_error != null) ...[
                const SizedBox(height: Space.m),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!(l),
                    style: text.bodySmall?.copyWith(color: Palette.alert),
                  ),
                ),
              ],
              const SizedBox(height: Space.l),
              PillButton(
                label: l.signInButton,
                onPressed: _busy ? null : _submit,
                expand: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// First start on a tablet: assign it to a person with the code shown in the
/// dashboard (Comptes et rôles). Asked once; the PIN pad follows.
class EnrolForm extends ConsumerStatefulWidget {
  const EnrolForm({super.key});

  @override
  ConsumerState<EnrolForm> createState() => _EnrolFormState();
}

class _EnrolFormState extends ConsumerState<EnrolForm> {
  final _code = TextEditingController();
  // Kept as a lookup, not a sentence, so it follows a language switch.
  String Function(AppLocalizations)? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_code.text.trim().isEmpty) {
      setState(() => _error = (l) => l.errCodeEmpty);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).enrolDevice(_code.text);
      ref.invalidate(deviceProfileProvider);
    } on AuthFailure catch (e) {
      if (mounted)
        setState(
          () => _error = e.code == 'network'
              ? (l) => l.networkError
              : (l) => l.wrongCode,
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SectionLabel(l.enrolTitle, color: Palette.gold),
            const SizedBox(height: Space.s),
            Text(l.enrolSubtitle, style: text.bodySmall),
            const SizedBox(height: Space.l),
            TextField(
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 30,
                letterSpacing: 8,
                color: Palette.text,
              ),
              decoration: InputDecoration(labelText: l.enrolCodeLabel),
              onSubmitted: (_) => _submit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: Space.s),
              Text(
                _error!(l),
                style: text.bodySmall?.copyWith(color: Palette.alert),
              ),
            ],
            const SizedBox(height: Space.l),
            PillButton(
              label: l.enrolButton,
              expand: true,
              onPressed: _busy ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
