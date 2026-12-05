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
  String get searchHint => 'ابحث عن اسم أو وظيفة أو مديرية';

  @override
  String get allCategories => 'الكل';

  @override
  String get noResults => 'لا يوجد أي شخص يطابق هذا البحث.';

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
  String get choosePhoto => 'اختيار صورة';

  @override
  String get removePhoto => 'حذف الصورة';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get edit => 'تعديل';

  @override
  String get activeLabel => 'ظاهر في الدليل';

  @override
  String get requiredField => 'حقل إلزامي';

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
  String get accountKindDevice => 'جهاز لوحي (رمز سري)';

  @override
  String get accountKindDashboard => 'لوحة التحكم (بريد إلكتروني)';

  @override
  String get personLabel => 'شخص من الدليل';

  @override
  String get roleLabel => 'الدور';

  @override
  String get pinLabel => 'الرمز السري (4 أرقام)';

  @override
  String get pinFormat => '4 أرقام';

  @override
  String get displayNameLabel => 'الاسم المعروض';

  @override
  String get temporaryPasswordLabel => 'كلمة المرور (8 أحرف على الأقل)';

  @override
  String get emailInUse => 'هذا البريد الإلكتروني لديه حساب بالفعل.';

  @override
  String get weakPassword => 'كلمة المرور قصيرة جدًا (8 أحرف على الأقل).';

  @override
  String get invalidEmail => 'بريد إلكتروني غير صالح.';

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
  String get statusHidden => 'مخفي';

  @override
  String get filterSearchPeople => 'تصفية بالاسم أو الوظيفة';

  @override
  String get filterSearchAccounts => 'تصفية بالاسم أو البريد';

  @override
  String get menu => 'القائمة';
}
