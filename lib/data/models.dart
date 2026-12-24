import 'package:flutter/foundation.dart';

/// What a signed-in person is allowed to do. Checked by the server (Firestore
/// rules for the demo, the on-premise API for the trial), never only on screen.
/// An office that receives visitors, signs folders and gives instructions:
/// the Minister's, and the Secretary General's ("mini-minister"). Records
/// carry the office as `hostId`.
enum Office {
  minister,
  sg;

  String get hostId => name;

  /// Who heads the office, and who runs it day to day.
  Role get principal => this == sg ? Role.secretaryGeneral : Role.minister;
  Role get desk => this == sg ? Role.sgSecretariat : Role.secretariat;

  static Office fromHost(String? hostId) =>
      hostId == 'sg' ? Office.sg : Office.minister;
}

enum Role {
  minister,
  secretariat,
  reception,
  secretaryGeneral,
  director,
  deputyDirector,
  adviser,
  chargeDeMission,
  superAdmin,

  /// The Secretary General's own secretary.
  sgSecretariat,

  /// The lobby's TV: signs in, shows the wall screen, and nothing else.
  wallScreen,

  /// « Directeur de Cabinet »: coordinates the Minister's office.
  cabinetDirector;

  /// Heads an office: decides requests, signs folders, gives instructions.
  bool get isPrincipal => this == minister || this == secretaryGeneral;

  /// Runs an office day to day (its secretary).
  bool get isDesk => this == secretariat || this == sgSecretariat;

  /// The office this role works for. Null: works for both and can switch
  /// (super-admin, reception).
  Office? get office => switch (this) {
    minister || secretariat => Office.minister,
    secretaryGeneral || sgSecretariat => Office.sg,
    _ => null,
  };

  bool get canManageDirectory => this == secretariat || this == superAdmin;
  bool get canManageVisitorCategories => this == superAdmin;
  bool get canDecideAudiences => isPrincipal;
  bool get usesDashboard => isDesk || this == superAdmin;

  /// Registers visitors and manages the agenda.
  bool get canReceiveVisitors =>
      isDesk || this == reception || this == superAdmin;
  bool get canManageAgenda => isPrincipal || isDesk || this == superAdmin;
  bool get seesAgenda => canManageAgenda;
  bool get seesVisitors => canReceiveVisitors || isPrincipal;

  /// Calls staff to the office.
  bool get canSummon => isPrincipal || isDesk || this == superAdmin;

  /// Members of staff (secretary general, directors, advisers...): they can
  /// be invited, summoned, given instructions, and ask for audiences.
  bool get isStaff =>
      this == secretaryGeneral ||
      this == director ||
      this == deputyDirector ||
      this == adviser ||
      this == chargeDeMission ||
      this == cabinetDirector;

  /// Staff whose whole app is "Mon espace". The secretary general also has
  /// an office of his own, so he gets the full app plus "Mon espace".
  bool get onlyMySpace => isStaff && this != secretaryGeneral;

  bool get seesDirectory => !onlyMySpace;

  /// Answers audience requests (the secretary prepares, the head of the
  /// office has the last word).
  bool get handlesAudiences => isPrincipal || isDesk || this == superAdmin;
}

/// Directory grouping shown as tabs and sections in the staff directory.
/// The list itself is managed by the secretariat.
@immutable
class StaffCategory {
  const StaffCategory({
    required this.id,
    required this.nameFr,
    required this.nameAr,
    required this.order,
  });

  final String id;
  final String nameFr;
  final String nameAr;
  final int order;

  Map<String, Object?> toMap() => {
    'nameFr': nameFr,
    'nameAr': nameAr,
    'order': order,
  };
  factory StaffCategory.fromMap(String id, Map<String, Object?> m) =>
      StaffCategory(
        id: id,
        nameFr: m['nameFr'] as String,
        nameAr: m['nameAr'] as String,
        order: (m['order'] as num).toInt(),
      );
}

@immutable
class Directorate {
  const Directorate({
    required this.id,
    required this.nameFr,
    required this.nameAr,
    this.order = 0,
    this.services = const [],
    this.posts = const [],
    this.arToCheck = false,
  });

  final String id;
  final String nameFr;
  final String nameAr;

  /// Place in the official organigramme.
  final int order;
  final List<Service> services;

  /// The posts the official text gives this part of the ministry.
  final List<Post> posts;

  /// The Arabic words here are a translation the ministry has not checked.
  final bool arToCheck;

  Map<String, Object?> toMap() => {
    'nameFr': nameFr,
    'nameAr': nameAr,
    'order': order,
    'services': [for (final s in services) s.toMap()],
    'posts': [for (final p in posts) p.toMap()],
    'arToCheck': arToCheck,
  };

  /// Records written before the official structure have only the names.
  factory Directorate.fromMap(String id, Map<String, Object?> m) => Directorate(
    id: id,
    nameFr: m['nameFr'] as String,
    nameAr: m['nameAr'] as String,
    order: (m['order'] as num?)?.toInt() ?? 0,
    services: [
      for (final s in (m['services'] as List?) ?? const [])
        Service.fromMap((s as Map).cast<String, Object?>()),
    ],
    posts: [
      for (final p in (m['posts'] as List?) ?? const [])
        Post.fromMap((p as Map).cast<String, Object?>()),
    ],
    arToCheck: (m['arToCheck'] as bool?) ?? false,
  );
}

/// A service of a directorate.
@immutable
class Service {
  const Service(this.nameFr, this.nameAr);

  final String nameFr;
  final String nameAr;

  Map<String, Object?> toMap() => {'nameFr': nameFr, 'nameAr': nameAr};
  factory Service.fromMap(Map<String, Object?> m) =>
      Service(m['nameFr'] as String, m['nameAr'] as String);
}

/// A post of the official organigramme, whoever holds it. A [Person] holds it
/// through [Person.postId]; until then it is to be confirmed.
@immutable
class Post {
  const Post({
    required this.id,
    required this.titleFr,
    required this.titleAr,
    required this.categoryId,
    this.seats = 1,
  });

  final String id;
  final String titleFr;
  final String titleAr;
  final String categoryId;

  /// How many people the official text gives this post.
  final int seats;

  Map<String, Object?> toMap() => {
    'id': id,
    'titleFr': titleFr,
    'titleAr': titleAr,
    'categoryId': categoryId,
    'seats': seats,
  };
  factory Post.fromMap(Map<String, Object?> m) => Post(
    id: m['id'] as String,
    titleFr: m['titleFr'] as String,
    titleAr: m['titleAr'] as String,
    categoryId: m['categoryId'] as String,
    seats: (m['seats'] as num?)?.toInt() ?? 1,
  );
}

/// A member of staff, as shown in the directory.
@immutable
class Person {
  const Person({
    required this.id,
    required this.fullName,
    required this.titleFr,
    required this.titleAr,
    required this.categoryId,
    required this.role,
    this.directorateId,
    this.postId,
    this.attachedTo,
    this.photoUrl,
    this.office,
    this.extension,
    this.canBeSummoned = true,
    this.active = true,
    this.version,
  });

  final String id;

  /// Which state of the record this is, when the server counts them: an edit
  /// made on an old one is refused instead of undoing someone else's.
  final int? version;
  final String fullName;
  final String titleFr;
  final String titleAr;
  final String categoryId;
  final Role role;
  final String? directorateId;

  /// The post of the official organigramme this person holds, if any.
  final String? postId;

  /// The office an adviser works for ('minister' or 'sg').
  final String? attachedTo;
  final String? photoUrl;
  final String? office;
  final String? extension;
  final bool canBeSummoned;
  final bool active;

  /// Initials shown until a photo is uploaded: first letters of the first
  /// and last words, ignoring "Ould" / "Mint" particles.
  String get initials => initialsOf(fullName);

  Person copyWith({
    String? photoUrl,
    bool? active,
    String? titleFr,
    String? titleAr,
    String? categoryId,
    String? directorateId,
    String? attachedTo,
  }) => Person(
    id: id,
    fullName: fullName,
    titleFr: titleFr ?? this.titleFr,
    titleAr: titleAr ?? this.titleAr,
    categoryId: categoryId ?? this.categoryId,
    role: role,
    directorateId: directorateId ?? this.directorateId,
    postId: postId,
    attachedTo: attachedTo ?? this.attachedTo,
    photoUrl: photoUrl ?? this.photoUrl,
    office: office,
    extension: extension,
    canBeSummoned: canBeSummoned,
    active: active ?? this.active,
    version: version,
  );

  Map<String, Object?> toMap() => {
    'fullName': fullName,
    'titleFr': titleFr,
    'titleAr': titleAr,
    'categoryId': categoryId,
    'role': role.name,
    'directorateId': directorateId,
    'postId': ?postId,
    'attachedTo': ?attachedTo,
    'photoUrl': photoUrl,
    'office': office,
    'extension': extension,
    'canBeSummoned': canBeSummoned,
    'active': active,
  };

  factory Person.fromMap(String id, Map<String, Object?> m) => Person(
    id: id,
    fullName: m['fullName'] as String,
    titleFr: m['titleFr'] as String,
    titleAr: m['titleAr'] as String,
    categoryId: m['categoryId'] as String,
    role: Role.values.byName(m['role'] as String),
    directorateId: m['directorateId'] as String?,
    postId: m['postId'] as String?,
    attachedTo: m['attachedTo'] as String?,
    photoUrl: m['photoUrl'] as String?,
    office: m['office'] as String?,
    extension: m['extension'] as String?,
    canBeSummoned: (m['canBeSummoned'] as bool?) ?? true,
    active: (m['active'] as bool?) ?? true,
    version: (m['version'] as num?)?.toInt(),
  );
}

/// How the Minister is alerted when a visitor of a category arrives.
enum AlertStyle { standard, priority, special }

/// Visitor category (Diplomat, VIP, Citizen…), managed by the super-admin.
/// The secretary picks one when registering a visitor; it decides the alert.
@immutable
class VisitorCategory {
  const VisitorCategory({
    required this.id,
    required this.nameFr,
    required this.nameAr,
    required this.priority,
    required this.alert,
    this.sound = 'standard',
    this.bypassDoNotDisturb = false,
    this.notifySecretariatOnReschedule = false,
    this.needsDetail = false,
  });

  final String id;
  final String nameFr;
  final String nameAr;

  /// 1 (lowest) to 5 (highest). Decides the default place in the queue.
  final int priority;
  final AlertStyle alert;
  final String sound;
  final bool bypassDoNotDisturb;
  final bool notifySecretariatOnReschedule;

  /// The secretary types who the visitor is (« Autre »).
  final bool needsDetail;

  Map<String, Object?> toMap() => {
    'nameFr': nameFr,
    'nameAr': nameAr,
    'priority': priority,
    'alert': alert.name,
    'sound': sound,
    'bypassDoNotDisturb': bypassDoNotDisturb,
    'notifySecretariatOnReschedule': notifySecretariatOnReschedule,
    if (needsDetail) 'needsDetail': true,
  };

  factory VisitorCategory.fromMap(String id, Map<String, Object?> m) =>
      VisitorCategory(
        id: id,
        nameFr: m['nameFr'] as String,
        nameAr: m['nameAr'] as String,
        priority: (m['priority'] as num).toInt(),
        alert: AlertStyle.values.byName(m['alert'] as String),
        sound: (m['sound'] as String?) ?? 'standard',
        bypassDoNotDisturb: (m['bypassDoNotDisturb'] as bool?) ?? false,
        notifySecretariatOnReschedule:
            (m['notifySecretariatOnReschedule'] as bool?) ?? false,
        needsDetail: (m['needsDetail'] as bool?) ?? false,
      );
}

/// The signed-in user.
@immutable
class AppUser {
  const AppUser({
    required this.uid,
    required this.personId,
    required this.displayName,
    required this.initials,
    required this.role,
    this.email,
  });

  final String uid;
  final String personId;
  final String displayName;
  final String initials;
  final Role role;

  /// Null for a tablet's account.
  final String? email;
}

/// The person a tablet or phone is assigned to. Lets the device sign in with
/// a 4-digit PIN instead of a password. Set when the device is enrolled.
@immutable
class DeviceProfile {
  const DeviceProfile({
    required this.personId,
    required this.displayName,
    required this.initials,
    this.authEmail,
  });

  final String personId;
  final String displayName;
  final String initials;

  /// Internal sign-in identity of the device account (never shown).
  final String? authEmail;

  Map<String, Object?> toMap() => {
    'personId': personId,
    'displayName': displayName,
    'initials': initials,
    'authEmail': authEmail,
  };
  factory DeviceProfile.fromMap(Map<String, Object?> m) => DeviceProfile(
    personId: m['personId'] as String,
    displayName: m['displayName'] as String,
    initials: m['initials'] as String,
    authEmail: m['authEmail'] as String?,
  );
}

enum AccountKind { device, dashboard }

/// An account as the super-admin sees it in the dashboard.
@immutable
class Account {
  const Account({
    required this.uid,
    required this.displayName,
    required this.initials,
    required this.role,
    required this.kind,
    this.personId,
    this.email,
    this.enrolmentCode,
  });

  final String uid;
  final String displayName;
  final String initials;
  final Role role;
  final AccountKind kind;
  final String? personId;

  /// Sign-in e-mail of a dashboard account.
  final String? email;

  /// Code typed once on a tablet to assign it to this person.
  final String? enrolmentCode;
}

DateTime? _date(Object? v) => switch (v) {
  null => null,
  DateTime d => d,
  int ms => DateTime.fromMillisecondsSinceEpoch(ms),
  // The server writes UTC; the screens show the time of the ministry.
  String s => DateTime.tryParse(s)?.toLocal(),
  // Firestore Timestamp, without importing Firestore here.
  _ => (v as dynamic).toDate() as DateTime,
};

/// What is in the agenda. Everything but a visit is an event the head of
/// the office goes to.
enum EventKind {
  visit,
  mission,
  protocol,
  ceremony,
  outsideMeeting;

  bool get isVisit => this == visit;
}

enum AppointmentStatus { scheduled, done, cancelled }

/// An appointment in the minister's agenda. Created by the secretariat or
/// by the minister ("donner un rendez-vous").
@immutable
class Appointment {
  const Appointment({
    required this.id,
    required this.hostId,
    required this.visitorName,
    required this.categoryId,
    required this.start,
    this.minutes = 30,
    this.organisation,
    this.subject,
    this.location,
    this.status = AppointmentStatus.scheduled,
    this.rescheduledFrom,
    this.createdBy,
    this.audienceId,
    this.onWall = false,
    this.seriesId,
    this.version,
    this.categoryDetail,
    this.kind = EventKind.visit,
    this.urgent = false,
    this.speechWanted = false,
    this.notes,
  });

  final String id;

  /// Which state of the record this is, when the server counts them: an edit
  /// made on an old one is refused instead of undoing someone else's.
  final int? version;

  /// A visit, or something the head of the office goes to: then
  /// [visitorName] is its title and [categoryId] is empty.
  final EventKind kind;
  final bool urgent;

  /// The head speaks there: the writer is expected to send the speech.
  final bool speechWanted;

  /// Practical notes for the office (convoy, dress, protocol).
  final String? notes;

  /// Who the visitor is, typed when the category asks for it (« Autre »).
  final String? categoryDetail;

  /// Shared by every appointment of a repeated series, so the series can
  /// be changed or cancelled at once.
  final String? seriesId;

  /// Shown in the lobby's « Programme du jour » (wall screen). Off by
  /// default: the agenda stays private unless the secretariat says so.
  final bool onWall;

  /// Person whose agenda this is (the minister in the pilot).
  final String hostId;
  final String visitorName;
  final String? organisation;
  final String categoryId;
  final String? subject;
  final String? location;
  final DateTime start;
  final int minutes;
  final AppointmentStatus status;

  /// Previous start time, kept when the appointment was moved.
  final DateTime? rescheduledFrom;
  final String? createdBy;

  /// The audience request this appointment answers, if any.
  final String? audienceId;

  DateTime get end => start.add(Duration(minutes: minutes));
  bool get isActive => status == AppointmentStatus.scheduled;

  Appointment copyWith({
    String? categoryDetail,
    String? id,
    String? visitorName,
    String? organisation,
    String? categoryId,
    String? subject,
    String? location,
    DateTime? start,
    int? minutes,
    AppointmentStatus? status,
    DateTime? rescheduledFrom,
    bool? onWall,
    String? seriesId,
    EventKind? kind,
    bool? urgent,
    bool? speechWanted,
    String? notes,
  }) => Appointment(
    id: id ?? this.id,
    seriesId: seriesId ?? this.seriesId,
    hostId: hostId,
    visitorName: visitorName ?? this.visitorName,
    organisation: organisation ?? this.organisation,
    categoryId: categoryId ?? this.categoryId,
    subject: subject ?? this.subject,
    location: location ?? this.location,
    start: start ?? this.start,
    minutes: minutes ?? this.minutes,
    status: status ?? this.status,
    rescheduledFrom: rescheduledFrom ?? this.rescheduledFrom,
    createdBy: createdBy,
    audienceId: audienceId,
    onWall: onWall ?? this.onWall,
    version: version,
    categoryDetail: categoryDetail ?? this.categoryDetail,
    kind: kind ?? this.kind,
    urgent: urgent ?? this.urgent,
    speechWanted: speechWanted ?? this.speechWanted,
    notes: notes ?? this.notes,
  );

  Map<String, Object?> toMap() => {
    'hostId': hostId,
    'visitorName': visitorName,
    if (onWall) 'onWall': true,
    'organisation': organisation,
    'categoryId': categoryId,
    'categoryDetail': ?categoryDetail,
    'subject': subject,
    'location': location,
    'start': start,
    'minutes': minutes,
    'status': status.name,
    'rescheduledFrom': rescheduledFrom,
    'createdBy': createdBy,
    'audienceId': ?audienceId,
    'seriesId': ?seriesId,
    if (kind != EventKind.visit) 'kind': kind.name,
    if (urgent) 'urgent': true,
    if (speechWanted) 'speechWanted': true,
    'notes': ?notes,
  };

  factory Appointment.fromMap(String id, Map<String, Object?> m) => Appointment(
    id: id,
    hostId: m['hostId'] as String,
    visitorName: m['visitorName'] as String,
    organisation: m['organisation'] as String?,
    categoryId: m['categoryId'] as String,
    subject: m['subject'] as String?,
    location: m['location'] as String?,
    start: _date(m['start'])!,
    minutes: (m['minutes'] as num?)?.toInt() ?? 30,
    status: AppointmentStatus.values.byName(
      (m['status'] as String?) ?? 'scheduled',
    ),
    rescheduledFrom: _date(m['rescheduledFrom']),
    createdBy: m['createdBy'] as String?,
    audienceId: m['audienceId'] as String?,
    onWall: m['onWall'] == true,
    seriesId: m['seriesId'] as String?,
    version: (m['version'] as num?)?.toInt(),
    categoryDetail: m['categoryDetail'] as String?,
    kind: EventKind.values.asNameMap()[m['kind']] ?? EventKind.visit,
    urgent: m['urgent'] == true,
    speechWanted: m['speechWanted'] == true,
    notes: m['notes'] as String?,
  );
}

enum VisitStatus { waiting, withHost, done, left }

/// A visitor who has arrived and is registered at reception.
@immutable
class Visit {
  const Visit({
    required this.id,
    required this.hostId,
    required this.visitorName,
    required this.categoryId,
    required this.arrivedAt,
    required this.rank,
    this.organisation,
    this.purpose,
    this.appointmentId,
    this.status = VisitStatus.waiting,
    this.admittedAt,
    this.registeredBy,
    this.photo,
    this.delegation = const [],
    this.categoryDetail,
    this.ticket,
    this.urgent = false,
  });

  final String id;
  final String hostId;
  final String visitorName;

  /// Who the visitor is, typed when the category asks for it (« Autre »).
  final String? categoryDetail;

  /// Cannot wait: said loudly, whatever the category.
  final bool urgent;

  /// The visitor's number of the day, when the server gives it.
  final int? ticket;

  /// Portrait taken at the desk (VIPs and diplomats), as a data URI.
  final String? photo;

  /// The people who came with the visitor (protocol extras).
  final List<DelegationMember> delegation;
  final String? organisation;
  final String categoryId;
  final String? purpose;

  /// The appointment this visit belongs to, if the visitor had one.
  final String? appointmentId;
  final DateTime arrivedAt;
  final DateTime? admittedAt;
  final VisitStatus status;

  /// Place in the waiting queue: lower comes first. A double so that moving
  /// one visitor only rewrites that visitor.
  final double rank;
  final String? registeredBy;

  Visit copyWith({VisitStatus? status, double? rank, DateTime? admittedAt}) =>
      Visit(
        id: id,
        hostId: hostId,
        visitorName: visitorName,
        organisation: organisation,
        categoryId: categoryId,
        purpose: purpose,
        appointmentId: appointmentId,
        arrivedAt: arrivedAt,
        admittedAt: admittedAt ?? this.admittedAt,
        status: status ?? this.status,
        rank: rank ?? this.rank,
        registeredBy: registeredBy,
        photo: photo,
        delegation: delegation,
        categoryDetail: categoryDetail,
        ticket: ticket,
        urgent: urgent,
      );

  Map<String, Object?> toMap() => {
    'hostId': hostId,
    'visitorName': visitorName,
    if (photo != null) 'photo': photo,
    if (delegation.isNotEmpty)
      'delegation': [for (final d in delegation) d.toMap()],
    'organisation': organisation,
    'categoryId': categoryId,
    'categoryDetail': ?categoryDetail,
    'purpose': purpose,
    'appointmentId': appointmentId,
    'arrivedAt': arrivedAt,
    'admittedAt': admittedAt,
    'status': status.name,
    'rank': rank,
    if (urgent) 'urgent': true,
    'registeredBy': registeredBy,
  };

  factory Visit.fromMap(String id, Map<String, Object?> m) => Visit(
    id: id,
    hostId: m['hostId'] as String,
    visitorName: m['visitorName'] as String,
    organisation: m['organisation'] as String?,
    categoryId: m['categoryId'] as String,
    purpose: m['purpose'] as String?,
    appointmentId: m['appointmentId'] as String?,
    arrivedAt: _date(m['arrivedAt'])!,
    admittedAt: _date(m['admittedAt']),
    status: VisitStatus.values.byName((m['status'] as String?) ?? 'waiting'),
    rank: (m['rank'] as num).toDouble(),
    registeredBy: m['registeredBy'] as String?,
    photo: m['photo'] as String?,
    categoryDetail: m['categoryDetail'] as String?,
    ticket: (m['ticket'] as num?)?.toInt(),
    urgent: m['urgent'] == true,
    delegation: [
      for (final d in (m['delegation'] as List?) ?? const [])
        DelegationMember.fromMap(Map<String, Object?>.from(d as Map)),
    ],
  );
}

enum NoticeKind {
  rescheduled,
  cancelled,

  /// The minister or SG hands an item to their desk (« Confier au
  /// secrétariat »): [Notice.visitorName] holds its title, [Notice.link]
  /// the page that handles it, [Notice.note] their words.
  delegated,

  /// Someone else (the desk, the super-admin) put an appointment in the
  /// minister's or SG's agenda. Moves and cancellations by others reuse
  /// [rescheduled] and [cancelled], addressed to the principal.
  added,

  /// A speech is ready for the event named by [Notice.visitorName];
  /// [Notice.note] is the file's name.
  speechAdded,

  /// The event starts soon and its speech has not come.
  speechMissing;

  bool get isSpeech => this == speechAdded || this == speechMissing;
}

/// A message for a group of people shown in the bell panel, for example
/// "the minister moved the appointment with the ambassador".
@immutable
class Notice {
  const Notice({
    required this.id,
    required this.kind,
    required this.audience,
    required this.createdAt,
    required this.visitorName,
    this.categoryId,
    this.appointmentId,
    this.from,
    this.to,
    this.read = false,
    this.note,
    this.link,
    this.urgent = false,
  });

  final String id;
  final NoticeKind kind;

  /// Delegated items: a short note, and the page to open (e.g. /folders).
  final String? note;
  final String? link;

  /// Role that sees it.
  final Role audience;
  final DateTime createdAt;
  final String visitorName;
  final String? categoryId;
  final String? appointmentId;
  final DateTime? from;
  final DateTime? to;
  final bool read;

  /// Rings; the others wait quietly in the bell.
  final bool urgent;

  Map<String, Object?> toMap() => {
    'kind': kind.name,
    'audience': audience.name,
    'createdAt': createdAt,
    'visitorName': visitorName,
    'categoryId': categoryId,
    'appointmentId': appointmentId,
    'from': from,
    'to': to,
    'read': read,
    if (note != null) 'note': note,
    if (link != null) 'link': link,
    if (urgent) 'urgent': true,
  };

  factory Notice.fromMap(String id, Map<String, Object?> m) => Notice(
    id: id,
    kind: NoticeKind.values.byName(m['kind'] as String),
    audience: Role.values.byName(m['audience'] as String),
    createdAt: _date(m['createdAt'])!,
    visitorName: m['visitorName'] as String,
    categoryId: m['categoryId'] as String?,
    appointmentId: m['appointmentId'] as String?,
    from: _date(m['from']),
    to: _date(m['to']),
    read: (m['read'] as bool?) ?? false,
    note: m['note'] as String?,
    link: m['link'] as String?,
    urgent: m['urgent'] == true,
  );
}

enum SummonUrgency { normal, urgent, immediate }

enum SummonStatus {
  /// Sent, not yet answered.
  sent,

  /// "J'arrive".
  coming,

  /// "Dans 10 minutes".
  delayed,

  /// "Indisponible".
  unavailable,

  /// The person is in the minister's office.
  arrived,

  /// Withdrawn by the minister.
  cancelled,
}

/// The minister (or the secretariat on the minister's behalf) calls a member
/// of staff to the office.
@immutable
class Summon {
  const Summon({
    required this.id,
    this.hostId = 'minister',
    required this.toPersonId,
    required this.toName,
    required this.fromName,
    required this.urgency,
    required this.createdAt,
    this.note,
    this.status = SummonStatus.sent,
    this.respondedAt,
    this.etaMinutes,
    this.toDesk = false,
  });

  final String id;

  /// Whose office it belongs to: 'minister' or 'sg'.
  final String hostId;
  final String toPersonId;

  /// « Faire venir » the office's own secretariat: rings on the desk,
  /// whoever sits there; [toPersonId] is then empty.
  final bool toDesk;
  final String toName;
  final String fromName;
  final SummonUrgency urgency;
  final String? note;
  final DateTime createdAt;
  final SummonStatus status;
  final DateTime? respondedAt;
  final int? etaMinutes;

  /// Is it [me] who is called?
  bool isFor(AppUser? me) =>
      me != null &&
      (toDesk
          ? me.role.isDesk && me.role.office?.hostId == hostId
          : toPersonId.isNotEmpty && toPersonId == me.personId);

  bool get isOpen =>
      status == SummonStatus.sent ||
      status == SummonStatus.coming ||
      status == SummonStatus.delayed;

  Map<String, Object?> toMap() => {
    'hostId': hostId,
    'toPersonId': toPersonId,
    'toName': toName,
    'fromName': fromName,
    'urgency': urgency.name,
    'note': note,
    'createdAt': createdAt,
    'status': status.name,
    'respondedAt': respondedAt,
    'etaMinutes': etaMinutes,
    if (toDesk) 'toDesk': true,
  };

  factory Summon.fromMap(String id, Map<String, Object?> m) => Summon(
    id: id,
    hostId: (m['hostId'] as String?) ?? 'minister',
    toPersonId: (m['toPersonId'] as String?) ?? '',
    toDesk: m['toDesk'] == true,
    toName: m['toName'] as String,
    fromName: (m['fromName'] as String?) ?? '',
    urgency: SummonUrgency.values.byName(m['urgency'] as String),
    note: m['note'] as String?,
    createdAt: _date(m['createdAt'])!,
    status: SummonStatus.values.byName((m['status'] as String?) ?? 'sent'),
    respondedAt: _date(m['respondedAt']),
    etaMinutes: (m['etaMinutes'] as num?)?.toInt(),
  );

  Summon copyWith({
    String? id,
    String? hostId,
    SummonStatus? status,
    DateTime? respondedAt,
    int? etaMinutes,
  }) => Summon(
    id: id ?? this.id,
    hostId: hostId ?? this.hostId,
    toPersonId: toPersonId,
    toDesk: toDesk,
    toName: toName,
    fromName: fromName,
    urgency: urgency,
    note: note,
    createdAt: createdAt,
    status: status ?? this.status,
    respondedAt: respondedAt ?? this.respondedAt,
    etaMinutes: etaMinutes ?? this.etaMinutes,
  );
}

/// Where a member of staff is, set by themselves from "Mon espace".
enum Presence { office, meeting, away }

/// A new portrait sent by a member of staff, waiting for the secretariat.
@immutable
class PhotoRequest {
  const PhotoRequest({
    required this.personId,
    required this.personName,
    required this.photo,
    required this.requestedAt,
  });

  final String personId;
  final String personName;

  /// Data URI of the proposed portrait.
  final String photo;
  final DateTime requestedAt;

  Map<String, Object?> toMap() => {
    'personId': personId,
    'personName': personName,
    'photo': photo,
    'requestedAt': requestedAt,
  };

  factory PhotoRequest.fromMap(Map<String, Object?> m) => PhotoRequest(
    personId: m['personId'] as String,
    personName: (m['personName'] as String?) ?? '',
    photo: m['photo'] as String,
    requestedAt: _date(m['requestedAt'])!,
  );
}

enum AudienceStatus {
  /// Waiting for the minister (or the secretariat).
  pending,

  /// Accepted: an appointment exists at [AudienceRequest.scheduledStart].
  accepted,

  /// Another time was proposed; the requester confirms or asks again.
  proposed,
  declined,

  /// Withdrawn by the requester.
  cancelled,
}

/// A member of staff asks to see the minister.
@immutable
class AudienceRequest {
  const AudienceRequest({
    required this.id,
    this.hostId = 'minister',
    required this.fromUid,
    required this.fromPersonId,
    required this.fromName,
    required this.fromTitleFr,
    required this.fromTitleAr,
    required this.subject,
    required this.minutes,
    required this.createdAt,
    this.urgent = false,
    this.preferred = const [],
    this.requesterNote,
    this.status = AudienceStatus.pending,
    this.scheduledStart,
    this.note,
    this.decidedBy,
    this.decidedAt,
    this.appointmentId,
    this.kind = RequestKind.audience,
    this.organIds = const [],
    this.attendeeIds = const [],
    this.meetingId,
  });

  /// An audience with the minister, or a meeting to convene.
  final RequestKind kind;

  /// Meeting requests: bodies under supervision and staff to invite.
  final List<String> organIds;
  final List<String> attendeeIds;

  /// The meeting created when a meeting request is accepted.
  final String? meetingId;

  bool get isMeeting => kind == RequestKind.meeting;

  final String id;

  /// Whose office it belongs to: 'minister' or 'sg'.
  final String hostId;
  final String fromUid;
  final String fromPersonId;
  final String fromName;
  final String fromTitleFr;
  final String fromTitleAr;
  final String subject;
  final bool urgent;
  final int minutes;

  /// Times that suit the requester (one or two).
  final List<DateTime> preferred;

  /// Message from the requester when asking for another time.
  final String? requesterNote;
  final DateTime createdAt;
  final AudienceStatus status;

  /// Time of the accepted appointment, or the time proposed.
  final DateTime? scheduledStart;

  /// Optional note from the minister or the secretariat.
  final String? note;
  final String? decidedBy;
  final DateTime? decidedAt;
  final String? appointmentId;

  bool get isOpen =>
      status == AudienceStatus.pending || status == AudienceStatus.proposed;

  AudienceRequest copyWith({
    String? id,
    String? hostId,
    AudienceStatus? status,
    DateTime? scheduledStart,
    String? note,
    String? decidedBy,
    DateTime? decidedAt,
    String? appointmentId,
    List<DateTime>? preferred,
    String? requesterNote,
    String? meetingId,
  }) => AudienceRequest(
    id: id ?? this.id,
    hostId: hostId ?? this.hostId,
    kind: kind,
    organIds: organIds,
    attendeeIds: attendeeIds,
    meetingId: meetingId ?? this.meetingId,
    fromUid: fromUid,
    fromPersonId: fromPersonId,
    fromName: fromName,
    fromTitleFr: fromTitleFr,
    fromTitleAr: fromTitleAr,
    subject: subject,
    urgent: urgent,
    minutes: minutes,
    preferred: preferred ?? this.preferred,
    requesterNote: requesterNote ?? this.requesterNote,
    createdAt: createdAt,
    status: status ?? this.status,
    scheduledStart: scheduledStart ?? this.scheduledStart,
    note: note ?? this.note,
    decidedBy: decidedBy ?? this.decidedBy,
    decidedAt: decidedAt ?? this.decidedAt,
    appointmentId: appointmentId ?? this.appointmentId,
  );

  Map<String, Object?> toMap() => {
    'hostId': hostId,
    'fromUid': fromUid,
    'fromPersonId': fromPersonId,
    'fromName': fromName,
    'fromTitleFr': fromTitleFr,
    'fromTitleAr': fromTitleAr,
    'subject': subject,
    'urgent': urgent,
    'minutes': minutes,
    'preferred': preferred,
    'requesterNote': requesterNote,
    'createdAt': createdAt,
    'status': status.name,
    'scheduledStart': scheduledStart,
    'note': note,
    'decidedBy': decidedBy,
    'decidedAt': decidedAt,
    'appointmentId': appointmentId,
    'kind': kind.name,
    'organIds': organIds,
    'attendeeIds': attendeeIds,
    'meetingId': meetingId,
  };

  factory AudienceRequest.fromMap(
    String id,
    Map<String, Object?> m,
  ) => AudienceRequest(
    id: id,
    hostId: (m['hostId'] as String?) ?? 'minister',
    fromUid: m['fromUid'] as String,
    fromPersonId: m['fromPersonId'] as String,
    fromName: m['fromName'] as String,
    fromTitleFr: (m['fromTitleFr'] as String?) ?? '',
    fromTitleAr: (m['fromTitleAr'] as String?) ?? '',
    subject: m['subject'] as String,
    urgent: (m['urgent'] as bool?) ?? false,
    minutes: (m['minutes'] as num?)?.toInt() ?? 30,
    preferred: [
      for (final p in (m['preferred'] as List?) ?? const []) _date(p)!,
    ],
    requesterNote: m['requesterNote'] as String?,
    createdAt: _date(m['createdAt'])!,
    status: AudienceStatus.values.byName((m['status'] as String?) ?? 'pending'),
    scheduledStart: _date(m['scheduledStart']),
    note: m['note'] as String?,
    decidedBy: m['decidedBy'] as String?,
    decidedAt: _date(m['decidedAt']),
    appointmentId: m['appointmentId'] as String?,
    kind: m['kind'] == 'meeting' ? RequestKind.meeting : RequestKind.audience,
    organIds: [for (final o in (m['organIds'] as List?) ?? const []) '$o'],
    attendeeIds: [
      for (final o in (m['attendeeIds'] as List?) ?? const []) '$o',
    ],
    meetingId: m['meetingId'] as String?,
  );
}

enum RequestKind { audience, meeting }

enum InstructionPriority { normal, high, urgent }

enum InstructionStatus {
  /// Sent, not yet acknowledged.
  sent,
  acknowledged,
  inProgress,
  blocked,

  /// Reported done by the person; waits for validation.
  done,
  validated,
  cancelled,
}

/// One recording of a spoken instruction: its address and its length.
typedef Recording = ({String file, int seconds});

/// An instruction from the minister to one member of staff. An instruction
/// to several people is one record per person, sharing a [groupId].
@immutable
class Instruction {
  const Instruction({
    required this.id,
    this.hostId = 'minister',
    required this.groupId,
    required this.title,
    required this.toPersonId,
    required this.toName,
    required this.fromName,
    required this.createdAt,
    this.details,
    this.priority = InstructionPriority.normal,
    this.dueAt,
    this.status = InstructionStatus.sent,
    this.progressNote,
    this.reviewNote,
    this.updatedAt,
    this.recordings = const [],
  });

  final String id;

  /// Whose office it belongs to: 'minister' or 'sg'.
  final String hostId;
  final String groupId;
  final String title;
  final String? details;
  final String toPersonId;
  final String toName;
  final String fromName;
  final InstructionPriority priority;
  final DateTime? dueAt;
  final DateTime createdAt;
  final InstructionStatus status;

  /// Latest word from the person (progress, blocking reason, result).
  final String? progressNote;

  /// Why it was sent back, from the minister or the secretariat.
  final String? reviewNote;
  final DateTime? updatedAt;

  /// What was spoken, in order. [title] is then optional (empty).
  final List<Recording> recordings;

  bool get isOpen =>
      status != InstructionStatus.validated &&
      status != InstructionStatus.cancelled &&
      status != InstructionStatus.done;

  bool isLate(DateTime now) => isOpen && dueAt != null && dueAt!.isBefore(now);

  Instruction copyWith({
    String? id,
    String? hostId,
    InstructionStatus? status,
    String? progressNote,
    String? reviewNote,
    DateTime? updatedAt,
  }) => Instruction(
    id: id ?? this.id,
    hostId: hostId ?? this.hostId,
    groupId: groupId,
    title: title,
    details: details,
    toPersonId: toPersonId,
    toName: toName,
    fromName: fromName,
    priority: priority,
    dueAt: dueAt,
    createdAt: createdAt,
    status: status ?? this.status,
    progressNote: progressNote ?? this.progressNote,
    reviewNote: reviewNote ?? this.reviewNote,
    updatedAt: updatedAt ?? this.updatedAt,
    recordings: recordings,
  );

  Map<String, Object?> toMap() => {
    'hostId': hostId,
    'groupId': groupId,
    'title': title,
    'details': details,
    'toPersonId': toPersonId,
    'toName': toName,
    'fromName': fromName,
    'priority': priority.name,
    'dueAt': dueAt,
    'createdAt': createdAt,
    'status': status.name,
    'progressNote': progressNote,
    'reviewNote': reviewNote,
    'updatedAt': updatedAt,
    'recordings': [
      for (final r in recordings) {'file': r.file, 'seconds': r.seconds},
    ],
  };

  factory Instruction.fromMap(String id, Map<String, Object?> m) => Instruction(
    id: id,
    hostId: (m['hostId'] as String?) ?? 'minister',
    groupId: (m['groupId'] as String?) ?? id,
    title: (m['title'] as String?) ?? '',
    details: m['details'] as String?,
    toPersonId: m['toPersonId'] as String,
    toName: m['toName'] as String,
    fromName: (m['fromName'] as String?) ?? '',
    priority: InstructionPriority.values.byName(
      (m['priority'] as String?) ?? 'normal',
    ),
    dueAt: _date(m['dueAt']),
    createdAt: _date(m['createdAt'])!,
    status: InstructionStatus.values.byName((m['status'] as String?) ?? 'sent'),
    progressNote: m['progressNote'] as String?,
    reviewNote: m['reviewNote'] as String?,
    updatedAt: _date(m['updatedAt']),
    recordings: [
      for (final r in (m['recordings'] as List?) ?? const [])
        (
          file: (r as Map)['file'] as String,
          seconds: (r['seconds'] as num).toInt(),
        ),
      // Sent before one instruction could hold several.
      if (m['voice'] case final String file)
        (file: file, seconds: (m['voiceSeconds'] as num?)?.toInt() ?? 0),
    ],
  );
}

// ---- Courrier à signer ----------------------------------------------------

/// How fast the minister should sign a folder.
enum FolderPriority { normal, urgent, veryUrgent }

enum FolderStatus {
  /// On the minister's desk, waiting for the signature.
  waiting,

  /// Signed on paper; the secretariat still has it.
  signed,

  /// Sent back unsigned, with the minister's remark.
  returned,

  /// Given back to the directorate that sent it.
  handedBack,
}

/// A paper parapheur (folder of documents to sign). The minister signs on
/// paper; the app only follows where the folder is and reminds him of it.
@immutable
class SignFolder {
  const SignFolder({
    required this.id,
    this.hostId = 'minister',
    required this.subject,
    required this.fromDirectorateId,
    required this.fromNameFr,
    required this.fromNameAr,
    required this.receivedAt,
    required this.receivedBy,
    this.priority = FolderPriority.normal,
    this.dueAt,
    this.photo,
    this.note,
    this.status = FolderStatus.waiting,
    this.remark,
    this.decidedAt,
    this.wantedAt,
    this.broughtAt,
    this.handedBackAt,
    this.visaAt,
    this.visaBy,
    this.version,
  });

  final String id;

  /// Which state of the record this is, when the server counts them: an edit
  /// made on an old one is refused instead of undoing someone else's.
  final int? version;

  /// Whose office it belongs to: 'minister' or 'sg'.
  final String hostId;
  final String subject;

  /// The directorate that sent it (its people are told when it is ready).
  final String fromDirectorateId;
  final String fromNameFr;
  final String fromNameAr;
  final FolderPriority priority;
  final DateTime? dueAt;

  /// Photo of the first page (JPEG data URI), to recognise the folder.
  final String? photo;

  /// The secretariat's note for the minister.
  final String? note;
  final DateTime receivedAt;
  final String receivedBy;
  final FolderStatus status;

  /// Why the minister sent it back.
  final String? remark;
  final DateTime? decidedAt;

  /// The minister asked for the folder to be brought to him.
  final DateTime? wantedAt;
  final DateTime? broughtAt;
  final DateTime? handedBackAt;

  /// The SG approved it and sent it on to the minister.
  final DateTime? visaAt;
  final String? visaBy;

  bool get visaed => visaAt != null;

  String fromName(bool ar) => ar ? fromNameAr : fromNameFr;

  bool get isWaiting => status == FolderStatus.waiting;

  /// The minister is waiting for it to be brought.
  bool get isWanted =>
      isWaiting &&
      wantedAt != null &&
      (broughtAt == null || broughtAt!.isBefore(wantedAt!));

  /// Decided, but still at the secretariat.
  bool get toHandBack =>
      status == FolderStatus.signed || status == FolderStatus.returned;

  bool isLate(DateTime now) =>
      isWaiting && dueAt != null && dueAt!.isBefore(now);

  SignFolder copyWith({
    String? id,
    String? hostId,
    String? subject,
    String? fromDirectorateId,
    String? fromNameFr,
    String? fromNameAr,
    FolderPriority? priority,
    DateTime? Function()? dueAt,
    String? Function()? photo,
    String? Function()? note,
    FolderStatus? status,
    String? Function()? remark,
    DateTime? decidedAt,
    DateTime? wantedAt,
    DateTime? broughtAt,
    DateTime? handedBackAt,
    DateTime? visaAt,
    String? visaBy,
  }) => SignFolder(
    id: id ?? this.id,
    hostId: hostId ?? this.hostId,
    subject: subject ?? this.subject,
    fromDirectorateId: fromDirectorateId ?? this.fromDirectorateId,
    fromNameFr: fromNameFr ?? this.fromNameFr,
    fromNameAr: fromNameAr ?? this.fromNameAr,
    receivedAt: receivedAt,
    receivedBy: receivedBy,
    priority: priority ?? this.priority,
    dueAt: dueAt != null ? dueAt() : this.dueAt,
    photo: photo != null ? photo() : this.photo,
    note: note != null ? note() : this.note,
    status: status ?? this.status,
    remark: remark != null ? remark() : this.remark,
    decidedAt: decidedAt ?? this.decidedAt,
    wantedAt: wantedAt ?? this.wantedAt,
    broughtAt: broughtAt ?? this.broughtAt,
    handedBackAt: handedBackAt ?? this.handedBackAt,
    visaAt: visaAt ?? this.visaAt,
    visaBy: visaBy ?? this.visaBy,
    version: version,
  );

  Map<String, Object?> toMap() => {
    'hostId': hostId,
    'subject': subject,
    'fromDirectorateId': fromDirectorateId,
    'fromNameFr': fromNameFr,
    'fromNameAr': fromNameAr,
    'priority': priority.name,
    'dueAt': dueAt,
    'photo': photo,
    'note': note,
    'receivedAt': receivedAt,
    'receivedBy': receivedBy,
    'status': status.name,
    'remark': remark,
    'decidedAt': decidedAt,
    'wantedAt': wantedAt,
    'broughtAt': broughtAt,
    'handedBackAt': handedBackAt,
    'visaAt': visaAt,
    'visaBy': visaBy,
  };

  factory SignFolder.fromMap(String id, Map<String, Object?> m) => SignFolder(
    id: id,
    hostId: (m['hostId'] as String?) ?? 'minister',
    subject: (m['subject'] as String?) ?? '',
    fromDirectorateId: (m['fromDirectorateId'] as String?) ?? '',
    fromNameFr: (m['fromNameFr'] as String?) ?? '',
    fromNameAr: (m['fromNameAr'] as String?) ?? '',
    priority: FolderPriority.values.byName(
      (m['priority'] as String?) ?? 'normal',
    ),
    dueAt: _date(m['dueAt']),
    photo: m['photo'] as String?,
    note: m['note'] as String?,
    receivedAt: _date(m['receivedAt']) ?? DateTime(2000),
    receivedBy: (m['receivedBy'] as String?) ?? '',
    status: FolderStatus.values.byName((m['status'] as String?) ?? 'waiting'),
    remark: m['remark'] as String?,
    decidedAt: _date(m['decidedAt']),
    wantedAt: _date(m['wantedAt']),
    broughtAt: _date(m['broughtAt']),
    handedBackAt: _date(m['handedBackAt']),
    visaAt: _date(m['visaAt']),
    visaBy: m['visaBy'] as String?,
    version: (m['version'] as num?)?.toInt(),
  );
}

/// Waiting folders first by priority, then deadline, then the oldest.
int compareFolders(SignFolder a, SignFolder b) {
  final p = b.priority.index.compareTo(a.priority.index);
  if (p != 0) return p;
  final ad = a.dueAt, bd = b.dueAt;
  if (ad != null && bd != null) {
    final d = ad.compareTo(bd);
    if (d != 0) return d;
  } else if (ad != null || bd != null) {
    return ad != null ? -1 : 1;
  }
  return a.receivedAt.compareTo(b.receivedAt);
}

// ---- Meetings -------------------------------------------------------------

/// An invitee's answer. Represented = someone attends in their place.
enum MeetingResponse { pending, present, absent, represented }

@immutable
class MeetingInvitee {
  const MeetingInvitee({
    required this.personId,
    required this.name,
    this.titleFr = '',
    this.titleAr = '',
    this.response = MeetingResponse.pending,
    this.delegate,
    this.respondedAt,
  });
  final String personId;
  final String name;
  final String titleFr;
  final String titleAr;
  final MeetingResponse response;

  /// Who comes instead, when [response] is represented.
  final String? delegate;
  final DateTime? respondedAt;

  MeetingInvitee answer(
    MeetingResponse r, {
    String? delegate,
    required DateTime at,
  }) => MeetingInvitee(
    personId: personId,
    name: name,
    titleFr: titleFr,
    titleAr: titleAr,
    response: r,
    delegate: r == MeetingResponse.represented ? delegate : null,
    respondedAt: at,
  );

  Map<String, Object?> toMap() => {
    'personId': personId,
    'name': name,
    'titleFr': titleFr,
    'titleAr': titleAr,
    'response': response.name,
    'delegate': delegate,
    'respondedAt': respondedAt,
  };

  factory MeetingInvitee.fromMap(Map<String, Object?> m) => MeetingInvitee(
    personId: m['personId'] as String,
    name: (m['name'] as String?) ?? '',
    titleFr: (m['titleFr'] as String?) ?? '',
    titleAr: (m['titleAr'] as String?) ?? '',
    response:
        MeetingResponse.values.asNameMap()[m['response']] ??
        MeetingResponse.pending,
    delegate: m['delegate'] as String?,
    respondedAt: _date(m['respondedAt']),
  );
}

/// A decision taken in a meeting. With a person, it can become an
/// instruction ([instructionId] once sent).
@immutable
class MeetingDecision {
  const MeetingDecision({
    required this.id,
    required this.text,
    this.personId,
    this.personName,
    this.dueAt,
    this.instructionId,
  });
  final String id;
  final String text;
  final String? personId;
  final String? personName;
  final DateTime? dueAt;
  final String? instructionId;

  MeetingDecision sent(String instructionId) => MeetingDecision(
    id: id,
    text: text,
    personId: personId,
    personName: personName,
    dueAt: dueAt,
    instructionId: instructionId,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'text': text,
    'personId': personId,
    'personName': personName,
    'dueAt': dueAt,
    'instructionId': instructionId,
  };

  factory MeetingDecision.fromMap(Map<String, Object?> m) => MeetingDecision(
    id: m['id'] as String,
    text: (m['text'] as String?) ?? '',
    personId: m['personId'] as String?,
    personName: m['personName'] as String?,
    dueAt: _date(m['dueAt']),
    instructionId: m['instructionId'] as String?,
  );
}

/// A meeting convened by the minister (or the secretariat for them).
@immutable
class Meeting {
  const Meeting({
    required this.id,
    this.hostId = 'minister',
    required this.title,
    required this.start,
    required this.minutes,
    required this.createdAt,
    required this.createdBy,
    this.agenda,
    this.location,
    this.invitees = const [],
    this.decisions = const [],
    this.cancelled = false,
    this.closedAt,
    this.organIds = const [],
    this.guests = const [],
    this.requestId,
    this.version,
    this.urgent = false,
    this.speechWanted = false,
  });

  final String id;

  /// Which state of the record this is, when the server counts them: an edit
  /// made on an old one is refused instead of undoing someone else's.
  final int? version;

  /// Whose office it belongs to: 'minister' or 'sg'.
  final String hostId;
  final String title;

  final bool urgent;

  /// The head speaks there: the writer is expected to send the speech.
  final bool speechWanted;

  /// Bodies under the ministry's supervision taking part.
  final List<String> organIds;

  /// People from outside the ministry (no app): the secretariat
  /// contacts them.
  final List<MeetingGuest> guests;

  /// The staff request this meeting came from, if any.
  final String? requestId;

  /// Points to discuss, one per line.
  final String? agenda;
  final String? location;
  final DateTime start;
  final int minutes;
  final DateTime createdAt;
  final String createdBy;
  final List<MeetingInvitee> invitees;
  final List<MeetingDecision> decisions;
  final bool cancelled;

  /// Set when the minutes are closed (decisions recorded).
  final DateTime? closedAt;

  DateTime get end => start.add(Duration(minutes: minutes));
  List<String> get inviteeIds => [for (final i in invitees) i.personId];
  bool isLive(DateTime now) =>
      !cancelled && !now.isBefore(start) && now.isBefore(end);
  bool isOver(DateTime now) => !cancelled && !now.isBefore(end);
  bool isUpcoming(DateTime now) => !cancelled && now.isBefore(start);

  MeetingInvitee? inviteeOf(String personId) =>
      invitees.where((i) => i.personId == personId).firstOrNull;

  int count(MeetingResponse r) => invitees.where((i) => i.response == r).length;

  Meeting copyWith({
    String? id,
    String? hostId,
    String? title,
    String? agenda,
    String? location,
    DateTime? start,
    int? minutes,
    List<MeetingInvitee>? invitees,
    List<MeetingDecision>? decisions,
    bool? cancelled,
    DateTime? closedAt,
    List<String>? organIds,
    List<MeetingGuest>? guests,
    bool? urgent,
    bool? speechWanted,
  }) => Meeting(
    id: id ?? this.id,
    hostId: hostId ?? this.hostId,
    organIds: organIds ?? this.organIds,
    guests: guests ?? this.guests,
    requestId: requestId,
    title: title ?? this.title,
    agenda: agenda ?? this.agenda,
    location: location ?? this.location,
    start: start ?? this.start,
    minutes: minutes ?? this.minutes,
    createdAt: createdAt,
    createdBy: createdBy,
    invitees: invitees ?? this.invitees,
    decisions: decisions ?? this.decisions,
    cancelled: cancelled ?? this.cancelled,
    closedAt: closedAt ?? this.closedAt,
    version: version,
    urgent: urgent ?? this.urgent,
    speechWanted: speechWanted ?? this.speechWanted,
  );

  Map<String, Object?> toMap() => {
    'hostId': hostId,
    'title': title,
    'agenda': agenda,
    'location': location,
    'start': start,
    'minutes': minutes,
    'createdAt': createdAt,
    'createdBy': createdBy,
    'invitees': [for (final i in invitees) i.toMap()],
    'inviteeIds': inviteeIds,
    'decisions': [for (final d in decisions) d.toMap()],
    'cancelled': cancelled,
    'closedAt': closedAt,
    'organIds': organIds,
    'guests': [for (final g in guests) g.toMap()],
    'requestId': requestId,
    if (urgent) 'urgent': true,
    if (speechWanted) 'speechWanted': true,
  };

  factory Meeting.fromMap(String id, Map<String, Object?> m) => Meeting(
    id: id,
    hostId: (m['hostId'] as String?) ?? 'minister',
    title: (m['title'] as String?) ?? '',
    agenda: m['agenda'] as String?,
    location: m['location'] as String?,
    start: _date(m['start'])!,
    minutes: (m['minutes'] as num?)?.toInt() ?? 60,
    createdAt: _date(m['createdAt']) ?? _date(m['start'])!,
    createdBy: (m['createdBy'] as String?) ?? '',
    invitees: [
      for (final i in (m['invitees'] as List?) ?? const [])
        MeetingInvitee.fromMap(Map<String, Object?>.from(i as Map)),
    ],
    decisions: [
      for (final d in (m['decisions'] as List?) ?? const [])
        MeetingDecision.fromMap(Map<String, Object?>.from(d as Map)),
    ],
    cancelled: (m['cancelled'] as bool?) ?? false,
    closedAt: _date(m['closedAt']),
    organIds: [for (final o in (m['organIds'] as List?) ?? const []) '$o'],
    guests: [
      for (final g in (m['guests'] as List?) ?? const [])
        MeetingGuest.fromMap(Map<String, Object?>.from(g as Map)),
    ],
    requestId: m['requestId'] as String?,
    version: (m['version'] as num?)?.toInt(),
    urgent: m['urgent'] == true,
    speechWanted: m['speechWanted'] == true,
  );
}

/// Someone from outside the ministry invited to a meeting, usually from a
/// body under supervision.
@immutable
class MeetingGuest {
  const MeetingGuest({
    required this.name,
    this.title,
    this.organId,
    this.phone,
  });
  final String name;
  final String? title;
  final String? organId;
  final String? phone;

  Map<String, Object?> toMap() => {
    'name': name,
    'title': title,
    'organId': organId,
    'phone': phone,
  };

  factory MeetingGuest.fromMap(Map<String, Object?> m) => MeetingGuest(
    name: (m['name'] as String?) ?? '',
    title: m['title'] as String?,
    organId: m['organId'] as String?,
    phone: m['phone'] as String?,
  );
}

/// A body under the ministry's supervision (organisme sous tutelle): the
/// press agency, a museum office, a library. Not staff: a card with its
/// head and contacts, managed by the secretariat.
@immutable
class Organ {
  const Organ({
    required this.id,
    required this.nameFr,
    required this.nameAr,
    this.shortName,
    this.headName,
    this.headTitle,
    this.phone,
    this.contacts = const [],
    this.active = true,
    this.version,
  });

  final String id;

  /// Which state of the record this is, when the server counts them: an edit
  /// made on an old one is refused instead of undoing someone else's.
  final int? version;
  final String nameFr;
  final String nameAr;

  /// Acronym shown on the card ("AMI").
  final String? shortName;
  final String? headName;
  final String? headTitle;
  final String? phone;
  final List<MeetingGuest> contacts;
  final bool active;

  String name(bool ar) => ar && nameAr.isNotEmpty ? nameAr : nameFr;

  /// Who is invited by default: the head, then the contacts.
  List<MeetingGuest> get people => [
    if (headName != null && headName!.isNotEmpty)
      MeetingGuest(
        name: headName!,
        title: headTitle,
        organId: id,
        phone: phone,
      ),
    for (final c in contacts)
      MeetingGuest(name: c.name, title: c.title, organId: id, phone: c.phone),
  ];

  String get monogram {
    final s = shortName?.trim();
    if (s != null && s.isNotEmpty) return s;
    final words = nameFr
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 3)
        .take(3);
    return words.map((w) => w[0].toUpperCase()).join();
  }

  Map<String, Object?> toMap() => {
    'nameFr': nameFr,
    'nameAr': nameAr,
    'shortName': shortName,
    'headName': headName,
    'headTitle': headTitle,
    'phone': phone,
    'contacts': [for (final c in contacts) c.toMap()],
    'active': active,
  };

  factory Organ.fromMap(String id, Map<String, Object?> m) => Organ(
    id: id,
    nameFr: (m['nameFr'] as String?) ?? '',
    nameAr: (m['nameAr'] as String?) ?? '',
    shortName: m['shortName'] as String?,
    headName: m['headName'] as String?,
    headTitle: m['headTitle'] as String?,
    phone: m['phone'] as String?,
    contacts: [
      for (final c in (m['contacts'] as List?) ?? const [])
        MeetingGuest.fromMap(Map<String, Object?>.from(c as Map)),
    ],
    active: (m['active'] as bool?) ?? true,
    version: (m['version'] as num?)?.toInt(),
  );
}

// ---------------------------------------------------------------------------
// Administration: audit log, office devices, settings.

/// What can be traced in the audit log, grouped by area.
enum AuditAction {
  appointmentSaved(AuditArea.agenda),
  appointmentMoved(AuditArea.agenda),
  appointmentCancelled(AuditArea.agenda),
  appointmentRestored(AuditArea.agenda),
  visitorRegistered(AuditArea.reception),
  visitorAdmitted(AuditArea.reception),
  queueReordered(AuditArea.reception),
  speechAdded(AuditArea.agenda),
  speechRemoved(AuditArea.agenda),
  summonSent(AuditArea.summons),
  summonWithdrawn(AuditArea.summons),
  audienceRequested(AuditArea.audiences),
  audienceAccepted(AuditArea.audiences),
  audienceProposed(AuditArea.audiences),
  audienceDeclined(AuditArea.audiences),
  instructionSent(AuditArea.instructions),
  instructionValidated(AuditArea.instructions),
  instructionSentBack(AuditArea.instructions),
  instructionWithdrawn(AuditArea.instructions),
  meetingConvened(AuditArea.meetings),
  meetingEdited(AuditArea.meetings),
  meetingCancelled(AuditArea.meetings),
  meetingClosed(AuditArea.meetings),
  decisionRecorded(AuditArea.meetings),
  decisionRemoved(AuditArea.meetings),
  meetingRequested(AuditArea.meetings),
  folderLogged(AuditArea.folders),
  folderEdited(AuditArea.folders),
  folderSigned(AuditArea.folders),
  folderVisaed(AuditArea.folders),
  folderReturned(AuditArea.folders),
  folderReopened(AuditArea.folders),
  folderWanted(AuditArea.folders),
  folderBrought(AuditArea.folders),
  folderHandedBack(AuditArea.folders),
  personSaved(AuditArea.directory),
  personArchived(AuditArea.directory),
  organSaved(AuditArea.directory),
  photoApproved(AuditArea.directory),
  photoRejected(AuditArea.directory),
  accountCreated(AuditArea.accounts),
  roleChanged(AuditArea.accounts),
  permissionsChanged(AuditArea.accounts),
  accountRevoked(AuditArea.accounts),
  secretChanged(AuditArea.accounts),
  secretReset(AuditArea.accounts),
  enrolmentCodeCreated(AuditArea.accounts),
  deviceEnrolled(AuditArea.accounts),
  deviceRemoved(AuditArea.accounts),
  categorySaved(AuditArea.settings),
  settingsChanged(AuditArea.settings);

  const AuditAction(this.area);
  final AuditArea area;
}

enum AuditArea {
  agenda,
  reception,
  summons,
  audiences,
  instructions,
  meetings,
  folders,
  directory,
  accounts,
  settings,
}

/// One line of the audit log: who did what, on what, when. Written once,
/// never changed.
@immutable
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.at,
    required this.action,
    required this.actorUid,
    required this.actorName,
    required this.target,
    this.detail,
  });

  final String id;
  final DateTime at;
  final AuditAction action;
  final String actorUid;
  final String actorName;

  /// What the action was about: a person, a visitor, a meeting title.
  final String target;
  final String? detail;

  Map<String, Object?> toMap() => {
    'at': at,
    'action': action.name,
    'area': action.area.name,
    'actorUid': actorUid,
    'actorName': actorName,
    'target': target,
    'detail': detail,
  };

  factory AuditEntry.fromMap(String id, Map<String, Object?> m) => AuditEntry(
    id: id,
    at: _date(m['at']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    action: AuditAction.values.firstWhere(
      (a) => a.name == m['action'],
      orElse: () => AuditAction.settingsChanged,
    ),
    actorUid: m['actorUid'] as String? ?? '',
    actorName: m['actorName'] as String? ?? '',
    target: m['target'] as String? ?? '',
    detail: m['detail'] as String?,
  );
}

/// An office tablet or phone, as it last reported itself.
@immutable
class DeviceStatus {
  const DeviceStatus({
    required this.uid,
    required this.name,
    required this.role,
    required this.lastSeen,
    this.personId,
    this.version,
    this.platform,
    this.locale,
  });

  final String uid;
  final String name;
  final Role role;
  final DateTime lastSeen;
  final String? personId;
  final String? version;
  final String? platform;
  final String? locale;

  /// Reports every minute while the app is open.
  bool isOnline(DateTime now) =>
      now.difference(lastSeen) < const Duration(minutes: 3);

  Map<String, Object?> toMap() => {
    'name': name,
    'role': role.name,
    'lastSeen': lastSeen,
    'personId': personId,
    'version': version,
    'platform': platform,
    'locale': locale,
  };

  factory DeviceStatus.fromMap(String uid, Map<String, Object?> m) =>
      DeviceStatus(
        uid: uid,
        name: m['name'] as String? ?? '',
        role: Role.values.firstWhere(
          (r) => r.name == m['role'],
          orElse: () => Role.director,
        ),
        lastSeen:
            _date(m['lastSeen']) ?? DateTime.fromMillisecondsSinceEpoch(0),
        personId: m['personId'] as String?,
        version: m['version'] as String?,
        platform: m['platform'] as String?,
        locale: m['locale'] as String?,
      );
}

/// Parts of the app a ministry can switch off in Paramètres. The core
/// (agenda, waiting room, summons, directory, notifications, Mon espace,
/// administration) is always there. Off = hidden everywhere, data kept.
enum AppModule {
  audiences,
  instructions,
  meetings,
  folders,
  brief,
  organs,
  sgOffice,
  performance,
  protocol,

  /// The lobby's wall screen: programme of the day, calls by number.
  wall,

  /// Speeches (PDF) attached to the events of the calendar.
  speeches,

  /// Voice calls between office tablets, over the local network.
  calls,

  /// « Parler »: spoken orders, for the Minister and the SG.
  spoken;

  /// The module a page belongs to, or null for a core page.
  static AppModule? ofPath(String path) => switch (path) {
    '/audiences' => audiences,
    '/instructions' => instructions,
    '/meetings' => meetings,
    '/folders' => folders,
    '/brief' => brief,
    '/admin/organs' || '/organs' => organs,
    '/performance' => performance,
    '/admin/protocol' || '/protocol' => protocol,
    '/wall' => wall,
    '/speeches' => speeches,
    '/calls' => calls,
    _ => null,
  };
}

/// One tap sets several switches.
enum ModulePack {
  essential({}),
  cabinet({AppModule.audiences, AppModule.instructions, AppModule.folders}),
  full({...AppModule.values});

  const ModulePack(this.on);
  final Set<AppModule> on;

  /// The pack these switches match exactly, if any.
  static ModulePack? of(Set<AppModule> on) {
    for (final p in values) {
      if (p.on.length == on.length && p.on.containsAll(on)) return p;
    }
    return null;
  }
}

/// Settings of the whole installation, set by the super-admin.
@immutable
class AppSettings {
  const AppSettings({
    this.ministryFr = 'Ministère de la Culture',
    this.ministryAr = 'وزارة الثقافة',
    this.rooms = const [],
    this.reminderMinutes = 10,
    this.voice = true,
    this.modulesOff = const {},
    this.prayerStart = 13 * 60 + 30,
    this.prayerEnd = 15 * 60,
    this.hijriAdjust = 0,
    this.protocolDays,
  });

  /// Friday prayer, in minutes after midnight: blocked in every agenda.
  final int prayerStart;
  final int prayerEnd;

  /// Days added to the computed (Umm al-Qura) Hijri date, so it follows the
  /// moon sighting announced in Mauritania (-2 to +2).
  final int hijriAdjust;

  /// The protocol calendar as edited by the super-admin; null means the
  /// built-in one.
  final List<ProtocolDay>? protocolDays;

  /// Switched-off modules (empty: everything on, the default).
  final Set<AppModule> modulesOff;

  bool has(AppModule m) => !modulesOff.contains(m);

  final String ministryFr;
  final String ministryAr;

  /// Meeting places offered as one-tap choices (empty: the built-in two).
  final List<String> rooms;

  /// How long before a meeting the reminder rings.
  final int reminderMinutes;

  /// Spoken announcements (special visitors, summons).
  final bool voice;

  String ministry(bool ar) => ar ? ministryAr : ministryFr;

  AppSettings copyWith({
    String? ministryFr,
    String? ministryAr,
    List<String>? rooms,
    int? reminderMinutes,
    bool? voice,
    Set<AppModule>? modulesOff,
    int? prayerStart,
    int? prayerEnd,
    int? hijriAdjust,
    List<ProtocolDay>? protocolDays,
  }) => AppSettings(
    ministryFr: ministryFr ?? this.ministryFr,
    ministryAr: ministryAr ?? this.ministryAr,
    rooms: rooms ?? this.rooms,
    reminderMinutes: reminderMinutes ?? this.reminderMinutes,
    voice: voice ?? this.voice,
    modulesOff: modulesOff ?? this.modulesOff,
    prayerStart: prayerStart ?? this.prayerStart,
    prayerEnd: prayerEnd ?? this.prayerEnd,
    hijriAdjust: hijriAdjust ?? this.hijriAdjust,
    protocolDays: protocolDays ?? this.protocolDays,
  );

  Map<String, Object?> toMap() => {
    'ministryFr': ministryFr,
    'ministryAr': ministryAr,
    'rooms': rooms,
    'reminderMinutes': reminderMinutes,
    'voice': voice,
    'modulesOff': [for (final m in modulesOff) m.name],
    'prayerStart': prayerStart,
    'prayerEnd': prayerEnd,
    'hijriAdjust': hijriAdjust,
    'protocolDays': protocolDays == null
        ? null
        : [for (final d in protocolDays!) d.toMap()],
  };

  factory AppSettings.fromMap(Map<String, Object?>? m) {
    if (m == null) return const AppSettings();
    const d = AppSettings();
    return AppSettings(
      ministryFr: m['ministryFr'] as String? ?? d.ministryFr,
      ministryAr: m['ministryAr'] as String? ?? d.ministryAr,
      rooms: (m['rooms'] as List?)?.cast<String>() ?? d.rooms,
      reminderMinutes:
          (m['reminderMinutes'] as num?)?.toInt() ?? d.reminderMinutes,
      voice: m['voice'] as bool? ?? d.voice,
      modulesOff: {
        for (final n in (m['modulesOff'] as List?) ?? const [])
          ...AppModule.values.where((x) => x.name == n),
      },
      prayerStart: (m['prayerStart'] as num?)?.toInt() ?? d.prayerStart,
      prayerEnd: (m['prayerEnd'] as num?)?.toInt() ?? d.prayerEnd,
      hijriAdjust: (m['hijriAdjust'] as num?)?.toInt() ?? d.hijriAdjust,
      protocolDays: (m['protocolDays'] as List?) == null
          ? null
          : [
              for (final x in m['protocolDays'] as List)
                ProtocolDay.fromMap(Map<String, Object?>.from(x as Map)),
            ],
    );
  }
}

/// What a protocol date is.
enum ProtocolKind {
  /// A public holiday in Mauritania (offices closed).
  holiday,

  /// A country's national day: the cabinet sends congratulations.
  nationalDay,

  /// A day the ministry marks (heritage, museums, Arabic language…).
  observance,
}

/// One yearly date of the protocol calendar, on the Gregorian or the Hijri
/// calendar.
@immutable
class ProtocolDay {
  const ProtocolDay({
    required this.id,
    required this.kind,
    required this.nameFr,
    required this.nameAr,
    required this.month,
    required this.day,
    this.hijri = false,
  });

  final String id;
  final ProtocolKind kind;

  /// The holiday or observance; for a national day, the country.
  final String nameFr;
  final String nameAr;
  final int month;
  final int day;

  /// Month and day are Hijri (Eid, Mawlid…).
  final bool hijri;

  String name(bool ar) => ar ? nameAr : nameFr;

  ProtocolDay copyWith({
    ProtocolKind? kind,
    String? nameFr,
    String? nameAr,
    int? month,
    int? day,
    bool? hijri,
  }) => ProtocolDay(
    id: id,
    kind: kind ?? this.kind,
    nameFr: nameFr ?? this.nameFr,
    nameAr: nameAr ?? this.nameAr,
    month: month ?? this.month,
    day: day ?? this.day,
    hijri: hijri ?? this.hijri,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'kind': kind.name,
    'nameFr': nameFr,
    'nameAr': nameAr,
    'month': month,
    'day': day,
    'hijri': hijri,
  };

  factory ProtocolDay.fromMap(Map<String, Object?> m) => ProtocolDay(
    id: m['id'] as String,
    kind: ProtocolKind.values.byName(m['kind'] as String),
    nameFr: m['nameFr'] as String,
    nameAr: m['nameAr'] as String,
    month: (m['month'] as num).toInt(),
    day: (m['day'] as num).toInt(),
    hijri: m['hijri'] as bool? ?? false,
  );
}

/// One member of a visiting delegation.
@immutable
class DelegationMember {
  const DelegationMember({required this.name, this.title});

  final String name;

  /// Function or rank ("Ambassadeur", "Conseiller culturel"…).
  final String? title;

  Map<String, Object?> toMap() => {'name': name, 'title': title};

  factory DelegationMember.fromMap(Map<String, Object?> m) =>
      DelegationMember(name: m['name'] as String, title: m['title'] as String?);
}

/// Where a voice call stands.
enum CallStatus {
  /// The callee's device rings.
  ringing,

  /// Answered: the audio is (or is being) connected.
  accepted,

  /// The callee refused it.
  declined,

  /// Nobody answered in time.
  missed,

  /// The callee was already in a call.
  busy,

  /// The caller hung up before an answer.
  cancelled,

  /// Hung up after a conversation.
  ended;

  bool get isOpen => this == ringing || this == accepted;
}

/// One voice call between two lines. A line is a person's id, or
/// « desk-minister » / « desk-sg » for an office's secretariat. The audio
/// itself goes straight between the two devices (WebRTC); this record only
/// carries the call's state and the two descriptions of the connection.
@immutable
class VoiceCall {
  const VoiceCall({
    required this.id,
    required this.fromUid,
    required this.fromLine,
    required this.fromName,
    required this.toLine,
    required this.toName,
    required this.createdAt,
    this.status = CallStatus.ringing,
    this.answeredAt,
    this.endedAt,
    this.offer,
    this.answer,
  });

  final String id;
  final String fromUid;
  final String fromLine;
  final String fromName;
  final String toLine;
  final String toName;
  final DateTime createdAt;
  final CallStatus status;
  final DateTime? answeredAt;
  final DateTime? endedAt;

  /// Session descriptions ({type, sdp}) of the caller and of the callee.
  final Map<String, Object?>? offer;
  final Map<String, Object?>? answer;

  /// How long the two talked, once answered.
  Duration? get talked => answeredAt == null || endedAt == null
      ? null
      : endedAt!.difference(answeredAt!);

  Map<String, Object?> toMap() => {
    'fromUid': fromUid,
    'fromLine': fromLine,
    'fromName': fromName,
    'toLine': toLine,
    'toName': toName,
    'createdAt': createdAt,
    'status': status.name,
    'answeredAt': answeredAt,
    'endedAt': endedAt,
    'offer': offer,
    'answer': answer,
  };

  factory VoiceCall.fromMap(String id, Map<String, Object?> m) => VoiceCall(
    id: id,
    fromUid: (m['fromUid'] as String?) ?? '',
    fromLine: (m['fromLine'] as String?) ?? '',
    fromName: (m['fromName'] as String?) ?? '',
    toLine: (m['toLine'] as String?) ?? '',
    toName: (m['toName'] as String?) ?? '',
    createdAt: _date(m['createdAt'])!,
    status: CallStatus.values.firstWhere(
      (s) => s.name == m['status'],
      orElse: () => CallStatus.ended,
    ),
    answeredAt: _date(m['answeredAt']),
    endedAt: _date(m['endedAt']),
    offer: (m['offer'] as Map?)?.cast<String, Object?>(),
    answer: (m['answer'] as Map?)?.cast<String, Object?>(),
  );

  VoiceCall copyWith({
    String? id,
    CallStatus? status,
    DateTime? answeredAt,
    DateTime? endedAt,
    Map<String, Object?>? offer,
    Map<String, Object?>? answer,
  }) => VoiceCall(
    id: id ?? this.id,
    fromUid: fromUid,
    fromLine: fromLine,
    fromName: fromName,
    toLine: toLine,
    toName: toName,
    createdAt: createdAt,
    status: status ?? this.status,
    answeredAt: answeredAt ?? this.answeredAt,
    endedAt: endedAt ?? this.endedAt,
    offer: offer ?? this.offer,
    answer: answer ?? this.answer,
  );
}

// ---- Speeches, permissions, sounds ----------------------------------------

/// What the super-admin entrusts to a named member of staff, for one office.
enum Permission {
  /// Puts missions, ceremonies and protocol events in the calendar.
  protocol,

  /// Sends the speeches.
  speeches,
}

@immutable
class Grant {
  const Grant(this.permission, this.office);
  final Permission permission;
  final Office office;

  /// How the demo project stores it ('speeches:minister').
  String get key => '${permission.name}:${office.name}';

  static Grant? parse(String key) {
    final [p, ...rest] = key.split(':');
    final permission = Permission.values.asNameMap()[p];
    final office = Office.values.asNameMap()[rest.firstOrNull];
    return permission == null || office == null
        ? null
        : Grant(permission, office);
  }

  @override
  bool operator ==(Object other) =>
      other is Grant &&
      other.permission == permission &&
      other.office == office;
  @override
  int get hashCode => Object.hash(permission, office);
}

/// One version of the speech for an appointment or a meeting.
@immutable
class Speech {
  const Speech({
    required this.id,
    required this.hostId,
    this.appointmentId,
    this.meetingId,
    required this.file,
    required this.name,
    this.urgent = false,
    this.number = 1,
    required this.uploadedBy,
    required this.uploadedByName,
    required this.uploadedAt,
  });

  final String id;
  final String hostId;
  final String? appointmentId;
  final String? meetingId;

  /// Address of the PDF, for [FileRepository.read].
  final String file;
  final String name;
  final bool urgent;

  /// 1, 2, 3… for one event: the highest is the current version.
  final int number;
  final String uploadedBy;
  final String uploadedByName;
  final DateTime uploadedAt;

  /// The event it belongs to.
  String get eventId => appointmentId ?? meetingId ?? '';

  Map<String, Object?> toMap() => {
    'hostId': hostId,
    'appointmentId': appointmentId,
    'meetingId': meetingId,
    'file': file,
    'name': name,
    'urgent': urgent,
    'number': number,
    'uploadedBy': uploadedBy,
    'uploadedByName': uploadedByName,
    'uploadedAt': uploadedAt,
  };

  factory Speech.fromMap(String id, Map<String, Object?> m) => Speech(
    id: id,
    hostId: (m['hostId'] as String?) ?? 'minister',
    appointmentId: m['appointmentId'] as String?,
    meetingId: m['meetingId'] as String?,
    file: m['file'] as String,
    name: (m['name'] as String?) ?? '',
    urgent: m['urgent'] == true,
    number: (m['number'] as num?)?.toInt() ?? 1,
    uploadedBy: (m['uploadedBy'] as String?) ?? '',
    uploadedByName: (m['uploadedByName'] as String?) ?? '',
    uploadedAt: _date(m['uploadedAt'])!,
  );
}

/// A line of an office's calendar as the people entrusted with its protocol
/// or its speeches see it. No title: the head is busy, and that is all.
@immutable
class SharedEvent {
  const SharedEvent({
    required this.id,
    required this.hostId,
    required this.start,
    required this.minutes,
    this.meeting = false,
    this.kind,
    this.title,
    this.location,
    this.urgent = false,
    this.notes,
    this.speechWanted = false,
    this.editable = false,
    this.version,
  });

  final String id;
  final String hostId;
  final DateTime start;
  final int minutes;
  final bool meeting;

  /// Null for a meeting, and for a busy time.
  final EventKind? kind;
  final String? title;
  final String? location;
  final bool urgent;
  final String? notes;
  final bool speechWanted;

  /// This person added it, and may change it.
  final bool editable;
  final int? version;

  DateTime get end => start.add(Duration(minutes: minutes));
  bool get isBusyOnly => title == null;

  factory SharedEvent.ofAppointment(Appointment a, {bool editable = false}) =>
      SharedEvent(
        id: a.id,
        hostId: a.hostId,
        start: a.start,
        minutes: a.minutes,
        kind: a.kind,
        title: a.visitorName,
        location: a.location,
        urgent: a.urgent,
        notes: a.notes,
        speechWanted: a.speechWanted,
        editable: editable,
        version: a.version,
      );

  factory SharedEvent.ofMeeting(Meeting m) => SharedEvent(
    id: m.id,
    hostId: m.hostId,
    start: m.start,
    minutes: m.minutes,
    meeting: true,
    title: m.title,
    location: m.location,
    urgent: m.urgent,
    speechWanted: m.speechWanted,
    version: m.version,
  );

  /// Only the time.
  SharedEvent get busy =>
      SharedEvent(id: id, hostId: hostId, start: start, minutes: minutes);

  factory SharedEvent.fromMap(String hostId, Map<String, Object?> m) =>
      SharedEvent(
        id: m['id'] as String,
        hostId: hostId,
        start: _date(m['start'])!,
        minutes: (m['minutes'] as num?)?.toInt() ?? 30,
        meeting: m['meeting'] == true,
        kind: EventKind.values.asNameMap()[m['kind']],
        title: m['title'] as String?,
        location: m['location'] as String?,
        urgent: m['urgent'] == true,
        notes: m['notes'] as String?,
        speechWanted: m['speechWanted'] == true,
        editable: m['editable'] == true,
        version: (m['version'] as num?)?.toInt(),
      );
}

/// The kinds of alert that can have their own sound, and the sound each one
/// has until the person chooses.
enum AlertType {
  vip('urgent'),
  urgent('urgent'),
  meeting('call'),
  protocol('carillon'),
  summons('urgent'),
  call('call'),
  folder('call'),
  update('soft');

  const AlertType(this.sound);
  final String sound;
}

/// The sounds offered (assets/sounds/<name>.wav), from calm to pressing.
/// [silentSound] is no sound at all.
const alertSounds = [
  'soft',
  'crystal',
  'marimba',
  'carillon',
  'strings',
  'call',
  'urgent',
];
const silentSound = 'silent';

/// What was swiped away, as stored.
Map<String, int> clearedFrom(Object? stored) => {
  if (stored is Map)
    for (final e in stored.entries)
      if (e.value case final num at) '${e.key}': at.toInt(),
};

/// The sounds chosen, as stored; what this version does not know is left out.
Map<AlertType, String> soundsFrom(Object? stored) {
  final known = {silentSound, ...alertSounds};
  final types = AlertType.values.asNameMap();
  return {
    for (final e in (stored as Map? ?? const {}).entries)
      if (types[e.key] case final t? when known.contains(e.value))
        t: e.value as String,
  };
}

/// First letters of a name's first and last words, without particles.
String initialsOf(String fullName) {
  const particles = {'ould', 'mint', 'ben', 'bint', 'el', 'al'};
  final words = fullName
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty && !particles.contains(w.toLowerCase()))
      .toList();
  if (words.isEmpty) return '?';
  final first = words.first[0];
  final last = words.length > 1 ? words.last[0] : '';
  return (first + last).toUpperCase();
}
