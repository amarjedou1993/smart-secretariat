@Tags(['server'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/data/server/server_auth.dart';

/// Every page of the app on a running server, for each kind of person: see
/// server_test.dart for how to run it. SHOTS=folder keeps pictures.
final _url = Platform.environment['SERVER_URL'];
final _shots = Platform.environment['SHOTS'];

const _pages = {
  'ministre': [
    '/',
    '/decide',
    '/folders',
    '/agenda',
    '/visitors',
    '/audiences',
    '/instructions',
    '/meetings',
    '/summons',
    '/calls',
    '/directory',
    '/notifications',
    '/brief',
    '/performance',
    '/protocol',
  ],
  'secretariat': [
    '/',
    '/folders',
    '/agenda',
    '/visitors',
    '/audiences',
    '/instructions',
    '/meetings',
    '/summons',
    '/calls',
    '/directory',
    '/notifications',
    '/admin/directory',
    '/admin/organs',
  ],
  'sg': ['/', '/folders', '/agenda', '/me', '/meetings'],
  'secretariat.sg': ['/', '/folders', '/agenda', '/visitors'],
  'directeur': ['/', '/notifications'],
  'cabinet': ['/', '/notifications'],
  // The front desk opens on the waiting room, as on the web.
  'accueil': ['/visitors', '/directory'],
  'admin': [
    '/',
    '/agenda',
    '/admin/accounts',
    '/admin/devices',
    '/admin/audit',
    '/admin/settings',
    '/admin/visitor-categories',
    '/admin/directory',
  ],
  'ecran': ['/wall'],
};

Future<void> _fonts() async {
  for (final (family, files) in [
    ('Inter', ['Inter-400', 'Inter-600', 'Inter-700']),
    ('NotoKufiArabic', ['NotoKufiArabic-400', 'NotoKufiArabic-600']),
    ('EBGaramond', ['EBGaramond-500']),
    ('Phosphor', ['phosphor/Phosphor-Regular']),
    ('CupertinoIcons', ['cupertino/CupertinoIcons']),
    ('PhosphorFill', ['phosphor/Phosphor-Fill']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await loader.load();
  }
}

void main() {
  setUp(() {
    HttpOverrides.global = null;
    // A live message may ring: no sound here.
    TestDefaultBinaryMessengerBinding
        .instance
        .defaultBinaryMessenger
        .allMessagesHandler = (channel, handler, message) =>
        channel.startsWith('xyz.luan/audioplayers')
        ? Future.value(const StandardMethodCodec().encodeSuccessEnvelope(null))
        : handler?.call(message);
  });
  setUpAll(_fonts);

  final frame = GlobalKey();

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> picture(WidgetTester tester, String name) async {
    if (_shots == null) return;
    await tester.runAsync(() async {
      final box =
          frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('$_shots/${name.replaceAll('/', '_')}.png')
          .writeAsBytes(png!.buffer.asUint8List());
    });
  }

  ProviderContainer app() => ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(Surface.device),
      backendProvider.overrideWithValue(Backend.server),
      serverAddressProvider.overrideWithValue(Uri.parse(_url!)),
      vaultProvider.overrideWithValue(MemoryVault()),
      restartProvider.overrideWithValue(() async {}),
    ],
  );

  Future<void> open(WidgetTester tester, ProviderContainer c, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: frame,
        child: UncontrolledProviderScope(
          container: c,
          child: const SmartSecretariatApp(),
        ),
      ),
    );
  }

  Future<void> close(WidgetTester tester, ProviderContainer c) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async => c.dispose());
    await tester.pump(const Duration(seconds: 30));
  }

  group('pages', skip: _url == null ? 'SERVER_URL is not set' : null, () {
    for (final size in const [Size(390, 844), Size(1280, 800)]) {
      final wide = size.width > 600 ? 'tablet' : 'phone';
      testWidgets('first start on a $wide', (tester) async {
        final c = app();
        await open(tester, c, size);
        await settle(tester);
        await picture(tester, '$wide-start');
        expect(find.text('Se connecter avec un e-mail'), findsOneWidget);
        await tester.tap(find.text('Se connecter avec un e-mail'));
        await settle(tester);
        await picture(tester, '$wide-email');
        await tester.tap(find.text(Uri.parse(_url!).authority));
        await settle(tester);
        expect(find.text('Adresse du serveur'), findsWidgets);
        await picture(tester, '$wide-address');
        await close(tester, c);
      });
      for (final MapEntry(key: who, value: pages) in _pages.entries) {
        testWidgets('$who on a $wide', (tester) async {
          final c = app();
          await tester.runAsync(
            () => c
                .read(authRepositoryProvider)
                .signInWithEmail('$who@demo.mr', 'demo1234'),
          );
          await open(tester, c, size);
          await settle(tester);
          for (final page in pages) {
            c.read(routerProvider).go(page);
            await settle(tester);
            expect(tester.takeException(), isNull, reason: page);
            expect(
              c.read(routerProvider).state.uri.path,
              page,
              reason: '$who is sent away from $page',
            );
            await picture(tester, '$wide-$who$page');
          }
          await close(tester, c);
        });
      }
    }
  });
}
