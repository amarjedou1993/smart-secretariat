import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/widgets/modal.dart' show TapOriginRecorder;

import 'package:material_ui/material_ui.dart';

import '../core/frame_meter.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/scheme.dart';
import '../core/widgets/relocalize.dart';
import '../features/calls/call_ui.dart' show CallHost;
import '../features/reception/alerts.dart';
import '../l10n/app_localizations.dart';
import 'providers.dart';
import 'router.dart';
import 'theme_mode.dart';

/// For messages that belong to no screen, such as a refused action.
final appMessengerKey = GlobalKey<ScaffoldMessengerState>();

class SmartSecretariatApp extends ConsumerStatefulWidget {
  const SmartSecretariatApp({super.key});

  @override
  ConsumerState<SmartSecretariatApp> createState() => _AppState();
}

class _AppState extends ConsumerState<SmartSecretariatApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => ref
      .read(platformBrightnessProvider.notifier)
      .set(WidgetsBinding.instance.platformDispatcher.platformBrightness);

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final scheme = ref.watch(schemeProvider);
    if (scheme != Scheme.current) {
      Scheme.current = scheme;
      // Colours are plain getters: repaint every screen, keeping state.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) rebuildAll(context as Element);
      });
    }
    return MaterialApp.router(
      scrollBehavior: const AppScrollBehavior(),
      scaffoldMessengerKey: appMessengerKey,
      title: 'Smart Secretariat',
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: buildTheme(locale, scheme),
      themeMode: scheme.isDark ? ThemeMode.dark : ThemeMode.light,
      darkTheme: buildTheme(locale, scheme),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => FrameMeter(
        child: TapOriginRecorder(
          child: RelocalizeFormErrors(
            child: CallHost(child: LiveAlerts(child: child!)),
          ),
        ),
      ),
    );
  }
}
