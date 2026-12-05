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
}
