import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_icons.dart';

import '../../app/providers.dart';
import 'server_address_sheet.dart' show showServerAddress;
import '../../core/theme/tokens.dart';
import '../../core/validation.dart';
import '../../core/widgets/app_shell.dart' show LookButton;
import '../../core/widgets/keypad.dart';
import '../../core/widgets/modal.dart' show isLowScreen;
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import '../../l10n/app_localizations.dart';

/// Login. On a tablet or phone assigned to a person: their portrait and a
/// 4-digit PIN pad. On the web dashboard, or on a device not yet assigned:
/// e-mail and password.
///
/// Wide screens (Ivoire, Dec 21): a showcase panel on one side (what the
/// app does, drawn from its own cards) and a calm form on the other.
/// Phones: brand, title and form on the page, no card around it.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  /// On the ministry's server a tablet may also sign in with an e-mail: the
  /// super-admin's first one has nobody to give it a code.
  bool _byEmail = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final onServer = ref.watch(backendProvider) == Backend.server;
    final surface = ref.watch(surfaceProvider);
    final profile = ref.watch(deviceProfileProvider);

    final Widget form = switch ((surface, profile)) {
      (Surface.device, AsyncData(value: null)) when onServer => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _byEmail ? const EmailSignInForm() : const EnrolForm(),
          const SizedBox(height: Space.s),
          TextButton(
            onPressed: () => setState(() => _byEmail = !_byEmail),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: Palette.link,
            ),
            child: Text(_byEmail ? l.signInWithCode : l.signInWithEmail),
          ),
        ],
      ),
      (Surface.device, AsyncData(value: final DeviceProfile p)) => PinPad(
        profile: p,
      ),
      (Surface.device, AsyncLoading()) => const SizedBox.shrink(),
      (Surface.device, AsyncData(value: null)) => const EnrolForm(),
      _ => const EmailSignInForm(),
    };

    return Scaffold(
      backgroundColor: Palette.page,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 960 && box.maxHeight >= 560;
            if (!wide) {
              // Brand on top, form in the middle, security line at the
              // bottom; scrolls when the keyboard or large text needs it.
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  Space.l,
                  Space.m,
                  Space.l,
                  Space.l,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0, box.maxHeight - Space.m - Space.l),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _TopBar(),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: isLowScreen(context) ? Space.s : Space.xl,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: isLowScreen(context) && form is PinPad
                                  ? 640
                                  : 420,
                            ),
                            child: form,
                          ),
                        ),
                      ),
                      const _SecureLine(center: true),
                    ],
                  ),
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.all(Space.m),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Expanded(flex: 11, child: _Showcase()),
                  Expanded(
                    flex: 9,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.xl),
                      child: Column(
                        children: [
                          // Look and language share one row: no extra height.
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              LookButton(),
                              SizedBox(width: Space.s),
                              SizedBox(width: 220, child: LanguageSwitch()),
                            ],
                          ),
                          Expanded(
                            child: Center(
                              child: SingleChildScrollView(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 400,
                                  ),
                                  child: form,
                                ),
                              ),
                            ),
                          ),
                          const _SecureLine(center: true),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The app's name beside its mark.
class _BrandRow extends StatelessWidget {
  const _BrandRow({this.short = false});

  /// The mark alone on a narrow phone, where the words would shrink past
  /// reading.
  final bool short;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const AppMonogram(size: 40),
        if (!short || MediaQuery.sizeOf(context).width >= 600) ...[
          const SizedBox(width: Space.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Smart Secretariat',
                style: TextStyle(
                  fontFamily: Fonts.sans,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Palette.text,
                ),
              ),
              Text(
                l.cabinetOfMinister,
                style: TextStyle(
                  fontFamily: Fonts.sans,
                  fontSize: 13,
                  color: Palette.muted,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Phones: the brand on one side, the language on the other.
class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: _BrandRow(short: true),
        ),
      ),
      const SizedBox(width: Space.s),
      const LookButton(),
      const SizedBox(width: Space.s),
      const SizedBox(width: 192, child: LanguageSwitch()),
    ],
  );
}

/// « Connexion chiffrée » with a lock: security stated plainly.
class _SecureLine extends ConsumerWidget {
  const _SecureLine({this.center = false});
  final bool center;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final server = ref.watch(backendProvider) == Backend.server
        ? ref.watch(serverAddressProvider)
        : null;
    final plain = server != null && server.scheme != 'https';
    // One centred run: the lock stays beside the words when they wrap.
    final line = Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: Space.s),
              child: Icon(
                plain ? AppIcons.lockSimpleOpen : AppIcons.lockSimple,
                size: 15,
                color: plain ? Palette.alert : Palette.muted,
              ),
            ),
          ),
          TextSpan(text: plain ? l.serverUnencrypted : l.loginSecure),
        ],
      ),
      textAlign: center ? TextAlign.center : TextAlign.start,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: Palette.muted),
    );
    // Browsers open the ministry's own page; a tablet is told the address.
    if (ref.watch(surfaceProvider) != Surface.device ||
        ref.watch(restartProvider) == null) {
      return line;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        line,
        TextButton(
          onPressed: () => showServerAddress(context),
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: Palette.link,
          ),
          child: Text(
            server == null ? l.serverAddress : server.authority,
            textDirection: server == null ? null : TextDirection.ltr,
          ),
        ),
      ],
    );
  }
}

/// Wide screens: a soft panel that shows what the app is, with three of
/// its own cards floating over it (decorative, hidden from screen readers).
class _Showcase extends StatelessWidget {
  const _Showcase();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(Space.xl),
      decoration: BoxDecoration(
        // A shade away from the page, so the white boxes stand out on it.
        color: Scheme.current.isDark ? Palette.sheet : Palette.innerHigh,
        borderRadius: BorderRadius.circular(Radii.sheet),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _BrandRow(),
          Expanded(
            child: Center(
              child: ExcludeSemantics(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: 440,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _SampleNow(),
                          const SizedBox(height: Space.sm),
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 48,
                            ),
                            child: _SampleRow(
                              icon: AppIcons.calendarCheck,
                              color: Palette.info,
                              label: l.loginSampleTime,
                            ),
                          ),
                          const SizedBox(height: Space.sm),
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 72),
                            child: _SampleRow(
                              icon: AppIcons.signature,
                              color: Palette.accent,
                              label: l.loginSampleSign,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Text(
            l.loginShowcaseTitle,
            style: text.displaySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: Space.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Text(
              l.loginShowcaseBody,
              style: text.bodyLarge?.copyWith(color: Palette.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _SampleNow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(Space.card),
      decoration: BoxDecoration(
        color: Palette.card,
        borderRadius: BorderRadius.circular(Radii.box),
        border: boxEdge(),
        boxShadow: Elevation.lifted,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Palette.accentSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(AppIcons.crown, color: Palette.accent, size: 22),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.loginSampleKicker.toUpperCase(),
                      style: text.labelSmall?.copyWith(color: Palette.accent),
                    ),
                    const SizedBox(height: Space.xs),
                    Text("S.E. l'Ambassadeur du Japon", style: text.titleLarge),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Palette.ink,
              borderRadius: BorderRadius.circular(Radii.button),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.signIn, size: 18, color: Palette.onInk),
                const SizedBox(width: Space.s),
                Text(
                  l.admit,
                  style: text.labelLarge?.copyWith(color: Palette.onInk),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SampleRow extends StatelessWidget {
  const _SampleRow({
    required this.icon,
    required this.color,
    required this.label,
  });
  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(Space.sm),
    decoration: BoxDecoration(
      color: Palette.card,
      borderRadius: BorderRadius.circular(Radii.inner + 2),
      border: boxEdge(),
      boxShadow: Elevation.card,
    ),
    child: Row(
      children: [
        IconBadge(icon, color: color, size: 40),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.titleMedium),
        ),
      ],
    ),
  );
}

/// The title and line above each login form.
class _FormHeading extends StatelessWidget {
  const _FormHeading({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: text.headlineMedium?.copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: Space.s),
        Text(subtitle, style: text.bodyLarge?.copyWith(color: Palette.muted)),
      ],
    );
  }
}

/// A label above its field (never a placeholder alone).
class _Labelled extends StatelessWidget {
  const _Labelled({required this.label, required this.child, this.end});
  final String label;
  final Widget child;

  /// A link on the label's line (« Mot de passe oublié ? »).
  final Widget? end;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: EdgeInsetsDirectional.only(
          start: Space.m,
          end: end == null ? Space.m : Space.xs,
          bottom: end == null ? Space.s : 0,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Palette.muted,
                ),
              ),
            ),
            if (end != null) Flexible(flex: 2, child: end!),
          ],
        ),
      ),
      FocusHalo(child: child),
    ],
  );
}

/// A soft red box that says what went wrong, read out to screen readers.
class _ErrorBox extends StatelessWidget {
  const _ErrorBox(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.sm,
        vertical: Space.sm,
      ),
      decoration: BoxDecoration(
        color: Palette.urgentSoft,
        borderRadius: BorderRadius.circular(Radii.field),
      ),
      child: Row(
        children: [
          Icon(AppIcons.warningCircle, size: 18, color: Palette.urgent),
          const SizedBox(width: Space.s),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Palette.urgent),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Calm confirmation, same shape as [_ErrorBox].
class _NoteBox extends StatelessWidget {
  const _NoteBox(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(Space.sm),
      decoration: BoxDecoration(
        color: Palette.okSoft,
        borderRadius: BorderRadius.circular(Radii.field),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.envelopeSimple, size: 18, color: Palette.ok),
          const SizedBox(width: Space.s),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Palette.text),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Français | العربية.
class LanguageSwitch extends ConsumerWidget {
  const LanguageSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Segmented<String>(
      value: ref.watch(localeProvider).languageCode,
      onChanged: (code) => ref.read(localeProvider.notifier).set(Locale(code)),
      segments: [
        Segment('fr', l.languageFrench, fontFamily: Fonts.sans),
        Segment('ar', l.languageArabic, fontFamily: Fonts.arabic),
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

    // On a phone's side: who on one half, the keys on the other.
    final low = isLowScreen(context);
    final key = low ? 56.0 : 72.0;
    final gap = low ? Space.l : 28.0;
    final who = <Widget>[
      GoldAvatar(
        initials: widget.profile.initials,
        size: 88,
        semanticLabel: widget.profile.displayName,
      ),
      const SizedBox(height: Space.m),
      Text(
        widget.profile.displayName,
        textAlign: TextAlign.center,
        style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: Space.xs),
      Text(
        _error?.call(l) ?? l.enterPin,
        textAlign: TextAlign.center,
        style: text.bodyMedium?.copyWith(
          color: _error != null ? Palette.urgent : Palette.muted,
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
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _pin.length ? Palette.ink : Colors.transparent,
                    border: Border.all(
                      color: i < _pin.length
                          ? Palette.ink
                          : Palette.placeholder,
                      width: 1.5,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ];
    // Digits keep their phone-keypad order in Arabic too.
    final pad = Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        width: 3 * key + 2 * gap,
        child: GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: low ? Space.s : Space.m,
          crossAxisSpacing: gap,
          children: [
            for (final d in ['1', '2', '3', '4', '5', '6', '7', '8', '9'])
              PadKey(d, size: key, onTap: () => _type(d)),
            const SizedBox.shrink(),
            PadKey('0', size: key, onTap: () => _type('0')),
            _EraseKey(label: l.deletePinDigit, onTap: _erase),
          ],
        ),
      ),
    );
    final foot = <Widget>[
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
          textAlign: TextAlign.center,
          style: text.labelLarge?.copyWith(color: Palette.link),
        ),
      ),
    ];

    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: low
          ? Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...who,
                      const SizedBox(height: Space.s),
                      ...foot,
                    ],
                  ),
                ),
                const SizedBox(width: Space.l),
                pad,
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...who,
                const SizedBox(height: Space.l + 4),
                pad,
                ...foot,
              ],
            ),
    );
  }
}

/// The erase key beside the digits.
class _EraseKey extends StatelessWidget {
  const _EraseKey({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: InkResponse(
      onTap: onTap,
      child: Icon(AppIcons.backspace, color: Palette.text, size: 26),
    ),
  );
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
  bool _hidden = true;
  bool _sending = false;

  /// Set once a reset link went out: the address it went to.
  String? _resetTo;

  Future<void> _forgot() async {
    final l0 = AppLocalizations.of(context);
    final email = _email.text.trim();
    if (email.isEmpty || emailError(l0, email) != null) {
      setState(() {
        _resetTo = null;
        _error = (l) => l.resetNeedsEmail;
      });
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .sendPasswordReset(email, languageCode: l0.localeName);
      if (mounted) setState(() => _resetTo = email);
    } on AuthFailure catch (e) {
      if (mounted) {
        setState(
          () => _error = switch (e.code) {
            'too-many' => (l) => l.tooManyTries,
            'ask-admin' => (l) => l.resetAskAdmin,
            _ => (l) => l.networkError,
          },
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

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
            'locked' => (l) => l.tooManyTries,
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
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _FormHeading(title: l.loginTitle, subtitle: l.signInSubtitle),
          const SizedBox(height: Space.xl2),
          _Labelled(
            label: l.emailLabel,
            child: TextField(
              controller: _email,
              decoration: const InputDecoration(
                hintText: 'vous@culture.gov.mr',
                prefixIcon: Icon(AppIcons.envelopeSimple, size: 20),
              ),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
              textDirection: TextDirection.ltr,
              autocorrect: false,
            ),
          ),
          const SizedBox(height: Space.card),
          _Labelled(
            label: l.passwordLabel,
            end: TextButton(
              onPressed: _sending ? null : _forgot,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                foregroundColor: Palette.link,
              ),
              child: Text(l.forgotPassword),
            ),
            child: TextField(
              controller: _password,
              obscureText: _hidden,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: '••••••••',
                prefixIcon: const Icon(AppIcons.lockSimple, size: 20),
                suffixIcon: IconButton(
                  tooltip: _hidden ? l.showPassword : l.hidePassword,
                  icon: Icon(
                    _hidden ? AppIcons.eye : AppIcons.eyeSlash,
                    size: 20,
                  ),
                  onPressed: () => setState(() => _hidden = !_hidden),
                ),
              ),
            ),
          ),
          if (_resetTo != null && _error == null) ...[
            const SizedBox(height: Space.xs),
            _NoteBox(l.resetSent(_resetTo!)),
          ],
          if (_error != null) ...[
            const SizedBox(height: Space.xs),
            _ErrorBox(_error!(l)),
          ],
          const SizedBox(height: Space.m),
          PillButton(
            label: l.signInButton,
            onPressed: _busy ? null : _submit,
            expand: true,
            height: 52,
            icon: _busy
                ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Palette.onInk,
                    ),
                  )
                : const Icon(AppIcons.arrowRight, size: 18),
          ),
        ],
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
      if (mounted) {
        setState(
          () => _error = switch (e.code) {
            'network' => (l) => l.networkError,
            'locked' => (l) => l.tooManyTries,
            _ => (l) => l.wrongCode,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _FormHeading(title: l.enrolTitle, subtitle: l.enrolSubtitle),
        const SizedBox(height: Space.xl2),
        _Labelled(
          label: l.enrolCodeLabel,
          child: TextField(
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: Fonts.sans,
              fontSize: 30,
              fontWeight: FontWeight.w600,
              letterSpacing: 8,
              color: Palette.text,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: Space.m),
          _ErrorBox(_error!(l)),
        ],
        const SizedBox(height: Space.l),
        PillButton(
          label: l.enrolButton,
          expand: true,
          height: 52,
          onPressed: _busy ? null : _submit,
        ),
      ],
    );
  }
}
