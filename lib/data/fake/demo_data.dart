import '../models.dart';
import 'ministry_structure.dart';

/// Fictional demo data. Every name here is invented; the posts and the
/// directorates are the ministry's real ones ([ministryStructure]). The real
/// staff list comes once the ministry has confirmed it.
abstract final class DemoData {
  static const ministerProfile = DeviceProfile(
    personId: 'minister',
    displayName: 'Monsieur le Ministre',
    initials: 'MC',
  );

  static const categories = [
    StaffCategory(
      id: 'sg',
      nameFr: 'Secrétaire général',
      nameAr: 'الأمين العام',
      order: 0,
    ),
    StaffCategory(
      id: 'director',
      nameFr: 'Directeurs',
      nameAr: 'المديرون',
      order: 1,
    ),
    StaffCategory(
      id: 'deputy',
      nameFr: 'Directeurs adjoints',
      nameAr: 'المديرون المساعدون',
      order: 2,
    ),
    StaffCategory(
      id: 'adviser',
      nameFr: 'Conseillers',
      nameAr: 'المستشارون',
      order: 3,
    ),
    StaffCategory(
      id: 'mission',
      nameFr: 'Chargés de mission',
      nameAr: 'المكلفون بمهمة',
      order: 4,
    ),
    StaffCategory(
      id: 'inspection',
      nameFr: 'Inspection générale interne',
      nameAr: 'المفتشية العامة الداخلية',
      order: 5,
    ),
    StaffCategory(
      id: 'cabinetStaff',
      nameFr: 'Attachés et secrétariat du Cabinet',
      nameAr: 'ملحقو وسكرتاريا الديوان',
      order: 6,
    ),
  ];

  static const directorates = ministryStructure;

  static const people = [
    Person(
      id: 'minister',
      photoUrl: 'asset:assets/demo/minister.jpg',
      fullName: 'Monsieur le Ministre',
      titleFr: 'Ministre de la Culture',
      titleAr: 'وزير الثقافة',
      categoryId: 'sg',
      role: Role.minister,
      directorateId: 'cabinet',
      canBeSummoned: false,
    ),
    Person(
      id: 'p-as',
      photoUrl: 'asset:assets/demo/p-as.jpg',
      fullName: 'Ahmed Salem Ould Mohamed',
      titleFr: 'Secrétaire général',
      titleAr: 'الأمين العام',
      categoryId: 'sg',
      role: Role.secretaryGeneral,
      directorateId: 'sg',
      postId: 'sg-head',
      office: 'Bureau 201',
      extension: '1201',
    ),
    Person(
      id: 'p-dc',
      fullName: 'Yahya Ould Cheikh Ahmed',
      titleFr: 'Directeur de Cabinet',
      titleAr: 'مدير الديوان',
      categoryId: 'adviser',
      role: Role.cabinetDirector,
      directorateId: 'cabinet',
      office: 'Bureau 203',
      extension: '1203',
    ),
    Person(
      id: 'p-sb',
      photoUrl: 'asset:assets/demo/p-sb.jpg',
      fullName: 'Sidi Mohamed Ould Brahim',
      titleFr: 'Conservateur national du patrimoine',
      titleAr: 'المحافظ الوطني للتراث',
      categoryId: 'director',
      role: Role.director,
      directorateId: 'heritage',
      postId: 'heritage-head',
      office: 'Bureau 214',
      extension: '1214',
    ),
    Person(
      id: 'p-ma',
      photoUrl: 'asset:assets/demo/p-ma.jpg',
      fullName: 'Mariem Mint Ahmed',
      titleFr: 'Directrice des Arts',
      titleAr: 'مديرة الفنون',
      categoryId: 'director',
      role: Role.director,
      directorateId: 'arts',
      postId: 'arts-head',
    ),
    Person(
      id: 'p-ca',
      photoUrl: 'asset:assets/demo/p-ca.jpg',
      fullName: 'Cheikh Ould Abdallahi',
      titleFr: 'Directeur du Livre et de la Lecture',
      titleAr: 'مدير الكتاب والمطالعة',
      categoryId: 'director',
      role: Role.director,
      directorateId: 'books',
      postId: 'books-head',
    ),
    Person(
      id: 'p-ac',
      photoUrl: 'asset:assets/demo/p-ac.jpg',
      fullName: 'Aïchetou Mint Cheikh',
      titleFr: 'Cheffe du département de la promotion et de la valorisation du patrimoine',
      titleAr: 'رئيسة قطاع ترقية وتثمين التراث',
      categoryId: 'director',
      role: Role.director,
      directorateId: 'heritage',
      postId: 'heritage-promotion',
    ),
    Person(
      id: 'p-fs',
      photoUrl: 'asset:assets/demo/p-fs.jpg',
      fullName: 'Fatimetou Mint Sidi',
      titleFr: 'Conseillère technique chargée des affaires juridiques',
      titleAr: 'المستشارة الفنية المكلفة بالشؤون القانونية',
      categoryId: 'adviser',
      role: Role.adviser,
      directorateId: 'cabinet',
      postId: 'cabinet-ct-legal',
      attachedTo: 'sg',
    ),
    Person(
      id: 'p-be',
      photoUrl: 'asset:assets/demo/p-be.jpg',
      fullName: 'Brahim Ould Ely',
      titleFr: 'Conseiller technique chargé de la Communication',
      titleAr: 'المستشار الفني المكلف بالاتصال',
      categoryId: 'adviser',
      role: Role.adviser,
      directorateId: 'cabinet',
      postId: 'cabinet-ct-communication',
    ),
    Person(
      id: 'p-km',
      photoUrl: 'asset:assets/demo/p-km.jpg',
      fullName: 'Khadijetou Mint Moctar',
      titleFr: 'Chargée de mission',
      titleAr: 'مكلفة بمهمة',
      categoryId: 'mission',
      role: Role.chargeDeMission,
      directorateId: 'cabinet',
    ),
    Person(
      id: 'p-ml',
      photoUrl: 'asset:assets/demo/p-ml.jpg',
      fullName: 'Mohamed Lemine Ould Babe',
      titleFr: 'Directeur adjoint des Arts',
      titleAr: 'المدير المساعد للفنون',
      categoryId: 'deputy',
      role: Role.deputyDirector,
      directorateId: 'arts',
      postId: 'arts-deputy',
      office: 'Bureau 118',
      extension: '1118',
    ),
    Person(
      id: 'p-ab',
      photoUrl: 'asset:assets/demo/p-ab.jpg',
      fullName: 'Abdallahi Ould Sidi Mahmoud',
      titleFr: 'Chargé de mission',
      titleAr: 'مكلف بمهمة',
      categoryId: 'mission',
      role: Role.chargeDeMission,
      directorateId: 'cabinet',
    ),
    Person(
      id: 'p-em',
      photoUrl: 'asset:assets/demo/p-em.jpg',
      fullName: 'El Moustapha Ould Yahya',
      titleFr: 'Chargé de mission',
      titleAr: 'مكلف بمهمة',
      categoryId: 'mission',
      role: Role.chargeDeMission,
      directorateId: 'cabinet',
    ),
  ];

  /// Placeholder names; Amar supplies the real list later.
  static const visitorCategories = [
    VisitorCategory(
      id: 'diplomat',
      nameFr: 'Diplomate',
      nameAr: 'دبلوماسي',
      priority: 5,
      alert: AlertStyle.special,
      sound: 'diplomatic',
      bypassDoNotDisturb: true,
      notifySecretariatOnReschedule: true,
    ),
    VisitorCategory(
      id: 'vip',
      nameFr: 'VIP',
      nameAr: 'شخصية مهمة',
      priority: 5,
      alert: AlertStyle.special,
      sound: 'gold',
      bypassDoNotDisturb: true,
      notifySecretariatOnReschedule: true,
    ),
    VisitorCategory(
      id: 'official',
      nameFr: 'Officiel',
      nameAr: 'رسمي',
      priority: 4,
      alert: AlertStyle.priority,
    ),
    VisitorCategory(
      id: 'press',
      nameFr: 'Presse',
      nameAr: 'صحافة',
      priority: 3,
      alert: AlertStyle.standard,
    ),
    VisitorCategory(
      id: 'artist',
      nameFr: 'Artiste',
      nameAr: 'فنان',
      priority: 3,
      alert: AlertStyle.standard,
    ),
    VisitorCategory(
      id: 'citizen',
      nameFr: 'Citoyen',
      nameAr: 'مواطن',
      priority: 2,
      alert: AlertStyle.standard,
    ),
  ];

  static final pinAccounts = <String, ({String pin, AppUser user})>{
    'minister': (
      pin: '1234',
      user: const AppUser(
        uid: 'u-minister',
        personId: 'minister',
        displayName: 'Monsieur le Ministre',
        initials: 'MC',
        role: Role.minister,
      ),
    ),
  };

  /// Enrolment code that assigns a demo tablet to the minister.
  static const enrolmentCode = 'DEMO01';

  static const accounts = [
    Account(
      uid: 'u-minister',
      displayName: 'Monsieur le Ministre',
      initials: 'MC',
      role: Role.minister,
      kind: AccountKind.device,
      personId: 'minister',
      enrolmentCode: enrolmentCode,
    ),
    Account(
      uid: 'u-sec',
      displayName: 'Secrétariat',
      initials: 'SM',
      role: Role.secretariat,
      kind: AccountKind.dashboard,
      email: 'secretariat@demo.mr',
    ),
    Account(
      uid: 'u-sg',
      displayName: 'Ahmed Salem Ould Mohamed',
      initials: 'AS',
      role: Role.secretaryGeneral,
      kind: AccountKind.dashboard,
      personId: 'p-as',
      email: 'sg@demo.mr',
    ),
    Account(
      uid: 'u-sgsec',
      displayName: 'Secrétariat du SG',
      initials: 'SG',
      role: Role.sgSecretariat,
      kind: AccountKind.dashboard,
      email: 'secretariat.sg@demo.mr',
    ),
    Account(
      uid: 'u-dir',
      displayName: 'Sidi Mohamed Ould Brahim',
      initials: 'SB',
      role: Role.director,
      kind: AccountKind.dashboard,
      personId: 'p-sb',
      email: 'directeur@demo.mr',
    ),
    Account(
      uid: 'u-dc',
      displayName: 'Yahya Ould Cheikh Ahmed',
      initials: 'YC',
      role: Role.cabinetDirector,
      kind: AccountKind.dashboard,
      personId: 'p-dc',
      email: 'cabinet@demo.mr',
    ),
    // Entrusted with the speeches, and with missions and protocol.
    Account(
      uid: 'u-be',
      displayName: 'Brahim Ould Ely',
      initials: 'BE',
      role: Role.adviser,
      kind: AccountKind.dashboard,
      personId: 'p-be',
      email: 'discours@demo.mr',
    ),
    Account(
      uid: 'u-km',
      displayName: 'Khadijetou Mint Moctar',
      initials: 'KM',
      role: Role.chargeDeMission,
      kind: AccountKind.dashboard,
      personId: 'p-km',
      email: 'protocole@demo.mr',
    ),
    Account(
      uid: 'u-hall',
      displayName: 'Accueil',
      initials: 'AC',
      role: Role.reception,
      kind: AccountKind.dashboard,
      email: 'accueil@demo.mr',
    ),
    Account(
      uid: 'u-wall',
      displayName: "Écran d'accueil",
      initials: 'EA',
      role: Role.wallScreen,
      kind: AccountKind.dashboard,
      email: 'ecran@demo.mr',
    ),
    Account(
      uid: 'u-admin',
      displayName: 'Super-administrateur',
      initials: 'SA',
      role: Role.superAdmin,
      kind: AccountKind.dashboard,
      email: 'admin@demo.mr',
    ),
  ];

  static final emailAccounts = <String, ({String password, AppUser user})>{
    'cabinet@demo.mr': (
      password: 'demo1234',
      user: const AppUser(
        uid: 'u-dc',
        personId: 'p-dc',
        displayName: 'Yahya Ould Cheikh Ahmed',
        initials: 'YC',
        role: Role.cabinetDirector,
      ),
    ),
    'discours@demo.mr': (
      password: 'demo1234',
      user: const AppUser(
        uid: 'u-be',
        personId: 'p-be',
        displayName: 'Brahim Ould Ely',
        initials: 'BE',
        role: Role.adviser,
      ),
    ),
    'protocole@demo.mr': (
      password: 'demo1234',
      user: const AppUser(
        uid: 'u-km',
        personId: 'p-km',
        displayName: 'Khadijetou Mint Moctar',
        initials: 'KM',
        role: Role.chargeDeMission,
      ),
    ),
    'secretariat@demo.mr': (
      password: 'demo1234',
      user: const AppUser(
        uid: 'u-sec',
        personId: 'secretariat',
        displayName: 'Secrétariat',
        initials: 'SM',
        role: Role.secretariat,
      ),
    ),
    'sg@demo.mr': (
      password: 'demo1234',
      user: const AppUser(
        uid: 'u-sg',
        personId: 'p-as',
        displayName: 'Ahmed Salem Ould Mohamed',
        initials: 'AS',
        role: Role.secretaryGeneral,
      ),
    ),
    'secretariat.sg@demo.mr': (
      password: 'demo1234',
      user: const AppUser(
        uid: 'u-sgsec',
        personId: 'secretariat-sg',
        displayName: 'Secrétariat du SG',
        initials: 'SG',
        role: Role.sgSecretariat,
      ),
    ),
    'directeur@demo.mr': (
      password: 'demo1234',
      user: const AppUser(
        uid: 'u-dir',
        personId: 'p-sb',
        displayName: 'Sidi Mohamed Ould Brahim',
        initials: 'SB',
        role: Role.director,
      ),
    ),
    'accueil@demo.mr': (
      password: 'demo1234',
      user: const AppUser(
        uid: 'u-hall',
        personId: 'hall',
        displayName: 'Accueil',
        initials: 'AC',
        role: Role.reception,
      ),
    ),
    'ecran@demo.mr': (
      password: 'demo1234',
      user: const AppUser(
        uid: 'u-wall',
        personId: 'wall',
        displayName: "Écran d'accueil",
        initials: 'EA',
        role: Role.wallScreen,
      ),
    ),
    'admin@demo.mr': (
      password: 'demo1234',
      user: const AppUser(
        uid: 'u-admin',
        personId: 'admin',
        displayName: 'Super-administrateur',
        initials: 'SA',
        role: Role.superAdmin,
        email: 'admin@demo.mr',
      ),
    ),
  };

  /// Two audience requests around [now]: one waiting for the minister, one
  /// where another time was proposed to the demo director.
  static List<AudienceRequest> audiences(DateTime now) {
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    return [
      AudienceRequest(
        id: 'aud-sg',
        fromUid: 'u-sg',
        fromPersonId: 'p-as',
        fromName: 'Ahmed Salem Ould Mohamed',
        fromTitleFr: 'Secrétaire général',
        fromTitleAr: 'الأمين العام',
        subject: 'Préparation du Conseil des ministres de jeudi',
        urgent: true,
        minutes: 30,
        preferred: [
          tomorrow.add(const Duration(hours: 9)),
          tomorrow.add(const Duration(hours: 15, minutes: 30)),
        ],
        createdAt: now.subtract(const Duration(minutes: 25)),
      ),
      AudienceRequest(
        id: 'aud-to-sg',
        hostId: 'sg',
        fromUid: 'u-ma',
        fromPersonId: 'p-ma',
        fromName: 'Mariem Mint Ahmed',
        fromTitleFr: 'Directrice des Arts',
        fromTitleAr: 'مديرة الفنون',
        subject: 'Recrutement des agents pour les festivals',
        minutes: 30,
        preferred: [tomorrow.add(const Duration(hours: 10, minutes: 30))],
        createdAt: now.subtract(const Duration(minutes: 40)),
      ),
      AudienceRequest(
        id: 'aud-dir',
        fromUid: 'u-dir',
        fromPersonId: 'p-sb',
        fromName: 'Sidi Mohamed Ould Brahim',
        fromTitleFr: 'Conservateur national du patrimoine',
        fromTitleAr: 'المحافظ الوطني للتراث',
        subject: 'Budget de restauration des manuscrits de Chinguetti',
        minutes: 45,
        preferred: [tomorrow.add(const Duration(hours: 10))],
        createdAt: now.subtract(const Duration(hours: 3)),
        status: AudienceStatus.proposed,
        scheduledStart: tomorrow.add(const Duration(hours: 11, minutes: 30)),
        note: 'Le Ministre préfère en fin de matinée, avec le dossier chiffré.',
        decidedBy: 'Monsieur le Ministre',
        decidedAt: now.subtract(const Duration(hours: 1)),
      ),
      AudienceRequest(
        id: 'aud-meet',
        kind: RequestKind.meeting,
        fromUid: 'u-em',
        fromPersonId: 'p-em',
        fromName: 'El Moustapha Ould Yahya',
        fromTitleFr: 'Chargé de mission',
        fromTitleAr: 'مكلف بمهمة',
        subject: 'Couverture médiatique de la Semaine du livre',
        minutes: 60,
        organIds: const ['org-presse', 'org-biblio'],
        attendeeIds: const ['p-ca'],
        preferred: [tomorrow.add(const Duration(hours: 11))],
        createdAt: now.subtract(const Duration(minutes: 50)),
      ),
    ];
  }

  /// Instructions around [now]: one late, one in progress, one done to
  /// validate, and one just sent to the demo director.
  static MeetingInvitee _inv(
    String id, [
    MeetingResponse r = MeetingResponse.pending,
    String? delegate,
  ]) {
    final p = people.firstWhere((p) => p.id == id);
    return MeetingInvitee(
      personId: p.id,
      name: p.fullName,
      titleFr: p.titleFr,
      titleAr: p.titleAr,
      response: r,
      delegate: delegate,
    );
  }

  /// A week of meetings around [now]: one this afternoon, one tomorrow,
  /// one closed yesterday with its decisions.
  static List<Meeting> meetings(DateTime now) {
    final day = DateTime(now.year, now.month, now.day);
    return [
      Meeting(
        id: 'meet-d1',
        title: 'Préparation du Festival des villes anciennes',
        agenda: 'Calendrier et sites retenus\nBudget et partenaires\nCommunication et presse',
        location: 'Salle de réunion du cabinet',
        start: day.add(const Duration(hours: 16)),
        minutes: 90,
        createdAt: now.subtract(const Duration(days: 2)),
        createdBy: 'Monsieur le Ministre',
        invitees: [
          _inv('p-as', MeetingResponse.present),
          _inv('p-ma', MeetingResponse.present),
          _inv('p-sb', MeetingResponse.pending),
          _inv('p-ca', MeetingResponse.represented, 'Brahim Ould Ely'),
          _inv('p-ac', MeetingResponse.absent),
        ],
        organIds: const ['org-presse', 'org-manuscrits'],
        guests: const [
          MeetingGuest(
            name: 'Mohamed Vall Ould Sidi',
            title: 'Directeur général',
            organId: 'org-presse',
            phone: '+222 45 25 00 01',
          ),
          MeetingGuest(
            name: 'Ely Cheikh Ould Hamdi',
            title: 'Président',
            organId: 'org-manuscrits',
            phone: '+222 45 25 30 30',
          ),
        ],
      ),
      Meeting(
        id: 'meet-d2',
        title: 'Réunion hebdomadaire du cabinet',
        agenda: 'Suivi des instructions\nAgenda de la semaine',
        location: 'Bureau du Ministre',
        start: day.add(const Duration(days: 1, hours: 9, minutes: 30)),
        minutes: 60,
        createdAt: now.subtract(const Duration(days: 1)),
        createdBy: 'Secrétariat',
        invitees: [
          _inv('p-as', MeetingResponse.present),
          _inv('p-sb'),
          _inv('p-ma'),
        ],
      ),
      Meeting(
        id: 'meet-d3',
        title: 'Numérisation des manuscrits de Chinguetti',
        location: 'Salle de réunion du cabinet',
        start: day
            .subtract(const Duration(days: 1))
            .add(const Duration(hours: 11)),
        minutes: 60,
        createdAt: now.subtract(const Duration(days: 5)),
        createdBy: 'Monsieur le Ministre',
        closedAt: day
            .subtract(const Duration(days: 1))
            .add(const Duration(hours: 12, minutes: 10)),
        invitees: [
          _inv('p-sb', MeetingResponse.present),
          _inv('p-ca', MeetingResponse.present),
        ],
        decisions: const [
          MeetingDecision(
            id: 'dec-d1',
            text: 'Lancer un appel à partenaires pour la numérisation',
            personId: 'p-sb',
            personName: 'Sidi Mohamed Ould Brahim',
          ),
          MeetingDecision(
            id: 'dec-d2',
            text: 'Prévoir une exposition des manuscrits restaurés',
          ),
        ],
      ),
    ];
  }

  /// Paper parapheurs on and around the minister's desk.
  static List<SignFolder> folders(DateTime now) {
    final day = DateTime(now.year, now.month, now.day);
    SignFolder f(
      String id,
      String subject,
      String dir,
      String fr,
      String ar, {
      required Duration ago,
      FolderPriority priority = FolderPriority.normal,
      DateTime? due,
      String? photo,
      String? note,
      FolderStatus status = FolderStatus.waiting,
      String? remark,
      DateTime? decidedAt,
      DateTime? handedBackAt,
      String hostId = 'minister',
    }) => SignFolder(
      id: id,
      hostId: hostId,
      // Every parapheur passes through the SG: those at the minister's
      // office were approved by him on the way.
      visaAt: hostId == 'minister'
          ? now.subtract(ago).add(Duration(minutes: ago.inMinutes ~/ 3))
          : null,
      visaBy: hostId == 'minister' ? 'Ahmed Salem Ould Mohamed' : null,
      subject: subject,
      fromDirectorateId: dir,
      fromNameFr: fr,
      fromNameAr: ar,
      receivedAt: now.subtract(ago),
      receivedBy: 'Secrétariat du SG',
      priority: priority,
      dueAt: due,
      photo: photo,
      note: note,
      status: status,
      remark: remark,
      decidedAt: decidedAt,
      handedBackAt: handedBackAt,
    );
    const heritage = (
      'heritage',
      'Conservation nationale du patrimoine',
      'المحافظة الوطنية للتراث',
    );
    const arts = ('arts', 'Direction des Arts', 'مديرية الفنون');
    const books = (
      'books',
      'Direction du Livre et de la Lecture',
      'مديرية الكتاب والمطالعة',
    );
    const cabinet = ('cabinet', 'Cabinet du Ministre', 'ديوان الوزير');
    return [
      f(
        'fol-d1',
        'Convention de restauration des manuscrits de Chinguetti',
        heritage.$1,
        heritage.$2,
        heritage.$3,
        ago: const Duration(hours: 2),
        priority: FolderPriority.veryUrgent,
        due: day.add(const Duration(hours: 17)),
        photo: 'asset:assets/demo/folders/convention.jpg',
        note: 'Le partenaire signe demain matin.',
      ),
      f(
        'fol-d2',
        'Arrêté portant organisation du Festival des villes anciennes',
        arts.$1,
        arts.$2,
        arts.$3,
        ago: const Duration(days: 1, hours: 3),
        priority: FolderPriority.urgent,
        due: day.add(const Duration(days: 1, hours: 12)),
        photo: 'asset:assets/demo/folders/arrete.jpg',
      ),
      f(
        'fol-d3',
        'Ordres de mission · délégation au Salon du livre d\'Alger',
        books.$1,
        books.$2,
        books.$3,
        ago: const Duration(days: 3, hours: 1),
        priority: FolderPriority.urgent,
        due: day.subtract(const Duration(hours: 6)),
        photo: 'asset:assets/demo/folders/mission.jpg',
      ),
      f(
        'fol-d4',
        'Courrier de remerciement à l\'UNESCO',
        cabinet.$1,
        cabinet.$2,
        cabinet.$3,
        ago: const Duration(days: 2, hours: 5),
      ),
      f(
        'fol-d5',
        'Attestations de stage · promotion 2026',
        heritage.$1,
        heritage.$2,
        heritage.$3,
        ago: const Duration(hours: 5),
      ),
      f(
        'fol-d6',
        'Note de service · horaires d\'ouverture des musées',
        heritage.$1,
        heritage.$2,
        heritage.$3,
        ago: const Duration(days: 1, hours: 6),
        status: FolderStatus.signed,
        decidedAt: now.subtract(const Duration(hours: 3)),
      ),
      f(
        'fol-d7',
        'Budget prévisionnel des résidences d\'artistes',
        arts.$1,
        arts.$2,
        arts.$3,
        ago: const Duration(days: 2),
        status: FolderStatus.returned,
        remark: 'Revoir la ligne transport avec la DAF.',
        decidedAt: now.subtract(const Duration(hours: 20)),
      ),
      f(
        'fol-d8',
        'Lettre d\'invitation · Journées du conte',
        books.$1,
        books.$2,
        books.$3,
        ago: const Duration(days: 4),
        status: FolderStatus.handedBack,
        decidedAt: now.subtract(const Duration(days: 3)),
        handedBackAt: now.subtract(const Duration(days: 2)),
      ),
      // On the SG's desk, waiting for his approval or signature.
      f(
        'fol-sg1',
        'Programme national de numérisation des manuscrits',
        heritage.$1,
        heritage.$2,
        heritage.$3,
        ago: const Duration(minutes: 50),
        priority: FolderPriority.urgent,
        due: day.add(const Duration(days: 1, hours: 10)),
        photo: 'asset:assets/demo/folders/arrete.jpg',
        hostId: 'sg',
      ),
      f(
        'fol-sg2',
        'Congés annuels · Direction des Arts',
        arts.$1,
        arts.$2,
        arts.$3,
        ago: const Duration(hours: 4),
        hostId: 'sg',
      ),
      f(
        'fol-sg3',
        'Convention avec la Bibliothèque nationale de France',
        books.$1,
        books.$2,
        books.$3,
        ago: const Duration(days: 1, hours: 2),
        priority: FolderPriority.veryUrgent,
        due: day.add(const Duration(hours: 16)),
        photo: 'asset:assets/demo/folders/convention.jpg',
        note: 'À viser avant la visite de la délégation française.',
        hostId: 'sg',
      ),
    ];
  }

  static List<Instruction> instructions(DateTime now) {
    final day = DateTime(now.year, now.month, now.day);
    return [
      Instruction(
        id: 'ins-d1',
        groupId: 'g-d1',
        title: 'Inventaire des manuscrits restaurés en 2026',
        details:
            'Liste par bibliothèque, état de conservation, besoins pour 2027.',
        toPersonId: 'p-sb',
        toName: 'Sidi Mohamed Ould Brahim',
        fromName: 'Monsieur le Ministre',
        priority: InstructionPriority.high,
        dueAt: day.add(const Duration(days: 3, hours: 12)),
        createdAt: now.subtract(const Duration(minutes: 40)),
      ),
      Instruction(
        id: 'ins-d2',
        groupId: 'g-d2',
        title: 'Note sur le calendrier du Festival des villes anciennes',
        toPersonId: 'p-ma',
        toName: 'Mariem Mint Ahmed',
        fromName: 'Monsieur le Ministre',
        priority: InstructionPriority.urgent,
        dueAt: day.subtract(const Duration(hours: 6)),
        createdAt: now.subtract(const Duration(days: 3)),
        status: InstructionStatus.inProgress,
        progressNote: 'Attente des dates confirmées par la wilaya.',
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      Instruction(
        id: 'ins-d3',
        groupId: 'g-d3',
        title: 'Projet de discours pour la Journée du patrimoine',
        toPersonId: 'p-as',
        toName: 'Ahmed Salem Ould Mohamed',
        fromName: 'Monsieur le Ministre',
        dueAt: day.add(const Duration(days: 1, hours: 17)),
        createdAt: now.subtract(const Duration(days: 2)),
        status: InstructionStatus.done,
        progressNote: 'Projet transmis au cabinet, version FR et AR.',
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
      // Spoken, nothing written.
      Instruction(
        id: 'ins-d4',
        groupId: 'g-d4',
        title: '',
        recordings: const [
          (file: 'demo:voice-1', seconds: 6),
          (file: 'demo:voice-2', seconds: 6),
        ],
        toPersonId: 'p-be',
        toName: 'Brahim Ould Ely',
        fromName: 'Monsieur le Ministre',
        priority: InstructionPriority.urgent,
        createdAt: now.subtract(const Duration(minutes: 25)),
      ),
    ];
  }

  /// A morning of activity, so the audit log is not empty in the demo.
  static List<AuditEntry> audit(DateTime now) {
    var n = 0;
    AuditEntry e(
      int minutesAgo,
      AuditAction a,
      String uid,
      String who,
      String target, [
      String? detail,
    ]) => AuditEntry(
      id: 'audit-d${n++}',
      at: now.subtract(Duration(minutes: minutesAgo)),
      action: a,
      actorUid: uid,
      actorName: who,
      target: target,
      detail: detail,
    );
    const min = 'Monsieur le Ministre';
    const sec = 'Secrétariat';
    const adm = 'Super-administrateur';
    return [
      e(
        8,
        AuditAction.visitorRegistered,
        'u-sec',
        sec,
        'S.E. M. l’Ambassadeur d’Espagne',
        'Diplomate',
      ),
      e(
        14,
        AuditAction.instructionSent,
        'u-minister',
        min,
        'Mariem Mint Ahmed',
        'Programme du Festival',
      ),
      e(
        26,
        AuditAction.audienceAccepted,
        'u-minister',
        min,
        'Sidi Mohamed Ould Brahim',
      ),
      e(
        41,
        AuditAction.meetingConvened,
        'u-sec',
        sec,
        'Préparation du Festival des villes anciennes',
        '5 participants',
      ),
      e(
        55,
        AuditAction.appointmentMoved,
        'u-minister',
        min,
        'Délégation de l’UNESCO',
      ),
      e(
        72,
        AuditAction.summonSent,
        'u-minister',
        min,
        'Ahmed Salem Ould Mohamed',
      ),
      e(95, AuditAction.photoApproved, 'u-sec', sec, 'Aïchetou Mint Cheikh'),
      e(130, AuditAction.personSaved, 'u-sec', sec, 'El Moustapha Ould Yahya'),
      e(
        190,
        AuditAction.roleChanged,
        'u-admin',
        adm,
        'Secrétariat',
        'Secrétariat',
      ),
      e(
        250,
        AuditAction.accountCreated,
        'u-admin',
        adm,
        'Tablette · Monsieur le Ministre',
      ),
      e(
        1440 + 30,
        AuditAction.meetingClosed,
        'u-sec',
        sec,
        'Numérisation des manuscrits de Chinguetti',
        '2 décisions',
      ),
      e(
        1440 + 90,
        AuditAction.instructionValidated,
        'u-minister',
        min,
        'Cheikh Ould Abdallahi',
      ),
    ];
  }

  /// The pilot's three posts: two report live, one has gone quiet.
  static List<DeviceStatus> devices(DateTime now) => [
    DeviceStatus(
      uid: 'u-minister',
      name: 'Monsieur le Ministre',
      role: Role.minister,
      personId: 'minister',
      lastSeen: now.subtract(const Duration(seconds: 40)),
      version: 'demo',
      platform: 'Android 14 · Galaxy Tab S9',
      locale: 'ar',
    ),
    DeviceStatus(
      uid: 'u-sec-tab',
      name: 'Secrétariat du Ministre',
      role: Role.secretariat,
      lastSeen: now.subtract(const Duration(minutes: 1)),
      version: 'demo',
      platform: 'Android 13 · Galaxy Tab A8',
      locale: 'fr',
    ),
    DeviceStatus(
      uid: 'u-dp-tab',
      name: 'Conservation du patrimoine',
      role: Role.director,
      personId: 'p-sb',
      lastSeen: now.subtract(const Duration(hours: 3, minutes: 12)),
      version: 'demo',
      platform: 'Android 13 · Lenovo Tab M10',
      locale: 'ar',
    ),
  ];

  /// Bodies under supervision, fictional heads (demo only).
  static const organs = [
    Organ(
      id: 'org-presse',
      nameFr: 'Agence nationale de presse',
      nameAr: 'الوكالة الوطنية للصحافة',
      shortName: 'ANP',
      headName: 'Mohamed Vall Ould Sidi',
      headTitle: 'Directeur général',
      phone: '+222 45 25 00 01',
      contacts: [
        MeetingGuest(
          name: 'Khadijetou Mint Ahmed',
          title: 'Rédactrice en chef',
          phone: '+222 45 25 00 02',
        ),
      ],
    ),
    Organ(
      id: 'org-musees',
      nameFr: 'Office national des musées',
      nameAr: 'المكتب الوطني للمتاحف',
      shortName: 'ONM',
      headName: 'Sid’Ahmed Ould Baba',
      headTitle: 'Directeur',
      phone: '+222 45 25 10 10',
    ),
    Organ(
      id: 'org-biblio',
      nameFr: 'Bibliothèque nationale',
      nameAr: 'المكتبة الوطنية',
      shortName: 'BN',
      headName: 'Zeinabou Mint Mohamed',
      headTitle: 'Directrice',
      phone: '+222 45 25 20 20',
    ),
    Organ(
      id: 'org-manuscrits',
      nameFr: 'Fondation pour la sauvegarde des villes anciennes',
      nameAr: 'مؤسسة صون المدن القديمة',
      shortName: 'FSVA',
      headName: 'Ely Cheikh Ould Hamdi',
      headTitle: 'Président',
      phone: '+222 45 25 30 30',
    ),
  ];
}
