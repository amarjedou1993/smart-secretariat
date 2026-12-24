@Tags(['server'])
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:smart_secretariat/app/cleared.dart';
import 'package:smart_secretariat/app/folders.dart';
import 'package:smart_secretariat/app/meetings.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/reception.dart';
import 'package:smart_secretariat/app/server_address.dart';
import 'package:smart_secretariat/app/staff.dart';
import 'package:smart_secretariat/app/structure.dart';
import 'package:smart_secretariat/app/summons.dart';
import 'package:smart_secretariat/core/photo.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/data/repositories.dart';
import 'package:smart_secretariat/data/server/server_auth.dart';

/// The app's services against a running server with the demo data:
///   cd server && ./mvnw spring-boot:run -Dspring-boot.run.profiles=demo
///   SERVER_URL=http://localhost:8080 flutter test test/server
final _url = Platform.environment['SERVER_URL'];

/// One tablet or computer of the ministry, with the whole app but no screen.
class Post {
  Post([Vault? vault, Uri? address]) : vault = vault ?? MemoryVault() {
    app = ProviderContainer(
      overrides: [
        backendProvider.overrideWithValue(Backend.server),
        serverAddressProvider.overrideWithValue(address ?? Uri.parse(_url!)),
        vaultProvider.overrideWithValue(this.vault),
      ],
    );
    app.listen(currentUserProvider, (_, _) {});
    app.listen(todayProvider, (_, _) {});
  }

  final Vault vault;
  late final ProviderContainer app;

  static Future<Post> as(String email) async {
    final post = Post();
    addTearDown(post.app.dispose);
    await post.app
        .read(authRepositoryProvider)
        .signInWithEmail('$email@demo.mr', 'demo1234');
    await post.sees(currentUserProvider, (u) => u != null);
    return post;
  }

  T read<T>(ProviderListenable<T> p) => app.read(p);

  /// Waits until this post shows it, as a person looking at the screen does.
  Future<T> sees<T>(
    ProviderListenable<AsyncValue<T>> provider,
    bool Function(T) test, {
    Duration within = const Duration(seconds: 6),
  }) async {
    final done = Completer<T>();
    Object? last;
    final sub = app.listen(provider, (_, v) {
      last = v;
      if (v case AsyncData(:final value)
          when !done.isCompleted && test(value)) {
        done.complete(value);
      }
    }, fireImmediately: true);
    try {
      return await done.future.timeout(
        within,
        onTimeout: () => fail('never seen; last: $last'),
      );
    } finally {
      sub.close();
    }
  }
}

Matcher refused(String code) =>
    throwsA(isA<ServerFailure>().having((e) => e.code, 'code', code));
Matcher authRefused(String code) =>
    throwsA(isA<AuthFailure>().having((e) => e.code, 'code', code));

String unique(String s) => '$s ${DateTime.now().microsecondsSinceEpoch}';

void main() {
  // flutter_test forbids the network by default.
  setUpAll(() => HttpOverrides.global = null);

  late Post minister, desk, sg, sgDesk, director, admin;

  Future<void> everyone() async {
    [minister, desk, sg, sgDesk, director, admin] = await Future.wait([
      for (final who in [
        'ministre',
        'secretariat',
        'sg',
        'secretariat.sg',
        'directeur',
        'admin',
      ])
        Post.as(who),
    ]);
  }

  Appointment appointment(String name, DateTime start) => Appointment(
    id: '',
    hostId: 'minister',
    visitorName: name,
    categoryId: 'citizen',
    start: start,
  );
  final day = DateTime.now().add(const Duration(days: 40));
  final ten = DateTime(day.year, day.month, day.day, 10);

  group('server', skip: _url == null ? 'SERVER_URL is not set' : null, () {
    test('finds the server, and only a Smart Secretariat one', () async {
      final uri = Uri.parse(_url!);
      expect(await ServerAddress.find('${uri.host}:${uri.port}'), uri);
      expect(ServerAddress.find('localhost:1'), refused('not-found'));
    });

    test(
      'a refused password, then a session that survives a restart',
      () async {
        final post = Post();
        final auth = post.read(authRepositoryProvider);
        await expectLater(
          auth.signInWithEmail('ministre@demo.mr', 'nope'),
          authRefused('wrong-credentials'),
        );
        await auth.signInWithEmail('ministre@demo.mr', 'demo1234');
        post.app.dispose();

        final again = Post(post.vault);
        final user = await again.sees(currentUserProvider, (u) => u != null);
        expect(user!.role, Role.minister);
        await again.read(authRepositoryProvider).signOut();
        again.app.dispose();

        final after = Post(post.vault);
        addTearDown(after.app.dispose);
        expect(
          await after.read(authRepositoryProvider).watchUser().first,
          isNull,
        );
      },
    );

    test('a tablet: code once, PIN, and out when removed', () async {
      admin = await Post.as('admin');
      final accounts = admin.read(accountRepositoryProvider);
      final people = await admin.sees(staffPeopleProvider, (l) => l.isNotEmpty);
      final person = people.firstWhere((p) => p.id == 'p-heritage');
      await expectLater(
        accounts.createDeviceAccount(
          person: person,
          role: Role.director,
          pin: '1234',
        ),
        authRefused('weak-pin'),
      );
      final account = await accounts.createDeviceAccount(
        person: person,
        role: Role.director,
        pin: '7391',
      );
      // Shown on the accounts page until it is used.
      Future<String?> shown() async => (await accounts.watchAll().first)
          .firstWhere((a) => a.uid == account.uid)
          .enrolmentCode;
      expect(await shown(), account.enrolmentCode);

      final tablet = Post();
      addTearDown(tablet.app.dispose);
      final auth = tablet.read(authRepositoryProvider);
      expect(auth.enrolDevice('AAAAAA'), authRefused('wrong-code'));
      final profile = await auth.enrolDevice(account.enrolmentCode!);
      expect(profile.displayName, person.fullName);
      expect(await shown(), isNull);
      expect(
        auth.enrolDevice(account.enrolmentCode!),
        authRefused('wrong-code'),
      );
      await expectLater(
        auth.signInWithPin(profile, '0001'),
        authRefused('wrong-pin'),
      );
      await auth.signInWithPin(profile, '7391');
      await tablet.sees(currentUserProvider, (u) => u?.role == Role.director);

      await tablet
          .read(deviceRepositoryProvider)
          .report(
            DeviceStatus(
              uid: '',
              name: '',
              role: Role.director,
              lastSeen: DateTime.now(),
              version: 'test',
              locale: 'ar',
            ),
          );
      final devices = await admin
          .read(deviceRepositoryProvider)
          .watchAll()
          .first;
      expect(devices.any((d) => d.version == 'test' && d.locale == 'ar'), true);

      // A role taken away signs the tablet out at once.
      await accounts.setRole(account.uid, Role.adviser);
      await tablet.sees(currentUserProvider, (u) => u == null);
      await auth.signInWithPin(profile, '7391');
      await tablet.sees(currentUserProvider, (u) => u?.role == Role.adviser);

      final keys = accounts as AccountKeys;
      final code = (await keys.newEnrolmentCode(account.uid)).enrolmentCode;
      expect(await shown(), code);
      await keys.resetSecret(account.uid, '8264');
      await tablet.sees(currentUserProvider, (u) => u == null);
      await auth.signInWithPin(profile, '8264');

      await admin.read(accountRepositoryProvider).revoke(account.uid);
      await tablet.sees(currentUserProvider, (u) => u == null);
      expect(auth.signInWithPin(profile, '8264'), authRefused('wrong-code'));
      await tablet.sees(deviceProfileProvider, (p) => p == null);
    });

    test('the agenda: live, moved, undone, never overwritten', () async {
      await everyone();
      final service = desk.read(receptionProvider);
      final week = mondayOf(ten);
      final name = unique('Mme Diallo');
      final a = await service.saveAppointment(appointment(name, ten));
      Appointment? of(List<Appointment> l) =>
          l.where((x) => x.visitorName == name).firstOrNull;

      // The Minister's tablet shows it, and his bell says so.
      final seen = await minister.sees(
        weekAgendaProvider(week),
        (l) => of(l) != null,
      );
      expect(of(seen)!.start, ten);
      await minister.sees(
        noticesProvider,
        (l) =>
            l.any((n) => n.kind == NoticeKind.added && n.visitorName == name),
      );

      final his = minister.read(receptionProvider);
      await his.reschedule(of(seen)!, ten.add(const Duration(hours: 1)));
      final moved = of(
        await desk.sees(
          weekAgendaProvider(week),
          (l) => of(l)?.start.hour == 11,
        ),
      )!;
      expect(moved.rescheduledFrom, ten);

      // An editor opened before that move cannot undo it.
      await expectLater(
        service.saveAppointment(a.copyWith(subject: 'Festival')),
        refused('stale'),
      );
      await service.saveAppointment(moved.copyWith(subject: 'Festival'));

      await his.cancel(moved);
      await desk.sees(
        weekAgendaProvider(week),
        (l) => of(l)?.status == AppointmentStatus.cancelled,
      );
      await his.restore(moved);
      await desk
          .read(agendaRepositoryProvider)
          .setStatus(a.id, AppointmentStatus.done);
      final done = await minister.sees(
        weekAgendaProvider(week),
        (l) => of(l)?.status == AppointmentStatus.done,
      );
      expect(of(done)!.subject, 'Festival');
    });

    test('a series is made, edited and cancelled as one', () async {
      desk = await Post.as('secretariat');
      final service = desk.read(receptionProvider);
      final name = unique('Point presse');
      final first = await service.saveSeries(appointment(name, ten), [
        for (var i = 0; i < 4; i++) ten.add(Duration(days: 7 * i)),
      ]);
      var series = await service.seriesOf(first);
      expect(series, hasLength(4));
      await service.updateSeries(series[1].copyWith(subject: 'Bilan'), series);
      series = await service.seriesOf(first);
      expect(series.map((s) => s.subject), [null, 'Bilan', 'Bilan', 'Bilan']);
      expect(await service.cancelSeries(series[2], series), hasLength(2));
      series = await service.seriesOf(first);
      expect(series.map((s) => s.isActive), [true, true, false, false]);
    });

    test('the waiting room: number, photo, order, received', () async {
      await everyone();
      final reception = await Post.as('accueil');
      final service = desk.read(receptionProvider);
      await desk.sees(visitorCategoriesProvider, (l) => l.isNotEmpty);
      final photo = portraitDataUri(
        Uint8List.fromList(img.encodePng(img.Image(width: 400, height: 300))),
      );
      final one = await service.registerVisit(
        visitorName: unique('Premier'),
        categoryId: 'citizen',
        photo: photo,
        delegation: const [DelegationMember(name: 'Sidi', title: 'Adjoint')],
      );
      await expectLater(
        service.registerVisit(visitorName: 'X', categoryId: 'other'),
        refused('detail-needed'),
      );
      final two = await reception
          .read(receptionProvider)
          .registerVisit(
            visitorName: unique('Second'),
            categoryId: 'other',
            categoryDetail: 'Entrepreneur',
          );
      expect(two.ticket, one.ticket! + 1);
      expect(two.categoryDetail, 'Entrepreneur');

      List<String> waiting(List<Visit> l) => [
        for (final v in l)
          if (v.status == VisitStatus.waiting &&
              (v.id == one.id || v.id == two.id))
            v.id,
      ];
      final day = await minister.sees(
        todayVisitsProvider,
        (l) => waiting(l).length == 2,
      );
      final shown = day.firstWhere((v) => v.id == one.id);
      expect(shown.delegation.single.name, 'Sidi');
      final bytes = await minister.read(serverApiProvider).file(shown.photo!);
      expect(img.decodeJpg(bytes)!.width, 320);

      // The Minister takes the last one first.
      final queue = [
        for (final v in day)
          if (v.status == VisitStatus.waiting) v,
      ];
      final last = queue.length - 1;
      final his = minister.read(receptionProvider);
      await his.move(queue, last, 0);
      await desk.sees(
        todayVisitsProvider,
        (l) =>
            l.where((v) => v.status == VisitStatus.waiting).firstOrNull?.id ==
            queue[last].id,
      );

      await his.admit(shown);
      await desk.sees(
        todayVisitsProvider,
        (l) =>
            l.firstWhere((v) => v.id == one.id).status == VisitStatus.withHost,
      );
      await his.finish(shown);
      await service.leave(two);

      // The lobby's TV: numbers, no names.
      final wall = await Post.as('ecran');
      final third = await service.registerVisit(
        visitorName: unique('Troisième'),
        categoryId: 'citizen',
      );
      final board = await wall.sees(
        officeVisitsProvider('minister'),
        (l) => l.any((v) => v.id == third.id),
      );
      final v = board.firstWhere((v) => v.id == third.id);
      expect(v.visitorName, isEmpty);
      expect(ticketOf(v, board), third.ticket);
      await wall.sees(staffPeopleProvider, (l) => l.length == 2);
      await service.leave(third);
    });

    test('an appointment ends with its visit', () async {
      desk = await Post.as('secretariat');
      final service = desk.read(receptionProvider);
      final now = DateTime.now();
      final a = await service.saveAppointment(
        appointment(unique('Rendez-vous'), now),
      );
      final v = await service.registerVisit(
        visitorName: a.visitorName,
        categoryId: a.categoryId,
        appointmentId: a.id,
      );
      await service.admit(v);
      await service.finish(v);
      await desk.sees(
        todayAgendaProvider,
        (l) => l.any((x) => x.id == a.id && x.status == AppointmentStatus.done),
      );
    });

    test('summons, presence and the word to the secretariat', () async {
      await everyone();
      final service = minister.read(summonServiceProvider);
      final people = await minister.sees(
        staffPeopleProvider,
        (l) => l.isNotEmpty,
      );
      final s = await service.send(
        people.firstWhere((p) => p.id == 'p-heritage'),
        urgency: SummonUrgency.urgent,
        note: 'Budget',
      );
      final got = await director.sees(
        todaySummonsProvider,
        (l) => l.any((x) => x.id == s.id),
      );
      await director
          .read(summonServiceProvider)
          .reply(
            got.firstWhere((x) => x.id == s.id),
            SummonStatus.delayed,
            etaMinutes: 10,
          );
      final late = await desk.sees(
        officeSummonsProvider,
        (l) => l.any((x) => x.id == s.id && x.status == SummonStatus.delayed),
      );
      expect(late.firstWhere((x) => x.id == s.id).etaMinutes, 10);
      await service.arrived(s);

      // « Faire venir » his own secretary rings at the desk.
      await minister.read(serverApiProvider).post('/api/summons/call', {});
      String me(Post p) => p.read(authRepositoryProvider).currentUser!.personId;
      final called = (await desk.sees(
        todaySummonsProvider,
        (l) => l.any((x) => x.isOpen && x.toPersonId == me(desk)),
      )).firstWhere((x) => x.isOpen && x.toPersonId == me(desk));
      // And nowhere else, not even for an account without a person.
      for (final who in ['admin', 'secretariat.sg', 'sg']) {
        final other = await Post.as(who);
        final seen = await other.sees(todaySummonsProvider, (_) => true);
        expect(
          seen.any((x) => x.id == called.id && x.toPersonId == me(other)),
          false,
          reason: who,
        );
      }

      await minister.read(staffServiceProvider).setMinisterAvailable(false);
      await desk.sees(presenceProvider, (m) => m['minister'] == Presence.away);
      await minister.read(staffServiceProvider).setMinisterAvailable(true);
      await director.read(staffServiceProvider).setPresence(Presence.meeting);
      await desk.sees(
        presenceProvider,
        (m) =>
            m['p-heritage'] == Presence.meeting &&
            m['minister'] == Presence.office,
      );

      final title = unique('Rappeler le musée');
      await minister
          .read(receptionProvider)
          .delegate(title: title, link: '/folders', note: 'Avant midi');
      final bell = await desk.sees(
        noticesProvider,
        (l) => l.any((n) => n.visitorName == title),
      );
      final n = bell.firstWhere((n) => n.visitorName == title);
      expect((n.kind, n.note), (NoticeKind.delegated, 'Avant midi'));
      await desk.read(receptionProvider).markNoticeRead(n);
      await desk.sees(
        noticesProvider,
        (l) => l.firstWhere((x) => x.id == n.id).read,
      );
    });

    test('audience and meeting requests', () async {
      await everyone();
      final people = await director.sees(
        staffPeopleProvider,
        (l) => l.isNotEmpty,
      );
      final me = people.firstWhere((p) => p.id == 'p-heritage');
      final hers = director.read(staffServiceProvider);
      final his = minister.read(staffServiceProvider);
      final asked = await hers.requestAudience(
        me: me,
        subject: unique('Restauration'),
        urgent: true,
        minutes: 30,
        preferred: [ten],
      );
      AudienceRequest? of(List<AudienceRequest> l) =>
          l.where((r) => r.id == asked.id).firstOrNull;
      final got = of(
        await minister.sees(audiencesProvider, (l) => of(l) != null),
      )!;
      expect((got.urgent, got.preferred.single), (true, ten));

      await his.propose(got, ten.add(const Duration(hours: 2)));
      final proposed = of(
        await director.sees(
          myAudiencesProvider,
          (l) => of(l)?.status == AudienceStatus.proposed,
        ),
      )!;
      await hers.askAnotherTime(
        proposed,
        ten.add(const Duration(hours: 3)),
        'Pris',
      );
      final again = of(
        await minister.sees(
          audiencesProvider,
          (l) => of(l)?.requesterNote == 'Pris',
        ),
      )!;
      await his.propose(again, ten.add(const Duration(hours: 4)));
      await hers.confirmProposal(
        of(
          await director.sees(
            myAudiencesProvider,
            (l) => of(l)?.status == AudienceStatus.proposed,
          ),
        )!,
      );
      await minister.sees(
        weekAgendaProvider(mondayOf(ten)),
        (l) => l.any((a) => a.audienceId == asked.id && a.start.hour == 14),
      );

      final meeting = await director
          .read(meetingServiceProvider)
          .request(
            me: me,
            subject: unique('Comité'),
            urgent: false,
            minutes: 60,
            preferred: [ten],
            organIds: const [],
            attendeeIds: const ['p-arts'],
          );
      final wanted = await minister.sees(
        audiencesProvider,
        (l) => l.any((r) => r.id == meeting.id),
      );
      final m = await minister
          .read(meetingServiceProvider)
          .acceptRequest(
            wanted.firstWhere((r) => r.id == meeting.id),
            ten,
            note: 'Venez à deux',
            people: people,
            organs: const {},
          );
      expect(m.inviteeIds.toSet(), {'p-heritage', 'p-arts'});
      final answered = await director.sees(
        myAudiencesProvider,
        (l) => l.any((r) => r.id == meeting.id && r.meetingId == m.id),
      );
      expect(
        answered.firstWhere((r) => r.id == meeting.id).note,
        'Venez à deux',
      );
    });

    test('an instruction spoken in several parts', () async {
      await everyone();
      final people = await minister.sees(
        staffPeopleProvider,
        (l) => l.isNotEmpty,
      );
      Uint8List sound(int n) =>
          Uint8List.fromList([0, 0, 0, 24, ...'ftypM4A '.codeUnits, n, n]);
      final sent = await minister
          .read(staffServiceProvider)
          .sendInstruction(
            to: [people.firstWhere((p) => p.id == 'p-heritage')],
            title: '',
            priority: InstructionPriority.normal,
            voices: [
              for (final n in [3, 5])
                (bytes: sound(n), mime: 'audio/mp4', seconds: n),
            ],
          );
      final got = (await director.sees(
        myInstructionsProvider,
        (l) => l.any((i) => i.id == sent.single.id),
      )).firstWhere((i) => i.id == sent.single.id);
      expect(got.title, isEmpty);
      expect(got.recordings.map((r) => r.seconds), [3, 5]);
      final files = director.read(fileRepositoryProvider);
      expect(await files.read(got.recordings.last.file), sound(5));
    });

    test('instructions and meetings', () async {
      await everyone();
      final people = await minister.sees(
        staffPeopleProvider,
        (l) => l.isNotEmpty,
      );
      final heads = [
        for (final p in people)
          if (p.id == 'p-heritage' || p.id == 'p-arts') p,
      ];
      final his = minister.read(staffServiceProvider);
      final hers = director.read(staffServiceProvider);
      final sent = await his.sendInstruction(
        to: heads,
        title: unique('Inventaire'),
        priority: InstructionPriority.high,
        dueAt: ten,
      );
      expect(sent, hasLength(2));
      expect(sent.first.groupId, sent.last.groupId);
      final id = sent.firstWhere((i) => i.toPersonId == 'p-heritage').id;
      Future<Instruction> now(Post p, InstructionStatus s) async =>
          (await p.sees(
            identical(p, director)
                ? myInstructionsProvider
                : instructionsProvider,
            (l) => l.any((i) => i.id == id && i.status == s),
          )).firstWhere((i) => i.id == id);

      var i = await now(director, InstructionStatus.sent);
      expect(i.dueAt, ten);
      await hers.report(i, InstructionStatus.blocked, note: 'Clé perdue');
      i = await now(minister, InstructionStatus.blocked);
      expect(i.progressNote, 'Clé perdue');
      await hers.report(i, InstructionStatus.done);
      await his.sendBack(
        await now(minister, InstructionStatus.done),
        'Et 2025 ?',
      );
      i = await now(director, InstructionStatus.inProgress);
      expect(i.reviewNote, 'Et 2025 ?');
      await hers.report(i, InstructionStatus.done);
      await his.validate(await now(minister, InstructionStatus.done));
      await now(director, InstructionStatus.validated);

      final meetings = desk.read(meetingServiceProvider);
      final m = await meetings.save(
        title: unique('Réunion'),
        start: ten,
        minutes: 45,
        invitees: heads,
        guests: const [MeetingGuest(name: 'Mme Fall', phone: '22 22')],
      );
      final invited = await director.sees(
        myMeetingsProvider,
        (l) => l.any((x) => x.id == m.id),
      );
      await director
          .read(meetingServiceProvider)
          .respond(
            invited.firstWhere((x) => x.id == m.id),
            MeetingResponse.represented,
            delegate: 'Son adjoint',
          );
      Meeting of(List<Meeting> l) => l.firstWhere((x) => x.id == m.id);
      final answered = of(
        await desk.sees(
          meetingsProvider,
          (l) => of(l).count(MeetingResponse.represented) == 1,
        ),
      );
      // Someone answered since the editor was opened: nothing is lost.
      await expectLater(
        meetings.save(
          existing: m,
          title: 'Autre',
          start: ten,
          minutes: 45,
          invitees: heads,
        ),
        refused('stale'),
      );
      await meetings.save(
        existing: answered,
        title: answered.title,
        start: ten,
        minutes: 60,
        invitees: heads,
      );
      await meetings.addDecision(
        answered,
        text: 'Publier la liste',
        person: heads.firstWhere((p) => p.id == 'p-heritage'),
        asInstruction: true,
      );
      await director.sees(
        myInstructionsProvider,
        (l) => l.any(
          (i) => i.title == 'Publier la liste' && i.details == answered.title,
        ),
      );
      await meetings.addDecision(answered, text: 'À retirer');
      final decided = of(
        await desk.sees(meetingsProvider, (l) => of(l).decisions.length == 2),
      );
      expect(decided.minutes, 60);
      expect(decided.guests.single.name, 'Mme Fall');
      await meetings.removeDecision(decided, decided.decisions.last);
      final kept = of(
        await desk.sees(meetingsProvider, (l) => of(l).decisions.length == 1),
      );
      await meetings.close(kept);
      expect(meetings.cancel(kept), refused('wrong-state'));
    });

    test('a parapheur, with every way back', () async {
      await everyone();
      final page = pageDataUri(
        Uint8List.fromList(img.encodePng(img.Image(width: 300, height: 400))),
      );
      final from = (await sgDesk.sees(
        folderDirectoratesProvider,
        (l) => l.isNotEmpty,
      )).firstWhere((d) => d.id == 'heritage');
      final f = await sgDesk
          .read(folderServiceProvider)
          .log(
            subject: unique('Convention'),
            from: from,
            priority: FolderPriority.urgent,
            photo: page,
          );
      Future<SignFolder> now(Post p, bool Function(SignFolder) test) async =>
          (await p.sees(
            foldersProvider,
            (l) => l.any((x) => x.id == f.id && test(x)),
          )).firstWhere((x) => x.id == f.id);

      await sgDesk
          .read(folderServiceProvider)
          .log(
            existing: f,
            subject: f.subject,
            from: from,
            priority: FolderPriority.veryUrgent,
            photo: f.photo,
            note: 'Deux exemplaires',
          );
      final sgs = sg.read(folderServiceProvider);
      final undo = sg.read(folderRepositoryProvider);
      final his = minister.read(folderServiceProvider);
      final desks = desk.read(folderServiceProvider);

      final arrived = await now(sg, (x) => x.note == 'Deux exemplaires');
      expect(arrived.photo, startsWith('/api/files/'));
      await sg.read(serverApiProvider).file(arrived.photo!);
      await sgs.visa(arrived);
      await now(minister, (x) => x.visaed);
      await undo.save(arrived);
      await now(sg, (x) => x.hostId == 'sg' && !x.visaed);
      await sgs.visa(await now(sg, (x) => !x.visaed));

      final onDesk = await now(minister, (x) => x.isWaiting);
      await his.want(onDesk);
      await desks.brought(await now(desk, (x) => x.isWanted));
      final brought = await now(minister, (x) => x.broughtAt != null);
      await his.sign(brought);
      await his.reopen(brought);
      await his.giveBack(await now(minister, (x) => x.isWaiting), 'Article 3');
      final back = await now(desk, (x) => x.status == FolderStatus.returned);
      expect(back.remark, 'Article 3');
      await desks.handBack(back);
      await now(desk, (x) => x.status == FolderStatus.handedBack);
      await desk.read(folderRepositoryProvider).save(back);
      await now(desk, (x) => x.status == FolderStatus.returned);
      await desks.handBack(await now(desk, (x) => x.toHandBack));
      await director.sees(
        myFoldersProvider,
        (l) =>
            l.any((x) => x.id == f.id && x.status == FolderStatus.handedBack),
      );
    });

    test('the network goes away and comes back', () async {
      // The way to the server, which can be cut.
      final server = Uri.parse(_url!);
      final open = <Socket>{};
      var cut = false;
      Future<ServerSocket> way(int port) async {
        final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
        s.listen((near) async {
          final far = await Socket.connect(server.host, server.port);
          if (cut) {
            // Accepted just before the cut.
            near.destroy();
            return far.destroy();
          }
          open.addAll([near, far]);
          near.listen(far.add, onDone: far.destroy, onError: (_) {});
          far.listen(near.add, onDone: near.destroy, onError: (_) {});
          near.done.ignore();
          far.done.ignore();
        });
        return s;
      }

      var gate = await way(0);
      final port = gate.port;
      final post = Post(null, Uri.parse('http://localhost:$port'));
      addTearDown(post.app.dispose);
      await post
          .read(authRepositoryProvider)
          .signInWithEmail('ministre@demo.mr', 'demo1234');
      await post.sees(currentUserProvider, (u) => u != null);
      final week = weekAgendaProvider(mondayOf(ten));
      final kept = post.app.listen(week, (_, _) {});
      addTearDown(kept.close);
      final before = await post.sees(week, (_) => true);

      cut = true;
      await gate.close();
      for (final s in open) {
        s.destroy();
      }
      desk = await Post.as('secretariat');
      final name = unique('Pendant la coupure');
      final lost = unique('Perdu');
      await desk
          .read(receptionProvider)
          .saveAppointment(appointment(name, ten));
      await expectLater(
        post.read(receptionProvider).saveAppointment(appointment(lost, ten)),
        refused('network'),
      );
      // Still shown, still signed in.
      expect(post.read(week).value, hasLength(before.length));
      expect(post.read(authRepositoryProvider).currentUser, isNotNull);

      cut = false;
      gate = await way(port);
      addTearDown(gate.close);
      final after = await post.sees(
        week,
        (l) => l.any((a) => a.visitorName == name),
        within: const Duration(seconds: 20),
      );
      expect(after.any((a) => a.visitorName == lost), false);
    });

    test('a voice call finds its two sides', () async {
      await everyone();
      final his = minister.read(callRepositoryProvider);
      final hers = director.read(callRepositoryProvider);
      final from = DateTime.now().subtract(const Duration(days: 1));
      final call = await his.start(
        VoiceCall(
          id: '',
          fromUid: '',
          fromLine: '',
          fromName: '',
          toLine: 'p-heritage',
          toName: '',
          createdAt: DateTime.now(),
          offer: const {'type': 'offer', 'sdp': 'v=0'},
        ),
      );
      final ringing = await hers
          .watchSince(from)
          .map((l) => l.where((c) => c.id == call.id).firstOrNull)
          .firstWhere((c) => c != null)
          .timeout(const Duration(seconds: 5));
      expect(ringing!.offer!['sdp'], 'v=0');
      for (final n in [1, 2]) {
        await his.addCandidate(
          call.id,
          fromCaller: true,
          candidate: {'candidate': 'c$n', 'sdpMid': '0', 'sdpMLineIndex': 0},
        );
      }
      final candidates = await hers
          .watchCandidates(call.id, fromCaller: true)
          .firstWhere((l) => l.length == 2)
          .timeout(const Duration(seconds: 5));
      expect(candidates.last['candidate'], 'c2');
      final answered = his
          .watch(call.id)
          .firstWhere((c) => c?.answer != null)
          .timeout(const Duration(seconds: 5));
      await hers.answer(call.id, {'type': 'answer', 'sdp': 'v=1'}, from);
      expect((await answered)!.status, CallStatus.accepted);
      await hers.setStatus(call.id, CallStatus.ended);
      // Both hang up at once: no error for the second.
      await his.setStatus(call.id, CallStatus.ended);
    });

    test(
      'what one swipes away leaves their own lists, and comes back',
      () async {
        final desk = await Post.as('secretariat');
        final other = await Post.as('ministre');
        final gone = Clearable('call', 'try-1', DateTime(2026, 12, 24));
        final service = desk.read(clearServiceProvider);
        await service.clear([gone]);
        final uid = desk.read(currentUserProvider).value!.uid;
        final mine = desk.read(preferenceRepositoryProvider);
        expect((await mine.watchCleared(uid).first)[gone.key], isPositive);
        expect(
          await other.read(preferenceRepositoryProvider).watchCleared('').first,
          isNot(contains(gone.key)),
        );
        await service.putBack([gone]);
        expect(await mine.watchCleared(uid).first, isNot(contains(gone.key)));
      },
    );

    test('the directory, portraits, settings and the audit log', () async {
      await everyone();
      final directory = desk.read(directoryRepositoryProvider);
      final name = unique('Aminetou Mint Sidi');
      await directory.savePerson(
        Person(
          id: 'p-local',
          fullName: name,
          titleFr: 'Conseillère',
          titleAr: 'مستشارة',
          categoryId: 'adviser',
          role: Role.adviser,
        ),
      );
      final all = await minister.sees(
        staffPeopleProvider,
        (l) => l.any((p) => p.fullName == name),
      );
      final p = all.firstWhere((p) => p.fullName == name);
      await directory.savePerson(p.copyWith(titleFr: 'Conseillère spéciale'));
      await expectLater(
        directory.savePerson(p.copyWith(titleFr: 'Trop tard')),
        refused('stale'),
      );
      await directory.setActive(p.id, false);
      await minister.sees(
        staffPeopleProvider,
        (l) => l.every((x) => x.id != p.id),
      );
      expect(
        (await directory.watchPeople(includeInactive: true).first).any(
          (x) => x.id == p.id && x.titleFr == 'Conseillère spéciale',
        ),
        true,
      );

      final me = all.firstWhere((p) => p.id == 'p-heritage');
      final portrait = portraitDataUri(
        Uint8List.fromList(img.encodePng(img.Image(width: 50, height: 50))),
      )!;
      await director.read(staffServiceProvider).submitPhoto(me, portrait);
      final asked = await desk.sees(photoRequestsProvider, (l) => l.isNotEmpty);
      await desk.read(staffServiceProvider).approvePhoto(asked.first);
      await director.sees(myPhotoRequestProvider, (r) => r == null);
      await director.sees(
        staffPeopleProvider,
        (l) => l.firstWhere((x) => x.id == me.id).photoUrl == asked.first.photo,
      );

      final organs = desk.read(organRepositoryProvider);
      final o = await organs.save(
        Organ(id: '', nameFr: unique('Musée'), nameAr: 'المتحف'),
      );
      final renamed = await organs.save(
        Organ(
          id: o.id,
          nameFr: o.nameFr,
          nameAr: o.nameAr,
          headName: 'M. Kane',
          version: o.version,
        ),
      );
      expect(renamed.headName, 'M. Kane');

      final settings = admin.read(settingsRepositoryProvider);
      final before = await settings.watch().first;
      await settings.save(before.copyWith(reminderMinutes: 12));
      await desk
          .read(settingsRepositoryProvider)
          .watch()
          .firstWhere((s) => s.reminderMinutes == 12)
          .timeout(const Duration(seconds: 5));
      await settings.save(before);
      expect(
        desk.read(settingsRepositoryProvider).save(before),
        refused('not-authorized'),
      );

      final categories = admin.read(visitorCategoryRepositoryProvider);
      final id = 'cat-${DateTime.now().millisecondsSinceEpoch}';
      await categories.save(
        VisitorCategory(
          id: id,
          nameFr: 'Essai',
          nameAr: 'تجربة',
          priority: 1,
          alert: AlertStyle.standard,
        ),
      );
      await desk.sees(
        visitorCategoriesProvider,
        (l) => l.any((c) => c.id == id),
      );
      await categories.delete(id);

      // The official posts, and who holds them.
      final parts = await desk.sees(structureProvider, (l) => l.isNotEmpty);
      final people = await desk.sees(staffPeopleProvider, (l) => l.isNotEmpty);
      bool deputyIsOpen(List<Person> l) =>
          openPosts(parts, l).any((o) => o.post.id == 'arts-deputy');
      expect(deputyIsOpen(people), true);
      expect(
        openPosts(parts, people).any((o) => o.post.id == 'arts-head'),
        false,
      );
      final adviser = people.firstWhere((p) => p.id == 'p-adviser');
      Person holding(String? post, int? version) => Person(
        id: adviser.id,
        fullName: adviser.fullName,
        titleFr: adviser.titleFr,
        titleAr: adviser.titleAr,
        categoryId: adviser.categoryId,
        role: adviser.role,
        postId: post,
        version: version,
      );
      await directory.savePerson(holding('arts-deputy', adviser.version));
      final now = await admin.sees(
        staffPeopleProvider,
        (l) => !deputyIsOpen(l),
      );
      await directory.savePerson(
        holding(null, now.firstWhere((p) => p.id == adviser.id).version),
      );
      await admin.sees(staffPeopleProvider, deputyIsOpen);

      final log = await admin.read(auditRepositoryProvider).watchRecent().first;
      expect(
        log.any((e) => e.action == AuditAction.personSaved && e.target == name),
        true,
      );
      // Lists someone may not read are empty, not an error page.
      expect(
        await director.read(auditRepositoryProvider).watchRecent().first,
        isEmpty,
      );
    });
  });

  test('an unencrypted address only inside the building', () {
    List<String> tries(String typed) => [
      for (final u in ServerAddress.candidates(typed)) '$u',
    ];
    expect(tries('192.168.1.20:8080'), [
      'https://192.168.1.20:8080',
      'http://192.168.1.20:8080',
    ]);
    expect(tries('secretariat.gov.mr'), ['https://secretariat.gov.mr']);
    expect(tries('https://10.0.0.5/login'), ['https://10.0.0.5']);
    expect(tries('http://serveur'), ['http://serveur']);
    expect(
      () => tries('http://secretariat.gov.mr'),
      throwsA(isA<ServerFailure>()),
    );
    expect(() => tries('http://172.40.0.1'), throwsA(isA<ServerFailure>()));
    expect(() => tries(''), throwsA(isA<ServerFailure>()));
  });
}
