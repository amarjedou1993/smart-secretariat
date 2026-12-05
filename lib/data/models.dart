import 'package:flutter/foundation.dart';

/// What a signed-in person is allowed to do. Checked by the server (Firestore
/// rules for the demo, the on-premise API for the trial), never only on screen.
enum Role {
  minister,
  secretariat,
  reception,
  secretaryGeneral,
  director,
  deputyDirector,
  adviser,
  chargeDeMission,
  superAdmin;

  bool get canManageDirectory => this == secretariat || this == superAdmin;
  bool get canManageVisitorCategories => this == superAdmin;
  bool get canDecideAudiences => this == minister;
  bool get usesDashboard => this == secretariat || this == superAdmin;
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
  });

  final String id;
  final String nameFr;
  final String nameAr;

  Map<String, Object?> toMap() => {'nameFr': nameFr, 'nameAr': nameAr};
  factory Directorate.fromMap(String id, Map<String, Object?> m) => Directorate(
    id: id,
    nameFr: m['nameFr'] as String,
    nameAr: m['nameAr'] as String,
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
    this.photoUrl,
    this.office,
    this.extension,
    this.canBeSummoned = true,
    this.active = true,
  });

  final String id;
  final String fullName;
  final String titleFr;
  final String titleAr;
  final String categoryId;
  final Role role;
  final String? directorateId;
  final String? photoUrl;
  final String? office;
  final String? extension;
  final bool canBeSummoned;
  final bool active;

  /// Initials shown until a photo is uploaded: first letters of the first
  /// and last words, ignoring "Ould" / "Mint" particles.
  String get initials {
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

  Person copyWith({
    String? photoUrl,
    bool? active,
    String? titleFr,
    String? titleAr,
    String? categoryId,
    String? directorateId,
  }) => Person(
    id: id,
    fullName: fullName,
    titleFr: titleFr ?? this.titleFr,
    titleAr: titleAr ?? this.titleAr,
    categoryId: categoryId ?? this.categoryId,
    role: role,
    directorateId: directorateId ?? this.directorateId,
    photoUrl: photoUrl ?? this.photoUrl,
    office: office,
    extension: extension,
    canBeSummoned: canBeSummoned,
    active: active ?? this.active,
  );

  Map<String, Object?> toMap() => {
    'fullName': fullName,
    'titleFr': titleFr,
    'titleAr': titleAr,
    'categoryId': categoryId,
    'role': role.name,
    'directorateId': directorateId,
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
    photoUrl: m['photoUrl'] as String?,
    office: m['office'] as String?,
    extension: m['extension'] as String?,
    canBeSummoned: (m['canBeSummoned'] as bool?) ?? true,
    active: (m['active'] as bool?) ?? true,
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

  Map<String, Object?> toMap() => {
    'nameFr': nameFr,
    'nameAr': nameAr,
    'priority': priority,
    'alert': alert.name,
    'sound': sound,
    'bypassDoNotDisturb': bypassDoNotDisturb,
    'notifySecretariatOnReschedule': notifySecretariatOnReschedule,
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
  });

  final String uid;
  final String personId;
  final String displayName;
  final String initials;
  final Role role;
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
