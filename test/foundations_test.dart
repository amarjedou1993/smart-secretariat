import 'package:flutter_test/flutter_test.dart';
import 'package:smart_secretariat/core/theme/daylight.dart';
import 'package:smart_secretariat/core/theme/tokens.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/data/repositories.dart';

void main() {
  group('daylight', () {
    test('matches the key moments exactly', () {
      expect(
        daylightAt(DateTime(2026, 12, 5, 10, 45)).base,
        kDaylightKeys[3].base,
      );
      expect(daylightAt(DateTime(2026, 12, 5, 19, 30)).base, Palette.midnight);
    });

    test('changes gradually between key moments', () {
      final a = daylightAt(DateTime(2026, 12, 5, 11, 0));
      final b = daylightAt(DateTime(2026, 12, 5, 11, 1));
      expect((a.glow.a - b.glow.a).abs(), lessThan(0.01));
    });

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
