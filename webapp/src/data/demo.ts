import { addDays, addMinutes, startOfDay } from '../lib/time';
import { ApiError, type Auth, type OpenApi } from './api';
import { clientApi } from './clientApi';
import { demoHistory } from './demoHistory';
import { demoSpeech, demoVoice } from './demoFiles';
import { deskLine } from './lines';
import { MemoryStore } from './memory';
import type {
  Account,
  Appointment,
  AppUser,
  AudienceRequest,
  AuditArea,
  EventKind,
  Instruction,
  Meeting,
  MeetingResponse,
  OfficeId,
  Organ,
  Directorate,
  Person,
  Role,
  SignFolder,
  Speech,
  Summon,
  Visit,
  VisitorCategory,
  VoiceCall,
} from './models';
import type { Doc } from './store';

/**
 * Fictional data, the same as lib/data/fake/ of the Flutter app. Every name
 * is invented.
 */

const person = (
  id: string,
  fullName: string,
  titleFr: string,
  titleAr: string,
  categoryId: string,
  role: Role,
  directorateId: string,
  extra: Partial<Person> = {},
): Person => ({
  id,
  fullName,
  titleFr,
  titleAr,
  categoryId,
  role,
  directorateId,
  photoUrl: `asset:assets/demo/${id}.jpg`,
  canBeSummoned: true,
  active: true,
  ...extra,
});

const people: Person[] = [
  person('minister', 'Monsieur le Ministre', 'Ministre de la Culture', 'وزير الثقافة', 'sg', 'minister', 'cabinet', { canBeSummoned: false }),
  person('p-as', 'Ahmed Salem Ould Mohamed', 'Secrétaire général', 'الأمين العام', 'sg', 'secretaryGeneral', 'sg', { postId: 'sg-head', office: 'Bureau 201', extension: '1201' }),
  person('p-dc', 'Yahya Ould Cheikh Ahmed', 'Directeur de Cabinet', 'مدير الديوان', 'adviser', 'cabinetDirector', 'cabinet', { office: 'Bureau 203', extension: '1203' }),
  person('p-sb', 'Sidi Mohamed Ould Brahim', 'Conservateur national du patrimoine', 'المحافظ الوطني للتراث', 'director', 'director', 'heritage', { postId: 'heritage-head', office: 'Bureau 214', extension: '1214' }),
  person('p-ma', 'Mariem Mint Ahmed', 'Directrice des Arts', 'مديرة الفنون', 'director', 'director', 'arts', { postId: 'arts-head' }),
  person('p-ca', 'Cheikh Ould Abdallahi', 'Directeur du Livre et de la Lecture', 'مدير الكتاب والمطالعة', 'director', 'director', 'books', { postId: 'books-head' }),
  person('p-ac', 'Aïchetou Mint Cheikh', 'Cheffe du département de la promotion et de la valorisation du patrimoine', 'رئيسة قطاع ترقية وتثمين التراث', 'director', 'director', 'heritage', { postId: 'heritage-promotion' }),
  person('p-ml', 'Mohamed Lemine Ould Babe', 'Directeur adjoint des Arts', 'المدير المساعد للفنون', 'deputy', 'deputyDirector', 'arts', { postId: 'arts-deputy', office: 'Bureau 118', extension: '1118' }),
  person('p-fs', 'Fatimetou Mint Sidi', 'Conseillère technique chargée des affaires juridiques', 'المستشارة الفنية المكلفة بالشؤون القانونية', 'adviser', 'adviser', 'cabinet', { postId: 'cabinet-ct-legal', attachedTo: 'sg' }),
  person('p-be', 'Brahim Ould Ely', 'Conseiller technique chargé de la Communication', 'المستشار الفني المكلف بالاتصال', 'adviser', 'adviser', 'cabinet', { postId: 'cabinet-ct-communication' }),
  person('p-km', 'Khadijetou Mint Moctar', 'Chargée de mission', 'مكلفة بمهمة', 'mission', 'chargeDeMission', 'cabinet'),
  person('p-ab', 'Abdallahi Ould Sidi Mahmoud', 'Chargé de mission', 'مكلف بمهمة', 'mission', 'chargeDeMission', 'cabinet'),
  person('p-em', 'El Moustapha Ould Yahya', 'Chargé de mission', 'مكلف بمهمة', 'mission', 'chargeDeMission', 'cabinet'),
];

const staffCategories = [
  { id: 'sg', nameFr: 'Secrétaire général', nameAr: 'الأمين العام', order: 0 },
  { id: 'director', nameFr: 'Directeurs', nameAr: 'المديرون', order: 1 },
  { id: 'deputy', nameFr: 'Directeurs adjoints', nameAr: 'المديرون المساعدون', order: 2 },
  { id: 'adviser', nameFr: 'Conseillers', nameAr: 'المستشارون', order: 3 },
  { id: 'mission', nameFr: 'Chargés de mission', nameAr: 'المكلفون بمهمة', order: 4 },
  { id: 'inspection', nameFr: 'Inspection générale interne', nameAr: 'المفتشية العامة الداخلية', order: 5 },
  { id: 'cabinetStaff', nameFr: 'Attachés et secrétariat du Cabinet', nameAr: 'ملحقو وسكرتاريا الديوان', order: 6 },
];

/**
 * The ministry's official structure, the same as lib/data/fake/ministry_structure.dart:
 * décret n° 182-2024 of 30 September 2024. Posts only, never a real name; the
 * Arabic words are translated and still to be checked by the ministry.
 */
const directorates: Directorate[] = [
  {
    id: 'cabinet', nameFr: 'Cabinet du Ministre', nameAr: 'ديوان الوزير', order: 0, arToCheck: true,
    services: [
      { nameFr: 'Inspection générale interne', nameAr: 'المفتشية العامة الداخلية' },
    ],
    posts: [
      { id: 'cabinet-ct-legal', titleFr: 'Conseiller technique chargé des affaires juridiques', titleAr: 'المستشار الفني المكلف بالشؤون القانونية', categoryId: 'adviser' },
      { id: 'cabinet-ct-culture', titleFr: 'Conseiller technique chargé de la Culture et du Patrimoine', titleAr: 'المستشار الفني المكلف بالثقافة والتراث', categoryId: 'adviser' },
      { id: 'cabinet-ct-arts', titleFr: 'Conseiller technique chargé des Arts', titleAr: 'المستشار الفني المكلف بالفنون', categoryId: 'adviser' },
      { id: 'cabinet-ct-communication', titleFr: 'Conseiller technique chargé de la Communication', titleAr: 'المستشار الفني المكلف بالاتصال', categoryId: 'adviser' },
      { id: 'cabinet-ct-press', titleFr: 'Conseiller technique chargé des libertés médiatiques et de la professionnalisation de la presse', titleAr: 'المستشار الفني المكلف بالحريات الإعلامية ومهنية الصحافة', categoryId: 'adviser' },
      { id: 'cabinet-ct-training', titleFr: 'Conseiller technique chargé de la Formation', titleAr: 'المستشار الفني المكلف بالتكوين', categoryId: 'adviser' },
      { id: 'cabinet-ct-parliament', titleFr: 'Conseiller technique chargé des Relations avec le Parlement', titleAr: 'المستشار الفني المكلف بالعلاقات مع البرلمان', categoryId: 'adviser' },
      { id: 'cabinet-ct-evaluation', titleFr: "Conseiller technique chargé de l'Évaluation et du Suivi", titleAr: 'المستشار الفني المكلف بالتقييم والمتابعة', categoryId: 'adviser' },
      { id: 'cabinet-ig', titleFr: 'Inspecteur général', titleAr: 'المفتش العام', categoryId: 'inspection' },
      { id: 'cabinet-inspector', titleFr: 'Inspecteur', titleAr: 'مفتش', categoryId: 'inspection', seats: 5 },
      { id: 'cabinet-attache', titleFr: 'Attaché au Cabinet', titleAr: 'ملحق بالديوان', categoryId: 'cabinetStaff', seats: 6 },
      { id: 'cabinet-ps', titleFr: 'Secrétaire particulier du Ministre', titleAr: 'السكرتير الخاص للوزير', categoryId: 'cabinetStaff' },
      { id: 'cabinet-security', titleFr: 'Chef de division, sécurité du Ministre', titleAr: 'رئيس قسم أمن الوزير', categoryId: 'cabinetStaff' },
      { id: 'cabinet-secretariat', titleFr: 'Chef de division, secrétariat du Ministre', titleAr: 'رئيس قسم سكرتاريا الوزير', categoryId: 'cabinetStaff' },
    ],
  },
  {
    id: 'sg', nameFr: 'Secrétariat général', nameAr: 'الأمانة العامة', order: 1, arToCheck: true,
    services: [
      { nameFr: 'Secrétariat central', nameAr: 'السكرتاريا المركزية' },
      { nameFr: 'Traduction', nameAr: 'الترجمة' },
      { nameFr: 'Informatique', nameAr: 'المعلوماتية' },
      { nameFr: 'Accueil et orientation du public', nameAr: 'استقبال وتوجيه الجمهور' },
      { nameFr: 'Documentation et archives', nameAr: 'التوثيق والأرشيف' },
    ],
    posts: [
      { id: 'sg-head', titleFr: 'Secrétaire général', titleAr: 'الأمين العام', categoryId: 'sg' },
    ],
  },
  {
    id: 'heritage', nameFr: 'Conservation nationale du patrimoine', nameAr: 'المحافظة الوطنية للتراث', order: 2, arToCheck: true,
    services: [
      { nameFr: 'Inventaire et protection juridique', nameAr: 'الجرد والحماية القانونية' },
      { nameFr: 'Sauvegarde, restauration et infrastructures', nameAr: 'الصون والترميم والبنى التحتية' },
      { nameFr: 'Manifestations et festivals', nameAr: 'التظاهرات والمهرجانات' },
      { nameFr: 'Appui à la production culturelle', nameAr: 'دعم الإنتاج الثقافي' },
    ],
    posts: [
      { id: 'heritage-head', titleFr: 'Conservateur national du patrimoine', titleAr: 'المحافظ الوطني للتراث', categoryId: 'director' },
      { id: 'heritage-safeguard', titleFr: 'Chef du département des infrastructures, de la sauvegarde et de la restauration', titleAr: 'رئيس قطاع البنى التحتية والصون والترميم', categoryId: 'director' },
      { id: 'heritage-promotion', titleFr: 'Chef du département de la promotion et de la valorisation du patrimoine', titleAr: 'رئيس قطاع ترقية وتثمين التراث', categoryId: 'director' },
    ],
  },
  {
    id: 'culture', nameFr: 'Direction de la Culture', nameAr: 'مديرية الثقافة', order: 3, arToCheck: true,
    services: [
      { nameFr: 'Coordination et organisation', nameAr: 'التنسيق والتنظيم' },
      { nameFr: 'Soutien à la créativité culturelle', nameAr: 'دعم الإبداع الثقافي' },
      { nameFr: 'Propriété intellectuelle', nameAr: 'الملكية الفكرية' },
      { nameFr: 'Promotion et vulgarisation des activités culturelles', nameAr: 'ترقية وتعميم الأنشطة الثقافية' },
    ],
    posts: [
      { id: 'culture-head', titleFr: 'Directeur de la Culture', titleAr: 'مدير الثقافة', categoryId: 'director' },
      { id: 'culture-deputy', titleFr: 'Directeur adjoint de la Culture', titleAr: 'المدير المساعد للثقافة', categoryId: 'deputy' },
    ],
  },
  {
    id: 'arts', nameFr: 'Direction des Arts', nameAr: 'مديرية الفنون', order: 4, arToCheck: true,
    services: [
      { nameFr: 'Promotion de la créativité artistique et des arts du spectacle', nameAr: 'ترقية الإبداع الفني وفنون العرض' },
      { nameFr: 'Arts visuels et numériques', nameAr: 'الفنون البصرية والرقمية' },
    ],
    posts: [
      { id: 'arts-head', titleFr: 'Directeur des Arts', titleAr: 'مدير الفنون', categoryId: 'director' },
      { id: 'arts-deputy', titleFr: 'Directeur adjoint des Arts', titleAr: 'المدير المساعد للفنون', categoryId: 'deputy' },
    ],
  },
  {
    id: 'books', nameFr: 'Direction du Livre et de la Lecture', nameAr: 'مديرية الكتاب والمطالعة', order: 5, arToCheck: true,
    services: [
      { nameFr: 'Soutien à la production intellectuelle', nameAr: 'دعم الإنتاج الفكري' },
      { nameFr: 'Bibliothèques et promotion de la lecture', nameAr: 'المكتبات وترقية المطالعة' },
      { nameFr: 'Impression et édition', nameAr: 'الطباعة والنشر' },
      { nameFr: 'Diffusion', nameAr: 'التوزيع' },
    ],
    posts: [
      { id: 'books-head', titleFr: 'Directeur du Livre et de la Lecture', titleAr: 'مدير الكتاب والمطالعة', categoryId: 'director' },
      { id: 'books-deputy', titleFr: 'Directeur adjoint du Livre et de la Lecture', titleAr: 'المدير المساعد للكتاب والمطالعة', categoryId: 'deputy' },
    ],
  },
  {
    id: 'communication', nameFr: 'Direction de la Communication', nameAr: 'مديرية الاتصال', order: 6, arToCheck: true,
    services: [
      { nameFr: 'Développement des médias et professionnalisation', nameAr: 'تطوير وسائل الإعلام والمهنية' },
      { nameFr: 'Accréditations et relations avec la presse', nameAr: 'الاعتمادات والعلاقات مع الصحافة' },
    ],
    posts: [
      { id: 'communication-head', titleFr: 'Directeur de la Communication', titleAr: 'مدير الاتصال', categoryId: 'director' },
      { id: 'communication-deputy', titleFr: 'Directeur adjoint de la Communication', titleAr: 'المدير المساعد للاتصال', categoryId: 'deputy' },
    ],
  },
  {
    id: 'audiovisual', nameFr: 'Direction de la Communication audiovisuelle', nameAr: 'مديرية الاتصال السمعي البصري', order: 7, arToCheck: true,
    services: [
      { nameFr: 'Régulation', nameAr: 'التنظيم' },
      { nameFr: 'Suivi', nameAr: 'المتابعة' },
    ],
    posts: [
      { id: 'audiovisual-head', titleFr: 'Directeur de la Communication audiovisuelle', titleAr: 'مدير الاتصال السمعي البصري', categoryId: 'director' },
      { id: 'audiovisual-deputy', titleFr: 'Directeur adjoint de la Communication audiovisuelle', titleAr: 'المدير المساعد للاتصال السمعي البصري', categoryId: 'deputy' },
    ],
  },
  {
    id: 'digital', nameFr: 'Direction des Médias électroniques et numériques', nameAr: 'مديرية الإعلام الإلكتروني والرقمي', order: 8, arToCheck: true,
    services: [
      { nameFr: 'Veille électronique', nameAr: 'الرصد الإلكتروني' },
      { nameFr: 'Contenu numérique', nameAr: 'المحتوى الرقمي' },
    ],
    posts: [
      { id: 'digital-head', titleFr: 'Directeur des Médias électroniques et numériques', titleAr: 'مدير الإعلام الإلكتروني والرقمي', categoryId: 'director' },
      { id: 'digital-deputy', titleFr: 'Directeur adjoint des Médias électroniques et numériques', titleAr: 'المدير المساعد للإعلام الإلكتروني والرقمي', categoryId: 'deputy' },
    ],
  },
  {
    id: 'parliament', nameFr: 'Direction des Relations avec le Parlement', nameAr: 'مديرية العلاقات مع البرلمان', order: 9, arToCheck: true,
    services: [
      { nameFr: 'Coordination', nameAr: 'التنسيق' },
      { nameFr: 'Études', nameAr: 'الدراسات' },
      { nameFr: 'Suivi du contrôle parlementaire', nameAr: 'متابعة الرقابة البرلمانية' },
      { nameFr: 'Archives parlementaires', nameAr: 'الأرشيف البرلماني' },
    ],
    posts: [
      { id: 'parliament-head', titleFr: 'Directeur des Relations avec le Parlement', titleAr: 'مدير العلاقات مع البرلمان', categoryId: 'director' },
      { id: 'parliament-deputy', titleFr: 'Directeur adjoint des Relations avec le Parlement', titleAr: 'المدير المساعد للعلاقات مع البرلمان', categoryId: 'deputy' },
    ],
  },
  {
    id: 'studies', nameFr: 'Direction des Études, de la Planification et du Suivi', nameAr: 'مديرية الدراسات والتخطيط والمتابعة', order: 10, arToCheck: true,
    services: [
      { nameFr: 'Études', nameAr: 'الدراسات' },
      { nameFr: 'Planification', nameAr: 'التخطيط' },
      { nameFr: 'Suivi et évaluation', nameAr: 'المتابعة والتقييم' },
      { nameFr: 'Documentation', nameAr: 'التوثيق' },
    ],
    posts: [
      { id: 'studies-head', titleFr: 'Directeur des Études, de la Planification et du Suivi', titleAr: 'مدير الدراسات والتخطيط والمتابعة', categoryId: 'director' },
      { id: 'studies-deputy', titleFr: 'Directeur adjoint des Études, de la Planification et du Suivi', titleAr: 'المدير المساعد للدراسات والتخطيط والمتابعة', categoryId: 'deputy' },
    ],
  },
  {
    id: 'cooperation', nameFr: 'Direction de la Coopération et des Relations extérieures', nameAr: 'مديرية التعاون والعلاقات الخارجية', order: 11, arToCheck: true,
    services: [
      { nameFr: 'Coopération', nameAr: 'التعاون' },
      { nameFr: 'Relations extérieures', nameAr: 'العلاقات الخارجية' },
    ],
    posts: [
      { id: 'cooperation-head', titleFr: 'Directeur de la Coopération et des Relations extérieures', titleAr: 'مدير التعاون والعلاقات الخارجية', categoryId: 'director' },
      { id: 'cooperation-deputy', titleFr: 'Directeur adjoint de la Coopération et des Relations extérieures', titleAr: 'المدير المساعد للتعاون والعلاقات الخارجية', categoryId: 'deputy' },
    ],
  },
  {
    id: 'finance', nameFr: 'Direction des Affaires financières', nameAr: 'مديرية الشؤون المالية', order: 12, arToCheck: true,
    services: [
      { nameFr: 'Moyens généraux', nameAr: 'الوسائل العامة' },
      { nameFr: 'Comptabilité', nameAr: 'المحاسبة' },
      { nameFr: 'Marchés et achats', nameAr: 'الصفقات والمشتريات' },
    ],
    posts: [
      { id: 'finance-head', titleFr: 'Directeur des Affaires financières', titleAr: 'مدير الشؤون المالية', categoryId: 'director' },
      { id: 'finance-deputy', titleFr: 'Directeur adjoint des Affaires financières', titleAr: 'المدير المساعد للشؤون المالية', categoryId: 'deputy' },
    ],
  },
  {
    id: 'administration', nameFr: 'Direction des Affaires administratives', nameAr: 'مديرية الشؤون الإدارية', order: 13, arToCheck: true,
    services: [
      { nameFr: 'Personnel', nameAr: 'الأشخاص' },
      { nameFr: 'Suivi', nameAr: 'المتابعة' },
      { nameFr: 'Formation', nameAr: 'التكوين' },
      { nameFr: 'Professionnalisation', nameAr: 'التمهين' },
    ],
    posts: [
      { id: 'administration-head', titleFr: 'Directeur des Affaires administratives', titleAr: 'مدير الشؤون الإدارية', categoryId: 'director' },
      { id: 'administration-deputy', titleFr: 'Directeur adjoint des Affaires administratives', titleAr: 'المدير المساعد للشؤون الإدارية', categoryId: 'deputy' },
    ],
  },
];

const visitorCategories: VisitorCategory[] = [
  { id: 'diplomat', nameFr: 'Diplomate', nameAr: 'دبلوماسي', priority: 5, alert: 'special', notifySecretariatOnReschedule: true },
  { id: 'vip', nameFr: 'VIP', nameAr: 'شخصية مهمة', priority: 5, alert: 'special', notifySecretariatOnReschedule: true },
  { id: 'official', nameFr: 'Officiel', nameAr: 'رسمي', priority: 4, alert: 'priority' },
  { id: 'press', nameFr: 'Presse', nameAr: 'صحافة', priority: 3, alert: 'standard' },
  { id: 'artist', nameFr: 'Artiste', nameAr: 'فنان', priority: 3, alert: 'standard' },
  { id: 'citizen', nameFr: 'Citoyen', nameAr: 'مواطن', priority: 2, alert: 'standard' },
  { id: 'other', nameFr: 'Autre', nameAr: 'أخرى', priority: 1, alert: 'standard', needsDetail: true },
];

const organs: Organ[] = [
  { id: 'org-presse', nameFr: 'Agence nationale de presse', nameAr: 'الوكالة الوطنية للصحافة', shortName: 'ANP', headName: 'Mohamed Vall Ould Sidi', headTitle: 'Directeur général', phone: '+222 00 00 00 01', contacts: [{ name: 'Oumou Mint Hamady', title: 'Rédactrice en chef', phone: '+222 00 00 00 02' }] },
  { id: 'org-biblio', nameFr: 'Bibliothèque nationale', nameAr: 'المكتبة الوطنية', shortName: 'BN', headName: 'Zeinabou Mint Mohamed', headTitle: 'Directrice', phone: '+222 00 00 00 03' },
];

function appointments(now: Date): Appointment[] {
  const today = startOfDay(now);
  const a = (
    id: string,
    day: number,
    h: number,
    m: number,
    visitorName: string,
    categoryId: string,
    organisation: string | null,
    subject: string,
    minutes = 30,
    hostId: OfficeId = 'minister',
    location = hostId === 'sg' ? 'Bureau du SG, 201' : 'Bureau du Ministre',
  ): Appointment => ({
    id,
    hostId,
    visitorName,
    organisation,
    categoryId,
    subject,
    location,
    start: addMinutes(addDays(today, day), h * 60 + m),
    minutes,
    status: 'scheduled',
    createdBy: 'demo',
    onWall: ['a4', 'a6'].includes(id),
    seriesId: null,
  });
  /** What the head of the office goes to. */
  const e = (
    id: string,
    kind: EventKind,
    day: number,
    h: number,
    title: string,
    location: string,
    minutes: number,
    extra: Partial<Appointment> = {},
  ): Appointment => ({
    ...a(id, day, h, 0, title, '', null, '', minutes, 'minister', location),
    subject: null,
    kind,
    createdBy: 'u-km',
    ...extra,
  });
  return [
    e('e1', 'ceremony', 1, 16, 'Ouverture du Festival des villes anciennes', 'Palais des congrès', 90, { speechWanted: true, notes: 'Départ du cortège à 15:30. Tenue traditionnelle.' }),
    e('e2', 'protocol', 2, 15, 'Accueil du ministre de la Culture du Sénégal', 'Salon d’honneur, aéroport Oumtounsy', 60, { urgent: true, speechWanted: true }),
    e('e3', 'mission', 3, 8, 'Mission à Chinguetti : bibliothèques restaurées', 'Chinguetti, Adrar', 240, { notes: 'Vol à 06:30, retour le soir.' }),
    e('sg-e1', 'outsideMeeting', 2, 9, 'Comité interministériel du budget', 'Ministère des Finances', 120, { hostId: 'sg', createdBy: 'demo' }),
    a('a1', 0, 9, 0, "S.E. l'Ambassadeur du Japon", 'diplomat', 'Ambassade du Japon', 'Coopération pour les bibliothèques de Chinguetti', 45),
    a('a2', 0, 10, 0, 'Mohamed Lemine Ould Sidi', 'official', 'Ministère des Affaires étrangères', 'Préparation de la semaine culturelle'),
    a('a3', 0, 11, 30, 'Aïcha Mint Brahim', 'press', 'Al Akhbar Culture', 'Entretien sur le Festival des villes anciennes', 40),
    a('a4', 0, 14, 0, 'Ensemble Tidinit', 'artist', 'Association des musiciens', 'Programme du festival', 60, 'minister', 'Salle de réunion'),
    a('a5', 0, 15, 30, 'Sidi Ould Ahmed Vall', 'citizen', null, 'Dossier de restauration d’une maison ancienne', 20),
    a('a6', 0, 17, 0, 'Délégation de l’UNESCO', 'vip', 'UNESCO', 'Patrimoine mondial : Ouadane et Oualata', 60, 'minister', 'Salle de réunion'),
    a('a7', -1, 10, 0, 'Fatimetou Mint Ely', 'official', 'Wilaya de l’Adrar', 'Musée régional'),
    a('a8', 1, 9, 30, 'Cheikh Ould Abdallahi', 'official', 'Conservation nationale du patrimoine', 'Point mensuel'),
    a('a9', 1, 11, 0, 'S.E. l’Ambassadeur d’Espagne', 'diplomat', 'Ambassade d’Espagne', 'Manuscrits', 45),
    a('a10', 2, 10, 30, 'Ahmedou Ould Mohamed', 'artist', 'Galerie Zeinart', 'Exposition de printemps'),
    a('a11', 3, 16, 0, 'Mariem Mint Ahmed', 'official', 'Direction des Arts', 'Budget des festivals'),
    a('a12', 4, 9, 0, 'Lemrabott Ould Cheikh', 'press', 'Radio Mauritanie', 'Émission spéciale'),
    a('sg-a1', 0, 9, 30, 'Directeur du Budget', 'official', 'Ministère des Finances', 'Crédits du patrimoine 2027', 30, 'sg'),
    a('sg-a2', 0, 11, 0, 'Mariem Mint Ahmed', 'official', 'Direction des Arts', 'Calendrier des festivals', 30, 'sg'),
    a('sg-a3', 0, 15, 0, 'Représentant de l’UNESCO', 'diplomat', 'Bureau de l’UNESCO', 'Inscription des manuscrits', 45, 'sg'),
    a('sg-a4', 1, 10, 0, 'Syndicat des artistes', 'artist', null, 'Statut de l’artiste', 30, 'sg'),
  ];
}

function visits(now: Date): Visit[] {
  const v = (
    id: string,
    ago: number,
    visitorName: string,
    categoryId: string,
    rank: number,
    organisation: string | null,
    purpose: string,
    hostId: OfficeId = 'minister',
  ): Visit => {
    // Never before midnight, or the demo would open on an empty room.
    const at = Math.max(addMinutes(now, -ago).getTime(), startOfDay(now).getTime());
    return { id, hostId, visitorName, organisation, categoryId, purpose, arrivedAt: new Date(at), status: 'waiting', rank };
  };
  return [
    v('v1', 34, 'Brahim Ould Mbarek', 'official', 1000, 'Direction de la Culture du Trarza', 'Signature des conventions'),
    v('v2', 21, 'Khadijetou Mint Saleck', 'artist', 2000, 'Collectif Teyaret', 'Invitation au vernissage'),
    v('v3', 9, 'Yahya Ould Bebaha', 'citizen', 3000, null, 'Demande d’audience'),
    v('sg-v1', 12, 'Cheikh Ould Abdallahi', 'official', 1000, 'Musée national', 'Budget des acquisitions', 'sg'),
    v('sg-v2', 4, 'Aminetou Mint Sidi', 'citizen', 2000, null, 'Dossier de bourse', 'sg'),
  ];
}

function audiences(now: Date): AudienceRequest[] {
  const tomorrow = addDays(startOfDay(now), 1);
  const r = (
    id: string,
    fromPersonId: string,
    fromUid: string,
    subject: string,
    minutes: number,
    preferred: number[],
    ago: number,
    extra: Partial<AudienceRequest> = {},
  ): AudienceRequest => {
    const p = people.find((x) => x.id === fromPersonId)!;
    return {
      id,
      hostId: 'minister',
      kind: 'audience',
      fromUid,
      fromPersonId,
      fromName: p.fullName,
      fromTitleFr: p.titleFr,
      fromTitleAr: p.titleAr,
      subject,
      urgent: false,
      minutes,
      preferred: preferred.map((m) => addMinutes(tomorrow, m)),
      createdAt: addMinutes(now, -ago),
      status: 'pending',
      organIds: [],
      attendeeIds: [],
      ...extra,
    };
  };
  return [
    r('aud-sg', 'p-as', 'u-sg', 'Préparation du Conseil des ministres de jeudi', 30, [540, 930], 25, { urgent: true }),
    r('aud-meet', 'p-em', 'u-em', 'Couverture médiatique de la Semaine du livre', 60, [660], 50, { kind: 'meeting', organIds: ['org-presse', 'org-biblio'], attendeeIds: ['p-ca'] }),
    r('aud-dir', 'p-sb', 'u-dir', 'Budget de restauration des manuscrits de Chinguetti', 45, [600], 180, {
      status: 'proposed',
      scheduledStart: addMinutes(tomorrow, 690),
      note: 'Le Ministre préfère en fin de matinée, avec le dossier chiffré.',
      decidedBy: 'Monsieur le Ministre',
      decidedAt: addMinutes(now, -60),
    }),
    r('aud-to-sg', 'p-ma', 'u-ma', 'Recrutement des agents pour les festivals', 30, [630], 40, { hostId: 'sg' }),
  ];
}

function folders(now: Date): SignFolder[] {
  const day = startOfDay(now);
  const f = (
    id: string,
    subject: string,
    dir: string,
    agoHours: number,
    extra: Partial<SignFolder> = {},
  ): SignFolder => {
    const d = directorates.find((x) => x.id === dir)!;
    const receivedAt = addMinutes(now, -agoHours * 60);
    const forMinister = extra.hostId !== 'sg';
    return {
      id,
      hostId: 'minister',
      subject,
      fromDirectorateId: dir,
      fromNameFr: d.nameFr,
      fromNameAr: d.nameAr,
      priority: 'normal',
      receivedAt,
      receivedBy: 'Secrétariat du SG',
      status: 'waiting',
      visaAt: forMinister ? addMinutes(receivedAt, agoHours * 20) : null,
      visaBy: forMinister ? 'Ahmed Salem Ould Mohamed' : null,
      ...extra,
    };
  };
  const photo = (n: string) => `asset:assets/demo/folders/${n}.jpg`;
  return [
    f('fol-d1', 'Convention de restauration des manuscrits de Chinguetti', 'heritage', 2, { priority: 'veryUrgent', dueAt: addMinutes(day, 17 * 60), photo: photo('convention'), note: 'Le partenaire signe demain matin.' }),
    f('fol-d2', 'Arrêté portant organisation du Festival des villes anciennes', 'arts', 27, { priority: 'urgent', dueAt: addMinutes(addDays(day, 1), 12 * 60), photo: photo('arrete') }),
    f('fol-d3', "Ordres de mission · délégation au Salon du livre d'Alger", 'books', 73, { priority: 'urgent', dueAt: addMinutes(day, -6 * 60), photo: photo('mission') }),
    f('fol-d4', "Courrier de remerciement à l'UNESCO", 'cabinet', 53),
    f('fol-d5', 'Attestations de stage · promotion 2026', 'heritage', 5),
    f('fol-d6', "Note de service · horaires d'ouverture des musées", 'heritage', 30, { status: 'signed', decidedAt: addMinutes(now, -180) }),
    f('fol-d7', "Budget prévisionnel des résidences d'artistes", 'arts', 48, { status: 'returned', remark: 'Revoir la ligne transport avec la DAF.', decidedAt: addMinutes(now, -1200) }),
    f('fol-d8', "Lettre d'invitation · Journées du conte", 'books', 96, { status: 'handedBack', decidedAt: addMinutes(now, -3 * 1440), handedBackAt: addMinutes(now, -2 * 1440) }),
    f('fol-sg1', 'Programme national de numérisation des manuscrits', 'heritage', 1, { hostId: 'sg', priority: 'urgent', dueAt: addMinutes(addDays(day, 1), 600), photo: photo('arrete') }),
    f('fol-sg2', 'Congés annuels · Direction des Arts', 'arts', 4, { hostId: 'sg' }),
    f('fol-sg3', 'Convention avec la Bibliothèque nationale de France', 'books', 26, { hostId: 'sg', priority: 'veryUrgent', dueAt: addMinutes(day, 16 * 60), photo: photo('convention'), note: 'À viser avant la visite de la délégation française.' }),
  ];
}

function instructions(now: Date): Instruction[] {
  const day = startOfDay(now);
  const base = { hostId: 'minister' as const, fromName: 'Monsieur le Ministre' };
  return [
    { ...base, id: 'ins-d1', groupId: 'g-d1', title: 'Inventaire des manuscrits restaurés en 2026', toPersonId: 'p-sb', toName: 'Sidi Mohamed Ould Brahim', priority: 'high', dueAt: addMinutes(addDays(day, 3), 720), createdAt: addMinutes(now, -40), status: 'sent' },
    { ...base, id: 'ins-d2', groupId: 'g-d2', title: 'Note sur le calendrier du Festival des villes anciennes', toPersonId: 'p-ma', toName: 'Mariem Mint Ahmed', priority: 'urgent', dueAt: addMinutes(day, -360), createdAt: addMinutes(now, -3 * 1440), status: 'inProgress', progressNote: 'Attente des dates confirmées par la wilaya.' },
    { ...base, id: 'ins-d3', groupId: 'g-d3', title: 'Projet de discours pour la Journée du patrimoine', toPersonId: 'p-as', toName: 'Ahmed Salem Ould Mohamed', priority: 'normal', dueAt: addMinutes(addDays(day, 1), 1020), createdAt: addMinutes(now, -2 * 1440), status: 'done', progressNote: 'Projet transmis au cabinet, version FR et AR.' },
    // Spoken, nothing written.
    { ...base, id: 'ins-d4', groupId: 'g-d4', title: '', recordings: [{ file: 'files/demo-voice', seconds: 6 }, { file: 'files/demo-voice-2', seconds: 6 }], toPersonId: 'p-be', toName: 'Brahim Ould Ely', priority: 'urgent', createdAt: addMinutes(now, -25), status: 'sent' },
  ];
}

function summons(now: Date): Summon[] {
  const s = (id: string, ago: number, toPersonId: string, extra: Partial<Summon>): Summon => ({
    id,
    hostId: 'minister',
    toPersonId,
    toName: people.find((x) => x.id === toPersonId)!.fullName,
    fromName: 'Monsieur le Ministre',
    urgency: 'normal',
    // Today's, even just after midnight.
    createdAt: new Date(Math.max(addMinutes(now, -ago).getTime(), startOfDay(now).getTime())),
    status: 'sent',
    ...extra,
  });
  return [
    s('sum-d1', 4, 'p-ma', { urgency: 'urgent', status: 'coming', note: 'Avec le programme du festival.' }),
    s('sum-d2', 11, 'p-fs', { status: 'delayed', etaMinutes: 10 }),
    s('sum-d3', 95, 'p-sb', { status: 'arrived' }),
  ];
}

function meetings(now: Date): Meeting[] {
  const ids = ['p-as', 'p-ma', 'p-sb', 'p-ca'];
  const invite = (list: string[], responses: MeetingResponse[]) =>
    list.map((id, i) => {
      const p = people.find((x) => x.id === id)!;
      return {
        personId: id,
        name: p.fullName,
        titleFr: p.titleFr,
        titleAr: p.titleAr,
        response: responses[i],
        delegate: responses[i] === 'represented' ? 'Aminata Mint Oumar' : null,
      };
    });
  return [
    {
      id: 'meet-d1',
      hostId: 'minister',
      title: 'Préparation du Festival des villes anciennes',
      location: 'Salle de réunion du cabinet',
      start: addMinutes(startOfDay(now), 16 * 60),
      minutes: 60,
      createdAt: addDays(now, -2),
      createdBy: 'Monsieur le Ministre',
      invitees: invite(ids, ['present', 'present', 'pending', 'absent']),
      inviteeIds: ids,
      cancelled: false,
      organIds: ['org-presse'],
      guests: [{ name: 'Oumou Mint Hamady', title: 'Agence nationale de presse' }],
      agenda: 'Programme des trois soirées\nTransport des troupes\nBudget et partenaires',
    },
    {
      id: 'meet-d2',
      hostId: 'minister',
      title: 'Semaine du livre\u00a0: bilan et suites',
      location: 'Salle de réunion du cabinet',
      start: addMinutes(addDays(startOfDay(now), -1), 11 * 60),
      minutes: 90,
      createdAt: addDays(now, -5),
      createdBy: 'Monsieur le Ministre',
      invitees: invite(['p-ca', 'p-be', 'p-em'], ['present', 'represented', 'absent']),
      inviteeIds: ['p-ca', 'p-be', 'p-em'],
      cancelled: false,
      organIds: ['org-biblio'],
      guests: [],
      decisions: [
        { id: 'dec-1', text: 'Préparer le calendrier des lectures dans les écoles.', personId: 'p-ca', personName: 'Cheikh Ould Abdallahi', dueAt: addMinutes(addDays(startOfDay(now), 6), 17 * 60) },
      ],
    },
  ];
}

function speeches(now: Date): Speech[] {
  return [
    ['Discours ouverture du festival, projet.pdf', 26] as const,
    ['Discours ouverture du festival.pdf', 3] as const,
  ].map(([name, ago], i) => ({
    id: `sp-demo-${i + 1}`,
    hostId: 'minister',
    appointmentId: 'e1',
    meetingId: null,
    file: `files/demo-speech-${i + 1}`,
    name,
    number: i + 1,
    urgent: false,
    uploadedBy: 'u-be',
    uploadedByName: 'Brahim Ould Ely',
    uploadedAt: addMinutes(now, -ago * 60),
  }));
}

function files(now: Date) {
  const file = (id: string, kind: 'speech' | 'voice', mime: string, by: string, data: Uint8Array) => ({ id, kind, mime, hostId: 'minister', by, at: now, data });
  return [
    file('demo-voice', 'voice', 'audio/wav', 'u-minister', demoVoice()),
    file('demo-voice-2', 'voice', 'audio/wav', 'u-minister', demoVoice()),
    ...[1, 2].map((n) => file(`demo-speech-${n}`, 'speech', 'application/pdf', 'u-be', demoSpeech())),
  ];
}

function calls(now: Date): VoiceCall[] {
  const c = (id: string, ago: number, extra: Partial<VoiceCall>): VoiceCall => ({
    id,
    fromUid: 'u-sg',
    fromLine: 'p-as',
    fromName: 'Ahmed Salem Ould Mohamed',
    toLine: 'minister',
    toName: 'Monsieur le Ministre',
    createdAt: addMinutes(now, -ago),
    status: 'ended',
    answeredAt: addMinutes(now, -ago),
    endedAt: addMinutes(now, 4.3 - ago),
    ...extra,
  });
  return [
    c('call-d1', 38, { status: 'missed', answeredAt: null }),
    c('call-d2', 1500, { fromUid: 'u-minister', fromLine: 'minister', fromName: 'Monsieur le Ministre', toLine: deskLine('minister'), toName: 'Secrétariat du Ministre' }),
    c('call-d3', 2990, {}),
    c('call-d4', 55, { toLine: deskLine('minister'), toName: 'Secrétariat du Ministre' }),
  ];
}

/** A morning of activity, so the log is not empty. */
function audit(now: Date) {
  const min = ['u-minister', 'Monsieur le Ministre'];
  const sec = ['u-sec', 'Secrétariat'];
  const sg = ['u-sgsec', 'Secrétariat du SG'];
  const adm = ['u-admin', 'Super-administrateur'];
  const e = (ago: number, area: AuditArea, action: string, [actorUid, actorName]: string[], target: string, detail: string | null = null) => ({
    id: `audit-d${ago}`,
    at: addMinutes(now, -ago),
    area,
    action,
    actorUid,
    actorName,
    target,
    detail,
  });
  return [
    e(8, 'reception', 'visitorRegistered', sec, 'Yahya Ould Bebaha', 'Citoyen'),
    e(24, 'folders', 'folderSigned', min, "Note de service · horaires d'ouverture des musées"),
    e(38, 'accounts', 'roleChanged', adm, 'Sidi Mohamed Ould Brahim', 'director'),
    e(55, 'summons', 'summonSent', sg, 'Mariem Mint Ahmed'),
    e(72, 'agenda', 'appointmentMoved', min, 'Délégation de l’UNESCO'),
    e(95, 'directory', 'photoApproved', sec, 'Aïchetou Mint Cheikh'),
    e(130, 'directory', 'personSaved', sec, 'El Moustapha Ould Yahya'),
    e(190, 'audiences', 'audienceProposed', min, 'Sidi Mohamed Ould Brahim', 'Budget de restauration des manuscrits'),
    e(250, 'accounts', 'accountCreated', adm, "Écran d'accueil", 'dashboard'),
    e(1440 + 30, 'meetings', 'meetingClosed', sec, 'Numérisation des manuscrits de Chinguetti', '2 décisions'),
    e(1440 + 90, 'instructions', 'instructionValidated', min, 'Cheikh Ould Abdallahi'),
    e(1440 + 210, 'settings', 'settingsChanged', adm, ''),
  ];
}

function devices(now: Date) {
  const d = (id: string, name: string, role: Role, ago: number, platform: string, locale = 'fr') => ({
    id,
    name,
    role,
    lastSeen: addMinutes(now, -ago),
    version: 'demo',
    platform,
    locale,
  });
  return [
    d('u-minister', 'Tablette du Ministre', 'minister', 1, 'Android 14 · Galaxy Tab S9', 'ar'),
    d('u-sec-tab', 'Secrétariat (bureau)', 'secretariat', 1, 'Android 13 · Galaxy Tab A8'),
    d('u-wall', 'Écran mural (hall)', 'wallScreen', 2, 'Android TV 12 · 55 pouces', 'ar'),
    d('u-hall-tab', "Tablette de l'accueil", 'reception', 1, 'Android 13 · Galaxy Tab A8'),
    d('u-dp-tab', 'Conservation du patrimoine', 'director', 2, 'Android 13 · Lenovo Tab M10', 'ar'),
    d('u-sg-tab', 'Tablette du SG', 'secretaryGeneral', 146, 'Android 14 · Galaxy Tab S9'),
  ];
}

/** Everyone who can sign in. */
function accounts(): (Omit<Account, 'uid'> & { id: string })[] {
  return [
    ...Object.entries(demoUsers).map(([email, { uid, ...u }]) =>
      u.role === 'minister'
        ? { ...u, id: uid, email: null, kind: 'device' as const, enrolmentCode: 'DEMO01' }
        : { ...u, id: uid, email, kind: 'dashboard' as const, enrolmentCode: null },
    ),
  ];
}

export function demoSeed(now: Date): Record<string, Doc[]> {
  const past = demoHistory(now, people, directorates);
  const seed: Record<string, object[]> = {
    people,
    staffCategories,
    directorates,
    visitorCategories,
    organs,
    appointments: appointments(now),
    visits: [...past.visits, ...visits(now)],
    audiences: [...audiences(now), ...past.audiences],
    folders: [...folders(now), ...past.folders],
    instructions: [...instructions(now), ...past.instructions],
    meetings: meetings(now),
    summons: [...summons(now), ...past.summons],
    calls: calls(now),
    speeches: speeches(now),
    files: files(now),
    grants: [
      { id: 'p-be', items: ['speeches:minister'] },
      { id: 'p-km', items: ['protocol:minister'] },
    ],
    photoRequests: [
      { id: 'p-ac', personId: 'p-ac', personName: 'Aïchetou Mint Cheikh', photo: 'asset:assets/demo/p-ac.jpg', requestedAt: addMinutes(now, -70) },
    ],
    users: accounts(),
    devices: devices(now),
    audit: audit(now),
    meta: [{ id: 'backup', at: addMinutes(startOfDay(now), 2 * 60) }],
    presence: [
      { id: 'p-as', status: 'office' },
      { id: 'p-sb', status: 'office' },
      { id: 'p-ma', status: 'meeting' },
      { id: 'p-ml', status: 'away' },
    ],
  };
  return seed as unknown as Record<string, Doc[]>;
}

/** [answers]: whoever is called picks up after three rings, to try a call. */
export function demoStore(now = new Date(), answers = false) {
  const store = new MemoryStore(demoSeed(now));
  if (answers) {
    const seen = new Set<string>();
    store.watch({ collection: 'calls', where: [['status', '==', 'ringing']] }, (rows) => {
      for (const { id } of rows) {
        if (seen.has(id)) continue;
        seen.add(id);
        setTimeout(() => {
          void store.change('calls', id, (c) =>
            c.status === 'ringing'
              ? { status: 'accepted', answer: { type: 'answer', sdp: 'fake' }, answeredAt: new Date() }
              : null,
          );
        }, 4000);
      }
    });
  }
  return store;
}

/** Demo accounts; the Minister's has an e-mail here for review only. */
export const demoUsers: Record<string, AppUser> = {
  'ministre@demo.mr': { uid: 'u-minister', personId: 'minister', displayName: 'Monsieur le Ministre', initials: 'MC', role: 'minister' },
  'secretariat@demo.mr': { uid: 'u-sec', personId: 'secretariat', displayName: 'Secrétariat', initials: 'SM', role: 'secretariat' },
  'sg@demo.mr': { uid: 'u-sg', personId: 'p-as', displayName: 'Ahmed Salem Ould Mohamed', initials: 'AS', role: 'secretaryGeneral' },
  'secretariat.sg@demo.mr': { uid: 'u-sgsec', personId: 'secretariat-sg', displayName: 'Secrétariat du SG', initials: 'SG', role: 'sgSecretariat' },
  'accueil@demo.mr': { uid: 'u-hall', personId: 'hall', displayName: 'Accueil', initials: 'AC', role: 'reception' },
  'admin@demo.mr': { uid: 'u-admin', personId: 'admin', displayName: 'Super-administrateur', initials: 'SA', role: 'superAdmin', email: 'admin@demo.mr' },
  'ecran@demo.mr': { uid: 'u-wall', personId: '', displayName: "Écran d'accueil", initials: 'EA', role: 'wallScreen' },
  'cabinet@demo.mr': { uid: 'u-dc', personId: 'p-dc', displayName: 'Yahya Ould Cheikh Ahmed', initials: 'YC', role: 'cabinetDirector' },
  'discours@demo.mr': { uid: 'u-be', personId: 'p-be', displayName: 'Brahim Ould Ely', initials: 'BE', role: 'adviser' },
  'protocole@demo.mr': { uid: 'u-km', personId: 'p-km', displayName: 'Khadijetou Mint Moctar', initials: 'KM', role: 'chargeDeMission' },
  'directeur@demo.mr': { uid: 'u-dir', personId: 'p-sb', displayName: 'Sidi Mohamed Ould Brahim', initials: 'SB', role: 'director' },
};
export const demoPassword = 'demo1234';

export function demoAuth(): Auth {
  const listeners = new Set<(u: AppUser | null) => void>();
  let user: AppUser | null = null;
  const emit = () => listeners.forEach((fn) => fn(user));
  return {
    watchUser(next) {
      listeners.add(next);
      queueMicrotask(() => listeners.has(next) && next(user));
      return () => listeners.delete(next);
    },
    async signIn(email, password) {
      const found = demoUsers[email.trim().toLowerCase()];
      if (!found || password !== demoPassword) throw new ApiError('wrong-credentials');
      user = found;
      emit();
    },
    async resetPassword() {},
    async signOut() {
      user = null;
      emit();
    },
  };
}

/** The demo's data; its new accounts are fictional: listed, gone at the next reload. */
export const demoApi =
  (store = demoStore()): OpenApi =>
  (me) =>
    clientApi(store, me, async () => `u-${crypto.randomUUID()}`);
