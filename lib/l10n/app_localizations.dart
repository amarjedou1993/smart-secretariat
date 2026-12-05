import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('fr'),
  ];

  /// No description provided for @appName.
  ///
  /// In fr, this message translates to:
  /// **'Smart Secretariat'**
  String get appName;

  /// No description provided for @ministryName.
  ///
  /// In fr, this message translates to:
  /// **'Ministère de la Culture'**
  String get ministryName;

  /// No description provided for @cabinetOfMinister.
  ///
  /// In fr, this message translates to:
  /// **'Cabinet du Ministre de la Culture'**
  String get cabinetOfMinister;

  /// No description provided for @languageFrench.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get languageFrench;

  /// No description provided for @languageArabic.
  ///
  /// In fr, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @enterPin.
  ///
  /// In fr, this message translates to:
  /// **'Entrez votre code personnel'**
  String get enterPin;

  /// No description provided for @wrongPin.
  ///
  /// In fr, this message translates to:
  /// **'Code incorrect, réessayez'**
  String get wrongPin;

  /// No description provided for @deletePinDigit.
  ///
  /// In fr, this message translates to:
  /// **'Effacer un chiffre'**
  String get deletePinDigit;

  /// No description provided for @pinDigitsEntered.
  ///
  /// In fr, this message translates to:
  /// **'{count} chiffres saisis sur 4'**
  String pinDigitsEntered(int count);

  /// No description provided for @signInTitle.
  ///
  /// In fr, this message translates to:
  /// **'Administration'**
  String get signInTitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous pour gérer l\'annuaire, l\'agenda et les écrans.'**
  String get signInSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get passwordLabel;

  /// No description provided for @signInButton.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get signInButton;

  /// No description provided for @signInError.
  ///
  /// In fr, this message translates to:
  /// **'E-mail ou mot de passe incorrect'**
  String get signInError;

  /// No description provided for @signOut.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get signOut;

  /// No description provided for @welcomeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue, {name}'**
  String welcomeTitle(String name);

  /// No description provided for @welcomeBody.
  ///
  /// In fr, this message translates to:
  /// **'Les fondations sont prêtes. L\'annuaire du personnel arrive à la phase 1.'**
  String get welcomeBody;

  /// No description provided for @sunArcLabel.
  ///
  /// In fr, this message translates to:
  /// **'Course du soleil, {time}'**
  String sunArcLabel(String time);

  /// No description provided for @demoHint.
  ///
  /// In fr, this message translates to:
  /// **'Démo : code 1234'**
  String get demoHint;

  /// No description provided for @notAuthorized.
  ///
  /// In fr, this message translates to:
  /// **'Ce compte n\'a pas encore accès au tableau de bord.'**
  String get notAuthorized;

  /// No description provided for @directoryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Annuaire'**
  String get directoryTitle;

  /// No description provided for @openDirectory.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir l\'annuaire'**
  String get openDirectory;

  /// No description provided for @searchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un nom, une fonction, une direction'**
  String get searchHint;

  /// No description provided for @allCategories.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get allCategories;

  /// No description provided for @noResults.
  ///
  /// In fr, this message translates to:
  /// **'Aucune personne ne correspond à cette recherche.'**
  String get noResults;

  /// No description provided for @peopleCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune personne} =1{1 personne} other{{count} personnes}}'**
  String peopleCount(int count);

  /// No description provided for @officeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Bureau'**
  String get officeLabel;

  /// No description provided for @extensionLabel.
  ///
  /// In fr, this message translates to:
  /// **'Poste'**
  String get extensionLabel;

  /// No description provided for @close.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get close;

  /// No description provided for @back.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get back;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
