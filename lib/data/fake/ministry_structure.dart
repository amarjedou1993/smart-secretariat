import '../models.dart';

/// The ministry's official structure: décret n° 182-2024 of 30 September
/// 2024 (Journal officiel n° 1571, 15 December 2024, pages 960 to 975).
///
/// Posts only, never a real name: a post nobody holds in the directory shows
/// as to be confirmed until the ministry gives the name. The French words are
/// the decree's. The Arabic ones are translated and [Directorate.arToCheck]
/// says so: the ministry must check them.
const ministryStructure = [
  Directorate(
    id: 'cabinet',
    nameFr: 'Cabinet du Ministre',
    nameAr: 'ديوان الوزير',
    order: 0,
    arToCheck: true,
    services: [
      Service('Inspection générale interne', 'المفتشية العامة الداخلية'),
    ],
    posts: [
      Post(
        id: 'cabinet-ct-legal',
        titleFr: 'Conseiller technique chargé des affaires juridiques',
        titleAr: 'المستشار الفني المكلف بالشؤون القانونية',
        categoryId: 'adviser',
      ),
      Post(
        id: 'cabinet-ct-culture',
        titleFr: 'Conseiller technique chargé de la Culture et du Patrimoine',
        titleAr: 'المستشار الفني المكلف بالثقافة والتراث',
        categoryId: 'adviser',
      ),
      Post(
        id: 'cabinet-ct-arts',
        titleFr: 'Conseiller technique chargé des Arts',
        titleAr: 'المستشار الفني المكلف بالفنون',
        categoryId: 'adviser',
      ),
      Post(
        id: 'cabinet-ct-communication',
        titleFr: 'Conseiller technique chargé de la Communication',
        titleAr: 'المستشار الفني المكلف بالاتصال',
        categoryId: 'adviser',
      ),
      Post(
        id: 'cabinet-ct-press',
        titleFr: 'Conseiller technique chargé des libertés médiatiques et de la professionnalisation de la presse',
        titleAr: 'المستشار الفني المكلف بالحريات الإعلامية ومهنية الصحافة',
        categoryId: 'adviser',
      ),
      Post(
        id: 'cabinet-ct-training',
        titleFr: 'Conseiller technique chargé de la Formation',
        titleAr: 'المستشار الفني المكلف بالتكوين',
        categoryId: 'adviser',
      ),
      Post(
        id: 'cabinet-ct-parliament',
        titleFr: 'Conseiller technique chargé des Relations avec le Parlement',
        titleAr: 'المستشار الفني المكلف بالعلاقات مع البرلمان',
        categoryId: 'adviser',
      ),
      Post(
        id: 'cabinet-ct-evaluation',
        titleFr: 'Conseiller technique chargé de l\'Évaluation et du Suivi',
        titleAr: 'المستشار الفني المكلف بالتقييم والمتابعة',
        categoryId: 'adviser',
      ),
      Post(
        id: 'cabinet-ig',
        titleFr: 'Inspecteur général',
        titleAr: 'المفتش العام',
        categoryId: 'inspection',
      ),
      Post(
        id: 'cabinet-inspector',
        titleFr: 'Inspecteur',
        titleAr: 'مفتش',
        categoryId: 'inspection',
        seats: 5,
      ),
      Post(
        id: 'cabinet-attache',
        titleFr: 'Attaché au Cabinet',
        titleAr: 'ملحق بالديوان',
        categoryId: 'cabinetStaff',
        seats: 6,
      ),
      Post(
        id: 'cabinet-ps',
        titleFr: 'Secrétaire particulier du Ministre',
        titleAr: 'السكرتير الخاص للوزير',
        categoryId: 'cabinetStaff',
      ),
      Post(
        id: 'cabinet-security',
        titleFr: 'Chef de division, sécurité du Ministre',
        titleAr: 'رئيس قسم أمن الوزير',
        categoryId: 'cabinetStaff',
      ),
      Post(
        id: 'cabinet-secretariat',
        titleFr: 'Chef de division, secrétariat du Ministre',
        titleAr: 'رئيس قسم سكرتاريا الوزير',
        categoryId: 'cabinetStaff',
      ),
    ],
  ),
  Directorate(
    id: 'sg',
    nameFr: 'Secrétariat général',
    nameAr: 'الأمانة العامة',
    order: 1,
    arToCheck: true,
    services: [
      Service('Secrétariat central', 'السكرتاريا المركزية'),
      Service('Traduction', 'الترجمة'),
      Service('Informatique', 'المعلوماتية'),
      Service('Accueil et orientation du public', 'استقبال وتوجيه الجمهور'),
      Service('Documentation et archives', 'التوثيق والأرشيف'),
    ],
    posts: [
      Post(
        id: 'sg-head',
        titleFr: 'Secrétaire général',
        titleAr: 'الأمين العام',
        categoryId: 'sg',
      ),
    ],
  ),
  Directorate(
    id: 'heritage',
    nameFr: 'Conservation nationale du patrimoine',
    nameAr: 'المحافظة الوطنية للتراث',
    order: 2,
    arToCheck: true,
    services: [
      Service('Inventaire et protection juridique', 'الجرد والحماية القانونية'),
      Service(
        'Sauvegarde, restauration et infrastructures',
        'الصون والترميم والبنى التحتية',
      ),
      Service('Manifestations et festivals', 'التظاهرات والمهرجانات'),
      Service('Appui à la production culturelle', 'دعم الإنتاج الثقافي'),
    ],
    posts: [
      Post(
        id: 'heritage-head',
        titleFr: 'Conservateur national du patrimoine',
        titleAr: 'المحافظ الوطني للتراث',
        categoryId: 'director',
      ),
      Post(
        id: 'heritage-safeguard',
        titleFr: 'Chef du département des infrastructures, de la sauvegarde et de la restauration',
        titleAr: 'رئيس قطاع البنى التحتية والصون والترميم',
        categoryId: 'director',
      ),
      Post(
        id: 'heritage-promotion',
        titleFr: 'Chef du département de la promotion et de la valorisation du patrimoine',
        titleAr: 'رئيس قطاع ترقية وتثمين التراث',
        categoryId: 'director',
      ),
    ],
  ),
  Directorate(
    id: 'culture',
    nameFr: 'Direction de la Culture',
    nameAr: 'مديرية الثقافة',
    order: 3,
    arToCheck: true,
    services: [
      Service('Coordination et organisation', 'التنسيق والتنظيم'),
      Service('Soutien à la créativité culturelle', 'دعم الإبداع الثقافي'),
      Service('Propriété intellectuelle', 'الملكية الفكرية'),
      Service(
        'Promotion et vulgarisation des activités culturelles',
        'ترقية وتعميم الأنشطة الثقافية',
      ),
    ],
    posts: [
      Post(
        id: 'culture-head',
        titleFr: 'Directeur de la Culture',
        titleAr: 'مدير الثقافة',
        categoryId: 'director',
      ),
      Post(
        id: 'culture-deputy',
        titleFr: 'Directeur adjoint de la Culture',
        titleAr: 'المدير المساعد للثقافة',
        categoryId: 'deputy',
      ),
    ],
  ),
  Directorate(
    id: 'arts',
    nameFr: 'Direction des Arts',
    nameAr: 'مديرية الفنون',
    order: 4,
    arToCheck: true,
    services: [
      Service(
        'Promotion de la créativité artistique et des arts du spectacle',
        'ترقية الإبداع الفني وفنون العرض',
      ),
      Service('Arts visuels et numériques', 'الفنون البصرية والرقمية'),
    ],
    posts: [
      Post(
        id: 'arts-head',
        titleFr: 'Directeur des Arts',
        titleAr: 'مدير الفنون',
        categoryId: 'director',
      ),
      Post(
        id: 'arts-deputy',
        titleFr: 'Directeur adjoint des Arts',
        titleAr: 'المدير المساعد للفنون',
        categoryId: 'deputy',
      ),
    ],
  ),
  Directorate(
    id: 'books',
    nameFr: 'Direction du Livre et de la Lecture',
    nameAr: 'مديرية الكتاب والمطالعة',
    order: 5,
    arToCheck: true,
    services: [
      Service('Soutien à la production intellectuelle', 'دعم الإنتاج الفكري'),
      Service(
        'Bibliothèques et promotion de la lecture',
        'المكتبات وترقية المطالعة',
      ),
      Service('Impression et édition', 'الطباعة والنشر'),
      Service('Diffusion', 'التوزيع'),
    ],
    posts: [
      Post(
        id: 'books-head',
        titleFr: 'Directeur du Livre et de la Lecture',
        titleAr: 'مدير الكتاب والمطالعة',
        categoryId: 'director',
      ),
      Post(
        id: 'books-deputy',
        titleFr: 'Directeur adjoint du Livre et de la Lecture',
        titleAr: 'المدير المساعد للكتاب والمطالعة',
        categoryId: 'deputy',
      ),
    ],
  ),
  Directorate(
    id: 'communication',
    nameFr: 'Direction de la Communication',
    nameAr: 'مديرية الاتصال',
    order: 6,
    arToCheck: true,
    services: [
      Service(
        'Développement des médias et professionnalisation',
        'تطوير وسائل الإعلام والمهنية',
      ),
      Service(
        'Accréditations et relations avec la presse',
        'الاعتمادات والعلاقات مع الصحافة',
      ),
    ],
    posts: [
      Post(
        id: 'communication-head',
        titleFr: 'Directeur de la Communication',
        titleAr: 'مدير الاتصال',
        categoryId: 'director',
      ),
      Post(
        id: 'communication-deputy',
        titleFr: 'Directeur adjoint de la Communication',
        titleAr: 'المدير المساعد للاتصال',
        categoryId: 'deputy',
      ),
    ],
  ),
  Directorate(
    id: 'audiovisual',
    nameFr: 'Direction de la Communication audiovisuelle',
    nameAr: 'مديرية الاتصال السمعي البصري',
    order: 7,
    arToCheck: true,
    services: [Service('Régulation', 'التنظيم'), Service('Suivi', 'المتابعة')],
    posts: [
      Post(
        id: 'audiovisual-head',
        titleFr: 'Directeur de la Communication audiovisuelle',
        titleAr: 'مدير الاتصال السمعي البصري',
        categoryId: 'director',
      ),
      Post(
        id: 'audiovisual-deputy',
        titleFr: 'Directeur adjoint de la Communication audiovisuelle',
        titleAr: 'المدير المساعد للاتصال السمعي البصري',
        categoryId: 'deputy',
      ),
    ],
  ),
  Directorate(
    id: 'digital',
    nameFr: 'Direction des Médias électroniques et numériques',
    nameAr: 'مديرية الإعلام الإلكتروني والرقمي',
    order: 8,
    arToCheck: true,
    services: [
      Service('Veille électronique', 'الرصد الإلكتروني'),
      Service('Contenu numérique', 'المحتوى الرقمي'),
    ],
    posts: [
      Post(
        id: 'digital-head',
        titleFr: 'Directeur des Médias électroniques et numériques',
        titleAr: 'مدير الإعلام الإلكتروني والرقمي',
        categoryId: 'director',
      ),
      Post(
        id: 'digital-deputy',
        titleFr: 'Directeur adjoint des Médias électroniques et numériques',
        titleAr: 'المدير المساعد للإعلام الإلكتروني والرقمي',
        categoryId: 'deputy',
      ),
    ],
  ),
  Directorate(
    id: 'parliament',
    nameFr: 'Direction des Relations avec le Parlement',
    nameAr: 'مديرية العلاقات مع البرلمان',
    order: 9,
    arToCheck: true,
    services: [
      Service('Coordination', 'التنسيق'),
      Service('Études', 'الدراسات'),
      Service('Suivi du contrôle parlementaire', 'متابعة الرقابة البرلمانية'),
      Service('Archives parlementaires', 'الأرشيف البرلماني'),
    ],
    posts: [
      Post(
        id: 'parliament-head',
        titleFr: 'Directeur des Relations avec le Parlement',
        titleAr: 'مدير العلاقات مع البرلمان',
        categoryId: 'director',
      ),
      Post(
        id: 'parliament-deputy',
        titleFr: 'Directeur adjoint des Relations avec le Parlement',
        titleAr: 'المدير المساعد للعلاقات مع البرلمان',
        categoryId: 'deputy',
      ),
    ],
  ),
  Directorate(
    id: 'studies',
    nameFr: 'Direction des Études, de la Planification et du Suivi',
    nameAr: 'مديرية الدراسات والتخطيط والمتابعة',
    order: 10,
    arToCheck: true,
    services: [
      Service('Études', 'الدراسات'),
      Service('Planification', 'التخطيط'),
      Service('Suivi et évaluation', 'المتابعة والتقييم'),
      Service('Documentation', 'التوثيق'),
    ],
    posts: [
      Post(
        id: 'studies-head',
        titleFr: 'Directeur des Études, de la Planification et du Suivi',
        titleAr: 'مدير الدراسات والتخطيط والمتابعة',
        categoryId: 'director',
      ),
      Post(
        id: 'studies-deputy',
        titleFr:
            'Directeur adjoint des Études, de la Planification et du Suivi',
        titleAr: 'المدير المساعد للدراسات والتخطيط والمتابعة',
        categoryId: 'deputy',
      ),
    ],
  ),
  Directorate(
    id: 'cooperation',
    nameFr: 'Direction de la Coopération et des Relations extérieures',
    nameAr: 'مديرية التعاون والعلاقات الخارجية',
    order: 11,
    arToCheck: true,
    services: [
      Service('Coopération', 'التعاون'),
      Service('Relations extérieures', 'العلاقات الخارجية'),
    ],
    posts: [
      Post(
        id: 'cooperation-head',
        titleFr: 'Directeur de la Coopération et des Relations extérieures',
        titleAr: 'مدير التعاون والعلاقات الخارجية',
        categoryId: 'director',
      ),
      Post(
        id: 'cooperation-deputy',
        titleFr:
            'Directeur adjoint de la Coopération et des Relations extérieures',
        titleAr: 'المدير المساعد للتعاون والعلاقات الخارجية',
        categoryId: 'deputy',
      ),
    ],
  ),
  Directorate(
    id: 'finance',
    nameFr: 'Direction des Affaires financières',
    nameAr: 'مديرية الشؤون المالية',
    order: 12,
    arToCheck: true,
    services: [
      Service('Moyens généraux', 'الوسائل العامة'),
      Service('Comptabilité', 'المحاسبة'),
      Service('Marchés et achats', 'الصفقات والمشتريات'),
    ],
    posts: [
      Post(
        id: 'finance-head',
        titleFr: 'Directeur des Affaires financières',
        titleAr: 'مدير الشؤون المالية',
        categoryId: 'director',
      ),
      Post(
        id: 'finance-deputy',
        titleFr: 'Directeur adjoint des Affaires financières',
        titleAr: 'المدير المساعد للشؤون المالية',
        categoryId: 'deputy',
      ),
    ],
  ),
  Directorate(
    id: 'administration',
    nameFr: 'Direction des Affaires administratives',
    nameAr: 'مديرية الشؤون الإدارية',
    order: 13,
    arToCheck: true,
    services: [
      Service('Personnel', 'الأشخاص'),
      Service('Suivi', 'المتابعة'),
      Service('Formation', 'التكوين'),
      Service('Professionnalisation', 'التمهين'),
    ],
    posts: [
      Post(
        id: 'administration-head',
        titleFr: 'Directeur des Affaires administratives',
        titleAr: 'مدير الشؤون الإدارية',
        categoryId: 'director',
      ),
      Post(
        id: 'administration-deputy',
        titleFr: 'Directeur adjoint des Affaires administratives',
        titleAr: 'المدير المساعد للشؤون الإدارية',
        categoryId: 'deputy',
      ),
    ],
  ),
];
