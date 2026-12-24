import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/spoken/orders.dart';
import 'package:smart_secretariat/features/spoken/text.dart';
import 'package:smart_secretariat/features/spoken/when.dart';

/// The same sentences as the web app's (webapp/test/spoken.test.ts), on the
/// same office: both must understand them alike.
final _cases = jsonDecode(
  File('test/fixtures/spoken.json').readAsStringSync(),
) as Map<String, Object?>;
final _now = DateTime.parse(_cases['now']! as String);

typedef _Row = Map<String, Object?>;

List<T> _of<T>(String name, T Function(_Row x) make) => [
  for (final x in (_cases['world']! as _Row)[name]! as List) make(x as _Row),
];
String _text(_Row x, String key) => x[key] as String? ?? '';

final _people = _of(
  'people',
  (x) => Person(
    id: _text(x, 'id'),
    fullName: _text(x, 'fullName'),
    titleFr: _text(x, 'titleFr'),
    titleAr: '',
    categoryId: '',
    role: Role.values.byName(_text(x, 'role')),
  ),
);
final _visits = _of(
  'visits',
  (x) => Visit(
    id: _text(x, 'id'),
    hostId: _text(x, 'hostId'),
    visitorName: _text(x, 'visitorName'),
    organisation: x['organisation'] as String?,
    categoryId: _text(x, 'categoryId'),
    arrivedAt: _now,
    rank: (x['rank']! as num).toDouble(),
  ),
);
final _requests = _of(
  'requests',
  (x) => AudienceRequest(
    id: _text(x, 'id'),
    fromUid: '',
    fromPersonId: '',
    fromName: _text(x, 'fromName'),
    fromTitleFr: _text(x, 'fromTitleFr'),
    fromTitleAr: '',
    subject: _text(x, 'subject'),
    minutes: 30,
    createdAt: _now,
  ),
);

World _world({
  Office office = Office.minister,
  String me = 'minister',
  List<Visit>? visits,
  List<AudienceRequest>? requests,
  List<Summon> summons = const [],
}) => World(
  now: _now,
  office: office,
  me: me,
  people: _people,
  visits: visits ?? _visits,
  requests: requests ?? _requests,
  summons: summons,
  appointments: _of(
    'appointments',
    (x) => Appointment(
      id: _text(x, 'id'),
      hostId: _text(x, 'hostId'),
      visitorName: _text(x, 'visitorName'),
      organisation: x['organisation'] as String?,
      subject: x['subject'] as String?,
      categoryId: _text(x, 'categoryId'),
      status: AppointmentStatus.values.byName(_text(x, 'status')),
      start: DateTime.parse(_text(x, 'start')),
    ),
  ),
  folders: _of(
    'folders',
    (x) => SignFolder(
      id: _text(x, 'id'),
      hostId: _text(x, 'hostId'),
      subject: _text(x, 'subject'),
      fromDirectorateId: '',
      fromNameFr: _text(x, 'fromNameFr'),
      fromNameAr: '',
      receivedAt: _now,
      receivedBy: '',
    ),
  ),
  categories: _of(
    'categories',
    (x) => VisitorCategory(
      id: _text(x, 'id'),
      nameFr: _text(x, 'nameFr'),
      nameAr: '',
      priority: (x['priority']! as num).toInt(),
      alert: AlertStyle.standard,
    ),
  ),
);

String _two(int n) => '$n'.padLeft(2, '0');
String _day(DateTime d) => '${_two(d.day)}/${_two(d.month)}';
String _at(DateTime? d) =>
    d == null ? '?' : '${_day(d)} ${_two(d.hour)}:${_two(d.minute)}';
String _who(Target t) => switch (t) {
  Desk(:final office) => 'desk-${office.name}',
  Someone(:final person) => person.id,
};

/// An order in one short line, to read a hundred of them at a glance.
String _line(Order o) => switch (o) {
  CallOrder(:final to) => 'call ${_who(to)}',
  SummonOrder(:final to, :final urgency) =>
    'summon ${_who(to)} ${urgency.name}',
  WithdrawOrder(:final summon) => 'withdraw ${summon.toPersonId}',
  AdmitOrder(:final visit) => 'admit ${visit.id}',
  FinishOrder(:final visit) => 'finish ${visit.id}',
  AvailableOrder(:final on) => 'available $on',
  AddOrder() =>
    'add ${o.name} | ${_at(o.start)} | ${o.minutes} | ${o.categoryId}'
        '${o.subject.isEmpty ? '' : ' | ${o.subject}'}${o.urgent ? ' !' : ''}',
  MoveOrder(:final appointment, :final start) =>
    'move ${appointment.id} ${_at(start)}',
  CancelOrder(:final appointment) => 'cancel ${appointment.id}',
  AnswerOrder(:final request, :final accept) =>
    '${accept ? 'accept' : 'decline'} ${request.id}',
  InstructOrder() =>
    'instruct ${o.to.map((p) => p.id).join('+')} | ${o.title} | '
        '${_at(o.due)}${o.urgent ? ' !' : ''}',
  DictateOrder() => 'dictate',
  BringOrder(:final folder) => 'bring ${folder.id}',
  ListOrder(:final list, :final day) =>
    'list ${list.name}${day == null ? '' : ' ${_day(day)}'}',
  FindOrder(:final text) => 'find $text',
  OpenOrder(:final path) => 'open $path',
  LookOrder(:final night) => 'look ${night ? 'night' : 'day'}',
  HelpOrder() => 'help',
};
String _read(Heard h) => switch (h) {
  HeardOrder(:final order) => _line(order),
  HeardChoice(:final options) => '? ${options.map(_line).join(', ')}',
  HeardMissing(:final what) => 'no ${what.name}',
  HeardNothing() => 'unknown',
};
String _hear(String text, [World? w]) => _read(understand(text, w ?? _world()));

void main() {
  final sentences = _cases['sentences']! as _Row;
  for (final MapEntry(key: name, value: rows) in sentences.entries) {
    group(name, () {
      for (final row in rows! as List) {
        if (row case [final String text, final String result]) {
          test(text, () {
            if (name != 'days and hours') return expect(_hear(text), result);
            final x = whenOf(Said.of(text), _now);
            final minute = x.minute;
            final hour = minute == null
                ? '-'
                : '${minute ~/ 60}:${_two(minute % 60)}';
            final day = x.day;
            expect(
              '${day == null ? '-' : _day(day)} $hour ${x.rest.raw}'.trim(),
              result,
            );
          });
        } else {
          test('« $row » does nothing', () {
            expect(_hear(row as String), matches(RegExp('^(unknown|no )')));
          });
        }
      }
    });
  }

  test('takes a summons back', () {
    final w = _world(
      summons: [
        Summon(
          id: 's1',
          toPersonId: 'p-as',
          toName: '',
          fromName: '',
          urgency: SummonUrgency.normal,
          createdAt: _now,
        ),
      ],
    );
    expect(_hear('Annule la convocation', w), 'withdraw p-as');
    expect(_hear('Annule la convocation du SG', w), 'withdraw p-as');
    expect(_hear('Annule la convocation de Mariem', w), 'no summon');
    expect(_hear('Annule la convocation'), 'no summon');
  });

  test('knows the SG’s own secretariat', () {
    final w = _world(office: Office.sg, me: 'p-as');
    expect(_hear('Appelle ma secrétaire', w), 'call desk-sg');
    expect(_hear('Appelle le Ministre', w), 'call minister');
  });

  test('ends the visit under way', () {
    final w = _world(
      visits: [
        _visits.first.copyWith(status: VisitStatus.withHost),
        ..._visits.skip(1),
      ],
    );
    for (final text in [
      'L’audience est terminée',
      'c’est fini',
      'Raccompagne le visiteur',
      'Termine l’entretien',
    ]) {
      expect(_hear(text, w), 'finish v1');
    }
    expect(_hear('Fais entrer le suivant', w), 'admit v2');
    expect(_hear('Fais entrer le visiteur', _world(visits: [])), 'no waiting');
  });

  test('finds a request by its words', () {
    final r = _requests.first;
    final w = _world(requests: [r]);
    expect(_hear('Accepte la demande de ${r.fromName}', w), 'accept ${r.id}');
    expect(_hear('Refuse la demande d’audience', w), 'decline ${r.id}');
  });

  test('offers three sentences it knows', () {
    final h = understand('le visiteur du truc', _world()) as HeardNothing;
    expect(h.near, hasLength(3));
    expect(h.near.first, 'Fais entrer le visiteur');
  });

  test('waits for a yes before anything that others will see', () {
    for (final text in [
      'Annule mon prochain rendez-vous',
      'Dis au SG de préparer la réunion',
      'Ajoute un rendez-vous avec Sidi demain à 9 heures',
    ]) {
      final h = understand(text, _world()) as HeardOrder;
      expect(h.order.care, Care.confirm);
    }
  });

  test('is not sure of a name heard wrong', () {
    expect(_hear('Appelle Brahime Ould Elie'), 'call p-be');
    final far = understand('Appelle Lemime', _world()) as HeardOrder;
    expect(far.sure, isFalse);
  });

  test('understands its own examples', () {
    for (final text in [
      ...SpokenExamples.people,
      ...SpokenExamples.agenda,
      ...SpokenExamples.work,
      ...SpokenExamples.move,
    ]) {
      expect(understand(text, _world()), isNot(isA<HeardNothing>()));
    }
  });

  test('keeps the accents of what is left', () {
    final rest = Said.of('Préparer l’été demain').without(RegExp('demain'));
    expect(rest.raw, "Préparer l'été");
  });
}
