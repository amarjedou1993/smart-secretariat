import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/frame_meter.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/relocalize.dart';
import '../features/calls/call_ui.dart' show CallHost;
import '../features/reception/alerts.dart';
import '../l10n/app_localizations.dart';
import 'providers.dart';
import 'router.dart';

class SmartSecretariatApp extends ConsumerWidget {
  const SmartSecretariatApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    return MaterialApp.router(
      scrollBehavior: const AppScrollBehavior(),
      title: 'Smart Secretariat',
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: buildTheme(locale),
      themeMode: ThemeMode.dark,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => FrameMeter(
        child: RelocalizeFormErrors(
          child: CallHost(child: LiveAlerts(child: child!)),
        ),
      ),
    );
  }
}
