import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/painting.dart';
import 'package:smart_secretariat/app/theme_mode.dart';
import 'package:smart_secretariat/core/theme/daylight.dart';
import 'package:smart_secretariat/core/theme/tokens.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/data/repositories.dart';

void main() {
  group('Ivoire & encre', () {
    test('the page is plain: the scheme page colour at every hour', () {
      for (final h in [0, 7, 13, 19, 23]) {
        expect(daylightAt(DateTime(2026, 12, 21, h)).base, Palette.page);
      }
    });

    test('automatic night runs from 19:00 to 06:59', () {
      expect(isNightHour(DateTime(2026, 12, 21, 18, 59)), isFalse);
      expect(isNightHour(DateTime(2026, 12, 21, 19)), isTrue);
      expect(isNightHour(DateTime(2026, 12, 21, 3)), isTrue);
      expect(isNightHour(DateTime(2026, 12, 21, 7)), isFalse);
    });

    // WCAG AA: 4.5:1 for text, 3:1 for large text and icons.
    double contrast(Color a, Color b) {
      final la = a.computeLuminance(), lb = b.computeLuminance();
      final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
      return (hi + .05) / (lo + .05);
    }

    for (final s in [Scheme.ivoire, Scheme.nuit]) {
      test('${s.name}: text, muted and status colours are readable', () {
        for (final bg in [s.page, s.card, s.inner]) {
          // Night boxes are lifted off the black page: 11:1 there, which is
          // still far above the strictest rule (7:1).
          expect(contrast(s.text, bg), greaterThan(s.isDark ? 10.5 : 12));
          expect(contrast(s.muted, bg), greaterThanOrEqualTo(4.5));
          expect(contrast(s.placeholder, bg), greaterThanOrEqualTo(3.5));
          for (final c in [s.accent, s.urgent, s.ok, s.info]) {
            expect(contrast(c, bg), greaterThanOrEqualTo(4.5), reason: '$c');
          }
        }
        expect(contrast(s.onInk, s.ink), greaterThan(12));
        for (final (c, soft) in [
          (s.accent, s.accentSoft),
          (s.urgent, s.urgentSoft),
          (s.ok, s.okSoft),
          (s.info, s.infoSoft),
        ]) {
          expect(contrast(c, soft), greaterThanOrEqualTo(4.5), reason: '$c');
        }
      });
    }

    test('sun progress runs from 06:00 to 20:00 and is clamped', () {
      expect(sunProgress(DateTime(2026, 1, 1, 6)), 0);
      expect(sunProgress(DateTime(2026, 1, 1, 13)), closeTo(.5, .001));
      expect(sunProgress(DateTime(2026, 1, 1, 23)), 1);
    });
  });

  group('person initials', () {
    Person p(String name) => Person(
      id: 'x',
      fullName: name,
      titleFr: '',
      titleAr: '',
      categoryId: 'c',
      role: Role.director,
    );

    test('skip Ould / Mint particles', () {
      expect(p('Sidi Mohamed Ould Brahim').initials, 'SB');
      expect(p('Mariem Mint Ahmed').initials, 'MA');
      expect(p('Cheikh').initials, 'C');
    });
  });

  group('fake auth', () {
    test('signs in with the right PIN and out again', () async {
      final auth = FakeAuthRepository();
      final user = await auth.signInWithPin(DemoData.ministerProfile, '1234');
      expect(user.role, Role.minister);
      expect(auth.currentUser, isNotNull);
      await auth.signOut();
      expect(auth.currentUser, isNull);
    });

    test('locks for a minute after 5 wrong PINs', () async {
      var now = DateTime(2026, 12, 5, 9);
      final auth = FakeAuthRepository(clock: () => now);
      for (var i = 0; i < 4; i++) {
        await expectLater(
          auth.signInWithPin(DemoData.ministerProfile, '0000'),
          throwsA(
            isA<AuthFailure>().having((e) => e.code, 'code', 'wrong-pin'),
          ),
        );
      }
      await expectLater(
        auth.signInWithPin(DemoData.ministerProfile, '0000'),
        throwsA(isA<AuthFailure>().having((e) => e.code, 'code', 'locked')),
      );
      await expectLater(
        auth.signInWithPin(DemoData.ministerProfile, '1234'),
        throwsA(isA<AuthFailure>().having((e) => e.code, 'code', 'locked')),
      );
      now = now.add(const Duration(minutes: 2));
      expect(
        (await auth.signInWithPin(DemoData.ministerProfile, '1234')).role,
        Role.minister,
      );
    });

    test('dashboard e-mail sign-in', () async {
      final auth = FakeAuthRepository();
      expect(
        (await auth.signInWithEmail('Secretariat@demo.mr ', 'demo1234')).role,
        Role.secretariat,
      );
      await expectLater(
        auth.signInWithEmail('secretariat@demo.mr', 'nope'),
        throwsA(isA<AuthFailure>()),
      );
    });
  });

  test(
    'visitor categories are ordered by priority, diplomat and VIP first',
    () async {
      final repo = FakeVisitorCategoryRepository();
      final list = await repo.watchAll().first;
      expect(
        list.take(2).map((c) => c.alert),
        everyElement(AlertStyle.special),
      );
      expect(list.last.id, 'citizen');
    },
  );
}
