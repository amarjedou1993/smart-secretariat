// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'الأمانة الذكية';

  @override
  String get ministryName => 'وزارة الثقافة';

  @override
  String get cabinetOfMinister => 'ديوان وزير الثقافة';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageArabic => 'العربية';

  @override
  String get enterPin => 'أدخل رمزك الشخصي';

  @override
  String get wrongPin => 'الرمز غير صحيح، حاول مرة أخرى';

  @override
  String get deletePinDigit => 'حذف رقم';

  @override
  String pinDigitsEntered(int count) {
    return 'تم إدخال $count من 4 أرقام';
  }

  @override
  String get signInTitle => 'الإدارة';

  @override
  String get signInSubtitle => 'سجّل الدخول لإدارة الدليل والأجندة والشاشات.';

  @override
  String get emailLabel => 'البريد الإلكتروني';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get signInButton => 'تسجيل الدخول';

  @override
  String get signInError => 'البريد الإلكتروني أو كلمة المرور غير صحيحة';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String welcomeTitle(String name) {
    return 'مرحبًا، $name';
  }

  @override
  String get welcomeBody =>
      'الأسس جاهزة. دليل الموظفين يأتي في المرحلة الأولى.';

  @override
  String sunArcLabel(String time) {
    return 'مسار الشمس، $time';
  }

  @override
  String get demoHint => 'عرض تجريبي: الرمز 1234';

  @override
  String get notAuthorized =>
      'هذا الحساب لا يملك صلاحية الدخول إلى لوحة التحكم بعد.';

  @override
  String get directoryTitle => 'الدليل';

  @override
  String get openDirectory => 'فتح الدليل';

  @override
  String get searchHint => 'ابحث عن شخص أو ملف أو اجتماع…';

  @override
  String get allCategories => 'الكل';

  @override
  String get noResults => 'لا نتائج';

  @override
  String peopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شخص',
      many: '$count شخصًا',
      few: '$count أشخاص',
      two: 'شخصان',
      one: 'شخص واحد',
      zero: 'لا أحد',
    );
    return '$_temp0';
  }

  @override
  String get officeLabel => 'المكتب';

  @override
  String get extensionLabel => 'الهاتف الداخلي';

  @override
  String get close => 'إغلاق';

  @override
  String get back => 'رجوع';

  @override
  String get manageDirectory => 'إدارة الدليل';

  @override
  String get peopleTab => 'الأشخاص';

  @override
  String get categoriesTab => 'الفئات';

  @override
  String get addPerson => 'إضافة شخص';

  @override
  String get editPerson => 'تعديل البطاقة';

  @override
  String get fullNameLabel => 'الاسم الكامل';

  @override
  String get titleFrLabel => 'الوظيفة (بالفرنسية)';

  @override
  String get titleArLabel => 'الوظيفة (بالعربية)';

  @override
  String get categoryLabel => 'الفئة';

  @override
  String get directorateLabel => 'المديرية';

  @override
  String get noneOption => 'لا شيء';

  @override
  String get nobodyOption => 'لا أحد بعينه';

  @override
  String get choosePhoto => 'اختيار صورة';

  @override
  String get removePhoto => 'حذف الصورة';

  @override
  String get save => 'حفظ';

  @override
  String get choose => 'اختيار';

  @override
  String get cancel => 'إلغاء';

  @override
  String get edit => 'تعديل';

  @override
  String get activeLabel => 'ظاهر في الدليل';

  @override
  String get addCategory => 'إضافة فئة';

  @override
  String get editCategory => 'تعديل الفئة';

  @override
  String get nameFrLabel => 'الاسم (بالفرنسية)';

  @override
  String get nameArLabel => 'الاسم (بالعربية)';

  @override
  String get deleteCategory => 'حذف';

  @override
  String get categoryInUse => 'غير ممكن: ما زال هناك أشخاص في هذه الفئة.';

  @override
  String get moveUp => 'إلى الأعلى';

  @override
  String get moveDown => 'إلى الأسفل';

  @override
  String get saved => 'تم الحفظ.';

  @override
  String get photoError => 'تعذرت قراءة هذه الصورة. جرّب صورة JPG أو PNG.';

  @override
  String get enrolTitle => 'تخصيص هذا الجهاز اللوحي';

  @override
  String get enrolSubtitle =>
      'أدخل رمز التخصيص الظاهر في لوحة التحكم (الحسابات).';

  @override
  String get enrolCodeLabel => 'رمز التخصيص';

  @override
  String get enrolButton => 'تخصيص';

  @override
  String get wrongCode => 'رمز غير معروف. تحقق منه في لوحة التحكم.';

  @override
  String get networkError => 'لا يوجد اتصال بالخادم. أعد المحاولة.';

  @override
  String get notThisPerson => 'لست هذا الشخص؟ تغيير الشخص';

  @override
  String get accountsTitle => 'الحسابات والأدوار';

  @override
  String get manageAccounts => 'الحسابات والأدوار';

  @override
  String get addAccount => 'إنشاء حساب';

  @override
  String get accountKindDevice => 'جهاز لوحي\n(رمز سري)';

  @override
  String get accountKindDashboard => 'لوحة التحكم\n(بريد إلكتروني)';

  @override
  String get personLabel => 'شخص من الدليل';

  @override
  String get roleLabel => 'الدور';

  @override
  String get pinLabel => 'الرمز السري (4 أرقام)';

  @override
  String get pinFormat => 'يجب أن يتكون الرمز السري من 4 أرقام بالضبط.';

  @override
  String get displayNameLabel => 'الاسم المعروض';

  @override
  String get temporaryPasswordLabel => 'كلمة المرور (8 أحرف على الأقل)';

  @override
  String get emailInUse => 'هذا البريد الإلكتروني لديه حساب بالفعل.';

  @override
  String get weakPassword => 'كلمة المرور قصيرة جدًا (8 أحرف على الأقل).';

  @override
  String get invalidEmail => 'بريد إلكتروني غير صحيح. مثال: nom@culture.gov.mr';

  @override
  String enrolmentCodeIs(String code) {
    return 'رمز التخصيص: $code';
  }

  @override
  String get enrolmentHelp =>
      'على الجهاز اللوحي، افتح التطبيق وأدخل هذا الرمز مرة واحدة فقط.';

  @override
  String get revoke => 'سحب الصلاحية';

  @override
  String revokeConfirm(String name) {
    return 'سحب صلاحية $name؟ لن يتمكن الحساب من الدخول بعد الآن.';
  }

  @override
  String get ministerAddress => 'معالي الوزير';

  @override
  String get roleMinister => 'الوزير';

  @override
  String get roleSecretariat => 'الأمانة';

  @override
  String get roleReception => 'الاستقبال';

  @override
  String get roleSecretaryGeneral => 'الأمين العام';

  @override
  String get roleDirector => 'مدير';

  @override
  String get roleDeputyDirector => 'مدير مساعد';

  @override
  String get roleAdviser => 'مستشار';

  @override
  String get roleChargeDeMission => 'مكلف بمهمة';

  @override
  String get roleSuperAdmin => 'المشرف العام';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navDirectory => 'الدليل';

  @override
  String get navManageDirectory => 'إدارة الدليل';

  @override
  String get navAccounts => 'الحسابات والأدوار';

  @override
  String get goodMorning => 'صباح الخير';

  @override
  String get goodEvening => 'مساء الخير';

  @override
  String get homeSubtitle => 'إليك أهم ما في الديوان اليوم.';

  @override
  String get statPeople => 'شخص في الدليل';

  @override
  String get statCategories => 'الفئات';

  @override
  String get statAccounts => 'الحسابات النشطة';

  @override
  String get statTablets => 'الأجهزة اللوحية المخصصة';

  @override
  String get quickAccess => 'وصول سريع';

  @override
  String get quickDirectoryBody => 'ابحث عن مسؤول ومكتبه ورقمه الداخلي.';

  @override
  String get quickManageBody => 'أضف شخصًا أو صورة أو فئة.';

  @override
  String get quickAccountsBody =>
      'أنشئ حسابًا أو خصص جهازًا لوحيًا أو غيّر دورًا.';

  @override
  String get recentlyAdded => 'في الدليل';

  @override
  String get seeAll => 'عرض الكل';

  @override
  String get directorySubtitle => 'مسؤولو الوزارة حسب الفئة.';

  @override
  String get manageSubtitle => 'حافظ على تحديث الدليل: الأشخاص والصور والفئات.';

  @override
  String get accountsSubtitle => 'من يمكنه الدخول، وعلى أي جهاز، وبأي دور.';

  @override
  String get colPerson => 'الشخص';

  @override
  String get colFunction => 'الوظيفة';

  @override
  String get colCategory => 'الفئة';

  @override
  String get colDirectorate => 'المديرية';

  @override
  String get colStatus => 'الحالة';

  @override
  String get colActions => 'إجراءات';

  @override
  String get colType => 'نوع الدخول';

  @override
  String get colRole => 'الدور';

  @override
  String get colCode => 'رمز الجهاز';

  @override
  String get statusVisible => 'ظاهر';

  @override
  String get organHideHint =>
      'عند التعطيل تختفي الهيئة من القوائم ولا يُحذف شيء.';

  @override
  String get statusHidden => 'مخفي';

  @override
  String get filterSearchPeople => 'تصفية بالاسم أو الوظيفة';

  @override
  String get filterSearchAccounts => 'تصفية بالاسم أو البريد';

  @override
  String get menu => 'القائمة';

  @override
  String get navAgenda => 'الأجندة';

  @override
  String get navVisitors => 'قاعة الانتظار';

  @override
  String get navVisitorCategories => 'فئات الزوار';

  @override
  String agendaTitle(String head) {
    return 'أجندة $head';
  }

  @override
  String get agendaSubtitle => 'مواعيد الأسبوع، ساعة بساعة.';

  @override
  String get today => 'اليوم';

  @override
  String get previousWeek => 'الأسبوع السابق';

  @override
  String get nextWeek => 'الأسبوع التالي';

  @override
  String get newAppointment => 'موعد جديد';

  @override
  String get editAppointment => 'تعديل الموعد';

  @override
  String get noAppointments => 'لا مواعيد';

  @override
  String get visitorNameLabel => 'اسم الزائر';

  @override
  String get organisationLabel => 'الجهة';

  @override
  String get subjectLabel => 'الموضوع';

  @override
  String get locationLabel => 'المكان';

  @override
  String get dateLabel => 'التاريخ';

  @override
  String get timeLabel => 'الساعة';

  @override
  String get durationLabel => 'المدة';

  @override
  String get visitorCategoryLabel => 'فئة الزائر';

  @override
  String get reschedule => 'تأجيل';

  @override
  String get rescheduleTitle => 'تأجيل الموعد';

  @override
  String get cancelAppointment => 'إلغاء الموعد';

  @override
  String get markDone => 'تعليم كمنتهٍ';

  @override
  String get statusDone => 'منتهٍ';

  @override
  String get statusCancelled => 'ملغى';

  @override
  String get statusUpcoming => 'قادم';

  @override
  String get statusNow => 'جارٍ الآن';

  @override
  String get defaultLocation => 'مكتب الوزير';

  @override
  String get visitorsTitle => 'قاعة الانتظار';

  @override
  String get visitorsSubtitle => 'الزوار الحاضرون، حسب ترتيب الاستقبال.';

  @override
  String get registerVisitor => 'تسجيل زائر';

  @override
  String get waitingNow => 'في الانتظار';

  @override
  String withMinister(String head) {
    return 'مع $head';
  }

  @override
  String get receivedToday => 'استُقبلوا اليوم';

  @override
  String get admit => 'إدخال';

  @override
  String get finishVisit => 'إنهاء المقابلة';

  @override
  String get visitorLeft => 'غادر دون مقابلة';

  @override
  String get giveAppointment => 'منح موعد';

  @override
  String get emptyQueue => 'لا أحد في الانتظار';

  @override
  String get ministerAvailable => 'متاح';

  @override
  String get ministerUnavailable => 'غير متاح';

  @override
  String ministerUnavailableLine(String head) {
    return '$head غير متاح.';
  }

  @override
  String get availabilityHint =>
      'المس للتغيير. عند عدم التوفر: تنبيهات كبار الزوار والدبلوماسيين فقط.';

  @override
  String nobodyWithMinister(String head) {
    return '$head متاح.';
  }

  @override
  String get withoutAppointment => 'بدون موعد';

  @override
  String get linkAppointment => 'لديه موعد اليوم';

  @override
  String get purposeLabel => 'سبب الزيارة';

  @override
  String get dragToReorder => 'اسحب لتغيير الترتيب';

  @override
  String get later => 'لاحقًا';

  @override
  String get notices => 'الإشعارات';

  @override
  String get noNotices => 'لا توجد إشعارات.';

  @override
  String get noticeInformVisitor => 'يرجى إبلاغ الزائر.';

  @override
  String get visitorCategoriesTitle => 'فئات الزوار';

  @override
  String get visitorCategoriesSubtitle => 'أولوية وتنبيه كل فئة من الزوار.';

  @override
  String get addVisitorCategory => 'إضافة فئة';

  @override
  String get editVisitorCategory => 'تعديل الفئة';

  @override
  String get priorityLabel => 'الأولوية';

  @override
  String get alertLabel => 'تنبيه الوزير';

  @override
  String get alertStandard => 'عادي';

  @override
  String get alertPriority => 'ذو أولوية';

  @override
  String get alertSpecial => 'خاص';

  @override
  String get alertStandardHelp => 'يظهر الزائر في قاعة الانتظار.';

  @override
  String get alertPriorityHelp => 'شريط ظاهر على لوحة الوزير.';

  @override
  String get alertSpecialHelp =>
      'تنبيه على كامل الشاشة، حتى في وضع «عدم الإزعاج».';

  @override
  String get bypassDndLabel => 'يتجاوز وضع «عدم الإزعاج»';

  @override
  String get notifyRescheduleLabel => 'إبلاغ الأمانة عند تأجيل الموعد';

  @override
  String get colOptions => 'خيارات';

  @override
  String get statWaiting => 'في الانتظار';

  @override
  String get statAppointmentsToday => 'مواعيد اليوم';

  @override
  String get nextAppointment => 'الموعد القادم';

  @override
  String get noMoreAppointments => 'لا مزيد من المواعيد اليوم.';

  @override
  String get quickAgendaBody => 'مواعيد الأسبوع.';

  @override
  String get quickVisitorsBody => 'تسجيل الزوار ومتابعتهم.';

  @override
  String get queueFirst => 'التالي للدخول';

  @override
  String get dismiss => 'إغلاق';

  @override
  String get visitorRegistered => 'تم تسجيل الزائر.';

  @override
  String get chooseCategory => 'اختر فئة';

  @override
  String get dayView => 'يوم';

  @override
  String get weekView => 'أسبوع';

  @override
  String appointmentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count موعد',
      many: '$count موعدًا',
      few: '$count مواعيد',
      two: 'موعدان',
      one: 'موعد واحد',
      zero: 'لا مواعيد',
    );
    return '$_temp0';
  }

  @override
  String hoursMinutes(int hours, String minutes) {
    return '$hours:$minutes س';
  }

  @override
  String minutesShort(int count) {
    return '$count د';
  }

  @override
  String waitingFor(String duration) {
    return 'ينتظر منذ $duration';
  }

  @override
  String arrivedAt(String time) {
    return 'وصل الساعة $time';
  }

  @override
  String appointmentAt(String time) {
    return 'موعد الساعة $time';
  }

  @override
  String rescheduledFrom(String time) {
    return 'مؤجل، كان مقررًا $time';
  }

  @override
  String cancelAppointmentConfirm(String name) {
    return 'إلغاء الموعد مع $name؟';
  }

  @override
  String arrivalTitle(String category) {
    return 'وصول · $category';
  }

  @override
  String arrivalBody(String name) {
    return 'وصل $name إلى الاستقبال للتو.';
  }

  @override
  String noticeRescheduled(String head, String name, String from, String to) {
    return 'نقل $head الموعد مع $name من $from إلى $to.';
  }

  @override
  String noticeCancelled(String head, String name, String from) {
    return 'ألغى $head الموعد مع $name المقرر في $from.';
  }

  @override
  String inDuration(String duration) {
    return 'بعد $duration';
  }

  @override
  String unreadNotices(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count إشعار جديد',
      many: '$count إشعارًا جديدًا',
      few: '$count إشعارات جديدة',
      two: 'إشعاران جديدان',
      one: 'إشعار جديد واحد',
      zero: 'لا إشعارات جديدة',
    );
    return '$_temp0';
  }

  @override
  String queuePosition(int n) {
    return 'الترتيب $n في الانتظار';
  }

  @override
  String get bypassDndShort => 'حتى في وضع «عدم الإزعاج»';

  @override
  String get notifyRescheduleShort => 'إبلاغ الأمانة بالتأجيل';

  @override
  String get summon => 'استدعاء';

  @override
  String get urgencyLabel => 'درجة الاستعجال';

  @override
  String get urgencyNormal => 'عادية';

  @override
  String get urgencyUrgent => 'عاجلة';

  @override
  String get urgencyImmediate => 'فورية';

  @override
  String get summonNote => 'رسالة (اختيارية)';

  @override
  String get sendSummon => 'إرسال الاستدعاء';

  @override
  String get summonSent => 'تم إرسال الاستدعاء.';

  @override
  String get navSummons => 'الاستدعاءات';

  @override
  String get summonsTitle => 'الاستدعاءات';

  @override
  String summonsSubtitle(String head) {
    return 'الأشخاص المستدعون إلى مكتب $head اليوم.';
  }

  @override
  String summonAlertTitle(String head) {
    return 'استدعاء من $head';
  }

  @override
  String summonAlertBody(String head) {
    return 'أنتم مطلوبون في مكتب $head.';
  }

  @override
  String get replyComing => 'قادم';

  @override
  String get replyDelayed => 'بعد 10 دقائق';

  @override
  String get replyUnavailable => 'غير متاح';

  @override
  String get summonStatusSent => 'أُرسل';

  @override
  String get summonStatusComing => 'في الطريق';

  @override
  String get summonStatusUnavailable => 'غير متاح';

  @override
  String get summonStatusArrived => 'وصل';

  @override
  String get summonStatusCancelled => 'ملغى';

  @override
  String get markArrived => 'تأكيد الوصول';

  @override
  String get withdrawSummon => 'سحب';

  @override
  String get noSummons => 'لا استدعاءات';

  @override
  String get openSummons => 'جارية';

  @override
  String get pastSummons => 'منتهية';

  @override
  String quickSummonsBody(String head) {
    return 'استدعاء مسؤول إلى مكتب $head.';
  }

  @override
  String get summonFromDirectory => 'اختاروا شخصًا من الدليل.';

  @override
  String get summonReplyTitle => 'رد على الاستدعاء';

  @override
  String summonTitle(String name) {
    return 'استدعاء $name';
  }

  @override
  String summonStatusDelayed(int minutes) {
    return 'بعد $minutes د';
  }

  @override
  String sentAt(String time) {
    return 'أُرسل الساعة $time';
  }

  @override
  String summonFrom(String name) {
    return 'من $name';
  }

  @override
  String summonReplyBody(String name, String status) {
    return '$name: $status';
  }

  @override
  String get upNext => 'برنامج اليوم';

  @override
  String get noMoreToday => 'لا مواعيد أخرى';

  @override
  String get now => 'الآن';

  @override
  String get navMySpace => 'فضائي';

  @override
  String get navAudiences => 'المقابلات';

  @override
  String get mySpaceSubtitle => 'ملفك وحالتك وطلباتك.';

  @override
  String get myStatus => 'حالتي';

  @override
  String get presenceOffice => 'في المكتب';

  @override
  String get presenceMeeting => 'في اجتماع';

  @override
  String get presenceAway => 'غائب';

  @override
  String get presenceUnknown => 'الحالة غير معروفة';

  @override
  String get changePhoto => 'تغيير صورتي';

  @override
  String get photoPending => 'صورة جديدة في انتظار المصادقة';

  @override
  String get photoPendingShort => 'قيد المصادقة';

  @override
  String get withdraw => 'سحب';

  @override
  String get photoSent => 'أُرسلت الصورة إلى الأمانة للمصادقة.';

  @override
  String get myCalls => 'الاستدعاءات';

  @override
  String get noCallsToday => 'لا استدعاءات';

  @override
  String get requestAudience => 'طلب مقابلة';

  @override
  String get requestAudienceBody => 'لقاء في المكتب، مع وقت أو وقتين مفضلين.';

  @override
  String get myRequests => 'طلباتي';

  @override
  String get noRequests => 'لا طلبات';

  @override
  String get audienceSubject => 'موضوع المقابلة';

  @override
  String get audienceSubjectHint => 'مثال: المصادقة على برنامج المهرجان';

  @override
  String get audienceUrgent => 'عاجل';

  @override
  String get audienceNormal => 'عادي';

  @override
  String get audienceDuration => 'المدة المطلوبة';

  @override
  String get preferredTimes => 'الأوقات المناسبة لك';

  @override
  String get addTime => 'إضافة وقت';

  @override
  String get sendRequest => 'إرسال الطلب';

  @override
  String requestSent(String head) {
    return 'أُرسل الطلب إلى $head.';
  }

  @override
  String get audiencePending => 'في الانتظار';

  @override
  String get audienceAccepted => 'مقبولة';

  @override
  String get audienceProposed => 'اقتُرح وقت آخر';

  @override
  String get audienceDeclined => 'مرفوضة';

  @override
  String get audienceCancelled => 'مسحوبة';

  @override
  String acceptedFor(String when) {
    return 'الموعد: $when';
  }

  @override
  String proposedFor(String when) {
    return 'المقترح: $when';
  }

  @override
  String noteFrom(String name) {
    return 'ملاحظة من $name';
  }

  @override
  String get confirmTime => 'تأكيد هذا الوقت';

  @override
  String get askAnotherTime => 'طلب وقت آخر';

  @override
  String get cancelRequest => 'سحب الطلب';

  @override
  String get accept => 'قبول';

  @override
  String get proposeTime => 'اقتراح وقت آخر';

  @override
  String get decline => 'رفض';

  @override
  String get optionalNote => 'ملاحظة (اختيارية)';

  @override
  String get optionalNoteHint => 'يراها صاحب الطلب';

  @override
  String get chooseTime => 'اختيار الوقت';

  @override
  String get otherTime => 'وقت آخر…';

  @override
  String get acceptAudienceTitle => 'قبول المقابلة';

  @override
  String get proposeAudienceTitle => 'اقتراح وقت آخر';

  @override
  String get declineAudienceTitle => 'رفض المقابلة';

  @override
  String get audiencesSubtitle =>
      'مقابلة الوزير، أو عقد اجتماع مع زملاء أو هيئات تحت الوصاية.';

  @override
  String get toDecide => 'للمعالجة';

  @override
  String get answered => 'تمت معالجتها';

  @override
  String get noPendingAudiences => 'لا طلبات في الانتظار';

  @override
  String requestedAt(String when) {
    return 'طُلبت $when';
  }

  @override
  String get newAudienceAlert => 'طلب مقابلة';

  @override
  String get audienceAnswerAlert => 'رد على طلبك';

  @override
  String audienceAcceptedBody(String when) {
    return 'تم تأكيد مقابلتك: $when.';
  }

  @override
  String audienceProposedBody(String head, String when) {
    return 'يقترح $head: $when.';
  }

  @override
  String get audienceDeclinedBody => 'لم يُقبل طلبك.';

  @override
  String get photosToApprove => 'صور في انتظار الموافقة';

  @override
  String get approve => 'مصادقة';

  @override
  String get reject => 'رفض';

  @override
  String get statPendingAudiences => 'طلبات المقابلة';

  @override
  String get requesterAsks => 'يطلب وقتًا آخر';

  @override
  String currentlyAway(String name) {
    return '$name غائب حاليًا.';
  }

  @override
  String currentlyInMeeting(String name) {
    return '$name في اجتماع حاليًا.';
  }

  @override
  String get audiencesTitle => 'المقابلات والاجتماعات';

  @override
  String get navInstructions => 'التعليمات';

  @override
  String instructionsSubtitle(String head) {
    return 'ما طلبه $head، وأين وصل كل واحد.';
  }

  @override
  String get newInstruction => 'تعليمة جديدة';

  @override
  String get instructionTitle => 'التعليمة';

  @override
  String get instructionTitleHint => 'مثال: إعداد مذكرة ميزانية 2027';

  @override
  String get instructionDetails => 'تفاصيل (اختياري)';

  @override
  String get recipients => 'المرسل إليهم';

  @override
  String get dueDate => 'الأجل';

  @override
  String get noDueDate => 'بدون أجل';

  @override
  String get setDueDate => 'تحديد الأجل';

  @override
  String get priorityNormal => 'عادية';

  @override
  String get priorityHigh => 'مهمة';

  @override
  String get priorityUrgent => 'عاجلة';

  @override
  String get send => 'إرسال';

  @override
  String get instructionSent => 'أُرسلت التعليمة.';

  @override
  String get insSent => 'مرسلة';

  @override
  String get insAcknowledged => 'مستلمة';

  @override
  String get insInProgress => 'قيد الإنجاز';

  @override
  String get insBlocked => 'متعثرة';

  @override
  String get insDone => 'منجزة';

  @override
  String get insValidated => 'مصادق عليها';

  @override
  String get insCancelled => 'مسحوبة';

  @override
  String get late => 'متأخرة';

  @override
  String dueOn(String when) {
    return 'قبل $when';
  }

  @override
  String get toValidate => 'للمصادقة';

  @override
  String get lateSection => 'متأخرة';

  @override
  String get openSection => 'قيد الإنجاز';

  @override
  String get closedSection => 'مصادق عليها';

  @override
  String get validate => 'مصادقة';

  @override
  String get sendBack => 'إرجاع';

  @override
  String get sendBackTitle => 'إرجاع التعليمة';

  @override
  String get reason => 'السبب';

  @override
  String get myInstructions => 'تعليماتي';

  @override
  String get noInstructions => 'لا توجد تعليمات حاليًا.';

  @override
  String get acknowledge => 'إشعار بالاستلام';

  @override
  String get markInProgress => 'قيد الإنجاز';

  @override
  String get markBlocked => 'متعثرة';

  @override
  String get progressNoteTitle => 'أين وصلت؟';

  @override
  String progressNoteHint(String head) {
    return 'كلمة إلى $head (اختياري)';
  }

  @override
  String get blockedReason => 'ما الذي يعيق؟';

  @override
  String newInstructionAlert(String head) {
    return 'تعليمة جديدة من $head';
  }

  @override
  String get instructionUpdateAlert => 'متابعة التعليمات';

  @override
  String instructionUpdateBody(String name, String status) {
    return '$name: $status';
  }

  @override
  String get dueSoonAlert => 'الأجل قريب';

  @override
  String sentBackLabel(String note) {
    return 'أُرجعت: $note';
  }

  @override
  String get statOpenInstructions => 'تعليمات قيد الإنجاز';

  @override
  String get withdrawInstruction => 'سحب التعليمة';

  @override
  String get noOpenInstructions => 'لا شيء في الانتظار';

  @override
  String get chooseRecipients => 'اختر شخصًا واحدًا على الأقل.';

  @override
  String get reportDone => 'تعليمات أُنجزت';

  @override
  String get quickAudiencesBody => 'معالجة طلبات المقابلة من الموظفين.';

  @override
  String quickInstructionsBody(String head) {
    return 'متابعة ما طلبه $head.';
  }

  @override
  String get appointmentCancelledTitle => 'أُلغي الموعد';

  @override
  String get undo => 'تراجع';

  @override
  String get hideCancelled => 'إخفاء الملغاة';

  @override
  String showCancelled(int count) {
    return 'عرض الملغاة ($count)';
  }

  @override
  String get errVisitorName => 'أدخل اسم الزائر.';

  @override
  String get errFullName => 'أدخل الاسم الكامل.';

  @override
  String get errTitleFr => 'أدخل الوظيفة بالفرنسية.';

  @override
  String get errTitleAr => 'أدخل الوظيفة بالعربية.';

  @override
  String get errCategory => 'اختر فئة.';

  @override
  String get errNameFr => 'أدخل الاسم بالفرنسية.';

  @override
  String get errNameAr => 'أدخل الاسم بالعربية.';

  @override
  String get errDevicePerson => 'اختر الشخص الذي سيستخدم هذا الجهاز اللوحي.';

  @override
  String get errDisplayName => 'أدخل الاسم الظاهر في هذا الحساب.';

  @override
  String get errEmailEmpty => 'أدخل البريد الإلكتروني.';

  @override
  String get errPasswordEmpty => 'أدخل كلمة المرور.';

  @override
  String get errCodeEmpty => 'أدخل الرمز المعروض في لوحة التحكم.';

  @override
  String get pinLocked => 'محاولات كثيرة. أعد المحاولة بعد دقيقة.';

  @override
  String get accountFailed => 'تعذّر إنشاء الحساب. أعد المحاولة.';

  @override
  String get notifToHandle => 'بحاجة إلى إجراء';

  @override
  String get notifNew => 'جديد';

  @override
  String get markAllRead => 'تعليم الكل كمقروء';

  @override
  String notifPhoto(String name) {
    return '$name يقترح صورة جديدة';
  }

  @override
  String notifAudience(String name) {
    return '$name يطلب مقابلة';
  }

  @override
  String notifInstructionDone(String name) {
    return '$name أنهى تعليمة';
  }

  @override
  String get notifAllClear => 'كل شيء محدَّث';

  @override
  String get remove => 'حذف';

  @override
  String get removeAll => 'حذف الكل';

  @override
  String removedToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حُذف $count عنصر',
      many: 'حُذف $count عنصرًا',
      few: 'حُذفت $count عناصر',
      two: 'حُذف عنصران',
      one: 'تم الحذف',
    );
    return '$_temp0';
  }

  @override
  String get notifOpen => 'فتح';

  @override
  String notifCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر',
      many: '$count عنصرًا',
      few: '$count عناصر',
      two: 'عنصران',
      one: 'عنصر واحد',
      zero: 'لا جديد',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'الآن';

  @override
  String minutesAgo(int count) {
    return 'منذ $count د';
  }

  @override
  String pageRange(int from, int to, int total) {
    return '$from إلى $to من $total';
  }

  @override
  String showMore(int count) {
    return 'عرض $count أخرى';
  }

  @override
  String get navMeetings => 'الاجتماعات';

  @override
  String get meetingsSubtitle => 'الدعوة، متابعة الردود، وتسجيل القرارات.';

  @override
  String get newMeeting => 'اجتماع جديد';

  @override
  String get editMeeting => 'تعديل الاجتماع';

  @override
  String get upcomingMeetings => 'القادمة';

  @override
  String get pastMeetings => 'السابقة';

  @override
  String get liveNow => 'جارٍ الآن';

  @override
  String get noMeetings => 'لا اجتماعات مقررة';

  @override
  String get meetingTitleLabel => 'موضوع الاجتماع';

  @override
  String get meetingTitleHint => 'مثال: التحضير لمهرجان المدن القديمة';

  @override
  String get meetingAgendaLabel => 'جدول الأعمال (نقطة في كل سطر)';

  @override
  String get meetingWhen => 'التاريخ والوقت';

  @override
  String get participants => 'المشاركون';

  @override
  String get convene => 'دعوة';

  @override
  String get meetingSaved => 'تم حفظ الاجتماع وأُرسلت الدعوات.';

  @override
  String get errMeetingTitle => 'أدخل موضوع الاجتماع.';

  @override
  String get errMeetingInvitees => 'اختر مشاركًا واحدًا على الأقل.';

  @override
  String get responsePending => 'بلا رد';

  @override
  String get responsePresent => 'حاضر';

  @override
  String get responseAbsent => 'غائب';

  @override
  String get responseRepresented => 'ممثَّل';

  @override
  String representedBy(String name) {
    return 'يمثله $name';
  }

  @override
  String get delegateTitle => 'الصفة';

  @override
  String get delegateHint => 'الاسم والوظيفة';

  @override
  String get yourAnswer => 'ردك';

  @override
  String get agendaSection => 'جدول الأعمال';

  @override
  String get decisions => 'القرارات';

  @override
  String get addDecision => 'إضافة قرار';

  @override
  String get decisionText => 'القرار';

  @override
  String get decisionOwner => 'المسؤول (اختياري)';

  @override
  String get sendAsInstruction => 'إرساله أيضًا كتعليمة';

  @override
  String get sentAsInstruction => 'أُرسل كتعليمة';

  @override
  String get closeMinutes => 'اختتام الاجتماع';

  @override
  String get meetingClosed => 'اجتماع مختتم';

  @override
  String get minutesButton => 'المحضر';

  @override
  String get minutesTitle => 'محضر اجتماع';

  @override
  String get minutesDraft => 'مسودة';

  @override
  String get minutesChair => 'رئيس الجلسة';

  @override
  String get minutesSecretary => 'مقرر الجلسة';

  @override
  String get minutesFile => 'محضر-اجتماع';

  @override
  String get minutesShare => 'مشاركة';

  @override
  String get cancelMeeting => 'إلغاء الاجتماع';

  @override
  String get meetingCancelled => 'ملغى';

  @override
  String get noDecisions => 'لا قرارات';

  @override
  String get meetingInvitation => 'دعوة إلى اجتماع';

  @override
  String meetingSoon(int minutes) {
    return 'اجتماع بعد $minutes دقيقة';
  }

  @override
  String meetingAnswer(String name, String answer) {
    return '$name: $answer';
  }

  @override
  String get myMeetings => 'اجتماعاتي';

  @override
  String get errDecisionText => 'اكتب القرار.';

  @override
  String cancelMeetingConfirm(String title) {
    return 'إلغاء «$title»؟ سيرى المشاركون ذلك.';
  }

  @override
  String get meetingAnswers => 'الردود';

  @override
  String get meetingChair => 'دعا إليه';

  @override
  String chairedBy(String name) {
    return 'دعا إليه $name';
  }

  @override
  String meetingStartsIn(String when) {
    return 'يبدأ $when';
  }

  @override
  String get meetingAnswerAlert => 'رد على دعوة اجتماع';

  @override
  String get meetingCancelledAlert => 'تم إلغاء الاجتماع';

  @override
  String get meetingMovedAlert => 'تم تغيير موعد الاجتماع';

  @override
  String get navAudit => 'سجل النشاط';

  @override
  String get auditSubtitle => 'من فعل ماذا ومتى. لا يمكن تعديل أي شيء فيه.';

  @override
  String get navDevices => 'الأجهزة';

  @override
  String get devicesSubtitle => 'أجهزة الديوان اللوحية، مباشرة.';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get settingsSubtitle => 'ما يسري على المنظومة كلها.';

  @override
  String get auditAll => 'الكل';

  @override
  String get auditToday => 'اليوم';

  @override
  String get auditYesterday => 'أمس';

  @override
  String auditTodayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count إجراء اليوم',
      many: '$count إجراءً اليوم',
      few: '$count إجراءات اليوم',
      two: 'إجراءان اليوم',
      one: 'إجراء واحد اليوم',
      zero: 'لا نشاط اليوم',
    );
    return '$_temp0';
  }

  @override
  String auditPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'من $count أشخاص',
      two: 'من شخصين',
      one: 'من شخص واحد',
    );
    return '$_temp0';
  }

  @override
  String get auditSearch => 'البحث في السجل';

  @override
  String get auditEmpty => 'لا إجراءات';

  @override
  String get areaAgenda => 'الأجندة';

  @override
  String get areaReception => 'الاستقبال';

  @override
  String get areaSummons => 'الاستدعاءات';

  @override
  String get areaAudiences => 'المقابلات';

  @override
  String get areaInstructions => 'التعليمات';

  @override
  String get areaMeetings => 'الاجتماعات';

  @override
  String get areaDirectory => 'الدليل';

  @override
  String get areaAccounts => 'الحسابات';

  @override
  String get areaSettings => 'الإعدادات';

  @override
  String get auditAppointmentSaved => 'سجّل موعدًا';

  @override
  String get auditAppointmentMoved => 'غيّر موعدًا';

  @override
  String get auditAppointmentCancelled => 'ألغى موعدًا';

  @override
  String get auditVisitorRegistered => 'سجّل زائرًا';

  @override
  String get auditVisitorAdmitted => 'أدخل زائرًا';

  @override
  String get auditQueueReordered => 'أعاد ترتيب قاعة الانتظار';

  @override
  String get auditSummonSent => 'استدعى';

  @override
  String get auditSummonWithdrawn => 'سحب استدعاءً';

  @override
  String get auditAudienceRequested => 'طلب مقابلة';

  @override
  String get auditAudienceAccepted => 'منح مقابلة';

  @override
  String get auditAudienceProposed => 'اقترح موعدًا آخر';

  @override
  String get auditAudienceDeclined => 'رفض مقابلة';

  @override
  String get auditInstructionSent => 'أصدر تعليمة';

  @override
  String get auditInstructionValidated => 'صادق على تعليمة';

  @override
  String get auditInstructionSentBack => 'أعاد تعليمة';

  @override
  String get auditInstructionWithdrawn => 'سحب تعليمة';

  @override
  String get auditMeetingConvened => 'دعا إلى اجتماع';

  @override
  String get auditMeetingEdited => 'عدّل اجتماعًا';

  @override
  String get auditMeetingCancelled => 'ألغى اجتماعًا';

  @override
  String get auditMeetingClosed => 'أغلق محضر اجتماع';

  @override
  String get auditDecisionRecorded => 'سجّل قرارًا';

  @override
  String get auditPersonSaved => 'حدّث بطاقة';

  @override
  String get auditPersonArchived => 'أخفى بطاقة';

  @override
  String get auditPhotoApproved => 'وافق على صورة';

  @override
  String get auditPhotoRejected => 'رفض صورة';

  @override
  String get auditAccountCreated => 'أنشأ حسابًا';

  @override
  String get auditRoleChanged => 'غيّر دورًا';

  @override
  String get auditAccountRevoked => 'سحب صلاحية دخول';

  @override
  String get auditCategorySaved => 'عدّل فئة زوار';

  @override
  String get auditSettingsChanged => 'عدّل الإعدادات';

  @override
  String devicesOnline(int online, int total) {
    return '$online متصل من $total';
  }

  @override
  String get deviceOnline => 'متصل';

  @override
  String deviceOffline(String since) {
    return 'غير متصل منذ $since';
  }

  @override
  String get devicesEmpty => 'لا جهاز لوحي متصل';

  @override
  String get devicesHint =>
      'يظهر الجهاز اللوحي هنا منذ اتصاله الأول، ويُبلغ عن حضوره كل دقيقة ما دام التطبيق مفتوحًا.';

  @override
  String get addTablet => 'إضافة جهاز لوحي';

  @override
  String deviceVersion(String id) {
    return 'الإصدار $id';
  }

  @override
  String get settingsMinistry => 'الوزارة';

  @override
  String get settingsMinistryHint => 'يظهر في القائمة وفي الصفحة الرئيسية.';

  @override
  String get ministryFrLabel => 'الاسم بالفرنسية';

  @override
  String get ministryArLabel => 'الاسم بالعربية';

  @override
  String get settingsMeetings => 'الاجتماعات';

  @override
  String get roomsLabel => 'الأماكن المقترحة';

  @override
  String get roomsHint => 'تُختار بلمسة واحدة عند الدعوة إلى اجتماع.';

  @override
  String get addRoom => 'إضافة مكان';

  @override
  String get roomName => 'اسم المكان';

  @override
  String get reminderLabel => 'التذكير قبل الاجتماع';

  @override
  String get settingsVoice => 'الإعلانات الصوتية';

  @override
  String get voiceLabel => 'الإعلان بصوت مسموع';

  @override
  String get voiceHint =>
      'يُعلن الجهاز اللوحي عن الزوار ذوي الأولوية والاستدعاءات، إضافة إلى الرنين.';

  @override
  String get settingsSaved => 'تم حفظ الإعدادات';

  @override
  String get errEndAfterStart => 'يجب أن تكون النهاية بعد البداية.';

  @override
  String get errMinistryName => 'أدخل اسم الوزارة.';

  @override
  String get auditMeetingRequested => 'طلب اجتماعًا';

  @override
  String get auditOrganSaved => 'حدّث هيئة';

  @override
  String get organsTitle => 'الهيئات الواقعة تحت الوصاية';

  @override
  String get navOrgans => 'الهيئات';

  @override
  String get organsSubtitle =>
      'الهيئات التابعة للوزارة ومسؤولوها وجهات الاتصال بها.';

  @override
  String get addOrgan => 'هيئة جديدة';

  @override
  String get editOrgan => 'تعديل الهيئة';

  @override
  String get organNameFr => 'الاسم بالفرنسية';

  @override
  String get organNameAr => 'الاسم بالعربية';

  @override
  String get organShort => 'الاختصار';

  @override
  String get organHead => 'المسؤول';

  @override
  String get organHeadTitle => 'وظيفة المسؤول';

  @override
  String get organPhone => 'الهاتف';

  @override
  String get organContacts => 'جهات اتصال أخرى';

  @override
  String get addContact => 'إضافة جهة اتصال';

  @override
  String get contactName => 'الاسم';

  @override
  String get contactTitle => 'الوظيفة';

  @override
  String get errOrganName => 'أدخل اسم الهيئة.';

  @override
  String get organSaved => 'تم حفظ الهيئة';

  @override
  String get noOrgans => 'لا توجد هيئات';

  @override
  String get outsideGuests => 'مدعوون من خارج الوزارة';

  @override
  String get outsideHint =>
      'من خارج الوزارة ودون التطبيق: تتولى الأمانة إبلاغهم.';

  @override
  String get bodiesLabel => 'الهيئات المعنية';

  @override
  String get addGuest => 'إضافة مدعو';

  @override
  String get requestMeeting => 'طلب اجتماع';

  @override
  String get requestMeetingHint => 'مع زملاء أو هيئات، في تاريخ مقترح.';

  @override
  String get meetingRequestBadge => 'طلب اجتماع';

  @override
  String get newMeetingRequestAlert => 'طلب اجتماع';

  @override
  String get urgentMeetingRequest => 'طلب اجتماع عاجل';

  @override
  String meetingRequestAcceptedBody(String when) {
    return 'تمت الدعوة إلى اجتماعك: $when.';
  }

  @override
  String get acceptMeetingTitle => 'الدعوة إلى هذا الاجتماع';

  @override
  String get convokeAction => 'دعوة';

  @override
  String get attendeesWanted => 'زملاء للدعوة';

  @override
  String get meetingRequestSubjectHint =>
      'مثال: التغطية الإعلامية لأسبوع الكتاب';

  @override
  String get errMeetingSubject => 'حدد موضوع الاجتماع.';

  @override
  String organPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جهة اتصال',
      many: '$count جهة اتصال',
      few: '$count جهات اتصال',
      two: 'جهتا اتصال',
      one: 'جهة اتصال واحدة',
      zero: 'لا جهة اتصال',
    );
    return '$_temp0';
  }

  @override
  String get callOrgan => 'اتصال';

  @override
  String notifMeetingRequest(String name) {
    return '$name يطلب اجتماعًا';
  }

  @override
  String get navBrief => 'موجز اليوم';

  @override
  String get briefSubtitle => 'ما يهمّ اليوم، في لمحة واحدة.';

  @override
  String get briefOpen => 'موجز اليوم';

  @override
  String get briefListen => 'استمع إلى الموجز';

  @override
  String get briefStop => 'إيقاف';

  @override
  String briefVip(int count) {
    return 'منها $count لكبار الشخصيات';
  }

  @override
  String briefMeetings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count اجتماع',
      many: '$count اجتماعًا',
      few: '$count اجتماعات',
      two: 'اجتماعان',
      one: 'اجتماع واحد',
      zero: 'لا اجتماعات',
    );
    return '$_temp0';
  }

  @override
  String briefDecideCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count موضوع بانتظار قراركم',
      many: '$count موضوعًا بانتظار قراركم',
      few: '$count مواضيع بانتظار قراركم',
      two: 'موضوعان بانتظار قراركم',
      one: 'موضوع واحد بانتظار قراركم',
      zero: 'لا شيء بانتظار قراركم',
    );
    return '$_temp0';
  }

  @override
  String briefLateCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تعليمة متأخرة',
      many: '$count تعليمةً متأخرة',
      few: '$count تعليمات متأخرة',
      two: 'تعليمتان متأخرتان',
      one: 'تعليمة واحدة متأخرة',
      zero: 'لا تعليمات متأخرة',
    );
    return '$_temp0';
  }

  @override
  String get briefFactAppointments => 'مواعيد';

  @override
  String get briefFactVip => 'كبار الشخصيات';

  @override
  String get briefFactMeetings => 'اجتماعات';

  @override
  String get briefFactDecide => 'للقرار';

  @override
  String get briefFactLate => 'متأخرة';

  @override
  String get briefProgramme => 'برنامج اليوم';

  @override
  String get briefToDecide => 'بانتظار قراركم';

  @override
  String get briefFollowUp => 'متابعة التعليمات';

  @override
  String get briefNoProgramme => 'يوم بلا مواعيد';

  @override
  String get briefCalm => 'لا شيء بانتظار قراركم، ولا تأخير. يومًا موفقًا.';

  @override
  String get briefNothingLate => 'لا تأخير، ولا شيء مستحق اليوم.';

  @override
  String get briefToValidate => 'عمل منجز، بانتظار المصادقة';

  @override
  String get briefDecisionToAssign => 'قرار اجتماع لم يُكلَّف به أحد بعد';

  @override
  String briefLateBy(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'متأخرة بـ$days يوم',
      many: 'متأخرة بـ$days يومًا',
      few: 'متأخرة بـ$days أيام',
      two: 'متأخرة بيومين',
      one: 'متأخرة بيوم واحد',
      zero: 'متأخرة منذ اليوم',
    );
    return '$_temp0';
  }

  @override
  String briefDueAt(String time) {
    return 'مستحقة الساعة $time';
  }

  @override
  String get briefMeetingTag => 'اجتماع';

  @override
  String get briefDone => 'انتهى';

  @override
  String get briefNow => 'جارٍ الآن';

  @override
  String briefSpeechDay(String items) {
    return 'اليوم: $items.';
  }

  @override
  String get reportTitle => 'التقرير الأسبوعي';

  @override
  String get reportKeyFigures => 'أهم الأرقام';

  @override
  String get reportWeekMeetings => 'اجتماعات الأسبوع';

  @override
  String get reportLate => 'تعليمات متأخرة';

  @override
  String get reportUpcoming => 'برنامج الأيام السبعة القادمة';

  @override
  String get reportAppointments => 'مقابلات أُجريت';

  @override
  String get reportVip => 'منها زيارات كبار الشخصيات والدبلوماسيين';

  @override
  String get reportVisitors => 'زوار استُقبلوا';

  @override
  String get reportWait => 'متوسط الانتظار في القاعة';

  @override
  String get reportMeetingsHeld => 'اجتماعات عُقدت';

  @override
  String get reportDecisions => 'قرارات اتُّخذت في الاجتماعات';

  @override
  String get reportGiven => 'تعليمات صدرت';

  @override
  String get reportOnTime => 'أُنجزت في الآجال';

  @override
  String get reportLateCount => 'تعليمات متأخرة';

  @override
  String get reportRequests => 'طلبات وردت / عولجت';

  @override
  String get reportSummons => 'استدعاءات أُرسلت';

  @override
  String get reportSummonAnswer => 'متوسط مدة الرد';

  @override
  String get reportColDate => 'التاريخ';

  @override
  String get reportColSubject => 'الموضوع';

  @override
  String get reportColPeople => 'المشاركون';

  @override
  String get reportColDecisions => 'القرارات';

  @override
  String get reportColOwner => 'المسؤول';

  @override
  String get reportColDue => 'الأجل';

  @override
  String get reportColLate => 'التأخير';

  @override
  String get reportColVisitor => 'الزائر';

  @override
  String get reportColCategory => 'الفئة';

  @override
  String get reportNone => 'لا شيء';

  @override
  String reportFooter(String date) {
    return 'وثيقة داخلية · أُعدّت في $date';
  }

  @override
  String reportDays(int days) {
    return '$days يوم';
  }

  @override
  String get reportButton => 'تقرير الأسبوع';

  @override
  String get reportReady => 'تقرير الأسبوع جاهز.';

  @override
  String get reportOpen => 'عرض التقرير';

  @override
  String get reportPreparing => 'جارٍ إعداد الوثيقة…';

  @override
  String get reportFile => 'التقرير-الأسبوعي';

  @override
  String get reportPrint => 'طباعة';

  @override
  String get reportDownload => 'تنزيل';

  @override
  String get navFolders => 'البريد للتوقيع';

  @override
  String get foldersSubtitle => 'الملفات الورقية، من الاستلام إلى التوقيع.';

  @override
  String get foldersToSign => 'للتوقيع';

  @override
  String get foldersToHandBack => 'للإرجاع';

  @override
  String get foldersDone => 'أُرجعت';

  @override
  String foldersWaitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملف بانتظار توقيعكم',
      many: '$count ملفًا بانتظار توقيعكم',
      few: '$count ملفات بانتظار توقيعكم',
      two: 'ملفان بانتظار توقيعكم',
      one: 'ملف واحد بانتظار توقيعكم',
      zero: 'لا ملفات للتوقيع',
    );
    return '$_temp0';
  }

  @override
  String foldersVeryUrgentCount(int count) {
    return 'منها $count عاجل جدًا';
  }

  @override
  String foldersLateCount(int count) {
    return '$count متأخر';
  }

  @override
  String get folderPriorityNormal => 'عادي';

  @override
  String get folderPriorityUrgent => 'عاجل';

  @override
  String get folderPriorityVeryUrgent => 'عاجل جدًا';

  @override
  String folderWaitingSince(String time) {
    return 'ينتظر منذ $time';
  }

  @override
  String folderDueOn(String date) {
    return 'قبل $date';
  }

  @override
  String folderDueToday(String time) {
    return 'اليوم قبل $time';
  }

  @override
  String get folderOverdue => 'متأخر';

  @override
  String get folderSign => 'وُقِّع';

  @override
  String get folderReturn => 'إرجاع';

  @override
  String get folderWant => 'أحضروه إليّ';

  @override
  String get folderWantedSent => 'أُرسل الطلب إلى الأمانة';

  @override
  String folderWanted(String head) {
    return '$head يطلبه';
  }

  @override
  String get folderBrought => 'تم';

  @override
  String get folderHandBack => 'أُرجع';

  @override
  String get folderReopen => 'إعادته للتوقيع';

  @override
  String get folderReturnTitle => 'إرجاع دون توقيع';

  @override
  String get folderRemarkLabel => 'ملاحظة للمديرية';

  @override
  String get folderRemarkHint => 'ما يجب مراجعته (اختياري)';

  @override
  String folderStatusWaiting(String head) {
    return 'لدى $head';
  }

  @override
  String get folderStatusSigned => 'موقَّع · للإرجاع';

  @override
  String get folderStatusReturned => 'مُرجَع · للإرجاع';

  @override
  String get folderStatusHandedBack => 'أُرجع';

  @override
  String get folderReadyToCollect => 'موقَّع · يُستلم من الأمانة';

  @override
  String get folderBackToYou => 'أُرجع مع ملاحظة · يُستلم من الأمانة';

  @override
  String get myFoldersTitle => 'ملفات مديريتي للتوقيع';

  @override
  String get folderNew => 'تسجيل ملف للتوقيع';

  @override
  String get folderEditTitle => 'تعديل الملف';

  @override
  String get folderSubject => 'الموضوع';

  @override
  String get folderSubjectHint => 'مثال: قرار تعيين…';

  @override
  String get folderFrom => 'الجهة المرسِلة';

  @override
  String get folderPriority => 'الأولوية';

  @override
  String get folderDue => 'يُوقَّع قبل';

  @override
  String get folderDueNone => 'دون أجل';

  @override
  String get folderDueTodayChip => 'اليوم';

  @override
  String get folderDueTomorrow => 'غدًا';

  @override
  String get folderDueWeek => 'نهاية الأسبوع';

  @override
  String get folderDuePick => 'تاريخ آخر…';

  @override
  String get folderPhoto => 'الصفحة الأولى';

  @override
  String folderPhotoHint(String head) {
    return 'تساعد الصورة $head على التعرف على الملف.';
  }

  @override
  String get folderPhotoAdd => 'التقاط صورة';

  @override
  String get folderPhotoChange => 'تغيير';

  @override
  String get folderPhotoRemove => 'حذف';

  @override
  String get folderPhotoError => 'تعذّرت قراءة هذه الصورة.';

  @override
  String folderNote(String head) {
    return 'ملاحظة إلى $head';
  }

  @override
  String get folderNoteHint => 'اختياري · مثال: الشريك يوقّع غدًا';

  @override
  String get errFolderSubject => 'أدخلوا موضوع الملف';

  @override
  String get errFolderFrom => 'اختاروا المديرية المرسِلة';

  @override
  String get foldersEmptyMinister => 'لا ملفات بانتظار التوقيع';

  @override
  String get foldersEmptyHandBack => 'لا شيء للإرجاع';

  @override
  String get foldersEmptyDone => 'لم يُرجَع أي ملف';

  @override
  String get alertFolderVeryUrgent => 'ملف عاجل جدًا للتوقيع';

  @override
  String get alertFolderNew => 'ملف جديد للتوقيع';

  @override
  String alertFolderWanted(String head) {
    return '$head يطلب ملفًا';
  }

  @override
  String get alertFolderSigned => 'ملف موقَّع · للإرجاع';

  @override
  String get alertFolderReturned => 'ملف مُرجَع · للإرجاع';

  @override
  String get alertFolderReady => 'تم توقيع ملفكم';

  @override
  String get alertFolderBack => 'أُرجع ملفكم';

  @override
  String alertFoldersUrgent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملف عاجل بانتظار توقيعكم',
      many: '$count ملفًا عاجلًا بانتظار توقيعكم',
      few: '$count ملفات عاجلة بانتظار توقيعكم',
      two: 'ملفان عاجلان بانتظار توقيعكم',
      one: 'ملف عاجل بانتظار توقيعكم',
    );
    return '$_temp0';
  }

  @override
  String get auditFolderLogged => 'سجّل ملفًا للتوقيع';

  @override
  String get auditFolderSigned => 'وقّع ملفًا';

  @override
  String get auditFolderReturned => 'أرجع ملفًا';

  @override
  String get auditFolderWanted => 'طلب ملفًا';

  @override
  String get auditFolderHandedBack => 'أرجع ملفًا إلى مديريته';

  @override
  String get areaFolders => 'الملفات';

  @override
  String folderEvReceived(String name) {
    return 'استلمه $name';
  }

  @override
  String folderEvWanted(String head) {
    return 'طلبه $head';
  }

  @override
  String folderEvBrought(String head) {
    return 'أُحضر إلى $head';
  }

  @override
  String get folderEvSigned => 'وُقِّع';

  @override
  String get folderEvReturned => 'أُرجع دون توقيع';

  @override
  String get folderEvHandedBack => 'سُلّم إلى المديرية';

  @override
  String get folderNoteFrom => 'ملاحظة الأمانة';

  @override
  String folderRemark(String head) {
    return 'ملاحظة $head';
  }

  @override
  String get folderHistory => 'المسار';

  @override
  String agoHours(int count) {
    return '$count س';
  }

  @override
  String agoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومين',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get briefFactSign => 'للتوقيع';

  @override
  String get briefFolders => 'ملفات للتوقيع';

  @override
  String get reportFolders => 'ملفات وردت / وُقّعت';

  @override
  String get reportSignTime => 'متوسط مدة التوقيع';

  @override
  String get reportOldFolders => 'ملفات تنتظر التوقيع منذ أكثر من 3 أيام';

  @override
  String get homeToSign => 'ملفات للتوقيع';

  @override
  String briefSignCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملف للتوقيع',
      many: '$count ملفًا للتوقيع',
      few: '$count ملفات للتوقيع',
      two: 'ملفان للتوقيع',
      one: 'ملف واحد للتوقيع',
      zero: 'لا ملفات للتوقيع',
    );
    return '$_temp0';
  }

  @override
  String briefSignVery(int count) {
    return 'منها $count عاجل جدًا';
  }

  @override
  String get briefNothingToSign => 'لا ملفات بانتظار التوقيع.';

  @override
  String foldersWaitingDesk(String head, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملف بانتظار توقيع $head',
      many: '$count ملفًا بانتظار توقيع $head',
      few: '$count ملفات بانتظار توقيع $head',
      two: 'ملفان بانتظار توقيع $head',
      one: 'ملف واحد بانتظار توقيع $head',
      zero: 'لا ملفات لدى $head',
    );
    return '$_temp0';
  }

  @override
  String foldersEmptyDesk(String head) {
    return 'لا ملفات لدى $head';
  }

  @override
  String get navGroupToday => 'اليوم';

  @override
  String get navGroupCabinet => 'الديوان';

  @override
  String get navGroupFollow => 'المتابعة';

  @override
  String get navGroupResources => 'الموارد';

  @override
  String get navGroupAdmin => 'الإدارة';

  @override
  String get navFoldersShort => 'للتوقيع';

  @override
  String get navVisitorsShort => 'الانتظار';

  @override
  String navCountHint(int count) {
    return '$count بالانتظار';
  }

  @override
  String get searchButton => 'بحث';

  @override
  String get searchGroupPages => 'الصفحات';

  @override
  String get searchGroupPeople => 'الأشخاص';

  @override
  String get searchGroupFolders => 'الملفات';

  @override
  String get searchGroupMeetings => 'الاجتماعات';

  @override
  String get searchGroupInstructions => 'التعليمات';

  @override
  String get searchGroupAudiences => 'الطلبات';

  @override
  String get searchToDo => 'بحاجة إلى إجراء';

  @override
  String searchNoResult(String query) {
    return 'لا نتائج لـ «$query»';
  }

  @override
  String get searchKeysChoose => 'اختيار';

  @override
  String get searchKeysOpen => 'فتح';

  @override
  String get searchKeysClose => 'إغلاق';

  @override
  String get receivedNone => 'لا أحد حاليًا';

  @override
  String get expectedToday => 'المنتظرون اليوم';

  @override
  String get expectedNone => 'لا مواعيد أخرى';

  @override
  String expectedIn(String time) {
    return 'بعد $time';
  }

  @override
  String get roleSgSecretariat => 'سكرتارية الأمين العام';

  @override
  String get officeMinister => 'الوزير';

  @override
  String get officeSg => 'الأمين العام';

  @override
  String get officeSwitch => 'المكتب';

  @override
  String get visitorFor => 'لمن؟';

  @override
  String get requestWithWhom => 'مع من؟';

  @override
  String get requestWithMinister => 'مع الوزير';

  @override
  String get requestWithSg => 'مع الأمين العام';

  @override
  String get sgAddress => 'السيد الأمين العام';

  @override
  String get folderVisa => 'تأشير وإحالة للوزير';

  @override
  String get folderVisaed => 'مؤشَّر من الأمين العام';

  @override
  String get folderForwarded => 'أُحيل إلى الوزير';

  @override
  String get alertFolderVisaed => 'ملف مؤشَّر من الأمين العام';

  @override
  String get auditFolderVisaed => 'أشّر على ملف';

  @override
  String get headMinister => 'الوزير';

  @override
  String get headSg => 'الأمين العام';

  @override
  String foldersWaitingVisa(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملف بانتظار تأشيركم',
      many: '$count ملفًا بانتظار تأشيركم',
      few: '$count ملفات بانتظار تأشيركم',
      two: 'ملفان بانتظار تأشيركم',
      one: 'ملف واحد بانتظار تأشيركم',
      zero: 'لا ملفات للتأشير',
    );
    return '$_temp0';
  }

  @override
  String folderEvVisaed(String name) {
    return 'أشّر عليه $name';
  }

  @override
  String get homeInAudience => 'في المقابلة';

  @override
  String homeInAudienceSince(String time) {
    return 'منذ $time';
  }

  @override
  String get homeNextVisitor => 'في الانتظار';

  @override
  String homeNextIn(String time) {
    return 'بعد $time';
  }

  @override
  String get homeNextAppointment => 'الموعد القادم';

  @override
  String get homeCalmTitle => 'لا شيء عاجل';

  @override
  String homeCalmNext(String what, String time) {
    return 'التالي: $what على الساعة $time.';
  }

  @override
  String get homeCalmFree => 'انتهى برنامج اليوم';

  @override
  String get homeDecide => 'بانتظار قراركم';

  @override
  String get homeDecideNone => 'كل شيء محدَّث';

  @override
  String homeDecideMore(int count) {
    return 'عرض $count أخرى';
  }

  @override
  String get homeToday => 'اليوم';

  @override
  String get homeTodayEmpty => 'يوم بلا مواعيد';

  @override
  String get homeReply => 'الرد';

  @override
  String get homeKindFolder => 'ملف للتوقيع';

  @override
  String get homeKindAudience => 'مقابلة';

  @override
  String get homeKindMeetingRequest => 'طلب اجتماع';

  @override
  String get homeKindInstruction => 'تعليمة منجزة';

  @override
  String get homeMeeting => 'اجتماع';

  @override
  String get showLess => 'عرض أقل';

  @override
  String get markRead => 'تعليم كمقروء';

  @override
  String get settingsModules => 'الوحدات';

  @override
  String get settingsModulesHint =>
      'الوحدة المعطّلة تختفي من كل مكان، وتُحفظ بياناتها.';

  @override
  String get moduleCore =>
      'مفعّلة دائماً: الأجندة، قاعة الانتظار، الاستدعاءات، الدليل، الإشعارات وفضائي.';

  @override
  String get packEssential => 'أساسي';

  @override
  String get packCabinet => 'الديوان';

  @override
  String get packFull => 'كامل';

  @override
  String get packCustom => 'مخصّص';

  @override
  String get moduleAudiencesBody => 'يطلب الموظفون مقابلة أو اجتماعاً.';

  @override
  String get moduleInstructionsBody => 'التعليمات المرسلة ومتابعتها.';

  @override
  String get moduleMeetingsBody => 'الدعوة، متابعة الردود، وتدوين القرارات.';

  @override
  String get moduleFoldersBody => 'متابعة ملفات التوقيع الورقية.';

  @override
  String get moduleBriefBody => 'موجز الصباح والتقرير الأسبوعي.';

  @override
  String get moduleOrgansBody => 'بطاقات الهيئات الواقعة تحت الوصاية.';

  @override
  String get moduleSgOffice => 'مكتب الأمين العام';

  @override
  String get moduleSgOfficeBody => 'أجندة الأمين العام وزواره وملفاته.';

  @override
  String get navPerformance => 'الأداء';

  @override
  String get modulePerformanceBody =>
      'أرقام الديوان: الآجال، الانتظار، القرارات.';

  @override
  String get perfSubtitle => 'عمل الديوان بالأرقام، مقارنةً بالفترة السابقة.';

  @override
  String perfDays(Object count) {
    return '$count يوماً';
  }

  @override
  String get perfOnTime => 'التعليمات في آجالها';

  @override
  String perfOnTimeSub(Object done, Object late) {
    return '$done منجزة · $late متأخرة اليوم';
  }

  @override
  String get perfWait => 'متوسط الانتظار';

  @override
  String perfWaitSub(Object long, Object visitors) {
    return '$visitors زائراً · $long انتظروا 30 دقيقة أو أكثر';
  }

  @override
  String get perfSummons => 'الرد على الاستدعاءات';

  @override
  String perfSummonsSub(Object count) {
    return '$count استدعاءً';
  }

  @override
  String get perfRequests => 'الطلبات المعالجة';

  @override
  String perfRequestsSub(Object answered, Object time, Object total) {
    return '$answered من $total · الرد خلال $time';
  }

  @override
  String perfRequestsSubNone(Object answered, Object total) {
    return '$answered من $total';
  }

  @override
  String get perfSign => 'أجل التوقيع';

  @override
  String perfSignSub(Object decided, Object received) {
    return '$received ملفاً واردة · $decided معالجة';
  }

  @override
  String get perfDecisions => 'القرارات المنفّذة';

  @override
  String perfDecisionsSub(Object done, Object total) {
    return '$done من $total قرارات اجتماعات';
  }

  @override
  String get perfNoData => 'لا توجد بيانات بعد';

  @override
  String get perfBetter => 'أفضل من قبل';

  @override
  String get perfWorse => 'أقل من قبل';

  @override
  String get perfSame => 'مستقر';

  @override
  String perfPoints(Object count, Object sign) {
    return '$sign$count نقطة';
  }

  @override
  String get perfWaitChart => 'قاعة الانتظار، يوماً بيوم';

  @override
  String get perfWaitChartHint => 'متوسط الانتظار قبل الاستقبال.';

  @override
  String perfWaitTip(Object day, Object visitors, Object wait) {
    return '$day · $visitors زائراً · $wait';
  }

  @override
  String get perfNoVisitors => 'لا زوار';

  @override
  String get perfByDirectorate => 'حسب المديرية';

  @override
  String perfLine(Object folders, Object given, Object late) {
    return '$given تعليمات · $late متأخرة · $folders ملفات';
  }

  @override
  String perfLateBy(Object time) {
    return 'تأخر متوسط $time';
  }

  @override
  String perfOnTimeShort(Object rate) {
    return '$rate % في الآجال';
  }

  @override
  String get perfTrial => 'تُستخدم هذه الأرقام أيضاً لقياس التجربة.';

  @override
  String daysHours(Object days, Object hours) {
    return '$days ي $hours س';
  }

  @override
  String perfAverage(Object time) {
    return 'المتوسط $time';
  }

  @override
  String get perfBetterShort => 'أفضل';

  @override
  String get perfWorseShort => 'أقل';

  @override
  String get moduleProtocol => 'البروتوكول';

  @override
  String get moduleProtocolBody =>
      'التاريخ الهجري، العطل والأعياد الوطنية، صلاة الجمعة، صورة ووفد كبار الزوار.';

  @override
  String get fridayPrayer => 'صلاة الجمعة';

  @override
  String errPrayerClash(String end, String start) {
    return 'هذا الوقت يتداخل مع صلاة الجمعة (من $start إلى $end). اختر وقتا آخر.';
  }

  @override
  String holidayWarning(String name) {
    return 'عطلة رسمية: $name. تأكد أن الموعد مقصود.';
  }

  @override
  String get protocolKindHoliday => 'عطلة رسمية';

  @override
  String get protocolKindNational => 'عيد وطني';

  @override
  String get protocolKindObservance => 'يوم يُحتفى به';

  @override
  String protocolNationalDay(String country) {
    return 'العيد الوطني · $country';
  }

  @override
  String get briefProtocol => 'الأجندة البروتوكولية';

  @override
  String get briefProtocolHint =>
      'الأيام السبعة القادمة: لا تنسوا رسائل التهنئة.';

  @override
  String get protocolTomorrow => 'غدا';

  @override
  String protocolInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بعد $count يوما',
      few: 'بعد $count أيام',
      two: 'بعد يومين',
    );
    return '$_temp0';
  }

  @override
  String get protocolCalendar => 'الأجندة البروتوكولية';

  @override
  String get protocolCalendarSubtitle =>
      'العطل الرسمية والأعياد الوطنية والأيام التي تحتفي بها الوزارة. تظهر في الأجندة وفي موجز اليوم.';

  @override
  String get protocolAdd => 'إضافة تاريخ';

  @override
  String get protocolEdit => 'تعديل التاريخ';

  @override
  String get protocolNameFr => 'الاسم بالفرنسية';

  @override
  String get protocolNameAr => 'الاسم بالعربية';

  @override
  String get protocolCountryFr => 'البلد بالفرنسية';

  @override
  String get protocolCountryAr => 'البلد بالعربية';

  @override
  String get protocolHijri => 'التقويم الهجري';

  @override
  String get protocolGregorian => 'التقويم الميلادي';

  @override
  String get protocolMonth => 'الشهر';

  @override
  String get protocolDay => 'اليوم';

  @override
  String get errProtocolNameFr => 'اكتب الاسم بالفرنسية';

  @override
  String get errProtocolNameAr => 'اكتب الاسم بالعربية';

  @override
  String get protocolRestore => 'العودة إلى الأجندة الأصلية';

  @override
  String get protocolRestored => 'تمت استعادة الأجندة الأصلية';

  @override
  String get protocolSaved => 'تم حفظ الأجندة';

  @override
  String get protocolDeleted => 'تم حذف التاريخ من الأجندة';

  @override
  String get protocolDelete => 'حذف من الأجندة';

  @override
  String get protocolSearch => 'ابحث عن بلد أو مناسبة';

  @override
  String get protocolEmpty => 'لا يوجد تاريخ مطابق';

  @override
  String protocolNextOn(String date) {
    return 'المرة القادمة: $date';
  }

  @override
  String get settingsProtocol => 'البروتوكول';

  @override
  String get settingsProtocolHint =>
      'يبقى وقت صلاة الجمعة فارغا في كل الأجندات.';

  @override
  String get prayerFrom => 'البداية';

  @override
  String get prayerTo => 'النهاية';

  @override
  String get hijriAdjust => 'التاريخ الهجري';

  @override
  String hijriAdjustHint(String date) {
    return 'قدّم أو أخّر يوما إذا اختلف الإعلان الرسمي لرؤية الهلال. اليوم: $date';
  }

  @override
  String get delegation => 'الوفد';

  @override
  String get delegationHint => 'الأشخاص المرافقون للزائر، لأغراض البروتوكول.';

  @override
  String get delegationAdd => 'إضافة عضو';

  @override
  String get delegateName => 'الاسم';

  @override
  String delegationCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يرافقه $count شخصا',
      few: 'يرافقه $count أشخاص',
      two: 'يرافقه شخصان',
      one: 'يرافقه شخص واحد',
    );
    return '$_temp0';
  }

  @override
  String get visitorPhoto => 'صورة الزائر';

  @override
  String get visitorPhotoTake => 'التقاط الصورة';

  @override
  String get visitorPhotoRetake => 'إعادة';

  @override
  String delegateRemove(String name) {
    return 'إزالة $name';
  }

  @override
  String get settingsUnsaved =>
      'تعديلات غير محفوظة: اضغط على «حفظ» لتطبيقها على جميع الأجهزة.';

  @override
  String get wallShow => 'عرض على شاشة الاستقبال';

  @override
  String get wallShowHint => 'يراه الجميع في بهو الاستقبال.';

  @override
  String wallTicket(int n) {
    return 'رقم $n';
  }

  @override
  String visitorRegisteredTicket(int n) {
    return 'تم تسجيل الزائر · رقمه $n، أخبره به.';
  }

  @override
  String get navWall => 'شاشة الاستقبال';

  @override
  String get moduleWall => 'شاشة الاستقبال';

  @override
  String get moduleWallBody =>
      'برنامج اليوم العام ونداء الزوار بالأرقام على شاشة البهو.';

  @override
  String get wallProgramme => 'برنامج اليوم';

  @override
  String get wallCalling => 'النداء الحالي';

  @override
  String get wallProceed => 'تفضلوا بالدخول.';

  @override
  String get wallPatience => 'شكرا على صبركم، سننادي عليكم برقمكم.';

  @override
  String get wallNext => 'في الانتظار';

  @override
  String get wallNoProgramme => 'لا توجد فعاليات عامة اليوم.';

  @override
  String get wallWelcome => 'مرحبا بكم';

  @override
  String get wallExit => 'الخروج من شاشة الاستقبال';

  @override
  String get wallOfficeMinister => 'مكتب الوزير';

  @override
  String get wallOfficeSg => 'مكتب الأمين العام';

  @override
  String get wallNobodyWaiting => 'لا أحد في الانتظار';

  @override
  String get visitorMoreDetails => 'الجهة وسبب الزيارة (اختياري)';

  @override
  String get mySpaceTabMe => 'أنا';

  @override
  String get mySpaceTabRequests => 'الطلبات';

  @override
  String get mySpaceTabFollow => 'المتابعة';

  @override
  String get perfTabFigures => 'الأرقام';

  @override
  String get perfTabWait => 'الانتظار';

  @override
  String get perfTabDirectorates => 'المديريات';

  @override
  String get wallOpenAtStart => 'فتح هذه الشاشة عند تشغيل الجهاز';

  @override
  String get wallOpenAtStartOn => 'ستُفتح هذه الشاشة عند تشغيل الجهاز';

  @override
  String get wallOpenAtStartOff => 'لن تُفتح هذه الشاشة عند التشغيل بعد الآن';

  @override
  String get roleWallScreen => 'شاشة الاستقبال';

  @override
  String get wallSignOut => 'تسجيل الخروج من شاشة الاستقبال';

  @override
  String get wallSignOutTitle => 'تسجيل الخروج؟';

  @override
  String get wallSignOutBody => 'ستعود هذه الشاشة إلى صفحة تسجيل الدخول.';

  @override
  String get navCalls => 'المكالمات';

  @override
  String get moduleCallsBody =>
      'مكالمات صوتية بين أجهزة الديوان عبر الشبكة المحلية، دون هاتف.';

  @override
  String get callAction => 'اتصال';

  @override
  String get callIncoming => 'مكالمة واردة';

  @override
  String get callDialing => 'جارٍ الاتصال…';

  @override
  String get callConnecting => 'جارٍ الربط…';

  @override
  String get callAnswer => 'رد';

  @override
  String get callDecline => 'رفض';

  @override
  String get callHangUp => 'إنهاء';

  @override
  String get callKeypad => 'لوحة الأرقام';

  @override
  String get callKeypadHint => 'الرقم الداخلي أو الاسم';

  @override
  String get callKeypadNone => 'لا يوجد رقم داخلي بهذا الرقم';

  @override
  String get callMute => 'كتم الميكروفون';

  @override
  String get callSpeaker => 'مكبر الصوت';

  @override
  String get callMinimize => 'تصغير';

  @override
  String get callOpen => 'العودة إلى المكالمة';

  @override
  String get callEnded => 'انتهت المكالمة';

  @override
  String get callDeclined => 'رُفضت المكالمة';

  @override
  String get callNoAnswer => 'لا رد';

  @override
  String get callBusy => 'مشغول: في مكالمة أخرى';

  @override
  String get callCancelled => 'أُلغيت المكالمة';

  @override
  String callMissedFrom(String name) {
    return 'مكالمة فائتة من $name';
  }

  @override
  String get callDeskMinister => 'سكرتارية الوزير';

  @override
  String get callDeskSg => 'سكرتارية الأمين العام';

  @override
  String get callsSubtitle => 'الديوان بلمسة واحدة، دون هاتف.';

  @override
  String get callsQuick => 'اتصال سريع';

  @override
  String get callsRecent => 'الأخيرة';

  @override
  String get callsEmpty => 'لا مكالمات حديثة';

  @override
  String get callBack => 'معاودة الاتصال';

  @override
  String get callOutgoing => 'صادرة';

  @override
  String get callIncomingShort => 'واردة';

  @override
  String get callMissedShort => 'فائتة';

  @override
  String get callsHint => 'للاتصال بشخص آخر، افتح بطاقته في الدليل.';

  @override
  String get sidebarCollapse => 'طيّ القائمة';

  @override
  String get sidebarExpand => 'توسيع القائمة';

  @override
  String get officeSgShort => 'الأمين العام';

  @override
  String get agendaViewList => 'قائمة';

  @override
  String get agendaView => 'طريقة العرض';

  @override
  String get agendaViewDay => 'يوم';

  @override
  String get agendaViewWeek => 'أسبوع';

  @override
  String agendaFree(String duration) {
    return 'وقت فراغ · $duration';
  }

  @override
  String get agendaPreviousMonth => 'الشهر السابق';

  @override
  String get agendaNextMonth => 'الشهر التالي';

  @override
  String get previousDay => 'اليوم السابق';

  @override
  String get nextDay => 'اليوم التالي';

  @override
  String get settingsUnsavedShort => 'تعديلات غير محفوظة';

  @override
  String get navAccountsShort => 'الحسابات';

  @override
  String get loadError => 'تعذّر التحميل\nتحقّق من الاتصال ثم أعد المحاولة.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get navNow => 'الآن';

  @override
  String get navDecide => 'للبتّ';

  @override
  String get navShowAll => 'عرض كل الصفحات';

  @override
  String get navSimpleMode => 'الوضع المبسّط';

  @override
  String get navShowAllHint => 'كل الصفحات';

  @override
  String get navSimpleHint => 'العودة إلى الأساسيات';

  @override
  String get decideSubtitle => 'كل ما ينتظر قراركم، الأعجل أولا.';

  @override
  String get delegateToDesk => 'إحالة إلى السكرتارية';

  @override
  String get delegateNoteHint => 'كلمة للسكرتارية (اختياري)';

  @override
  String get delegateDone => 'أُحيل إلى السكرتارية';

  @override
  String noticeDelegated(String head, String title) {
    return 'يحيل إليكم $head: $title';
  }

  @override
  String appointmentSaveFailed(String code) {
    return 'لم يُحفظ الموعد: رفضه الخادم ($code). تحقّقوا من الاتصال؛ وإن تكرّر ذلك فقد يلزم لصق قواعد Firebase من جديد.';
  }

  @override
  String noticeAgendaAdded(String name, String when) {
    return 'موعد جديد في أجندتكم: $name، $when.';
  }

  @override
  String noticeAgendaMoved(String name, String from, String to) {
    return 'نُقل الموعد مع $name من $from إلى $to.';
  }

  @override
  String noticeAgendaCancelled(String name, String from) {
    return 'أُلغي الموعد مع $name المقرر في $from.';
  }

  @override
  String get lookTitle => 'المظهر';

  @override
  String get lookAuto => 'تلقائي';

  @override
  String get lookLight => 'فاتح';

  @override
  String get lookNight => 'ليلي';

  @override
  String get lookDevice => 'الجهاز';

  @override
  String get lookAutoHint => 'فاتح نهارًا، ليلي من 19:00 إلى 7:00.';

  @override
  String get lookDeviceHint => 'يتبع الوضع الداكن في الجهاز.';

  @override
  String get lookLightHint => 'فاتح دائمًا.';

  @override
  String get lookNightHint => 'ليلي دائمًا، أريح للعين مساءً.';

  @override
  String get loginTitle => 'تسجيل الدخول';

  @override
  String get loginShowcaseTitle => 'الديوان في لمحة واحدة.';

  @override
  String get loginShowcaseBody =>
      'الأجندة والزوار والمراسلات والمكالمات: كل ما يهم الوزير، في الوقت المناسب.';

  @override
  String get loginSecure => 'اتصال مشفر · مخصص لموظفي الديوان';

  @override
  String get showPassword => 'إظهار كلمة المرور';

  @override
  String get hidePassword => 'إخفاء كلمة المرور';

  @override
  String get loginSampleKicker => 'التالي للدخول · 12 د';

  @override
  String get loginSampleTime => '09:00 · اجتماع الديوان';

  @override
  String get loginSampleSign => '3 ملفات للتوقيع';

  @override
  String get callLive => 'مكالمة جارية';

  @override
  String callFrom(String name) {
    return '$name يتصل بك';
  }

  @override
  String callTo(String name) {
    return 'تتصل بـ $name';
  }

  @override
  String callLiveWith(String name) {
    return 'في مكالمة مع $name';
  }

  @override
  String get agendaViewMonth => 'شهر';

  @override
  String get previousMonth => 'الشهر السابق';

  @override
  String get nextMonth => 'الشهر التالي';

  @override
  String agendaConflict(String name, String time) {
    return 'هذا الموعد يتداخل مع $name ($time).';
  }

  @override
  String appointmentMovedTo(String time) {
    return 'نُقل الموعد إلى $time.';
  }

  @override
  String get agendaFilter => 'تصفية حسب الفئة';

  @override
  String get agendaFilterAll => 'عرض الكل';

  @override
  String appointmentSoon(int minutes) {
    return 'موعد بعد $minutes دقيقة';
  }

  @override
  String get daySheetTitle => 'برنامج اليوم';

  @override
  String get daySheetPrint => 'طباعة اليوم';

  @override
  String get daySheetFile => 'programme';

  @override
  String get daySheetColTime => 'الساعة';

  @override
  String get daySheetColSeen => 'استُقبل';

  @override
  String get repeatLabel => 'تكرار';

  @override
  String get repeatNone => 'مرة واحدة';

  @override
  String get repeatDaily => 'كل يوم عمل';

  @override
  String get repeatWeekly => 'كل أسبوع';

  @override
  String repeatTimes(int n) {
    return '$n مرات';
  }

  @override
  String repeatCreated(int n) {
    return 'تم إنشاء $n مواعيد.';
  }

  @override
  String appointmentResized(String duration) {
    return 'تم تغيير المدة: $duration.';
  }

  @override
  String get seriesCancelAll => 'السلسلة كاملة';

  @override
  String get seriesCancelOne => 'هذا فقط';

  @override
  String seriesCancelled(int n) {
    return 'تم إلغاء $n مواعيد';
  }

  @override
  String get seriesApplyAll => 'تطبيق على المواعيد التالية من السلسلة';

  @override
  String get seriesApplyAllHint =>
      'الاسم والموضوع والمكان والفئة والمدة؛ لا يتغير وقت كل موعد.';

  @override
  String get seriesBadge => 'سلسلة';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String resetSent(String email) {
    return 'إذا كان هناك حساب باسم $email، فقد أُرسل إليه رابط لاختيار كلمة مرور جديدة.';
  }

  @override
  String get resetNeedsEmail =>
      'أدخل بريدك الإلكتروني أولاً، ثم اضغط «نسيت كلمة المرور؟».';

  @override
  String get tooManyTries => 'محاولات كثيرة. أعد المحاولة بعد بضع دقائق.';

  @override
  String get adminHomeSubtitle => 'حالة النظام والديوان اليوم.';

  @override
  String get adminActiveAccounts => 'الحسابات النشطة';

  @override
  String adminPendingCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count أجهزة لوحية في انتظار الرمز',
      one: 'جهاز لوحي واحد في انتظار الرمز',
      zero: 'كلها مفعّلة',
    );
    return '$_temp0';
  }

  @override
  String get adminDevicesOnline => 'الأجهزة المتصلة';

  @override
  String get adminAllOnline => 'كلها متصلة';

  @override
  String adminOneOffline(String name) {
    return '$name غير متصل';
  }

  @override
  String get adminModulesOn => 'الوحدات المفعّلة';

  @override
  String get adminAllModules => 'كلها مفعّلة';

  @override
  String adminModulesOffCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count معطّلة',
      one: 'وحدة معطّلة',
    );
    return '$_temp0';
  }

  @override
  String get adminLastBackup => 'آخر نسخة احتياطية';

  @override
  String get adminBackupToday => 'اليوم، بنجاح';

  @override
  String get adminBackupNone => 'مع خادم الوزارة';

  @override
  String adminOffline(int count) {
    return '$count غير متصلة';
  }

  @override
  String adminOneModuleOff(String name) {
    return 'معطّلة: $name';
  }

  @override
  String get adminRecentActivity => 'النشاط الأخير';

  @override
  String get adminFullJournal => 'السجل الكامل';

  @override
  String get adminCreateAccount => 'إنشاء حساب';

  @override
  String get moreActions => 'إجراءات أخرى';

  @override
  String get roleCabinetDirector => 'مدير الديوان';

  @override
  String get auditAppointmentRestored => 'استعاد موعدًا';

  @override
  String get auditSpeechAdded => 'أضاف خطابًا';

  @override
  String get auditSpeechRemoved => 'حذف خطابًا';

  @override
  String get auditDecisionRemoved => 'حذف قرارًا';

  @override
  String get auditFolderEdited => 'عدّل ملفًا';

  @override
  String get auditFolderReopened => 'أعاد ملفًا إلى التوقيع';

  @override
  String get auditFolderBrought => 'أحضر ملفًا';

  @override
  String get auditPermissionsChanged => 'غيّر صلاحيات';

  @override
  String get auditSecretChanged => 'غيّر رمزه أو كلمة مروره';

  @override
  String get auditSecretReset => 'أعطى رمزًا أو كلمة مرور جديدة';

  @override
  String get auditEnrolmentCodeCreated => 'أنشأ رمز جهاز لوحي';

  @override
  String get auditDeviceEnrolled => 'فعّل جهازًا لوحيًا';

  @override
  String get auditDeviceRemoved => 'أزال جهازًا لوحيًا';

  @override
  String get categoryDetailLabel => 'حدّد الفئة';

  @override
  String get categoryDetailHint => 'مثال: مقاول، جار…';

  @override
  String get resetAskAdmin => 'اطلب كلمة مرور جديدة من المشرف العام.';

  @override
  String get refusedStale =>
      'قام شخص آخر بتعديل هذا العنصر للتو. هذه هي النسخة الحالية، أعد المحاولة.';

  @override
  String get refusedState => 'لم يعد هذا الإجراء ممكنًا: لقد تغيّر العنصر.';

  @override
  String get refusedRights => 'حسابك لا يسمح بهذا الإجراء.';

  @override
  String get refusedOther => 'رفض الخادم هذا الإجراء. لم يُحفظ شيء.';

  @override
  String get certificateError =>
      'شهادة هذا الخادم غير معروفة. أبلغ قسم المعلوماتية.';

  @override
  String get serverAddress => 'عنوان الخادم';

  @override
  String get serverAddressHelp =>
      'يقدمه قسم المعلوماتية في الوزارة. فارغ: العرض التجريبي على الإنترنت.';

  @override
  String get serverAddressHint => 'secretariat.culture.lan';

  @override
  String get serverNotFound => 'لا يوجد خادم Smart Secretariat في هذا العنوان.';

  @override
  String get serverNotPrivate =>
      'العنوان خارج شبكة الوزارة يجب أن يبدأ بـ https.';

  @override
  String get serverUnencrypted => 'اتصال غير مشفّر: للتجربة فقط.';

  @override
  String get serverConnect => 'الاتصال بهذا الخادم';

  @override
  String get newEnrolmentCode => 'رمز جديد للجهاز اللوحي';

  @override
  String get newPassword => 'كلمة مرور جديدة';

  @override
  String get newPin => 'رمز PIN جديد';

  @override
  String get secretReset => 'تم حفظ الرمز الجديد. سلّمه للشخص المعني.';

  @override
  String get weakPin => 'رمز بسيط جدًا. تجنب 1234 أو 0000.';

  @override
  String get signInWithEmail => 'الدخول بالبريد الإلكتروني';

  @override
  String get signInWithCode => 'استخدام رمز الجهاز اللوحي';

  @override
  String get accountKeys => 'الرموز وكلمة المرور';

  @override
  String get urgentPill => 'عاجل';

  @override
  String get kindVisit => 'زيارة';

  @override
  String get kindMission => 'مهمة';

  @override
  String get kindProtocol => 'بروتوكول';

  @override
  String get kindCeremony => 'مراسم';

  @override
  String get kindOutsideMeeting => 'اجتماع خارجي';

  @override
  String get kindMeeting => 'اجتماع';

  @override
  String get kindLabel => 'نوع الحدث';

  @override
  String get eventNew => 'حدث جديد';

  @override
  String get eventEdit => 'تعديل الحدث';

  @override
  String get eventTitleLabel => 'عنوان الحدث';

  @override
  String get errEventTitle => 'أدخل عنوان الحدث';

  @override
  String get eventNotesLabel => 'ملاحظات للديوان (الموكب، اللباس…)';

  @override
  String get eventNotes => 'ملاحظات';

  @override
  String get speechWanted => 'خطاب مطلوب';

  @override
  String get speechWantedHint =>
      'يُبلَّغ كاتب الخطاب، ويُنبَّه إلى الخطاب الناقص.';

  @override
  String get moduleSpeeches => 'الخطابات';

  @override
  String get navSpeeches => 'الخطابات';

  @override
  String speechesSubtitle(String head) {
    return 'خطابات $head القادمة، الجاهزة والمنتظرة';
  }

  @override
  String get speechesToCome => 'قيد الإعداد';

  @override
  String get speechesReady => 'جاهزة';

  @override
  String get speechesNone => 'لا خطابات منتظرة';

  @override
  String get speechReady => 'جاهز';

  @override
  String speechVersion(int n) {
    return 'النسخة $n';
  }

  @override
  String get speechMissing => 'الخطاب غير متوفر';

  @override
  String get speechRead => 'قراءة الخطاب';

  @override
  String get speechSend => 'رفع الخطاب';

  @override
  String get speechSendVersion => 'رفع نسخة جديدة';

  @override
  String speechBy(String name, String when) {
    return '$name، $when';
  }

  @override
  String get speechVersions => 'النسخ';

  @override
  String get speechCurrent => 'النسخة الحالية';

  @override
  String get speechRemove => 'سحب هذه النسخة';

  @override
  String speechRemoveConfirm(String name) {
    return 'سحب «$name»؟ تعود النسخة السابقة هي الحالية.';
  }

  @override
  String get speechRemoved => 'سُحبت النسخة';

  @override
  String get speechNotPdf => 'اختر ملف PDF.';

  @override
  String speechTooLarge(String max) {
    return 'الملف كبير جدًا (الحد الأقصى $max).';
  }

  @override
  String get speechSent => 'رُفع الخطاب وأُبلغ الديوان.';

  @override
  String get speechSending => 'جارٍ إرسال الخطاب…';

  @override
  String get speechPick => 'اختيار ملف PDF';

  @override
  String speechPickHint(String max) {
    return 'ملف PDF، الحد الأقصى $max';
  }

  @override
  String get speechOpenFailed => 'تعذّر فتح هذا الخطاب.';

  @override
  String speechPage(int n, int total) {
    return 'الصفحة $n من $total';
  }

  @override
  String get speechPrint => 'طباعة';

  @override
  String megabytes(String n) {
    return '$n م.ب';
  }

  @override
  String kilobytes(int n) {
    return '$n ك.ب';
  }

  @override
  String programmeOf(String head) {
    return 'برنامج $head';
  }

  @override
  String get programmeAdd => 'إضافة حدث';

  @override
  String get programmeBusy => 'مشغول';

  @override
  String get programmeEmpty => 'لا شيء مبرمج';

  @override
  String get voiceInstruction => 'تعليمات صوتية';

  @override
  String get voiceInstructionHint => 'اضغط، تكلّم، ثم أرسل.';

  @override
  String get voiceStart => 'إملاء التعليمات';

  @override
  String get voiceStartHint =>
      'المس وتحدّث ثم المس مجددًا. ثلاث دقائق كحد أقصى.';

  @override
  String get voiceStop => 'إيقاف التسجيل';

  @override
  String get clearDate => 'مسح التاريخ';

  @override
  String get searchPeople => 'البحث عن شخص';

  @override
  String get voiceDiscard => 'حذف التسجيل';

  @override
  String get voiceRefused =>
      'الميكروفون غير مسموح به. اسمح به في إعدادات الجهاز.';

  @override
  String get voiceListen => 'استماع';

  @override
  String get voicePause => 'إيقاف مؤقت';

  @override
  String get voiceFailed => 'تعذّر تشغيل التسجيل. المس للمحاولة مجددًا.';

  @override
  String get voiceAdd => 'إضافة تسجيل';

  @override
  String voiceNumber(int n) {
    return 'التسجيل $n';
  }

  @override
  String get voiceDeleted => 'حُذف التسجيل.';

  @override
  String voiceMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تسجيل آخر',
      many: '$count تسجيلًا آخر',
      few: '$count تسجيلات أخرى',
      two: 'تسجيلان آخران',
      one: 'تسجيل آخر',
    );
    return '$_temp0';
  }

  @override
  String get instructionTitleOptional => 'تعليمات مكتوبة (اختياري)';

  @override
  String get bringIn => 'استدعاء فوري';

  @override
  String get bringInHint => 'استدعاء الآن';

  @override
  String bringInPerson(String name) {
    return 'استدعاء فوري: $name';
  }

  @override
  String get bringInCancel => 'إلغاء الاستدعاء';

  @override
  String get bringInDesk => 'سكرتاريتكم';

  @override
  String reminderIn(int n) {
    return 'بعد $n دقيقة';
  }

  @override
  String get reminderNow => 'حان الوقت';

  @override
  String reminderUntil(String time) {
    return '$time · يبدأ بعد';
  }

  @override
  String get reminderOk => 'حسنًا';

  @override
  String get reminderSnooze => 'ذكّرني بعد 5 دقائق';

  @override
  String noticeSpeechAdded(String event, String when) {
    return 'رُفع خطاب «$event»، $when';
  }

  @override
  String noticeSpeechMissing(String event, String when) {
    return 'لم يصل خطاب «$event»، $when';
  }

  @override
  String get soundsTitle => 'أصوات التنبيهات';

  @override
  String get soundsSubtitle =>
      'صوت لكل نوع من التنبيهات. يرافقك هذا الاختيار على كل أجهزتك.';

  @override
  String soundsOf(String alert) {
    return 'الصوت: $alert';
  }

  @override
  String get soundTry => 'تجربة';

  @override
  String get alertVip => 'الدبلوماسيون وكبار الشخصيات';

  @override
  String get alertUrgent => 'كل ما هو عاجل';

  @override
  String get alertMeeting => 'تذكير باجتماع';

  @override
  String get alertProtocol => 'المهام والبروتوكول';

  @override
  String get alertSummons => 'الاستدعاءات';

  @override
  String get alertCall => 'المكالمات';

  @override
  String get alertFolder => 'ملفات التوقيع';

  @override
  String get alertUpdate => 'تحديثات أخرى';

  @override
  String get soundSoft => 'هادئ';

  @override
  String get soundCrystal => 'كريستال';

  @override
  String get soundMarimba => 'ماريمبا';

  @override
  String get soundCarillon => 'أجراس';

  @override
  String get soundStrings => 'أوتار';

  @override
  String get soundCall => 'رنين';

  @override
  String get soundUrgent => 'ملحّ';

  @override
  String get soundSilent => 'صامت';

  @override
  String get grantsTitle => 'الصلاحيات';

  @override
  String grantsFor(String name) {
    return 'ما يمكن لـ$name فعله إضافةً إلى وظيفته';
  }

  @override
  String get grantProtocol => 'المهام والبروتوكول';

  @override
  String get grantProtocolHint =>
      'يضيف أحداثًا إلى البرنامج، ويرى بقية المواعيد «مشغول».';

  @override
  String get grantSpeeches => 'الخطابات';

  @override
  String get grantSpeechesHint =>
      'يرفع الخطابات ويقرؤها، ولا يرى سوى الأحداث التي تتطلب خطابًا.';

  @override
  String get grantsSaved => 'حُفظت الصلاحيات';

  @override
  String get attachedSg => 'يعمل لدى الأمين العام';

  @override
  String get attachedSgHint => 'يمكن للأمين العام استدعاؤه بلمسة واحدة.';

  @override
  String get moduleSpeechesBody => 'الخطابات بصيغة PDF، مرفقة بأحداث البرنامج.';

  @override
  String get bringInShort => 'استدعاء';

  @override
  String programmeBusyAt(String range) {
    return 'مشغول، $range';
  }

  @override
  String agendaConflictBusy(String time) {
    return 'هذا الوقت محجوز ($time).';
  }

  @override
  String homeVisitors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'زائرًا',
      few: 'زوار',
      two: 'زائران',
      one: 'زائر',
    );
    return '$_temp0';
  }

  @override
  String homeUrgentOf(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'منها $count عاجلة',
      one: 'منها 1 عاجل',
      zero: 'لا عاجل',
    );
    return '$_temp0';
  }

  @override
  String homeDoneOf(int total) {
    return 'من $total منجزة';
  }

  @override
  String homeInsDetail(int late, int validate) {
    return '$late متأخرة · $validate للمصادقة';
  }

  @override
  String get homeDueWeek => 'مواعيد هذا الأسبوع';

  @override
  String homeAppointments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count موعدًا',
      few: '$count مواعيد',
      two: 'موعدان',
      one: 'موعد واحد',
      zero: 'الأجندة',
    );
    return '$_temp0';
  }

  @override
  String get postToConfirm => 'قيد التأكيد';

  @override
  String postsToConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منصب قيد التأكيد',
      many: '$count منصبا قيد التأكيد',
      few: '$count مناصب قيد التأكيد',
      two: 'منصبان قيد التأكيد',
      one: 'منصب واحد قيد التأكيد',
    );
    return '$_temp0';
  }

  @override
  String get servicesTitle => 'المصالح';

  @override
  String get postLabel => 'المنصب الرسمي';

  @override
  String get speechTitle => 'الخطاب';

  @override
  String get removeContact => 'إزالة جهة الاتصال';

  @override
  String get agendaViewYear => 'سنة';

  @override
  String get previousYear => 'السنة السابقة';

  @override
  String get nextYear => 'السنة التالية';

  @override
  String get bigScreen => 'الشاشة الكبيرة';

  @override
  String get bigScreenHint => 'مربعات ترتبها بنفسك';

  @override
  String get bigScreenLeave => 'الصفحة الرئيسية المعتادة';

  @override
  String get bigScreenLeaveHint => 'مع القائمة على الجانب';

  @override
  String get boardEdit => 'تعديل';

  @override
  String get boardEditTitle => 'تعديل الشاشة';

  @override
  String get boardEditHint => 'اسحب المربع لنقله، واسحب زاويته لتغيير حجمه.';

  @override
  String get boardDone => 'تم';

  @override
  String get boardAdd => 'إضافة';

  @override
  String get boardAddTitle => 'إضافة مربع';

  @override
  String get boardShown => 'معروض';

  @override
  String get boardUndo => 'تراجع';

  @override
  String get boardReset => 'الترتيب الأصلي';

  @override
  String get boardMore => 'إجراءات أخرى';

  @override
  String get boardPages => 'كل الصفحات';

  @override
  String boardMenu(String name) {
    return 'خيارات مربع $name';
  }

  @override
  String get boardHide => 'إزالة من الشاشة';

  @override
  String boardHideNamed(String name) {
    return 'إزالة $name';
  }

  @override
  String boardResize(String name) {
    return 'تغيير حجم $name';
  }

  @override
  String get boardSmall => 'صغير';

  @override
  String get boardMedium => 'متوسط';

  @override
  String get boardLarge => 'كبير';

  @override
  String get boardLeft => 'نقل إلى اليسار';

  @override
  String get boardRight => 'نقل إلى اليمين';

  @override
  String get boardUp => 'نقل إلى الأعلى';

  @override
  String get boardDown => 'نقل إلى الأسفل';

  @override
  String get boardEmpty => 'الشاشة فارغة. أضف المربع الأول.';

  @override
  String boardOpen(String name) {
    return 'فتح $name';
  }

  @override
  String get boxNow => 'الآن';

  @override
  String get boxNowAbout =>
      'من تستقبله الآن، أو الزائر التالي، أو الموعد القادم';

  @override
  String get boxDecideAbout => 'ما ينتظر توقيعك أو ردك';

  @override
  String get boxToday => 'برنامج اليوم';

  @override
  String get boxTodayAbout => 'مواعيد اليوم واجتماعاته';

  @override
  String get boxWaitingAbout => 'من ينتظر ومنذ متى';

  @override
  String get boxWaitingNone => 'لا أحد في الانتظار';

  @override
  String get boxPeopleAbout => 'استدعاء أحد المعاونين إلى مكتبك';

  @override
  String get boxVoiceAbout => 'إملاء تعليمات بصوتك';

  @override
  String get boxClock => 'الساعة';

  @override
  String get boxClockAbout => 'الوقت والتاريخ بخط يُقرأ من بعيد';

  @override
  String get boxNext => 'الأيام القادمة';

  @override
  String get boxNextAbout => 'ما ينتظرك بعد اليوم';

  @override
  String get boxNextNone => 'لا شيء مبرمج';

  @override
  String get boxMonth => 'الشهر';

  @override
  String get boxMonthAbout => 'تقويم الشهر مع أيام المواعيد';

  @override
  String get boxInstructions => 'تعليمات قيد التنفيذ';

  @override
  String get boxInstructionsAbout => 'تقدم تعليماتك، والمتأخرة أولاً';

  @override
  String get boxInstructionsNone => 'لا توجد تعليمات قيد التنفيذ';

  @override
  String devicesOfTotal(int online, int total) {
    return '$online من $total';
  }

  @override
  String get accountYou => 'أنت';

  @override
  String get copyCode => 'نسخ الرمز';

  @override
  String get codeCopied => 'تم نسخ الرمز';

  @override
  String get priorityHint => 'الدرجة 5 تمر أولًا في قاعة الانتظار.';

  @override
  String get needsDetailLabel => 'تحديد الفئة كتابةً';

  @override
  String get needsDetailHint => 'يكتب الاستقبال من هو الزائر، كما في «أخرى».';

  @override
  String get folderDetailTitle => 'ملف التوقيع';

  @override
  String get audienceDetailTitle => 'مقابلة';

  @override
  String get instructionDetailTitle => 'تعليمة';

  @override
  String get wishedTimes => 'الأوقات المرغوبة';

  @override
  String get errVoice => 'سجّل التعليمة أو اكتبها.';

  @override
  String get errInstruction => 'اكتب التعليمة.';

  @override
  String get errRecipients => 'اختر شخصًا واحدًا على الأقل.';

  @override
  String get personHideHint =>
      'عند الإخفاء يختفي الشخص من الدليل ولا يُحذف شيء.';

  @override
  String get spokenName => 'الأوامر الصوتية';

  @override
  String get moduleSpoken => 'الأوامر الصوتية';

  @override
  String get moduleSpokenBody =>
      'يعطي الوزير والأمين العام أوامرهما بالكلام، باللغة الفرنسية.';

  @override
  String get spokenOpen => 'تحدّث';

  @override
  String get spokenAsk => 'ماذا تريد؟';

  @override
  String get spokenListening => 'أنا أستمع، تحدّث بالفرنسية';

  @override
  String get spokenHint => 'قل مثلاً';

  @override
  String get spokenTyped => 'اكتب طلبك بالفرنسية';

  @override
  String get spokenStop => 'انتهيت من الكلام';

  @override
  String get spokenAgain => 'تحدّث مجددًا';

  @override
  String get spokenConfirm => 'تأكيد';

  @override
  String get spokenNow => 'الآن';

  @override
  String spokenIn(int n) {
    return 'بعد $n ث';
  }

  @override
  String get spokenCheck => 'هل هذا صحيح؟';

  @override
  String get spokenWhich => 'من تقصد؟';

  @override
  String spokenHeard(String text) {
    return '«$text»';
  }

  @override
  String get spokenUnknown => 'لم أفهم';

  @override
  String get spokenUnknownHint => 'جرّب إحدى هذه الجمل.';

  @override
  String get spokenAll => 'كل ما يمكنك قوله';

  @override
  String get spokenRefused => 'الميكروفون غير مسموح به';

  @override
  String get spokenRefusedHint => 'اسمح به في الإعدادات، أو اكتب طلبك.';

  @override
  String get spokenOffline => 'الصوت غير متاح';

  @override
  String get spokenOfflineHint => 'يلزم اتصال بالإنترنت. يمكنك كتابة طلبك.';

  @override
  String get spokenSilence => 'لم أسمع شيئًا';

  @override
  String get spokenSilenceHint => 'المس الميكروفون وتحدّث عن قرب.';

  @override
  String get spokenNone => 'الصوت غير متوفر في هذا المتصفح';

  @override
  String get spokenNoneHint => 'استخدم Chrome، أو اكتب طلبك.';

  @override
  String get spokenOff => 'هذه الوظيفة غير مفعّلة';

  @override
  String get spokenCall => 'اتصال';

  @override
  String get spokenSummon => 'استدعاء';

  @override
  String get spokenSummonUrgent => 'استدعاء عاجل';

  @override
  String get spokenSummonNow => 'استدعاء فوري';

  @override
  String get spokenWithdraw => 'إلغاء الاستدعاء';

  @override
  String get spokenAdmit => 'إدخال';

  @override
  String get spokenFinish => 'إنهاء الزيارة';

  @override
  String get spokenAvailable => 'ستصبح متاحًا';

  @override
  String get spokenUnavailable => 'ستصبح غير متاح';

  @override
  String get spokenAvailableHint => 'تُدخل السكرتاريا الزوار.';

  @override
  String get spokenUnavailableHint =>
      'لن تُبلَّغ إلا بوصول كبار الشخصيات والدبلوماسيين.';

  @override
  String get spokenAdd => 'موعد جديد';

  @override
  String get spokenMove => 'تغيير الموعد';

  @override
  String get spokenCancel => 'إلغاء الموعد';

  @override
  String get spokenDecline => 'رفض الطلب';

  @override
  String get spokenAccept => 'قبول الطلب';

  @override
  String get spokenInstruct => 'تعليمات جديدة';

  @override
  String get spokenBring => 'طلب الملف';

  @override
  String spokenFrom(String when) {
    return 'بدلاً من $when';
  }

  @override
  String get spokenPickTime => 'اختيار الوقت';

  @override
  String spokenDue(String when) {
    return 'قبل $when';
  }

  @override
  String spokenDoneSummon(String name) {
    return 'تم إبلاغ $name';
  }

  @override
  String spokenDoneAdmit(String name) {
    return 'السكرتاريا تُدخل $name';
  }

  @override
  String get spokenDoneFinish => 'انتهت الزيارة';

  @override
  String get spokenDoneWithdraw => 'أُلغي الاستدعاء';

  @override
  String get spokenDoneAdd => 'أُضيف الموعد';

  @override
  String get spokenDoneMove => 'تغيّر الموعد';

  @override
  String get spokenDoneCancel => 'أُلغي الموعد';

  @override
  String get spokenDoneDecline => 'رُفض الطلب';

  @override
  String get spokenDoneInstruct => 'أُرسلت التعليمات';

  @override
  String get spokenDoneBring => 'السكرتاريا تحضر الملف';

  @override
  String get spokenDoneAvailable => 'أنت متاح';

  @override
  String get spokenDoneUnavailable => 'أنت غير متاح';

  @override
  String get spokenNoPerson => 'لم أجد هذا الشخص';

  @override
  String get spokenNoWaiting => 'لا أحد ينتظر';

  @override
  String get spokenNoVisit => 'لا زيارة جارية';

  @override
  String get spokenNoAppointment => 'لم أجد هذا الموعد';

  @override
  String get spokenNoRequest => 'لا طلب بهذا الاسم';

  @override
  String get spokenNoFolder => 'لم أجد هذا الملف';

  @override
  String get spokenNoSummon => 'لا استدعاء جاريًا';

  @override
  String get spokenNoTime => 'في أي وقت؟';

  @override
  String get spokenNoWhat => 'ماذا نقول له؟';

  @override
  String get spokenNoTimeHint => 'قل الوقت الجديد أيضًا.';

  @override
  String get spokenNoWhatHint => 'قل الاسم ثم المطلوب.';

  @override
  String get spokenNoHint => 'تحقق من الاسم وأعد المحاولة.';

  @override
  String spokenCannotSummon(String name) {
    return 'لا يمكن استدعاء $name';
  }

  @override
  String get spokenClash => 'هذا وقت صلاة الجمعة';

  @override
  String spokenWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شخصًا ينتظرون',
      few: '$count أشخاص ينتظرون',
      two: 'شخصان ينتظران',
      one: 'شخص واحد ينتظر',
      zero: 'لا أحد ينتظر',
    );
    return '$_temp0';
  }

  @override
  String get spokenNext => 'الموعد القادم';

  @override
  String get spokenNextNone => 'لا مواعيد أخرى';

  @override
  String get spokenDayNone => 'لا شيء مبرمج';

  @override
  String spokenSign(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملفًا للتوقيع',
      few: '$count ملفات للتوقيع',
      two: 'ملفان للتوقيع',
      one: 'ملف واحد للتوقيع',
      zero: 'لا شيء للتوقيع',
    );
    return '$_temp0';
  }

  @override
  String spokenTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تعليمة جارية',
      few: '$count تعليمات جارية',
      two: 'تعليمتان جاريتان',
      one: 'تعليمة واحدة جارية',
      zero: 'لا تعليمات جارية',
    );
    return '$_temp0';
  }

  @override
  String spokenLeft(String time) {
    return 'بعد $time';
  }

  @override
  String get spokenSee => 'فتح';

  @override
  String spokenMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'و$count آخرون',
      two: 'واثنان آخران',
      one: 'وواحد آخر',
    );
    return '$_temp0';
  }

  @override
  String get spokenPeople => 'الأشخاص والزوار';

  @override
  String get spokenAgenda => 'المواعيد';

  @override
  String get spokenWork => 'العمل';

  @override
  String get spokenMoveAround => 'التنقل';
}
