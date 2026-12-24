import '../../data/models.dart';
import 'text.dart';
import 'when.dart';

/// Whoever can be called: someone, or a secretariat's desk.
sealed class Target {
  const Target();
}

class Someone extends Target {
  const Someone(this.person);
  final Person person;
}

class Desk extends Target {
  const Desk(this.office);
  final Office office;
}

enum SpokenList { waiting, next, day, sign, instructions }

/// How much an order waits for its author.
enum Care { now, pause, confirm }

/// What the app is asked to do. Every one of them also exists by touch.
sealed class Order {
  const Order([this.care = Care.now]);
  final Care care;
}

class CallOrder extends Order {
  const CallOrder(this.to) : super(Care.pause);
  final Target to;
}

class SummonOrder extends Order {
  const SummonOrder(this.to, this.urgency) : super(Care.pause);
  final Target to;
  final SummonUrgency urgency;
}

class WithdrawOrder extends Order {
  const WithdrawOrder(this.summon) : super(Care.confirm);
  final Summon summon;
}

class AdmitOrder extends Order {
  const AdmitOrder(this.visit) : super(Care.pause);
  final Visit visit;
}

class FinishOrder extends Order {
  const FinishOrder(this.visit) : super(Care.pause);
  final Visit visit;
}

class AvailableOrder extends Order {
  const AvailableOrder({required this.on}) : super(Care.pause);
  final bool on;
}

class AddOrder extends Order {
  const AddOrder({
    required this.name,
    required this.start,
    required this.day,
    required this.minutes,
    required this.subject,
    required this.categoryId,
    required this.urgent,
  }) : super(Care.confirm);

  final String name;
  final DateTime? start;
  final DateTime? day;
  final int minutes;
  final String subject;
  final String categoryId;
  final bool urgent;
}

class MoveOrder extends Order {
  const MoveOrder(this.appointment, this.start) : super(Care.confirm);
  final Appointment appointment;
  final DateTime start;
}

class CancelOrder extends Order {
  const CancelOrder(this.appointment) : super(Care.confirm);
  final Appointment appointment;
}

class AnswerOrder extends Order {
  const AnswerOrder(this.request, {required this.accept}) : super(Care.confirm);
  final AudienceRequest request;
  final bool accept;
}

class InstructOrder extends Order {
  const InstructOrder(
    this.to,
    this.title, {
    required this.due,
    required this.urgent,
  }) : super(Care.confirm);
  final List<Person> to;
  final String title;
  final DateTime? due;
  final bool urgent;
}

class DictateOrder extends Order {
  const DictateOrder();
}

class BringOrder extends Order {
  const BringOrder(this.folder) : super(Care.pause);
  final SignFolder folder;
}

class ListOrder extends Order {
  const ListOrder(this.list, {this.day});
  final SpokenList list;
  final DateTime? day;
}

class FindOrder extends Order {
  const FindOrder(this.text);
  final String text;
}

class OpenOrder extends Order {
  const OpenOrder(this.path);
  final String path;
}

class LookOrder extends Order {
  const LookOrder({required this.night});
  final bool night;
}

class HelpOrder extends Order {
  const HelpOrder();
}

/// What the office has at this moment: what a sentence can speak of.
class World {
  const World({
    required this.now,
    required this.office,
    required this.me,
    this.people = const [],
    this.visits = const [],
    this.appointments = const [],
    this.requests = const [],
    this.folders = const [],
    this.summons = const [],
    this.categories = const [],
  });

  final DateTime now;
  final Office office;

  /// The signed-in person: never the one they call.
  final String? me;
  final List<Person> people;
  final List<Visit> visits;

  /// From today on.
  final List<Appointment> appointments;
  final List<AudienceRequest> requests;
  final List<SignFolder> folders;
  final List<Summon> summons;
  final List<VisitorCategory> categories;
}

enum Nobody {
  person,
  waiting,
  visit,
  appointment,
  request,
  folder,
  summon,
  time,
  what,
}

sealed class Heard {
  const Heard();
}

class HeardOrder extends Heard {
  const HeardOrder(this.order, {this.sure = true});
  final Order order;

  /// False: understood, but shown before anything happens.
  final bool sure;
}

/// Several fit: the person points at one.
class HeardChoice extends Heard {
  const HeardChoice(this.options);
  final List<Order> options;
}

/// The order is clear, what it speaks of is not there.
class HeardMissing extends Heard {
  const HeardMissing(this.what, [this.name = '']);
  final Nobody what;
  final String name;
}

class HeardNothing extends Heard {
  const HeardNothing(this.near);
  final List<String> near;
}

/// Sentences offered as examples: each one is understood word for word.
abstract final class SpokenExamples {
  static const people = [
    'Appelle ma secrétaire',
    'Appelle le Secrétaire général',
    'Fais venir le Directeur de Cabinet',
    'Fais entrer le visiteur',
    'L’audience est terminée',
    'Qui attend ?',
    'Je ne suis pas disponible',
  ];
  static const agenda = [
    'Mon programme de demain',
    'Quel est mon prochain rendez-vous ?',
    'Ajoute un rendez-vous avec le Wali demain à 10 heures',
    'Décale mon prochain rendez-vous d’une heure',
    'Annule mon prochain rendez-vous',
  ];
  static const work = [
    'Dis au Secrétaire général de préparer la réunion de lundi',
    'Nouvelle instruction vocale',
    'Où en sont mes instructions ?',
    'Qu’est-ce que j’ai à signer ?',
  ];
  static const move = [
    'Ouvre l’agenda',
    'Cherche Mohamed',
    'Mode nuit',
    'Aide',
  ];
}

const _pages = [
  ('agenda|calendrier|planning', '/agenda'),
  ("visiteurs?|salle d'attente|attente", '/visitors'),
  ('demandes?|audiences?', '/audiences'),
  ('courriers?|parapheurs?|dossiers?|signatures?|signer', '/folders'),
  ('instructions?|taches?', '/instructions'),
  ('reunions?', '/meetings'),
  ('annuaire|contacts?|personnel', '/directory'),
  ('convocations?', '/summons'),
  ('appels?|telephone', '/calls'),
  ('discours', '/speeches'),
  ('point du jour|rapport', '/brief'),
  ('bilan|chiffres|statistiques', '/performance'),
  ('protocole|jours? feries?|fetes?', '/protocol'),
  ('organismes?', '/organs'),
  ('decider|decisions?', '/decide'),
  ('accueil|ecran principal|debut', '/'),
];

final _urgent = RegExp(
  "(?:,? ?(?:et )?c'est (?:tres )?urgent|(?:tres )?urgente?(?:ment)?|"
  'en urgence|tout de suite|immediatement|sans attendre|maintenant|vite)'
  '(?![a-z])',
);
final _immediate = RegExp(
  'tout de suite|immediatement|sans attendre|maintenant|tres urgent|vite',
);
final _polite = RegExp(
  '^(?:(?:ok|okay|bon|bonjour|alors|euh|heu|donc|ecoute|dis.moi|'
  "s'il (?:te|vous) plait|svp|est-ce que (?:tu|vous) (?:peux|pouvez)|"
  '(?:peux|pourrais)[- ]tu|(?:pouvez|pourriez)[- ]vous|'
  '(?:tu|vous) (?:peux|pouvez|pourrais|pourriez)|je veux que (?:tu|vous)|'
  "merci de|merci d'|il faut|veuillez|"
  'je (?:veux|voudrais|souhaite)(?= (?!voir|parler)[a-z]+er ))[ ,]+)+',
);
final _please = RegExp(r"[ ,]+(?:s'il (?:te|vous) plait|svp|merci)$");

const _meet = '(?:rendez[- ]vous|rdv|audience|entretien)';
final _anyVisitor = RegExp(
  "^(?:(?:le|la|les|l') ?)?(?:prochaine?|suivante?|premiere?|visiteure?s?|"
  'visiteuse|visite|personne|invitee?|monsieur|madame|lui|elle|'
  '(?:visiteur|personne|visite) (?:suivante?|suivant|prochaine?)|'
  '(?:prochaine?|premiere?) (?:visiteur|personne|visite)|'
  r'celui qui attend|(?:personne|visiteur) qui attend)?$',
);

/// What was asked, among what the office has.
Heard understand(String text, World w) => _Reader(w).read(text);

class _Reader {
  _Reader(this.w);
  final World w;
  late Said s;

  bool _has(String what) => RegExp(what).hasMatch(s.low);

  /// The sentence begins with [what]: the rest of it.
  Said? _after(String what) {
    final m = RegExp('^(?:$what)(?![a-z])[ -]?').firstMatch(s.low);
    return m == null ? null : s.part(m.end);
  }

  Heard _one<T>(
    Found<T> found,
    Order Function(T item) make,
    Heard none, {
    bool? sure,
  }) => switch (found.items) {
    [] => none,
    [final only] => HeardOrder(make(only), sure: sure ?? found.sure),
    final several => HeardChoice([for (final x in several.take(4)) make(x)]),
  };

  Heard read(String text) {
    s = Said.of(text).without(_polite).without(_please);
    if (s.low.isEmpty) return HeardNothing(_near(''));
    return _itself() ??
        _door() ??
        _dictation() ??
        _requests() ??
        _agenda() ??
        _visitors() ??
        _work() ??
        _people() ??
        _questions() ??
        HeardNothing(_near(s.low));
  }

  Heard? _itself() {
    if (_has(
      "^(?:aide|aidez|a l'aide)|(?:que|quoi|qu'est-ce que) "
      '.*(?:puis.je|je peux) (?:dire|demander|faire)|que sais.tu faire',
    )) {
      return const HeardOrder(HelpOrder());
    }
    const look = r'\b(?:mode|theme|ecran|version)';
    if (_has('$look (?:nuit|sombre|noir)')) {
      return const HeardOrder(LookOrder(night: true));
    }
    if (_has('$look (?:jour|clair|blanc)')) {
      return const HeardOrder(LookOrder(night: false));
    }
    return null;
  }

  Heard? _door() {
    if (_has(
      r'(?:pas|plus) (?:etre )?disponible|indisponible|occupee?$|'
      r'(?:ne|pas) .*derang|(?:fai\w+|laisse\w*) (?:patienter|attendre)',
    )) {
      return const HeardOrder(AvailableOrder(on: false));
    }
    if (_has(r'disponible|de retour|je suis (?:la|libre)$')) {
      return const HeardOrder(AvailableOrder(on: true));
    }
    return null;
  }

  Heard? _dictation() {
    if (_has(
      r'instructions? vocale|message vocal|^(?:enregistre\w*|dicte\w*)',
    )) {
      return const HeardOrder(DictateOrder());
    }
    final back = _after(
      r"(?:annul|retir)\w* (?:la |ma |cette )?convocation(?: (?:de|d'|du|des))?",
    );
    if (back == null) return null;
    final open = [
      for (final x in w.summons)
        if (x.isOpen) x,
    ];
    if (open.isEmpty) return const HeardMissing(Nobody.summon);
    if (keyWords(back.low).isEmpty) {
      return _one(
        Found(open, sure: true),
        WithdrawOrder.new,
        const HeardMissing(Nobody.summon),
      );
    }
    final who = _targets(back.low).items;
    return _one(
      Found([
        for (final x in open)
          if (who.any(
            (t) => switch (t) {
              Desk() => x.toDesk,
              Someone(:final person) => x.toPersonId == person.id,
            },
          ))
            x,
      ], sure: true),
      WithdrawOrder.new,
      HeardMissing(Nobody.summon, back.raw),
    );
  }

  Heard? _requests() {
    final answer = _after(
      r'(?:accept|valid|refus|declin|rejet)\w*(?: (?:la|le|sa|une))? '
      "?(?:demande)?(?: d')?(?:audience|entretien|reunion|rendez.vous)?"
      "(?: (?:de|d'|du|avec))?",
    );
    if (answer == null) return null;
    final yes = _has('^(?:accept|valid)');
    final open = [
      for (final r in w.requests)
        if (r.status == AudienceStatus.pending) r,
    ];
    Order make(AudienceRequest r) => AnswerOrder(r, accept: yes);
    if (open.isEmpty) return const HeardMissing(Nobody.request);
    if (keyWords(answer.low).isEmpty) {
      return _one(
        Found(open, sure: true),
        make,
        const HeardMissing(Nobody.request),
      );
    }
    return _one(
      findSpoken(
        answer.low,
        open,
        (r) => [r.fromName, r.fromTitleFr, r.subject],
      ),
      make,
      HeardMissing(Nobody.request, answer.raw),
    );
  }

  // ---- The agenda ----

  Iterable<Appointment> get _scheduled =>
      w.appointments.where((a) => a.status == AppointmentStatus.scheduled);

  /// « mon rendez-vous de 10 heures », « … avec Monsieur Ba », « le prochain ».
  Found<Appointment> _appointments(Said about) {
    final (:day, :minute, :rest) = _when(about);
    final word = RegExp('(?<![a-z])(?:reunion|prochaine?|suivante?)(?![a-z])');
    final slot = rest
        .without(RegExp('(?<![a-z])$_meet(?![a-z])'))
        .without(word)
        .without(word);
    final names = keyWords(slot.low).isNotEmpty;
    final ahead = _scheduled.where((a) => a.start.isAfter(w.now)).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    if (!names && day == null && minute == null) {
      return Found(ahead.take(1).toList(), sure: true);
    }
    final on = day ?? (names ? null : dayOf(w.now));
    final all = [
      for (final a in on == null ? ahead : _scheduled)
        if ((on == null || dayOf(a.start) == on) &&
            (minute == null || minuteOf(a.start) == minute))
          a,
    ];
    if (!names) return Found(all, sure: all.length == 1);
    final found = findSpoken(
      slot.low,
      all,
      (a) => [a.visitorName, a.organisation, a.subject],
    );
    // The same person twice: the first of the two.
    return found.items.map((a) => a.visitorName).toSet().length == 1
        ? Found([found.items.first], sure: found.sure)
        : found;
  }

  ({DateTime? day, int? minute, Said rest}) _when(Said s) {
    final x = whenOf(s, w.now);
    return (day: x.day, minute: x.minute, rest: x.rest);
  }

  Heard? _agenda() {
    final cancel = _after(r'(?:annul|supprim|enlev)\w*');
    if (cancel != null && !_has('instruction|appel')) {
      return _one(
        _appointments(cancel),
        CancelOrder.new,
        HeardMissing(Nobody.appointment, cancel.raw),
      );
    }
    final move = _after(
      r"(?:decal|deplac|report|repouss|retard|avanc|chang)\w*(?: l'heure d[eu])?",
    );
    if (move != null) return _moving(move);
    final add = _after(
      r'(?:(?:ajout|cre|prend|pren|fix|met|not|program|planifi|inscri|reserv|donn)\w*'
      '(?:[- ]moi)?(?: (?:un|une|le|mon))?|nouve(?:au|lle)|'
      "j'ai(?: un| une)?) (?:nouve(?:au|lle) )?$_meet",
    );
    if (add != null) return _adding(add);
    if (_has(
      'prochaine? $_meet|$_meet suivant|qui (?:est-ce que )?(?:je |vais.je )?'
      r'(?:vais )?(?:vois|recois|voir|recevoir)|^la suite$',
    )) {
      return const HeardOrder(ListOrder(SpokenList.next));
    }
    return null;
  }

  Heard _moving(Said move) {
    for (final m in RegExp(' (?:a|au|pour|vers|en) ').allMatches(move.low)) {
      final (:day, :minute, :rest) = _when(move.part(m.start));
      final left = rest.low.replaceFirst(
        RegExp(r"^(?:a|au|pour|vers|en|la|le|l')(?: |$)"),
        '',
      );
      if ((day == null && minute == null) || left.isNotEmpty) continue;
      final which = move.part(0, m.start);
      return _one(
        _appointments(which),
        (a) => MoveOrder(
          a,
          atMinute(day ?? dayOf(a.start), minute ?? minuteOf(a.start)),
        ),
        HeardMissing(Nobody.appointment, which.raw),
      );
    }
    final by = lasting(move, "de|d'");
    final minutes = by.minutes;
    if (minutes == null) return const HeardMissing(Nobody.time);
    final shift = Duration(minutes: _has('^avanc') ? -minutes : minutes);
    return _one(
      _appointments(by.rest),
      (a) => MoveOrder(a, a.start.add(shift)),
      HeardMissing(Nobody.appointment, by.rest.raw),
    );
  }

  Heard _adding(Said about) {
    final pressing = _urgent.hasMatch(about.low);
    var s = pressing ? about.without(_urgent) : about;
    var subject = '';
    final topic = RegExp(
      ' (?:au sujet d[eu]s?|a propos d[eu]s?|concernant|sur|pour '
      "(?=(?:parler|discuter|signer|preparer|voir|le |la |les |l')"
      '(?!(?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche|'
      r'\d)))) ?',
    ).firstMatch(s.low);
    // « de 10 heures » is when it starts, « de 30 minutes » how long it lasts.
    final long = lasting(
      s,
      "pendant|durant|d'une duree de|d'une duree d'|pour|de|d'",
    );
    if (topic != null) {
      final tail = _when(s.part(topic.end)).rest;
      subject = lasting(tail, 'pendant|durant').rest.raw;
    }
    if (long.minutes != null) s = long.rest;
    final (:day, :minute, :rest) = _when(s);
    final cut = RegExp(' (?:au sujet d|a propos d|concernant |sur |pour )')
        .firstMatch(' ${rest.low}');
    final who = (cut == null ? rest : rest.part(0, cut.start)).raw
        .replaceFirst(RegExp(r'^(?:avec|pour)\s+', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^(?:le|la)\s+(?=\S)', caseSensitive: false), '')
        .trim();
    if (who.isEmpty) return const HeardMissing(Nobody.person);
    final date = day ?? (minute == null ? null : _soonest(minute));
    final label = _capital(who);
    return HeardOrder(
      AddOrder(
        name: label,
        day: date,
        start: date != null && minute != null ? atMinute(date, minute) : null,
        minutes: long.minutes ?? 30,
        subject: _capital(subject),
        categoryId: _categoryFor(label),
        urgent: pressing,
      ),
    );
  }

  /// An hour without a day: today, or tomorrow once it is past.
  DateTime _soonest(int minute) =>
      dayOf(w.now, atMinute(w.now, minute).isAfter(w.now) ? 0 : 1);

  static final _callings = [
    ("ambassad|consul|charge d'affaires|diplomat", 'diplomat'),
    (
      'ministre|president|wali|hakem|gouverneur|maire|depute|senateur|'
          'directeur|secretaire|inspecteur|conseiller',
      'officiel',
    ),
    ('journalist|presse|radio|tele|redact', 'presse'),
    ('artiste|musicien|chanteu|poete|peintre|troupe|ensemble', 'artist'),
  ];

  /// The visitor's category as far as the words tell it, else the plainest.
  String _categoryFor(String name) {
    final known = [
      for (final a in w.appointments) (a.visitorName, a.categoryId),
      for (final v in w.visits) (v.visitorName, v.categoryId),
    ];
    for (final (who, category) in known) {
      if (category.isNotEmpty && who.toLowerCase() == name.toLowerCase()) {
        return category;
      }
    }
    final low = Said.of(name).low;
    for (final (words, category) in _callings) {
      if (!RegExp(words).hasMatch(low)) continue;
      for (final c in w.categories) {
        if (Said.of(c.nameFr).low.contains(category)) return c.id;
      }
    }
    if (w.categories.isEmpty) return '';
    return w.categories.reduce((a, b) => b.priority < a.priority ? b : a).id;
  }

  // ---- Visitors ----

  Heard? _visitors() {
    if (_has(
      '(?:audience|visite|entretien|rendez-vous|rdv) (?:est |a ete )?'
      "(?:termine|fini)|^(?:c'est|on a|j'ai|nous avons) (?:termine|fini)|"
      r"^(?:termin|fini)\w*(?![a-z])|^fin (?:de )?(?:l'|la )|raccompagn",
    )) {
      return _one(
        Found([
          for (final v in w.visits)
            if (v.status == VisitStatus.withHost) v,
        ], sure: true),
        FinishOrder.new,
        const HeardMissing(Nobody.visit),
      );
    }
    final enter =
        _after(
          r"(?:fai\w*|fe|laiss\w*)[- ](?:(?:le|la|les|l') )?"
          '(?:r?entrer|passer|monter)',
        ) ??
        _after(
          r"introdui\w*|(?:r)?entrez?|qu'(?:il|elle) entre|"
          '(?:il|elle) peut entrer',
        );
    if (enter == null) return null;
    final waiting = [
      for (final v in w.visits)
        if (v.status == VisitStatus.waiting) v,
    ]..sort((a, b) => a.rank.compareTo(b.rank));
    if (waiting.isEmpty) return const HeardMissing(Nobody.waiting);
    if (_anyVisitor.hasMatch(enter.low)) {
      return HeardOrder(AdmitOrder(waiting.first));
    }
    final found = findSpoken(
      enter.low,
      waiting,
      (v) => [v.visitorName, v.organisation],
    );
    if (found.items.isNotEmpty) {
      return _one(found, AdmitOrder.new, const HeardMissing(Nobody.waiting));
    }
    // Not at the door: someone of the ministry can still be called in.
    return _one(
      _targets(enter.low),
      (to) => SummonOrder(to, SummonUrgency.normal),
      HeardMissing(Nobody.waiting, enter.raw),
      sure: false,
    );
  }

  // ---- Instructions, written ----

  Heard? _work() {
    final tell =
        _after(
          r'(?:dis|dit|dites|demand\w*|rappel\w*|ordonn\w*|signal\w*|ecri\w*)'
          '(?= (?:a|au|aux)(?![a-z]))',
        ) ??
        _after(
          r"(?:envoi\w*|donn\w*|nouvelle|cree\w*)?(?: une| l')? ?instruction"
          '(?= (?:a|au|aux|pour)(?![a-z]))',
        );
    if (tell == null) return null;
    return _telling(tell) ??
        HeardMissing(
          Nobody.person,
          tell.raw.replaceFirst(
            RegExp(r"^(?:à la|à l'|à|aux?|pour)\s*", caseSensitive: false),
            '',
          ),
        );
  }

  SummonUrgency _urgency(String low) => _immediate.hasMatch(low)
      ? SummonUrgency.immediate
      : _urgent.hasMatch(low)
      ? SummonUrgency.urgent
      : SummonUrgency.normal;

  /// « … au Directeur des Arts de préparer le rapport pour lundi ».
  Heard? _telling(Said tell) {
    final s = tell.without(RegExp("^(?:a la |a l'|a |aux? |pour )"));
    var to = <Person>[];
    var sure = false;
    Said? what;
    var options = <Person>[];
    // The name ends where the work begins: the longest name that is someone's.
    for (final m in RegExp(
      "(?: (?=(?:de|d'|du|que|qu'il|qu'elle|qu'ils|pour|:)(?: |[a-z]))|"
      r' ?: ?|$)',
    ).allMatches(s.low)) {
      final found = _several(s.part(0, m.start).low);
      if (found == null) continue;
      options = found.length == 1 ? found.first.items : [];
      to = [for (final f in found) f.items.first];
      sure = found.every((f) => f.sure);
      what = s.part(m.end);
    }
    if (what == null) return null;
    Heard instead(Order order, Order Function(Person p) make) =>
        options.length > 1
        ? HeardChoice([for (final p in options.take(4)) make(p)])
        : HeardOrder(order, sure: sure);
    if (to.length == 1 &&
        RegExp(
          "^(?:de |d')?(?:venir|monter|passer(?: me voir)?|se presenter)"
          '(?! (?:a|au|avec|le|la|les) )',
        ).hasMatch(what.low)) {
      final urgency = _urgency(what.low);
      Order summon(Person p) => SummonOrder(Someone(p), urgency);
      return instead(summon(to.single), summon);
    }
    final pressing = _urgent.hasMatch(what.low);
    final job = pressing ? what.without(_urgent) : what;
    // The date stays in the sentence: whoever receives it reads the same words.
    final deadline = RegExp(
      "(?:pour|avant|d'ici(?: a)?|des) (?:(?:le |ce |la )?[a-z0-9' -]+)\$",
    ).firstMatch(job.low);
    final until = deadline == null ? null : _when(job.part(deadline.start));
    final day = until?.day;
    final due = day == null ? null : atMinute(day, until?.minute ?? 17 * 60);
    final title = job.raw
        .replaceFirst(
          RegExp(
            "^(?:de |d'|que |qu'ils? |qu'elles? |: ?)",
            caseSensitive: false,
          ),
          '',
        )
        .trim();
    if (title.isEmpty) return HeardMissing(Nobody.what, to.first.fullName);
    Order instruct(List<Person> who) =>
        InstructOrder(who, _capital(title), due: due, urgent: pressing);
    return instead(instruct(to), (p) => instruct([p]));
  }

  /// One name, or several joined by « et »; null when one of them is nobody.
  List<Found<Person>>? _several(String who) {
    Found<Person> people(String slot) {
      final f = _targets(slot);
      return Found([
        for (final t in f.items)
          if (t is Someone) t.person,
      ], sure: f.sure);
    }

    final whole = people(who);
    if (whole.items.isNotEmpty) return [whole];
    final parts = who.split(RegExp(" et (?:a la |a l'|a |aux? )?"));
    if (parts.length < 2) return null;
    final each = [for (final p in parts) people(p)];
    return each.every((f) => f.items.length == 1) ? each : null;
  }

  // ---- People ----

  Heard? _people() {
    final here = RegExp(' (?:dans mon bureau|a mon bureau|au bureau|ici)\$');
    final come =
        _after(
          r'(?:fai\w*|fe)[- ](?:(?:moi|le|la) )?venir|convo\w*|'
          r'envoi\w*[- ]moi|je (?:veux|voudrais|souhaite|dois) voir|'
          "j'ai besoin de voir|qu'on m'appelle",
        ) ??
        (here.hasMatch(s.low) ? _after(r'r?appel\w*') : null);
    if (come != null) {
      final urgency = _urgency(s.low);
      final who = come.without(_urgent).without(here);
      return _one(
        _targets(who.low),
        (to) => SummonOrder(to, urgency),
        HeardMissing(Nobody.person, who.raw),
      );
    }
    final bring = _after(
      r'(?:apport|amen|ramen|port|donn|pass)\w*[- ](?:(?:moi|nous) )?'
      "(?:le |la |les |l')?(?:dossier|courrier|parapheur|arrete|document)"
      "(?: (?:de|d'|du|des|sur))?",
    );
    if (bring != null) {
      final desk = [
        for (final f in w.folders)
          if (f.status == FolderStatus.waiting && f.hostId == w.office.hostId)
            f,
      ];
      if (keyWords(bring.low).isEmpty) {
        return _one(
          Found(desk, sure: true),
          BringOrder.new,
          const HeardMissing(Nobody.folder),
        );
      }
      return _one(
        findSpoken(bring.low, desk, (f) => [f.subject, f.fromNameFr]),
        BringOrder.new,
        HeardMissing(Nobody.folder, bring.raw),
      );
    }
    final call = _after(
      r'r?appel(?:le|les|ler|lez|e|er|ez)?(?:[- ]moi)?|'
      r'telephon\w*(?: a| au)?|joindre|joins|contact\w*|pass\w*[- ]moi|'
      '(?:je (?:veux|voudrais|souhaite) )?parler (?:a|au|avec)|'
      r'met\w*[- ]moi en (?:ligne|contact|communication) avec',
    );
    if (call == null || call.low.isEmpty) return null;
    final who = call.without(_urgent);
    return _one(
      _targets(who.low),
      CallOrder.new,
      HeardMissing(Nobody.person, who.raw),
    );
  }

  /// Who a sentence names: a desk, one close to the head, or anyone of the
  /// directory.
  Found<Target> _targets(String slot) {
    final s = slot.replaceFirst(RegExp('^(?:a|au|aux) '), '');
    bool has(String what) => RegExp(what).hasMatch(s);
    if (has('secretariat|secretaire') && !has('general|particuli')) {
      final other = RegExp('(?:du|de la|de) (?:sg|secretaire)|ministre')
          .firstMatch(s)?[0];
      return Found([
        Desk(
          other == null
              ? w.office
              : other.contains('ministre')
              ? Office.minister
              : Office.sg,
        ),
      ], sure: true);
    }
    if (has(
      '(?:secretariat|secretaire) (?:du|de la) (?:sg|secretaire general)',
    )) {
      return const Found([Desk(Office.sg)], sure: true);
    }
    final people = [
      for (final p in w.people)
        if (p.active && p.id != w.me) p,
    ];
    bool named(String words) =>
        has("^(?:(?:le|la|l'|mon|ma|notre|monsieur|madame) ?)*(?:$words)\$");
    final role = named('s[. ]?g|es+e? ?g(?:e|eai)?|secretaire generale?')
        ? Role.secretaryGeneral
        : named('dir ?cab|(?:directeur|directrice|chef) (?:de|du) cabinet')
        ? Role.cabinetDirector
        : named('ministre')
        ? Role.minister
        : null;
    final held = [
      for (final p in people)
        if (p.role == role) Someone(p),
    ];
    if (held.isNotEmpty) return Found(held, sure: held.length == 1);
    final found = findSpoken(s, people, (p) => [p.fullName, p.titleFr]);
    return Found([for (final p in found.items) Someone(p)], sure: found.sure);
  }

  // ---- Questions ----

  Heard? _questions() {
    final goes = _has('^(?:ouvr|va |vas |aller |retour)');
    if (!goes) {
      if (_has(
        "(?:qui|combien|quelqu'un|visiteurs?|personnes?|gens)"
        r'.*(?:atten|patient|salle)|^(?:les )?visiteurs?$|'
        "salle d'attente",
      )) {
        return const HeardOrder(ListOrder(SpokenList.waiting));
      }
      if (_has('(?:a|en attente de|pour) (?:signer|signature)|parapheurs?')) {
        return const HeardOrder(ListOrder(SpokenList.sign));
      }
      if (_has(
        'instructions?|(?:ou en|etat|suivi|avancement).*(?:tache|travail)',
      )) {
        return const HeardOrder(ListOrder(SpokenList.instructions));
      }
    }
    if (_has(
      'programme|agenda|journee|planning|'
      '(?:mes|des|les) (?:rendez.vous|rdv|audiences)|'
      "qu'est-ce (?:que j'ai|qui est prevu|qu'il y a)|j'ai quoi|"
      'je fais quoi',
    )) {
      final day = _when(s).day;
      // « Ouvre l'agenda » is the page; « l'agenda de demain » is that day.
      if (day != null ||
          !_has(
            r'^(?:ouvr|va |vas |aller |retour|affich|montr)\w*'
            r'.*(?:agenda|planning)$',
          )) {
        return HeardOrder(ListOrder(SpokenList.day, day: day ?? dayOf(w.now)));
      }
    }
    final look = _after(
      r'(?:re)?cherch\w*(?:[- ]moi)?|trouv\w*(?:[- ]moi)?|ou est|qui est',
    );
    if (look != null && look.low.isNotEmpty) {
      return HeardOrder(
        FindOrder(
          look.raw.replaceFirst(
            RegExp(r"^(?:la|le|les|l'|un|une)\s*", caseSensitive: false),
            '',
          ),
        ),
      );
    }
    for (final (name, path) in _pages) {
      final named = RegExp('(?<![a-z])(?:$name)(?![a-z])');
      if (!named.hasMatch(s.low)) continue;
      // « ouvre … », or the page's name alone; not any sentence that holds it.
      final asked =
          goes ||
          _has('^(?:affich|montr|voir)') ||
          keyWords(s.without(named).low).isEmpty;
      return asked ? HeardOrder(OpenOrder(path)) : null;
    }
    return null;
  }
}

String _capital(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// The three examples that look most like what was heard.
List<String> _near(String text) {
  final words = keyWords(text);
  final all = [
    ...SpokenExamples.people,
    ...SpokenExamples.agenda,
    ...SpokenExamples.work,
  ];
  double score(String example) {
    final theirs = keyWords(example);
    return words.fold(0, (sum, w) {
      final best = theirs
          .map((x) => alike(w, x))
          .fold(0.0, (m, x) => x > 0.6 && x > m ? x : m);
      return sum + best;
    });
  }

  final scored = [for (final (i, e) in all.indexed) (e, i, score(e))]
    ..sort((a, b) {
      final by = b.$3.compareTo(a.$3);
      return by != 0 ? by : a.$2 - b.$2;
    });
  return [for (final (e, _, _) in scored.take(3)) e];
}
