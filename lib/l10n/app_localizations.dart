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

  /// No description provided for @manageDirectory.
  ///
  /// In fr, this message translates to:
  /// **'Gérer l\'annuaire'**
  String get manageDirectory;

  /// No description provided for @peopleTab.
  ///
  /// In fr, this message translates to:
  /// **'Personnes'**
  String get peopleTab;

  /// No description provided for @categoriesTab.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get categoriesTab;

  /// No description provided for @addPerson.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une personne'**
  String get addPerson;

  /// No description provided for @editPerson.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la fiche'**
  String get editPerson;

  /// No description provided for @fullNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom complet'**
  String get fullNameLabel;

  /// No description provided for @titleFrLabel.
  ///
  /// In fr, this message translates to:
  /// **'Fonction (français)'**
  String get titleFrLabel;

  /// No description provided for @titleArLabel.
  ///
  /// In fr, this message translates to:
  /// **'Fonction (arabe)'**
  String get titleArLabel;

  /// No description provided for @categoryLabel.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get categoryLabel;

  /// No description provided for @directorateLabel.
  ///
  /// In fr, this message translates to:
  /// **'Direction'**
  String get directorateLabel;

  /// No description provided for @noneOption.
  ///
  /// In fr, this message translates to:
  /// **'Aucune'**
  String get noneOption;

  /// No description provided for @choosePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une photo'**
  String get choosePhoto;

  /// No description provided for @removePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Retirer la photo'**
  String get removePhoto;

  /// No description provided for @save.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancel;

  /// No description provided for @edit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get edit;

  /// No description provided for @activeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Visible dans l\'annuaire'**
  String get activeLabel;

  /// No description provided for @requiredField.
  ///
  /// In fr, this message translates to:
  /// **'Champ obligatoire'**
  String get requiredField;

  /// No description provided for @addCategory.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une catégorie'**
  String get addCategory;

  /// No description provided for @editCategory.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la catégorie'**
  String get editCategory;

  /// No description provided for @nameFrLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom (français)'**
  String get nameFrLabel;

  /// No description provided for @nameArLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom (arabe)'**
  String get nameArLabel;

  /// No description provided for @deleteCategory.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get deleteCategory;

  /// No description provided for @categoryInUse.
  ///
  /// In fr, this message translates to:
  /// **'Impossible : des personnes sont encore dans cette catégorie.'**
  String get categoryInUse;

  /// No description provided for @moveUp.
  ///
  /// In fr, this message translates to:
  /// **'Monter'**
  String get moveUp;

  /// No description provided for @moveDown.
  ///
  /// In fr, this message translates to:
  /// **'Descendre'**
  String get moveDown;

  /// No description provided for @saved.
  ///
  /// In fr, this message translates to:
  /// **'Enregistré.'**
  String get saved;

  /// No description provided for @photoError.
  ///
  /// In fr, this message translates to:
  /// **'Cette image n\'a pas pu être lue. Essayez une photo JPG ou PNG.'**
  String get photoError;

  /// No description provided for @enrolTitle.
  ///
  /// In fr, this message translates to:
  /// **'Attribuer cette tablette'**
  String get enrolTitle;

  /// No description provided for @enrolSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le code d\'attribution affiché dans le tableau de bord (Comptes).'**
  String get enrolSubtitle;

  /// No description provided for @enrolCodeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Code d\'attribution'**
  String get enrolCodeLabel;

  /// No description provided for @enrolButton.
  ///
  /// In fr, this message translates to:
  /// **'Attribuer'**
  String get enrolButton;

  /// No description provided for @wrongCode.
  ///
  /// In fr, this message translates to:
  /// **'Code inconnu. Vérifiez-le dans le tableau de bord.'**
  String get wrongCode;

  /// No description provided for @networkError.
  ///
  /// In fr, this message translates to:
  /// **'Pas de connexion au serveur. Réessayez.'**
  String get networkError;

  /// No description provided for @notThisPerson.
  ///
  /// In fr, this message translates to:
  /// **'Ce n\'est pas vous ? Changer de personne'**
  String get notThisPerson;

  /// No description provided for @accountsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Comptes et rôles'**
  String get accountsTitle;

  /// No description provided for @manageAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Comptes et rôles'**
  String get manageAccounts;

  /// No description provided for @addAccount.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get addAccount;

  /// No description provided for @accountKindDevice.
  ///
  /// In fr, this message translates to:
  /// **'Tablette (code PIN)'**
  String get accountKindDevice;

  /// No description provided for @accountKindDashboard.
  ///
  /// In fr, this message translates to:
  /// **'Tableau de bord (e-mail)'**
  String get accountKindDashboard;

  /// No description provided for @personLabel.
  ///
  /// In fr, this message translates to:
  /// **'Personne de l\'annuaire'**
  String get personLabel;

  /// No description provided for @roleLabel.
  ///
  /// In fr, this message translates to:
  /// **'Rôle'**
  String get roleLabel;

  /// No description provided for @pinLabel.
  ///
  /// In fr, this message translates to:
  /// **'Code PIN (4 chiffres)'**
  String get pinLabel;

  /// No description provided for @pinFormat.
  ///
  /// In fr, this message translates to:
  /// **'4 chiffres'**
  String get pinFormat;

  /// No description provided for @displayNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom affiché'**
  String get displayNameLabel;

  /// No description provided for @temporaryPasswordLabel.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe (8 caractères minimum)'**
  String get temporaryPasswordLabel;

  /// No description provided for @emailInUse.
  ///
  /// In fr, this message translates to:
  /// **'Cette adresse e-mail a déjà un compte.'**
  String get emailInUse;

  /// No description provided for @weakPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe trop court (8 caractères minimum).'**
  String get weakPassword;

  /// No description provided for @invalidEmail.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail invalide.'**
  String get invalidEmail;

  /// No description provided for @enrolmentCodeIs.
  ///
  /// In fr, this message translates to:
  /// **'Code d\'attribution : {code}'**
  String enrolmentCodeIs(String code);

  /// No description provided for @enrolmentHelp.
  ///
  /// In fr, this message translates to:
  /// **'Sur la tablette, ouvrez l\'application et saisissez ce code une seule fois.'**
  String get enrolmentHelp;

  /// No description provided for @revoke.
  ///
  /// In fr, this message translates to:
  /// **'Retirer l\'accès'**
  String get revoke;

  /// No description provided for @revokeConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Retirer l\'accès de {name} ? Le compte ne pourra plus se connecter.'**
  String revokeConfirm(String name);

  /// No description provided for @roleMinister.
  ///
  /// In fr, this message translates to:
  /// **'Ministre'**
  String get roleMinister;

  /// No description provided for @roleSecretariat.
  ///
  /// In fr, this message translates to:
  /// **'Secrétariat'**
  String get roleSecretariat;

  /// No description provided for @roleReception.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get roleReception;

  /// No description provided for @roleSecretaryGeneral.
  ///
  /// In fr, this message translates to:
  /// **'Secrétaire général'**
  String get roleSecretaryGeneral;

  /// No description provided for @roleDirector.
  ///
  /// In fr, this message translates to:
  /// **'Directeur'**
  String get roleDirector;

  /// No description provided for @roleDeputyDirector.
  ///
  /// In fr, this message translates to:
  /// **'Directeur adjoint'**
  String get roleDeputyDirector;

  /// No description provided for @roleAdviser.
  ///
  /// In fr, this message translates to:
  /// **'Conseiller'**
  String get roleAdviser;

  /// No description provided for @roleChargeDeMission.
  ///
  /// In fr, this message translates to:
  /// **'Chargé de mission'**
  String get roleChargeDeMission;

  /// No description provided for @roleSuperAdmin.
  ///
  /// In fr, this message translates to:
  /// **'Super-administrateur'**
  String get roleSuperAdmin;

  /// No description provided for @navHome.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navHome;

  /// No description provided for @navDirectory.
  ///
  /// In fr, this message translates to:
  /// **'Annuaire'**
  String get navDirectory;

  /// No description provided for @navManageDirectory.
  ///
  /// In fr, this message translates to:
  /// **'Gérer l\'annuaire'**
  String get navManageDirectory;

  /// No description provided for @navAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Comptes et rôles'**
  String get navAccounts;

  /// No description provided for @goodMorning.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour'**
  String get goodMorning;

  /// No description provided for @goodEvening.
  ///
  /// In fr, this message translates to:
  /// **'Bonsoir'**
  String get goodEvening;

  /// No description provided for @homeSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Voici l\'essentiel du cabinet aujourd\'hui.'**
  String get homeSubtitle;

  /// No description provided for @statPeople.
  ///
  /// In fr, this message translates to:
  /// **'Personnes dans l\'annuaire'**
  String get statPeople;

  /// No description provided for @statCategories.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get statCategories;

  /// No description provided for @statAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Comptes actifs'**
  String get statAccounts;

  /// No description provided for @statTablets.
  ///
  /// In fr, this message translates to:
  /// **'Tablettes attribuées'**
  String get statTablets;

  /// No description provided for @quickAccess.
  ///
  /// In fr, this message translates to:
  /// **'Accès rapide'**
  String get quickAccess;

  /// No description provided for @quickDirectoryBody.
  ///
  /// In fr, this message translates to:
  /// **'Trouver un responsable, son bureau et son poste.'**
  String get quickDirectoryBody;

  /// No description provided for @quickManageBody.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une personne, une photo, une catégorie.'**
  String get quickManageBody;

  /// No description provided for @quickAccountsBody.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte, attribuer une tablette, changer un rôle.'**
  String get quickAccountsBody;

  /// No description provided for @recentlyAdded.
  ///
  /// In fr, this message translates to:
  /// **'Dans l\'annuaire'**
  String get recentlyAdded;

  /// No description provided for @seeAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout voir'**
  String get seeAll;

  /// No description provided for @directorySubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Les responsables du ministère, par catégorie.'**
  String get directorySubtitle;

  /// No description provided for @manageSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Tenez l\'annuaire à jour : personnes, photos et catégories.'**
  String get manageSubtitle;

  /// No description provided for @accountsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Qui peut se connecter, sur quel appareil et avec quel rôle.'**
  String get accountsSubtitle;

  /// No description provided for @colPerson.
  ///
  /// In fr, this message translates to:
  /// **'Personne'**
  String get colPerson;

  /// No description provided for @colFunction.
  ///
  /// In fr, this message translates to:
  /// **'Fonction'**
  String get colFunction;

  /// No description provided for @colCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get colCategory;

  /// No description provided for @colDirectorate.
  ///
  /// In fr, this message translates to:
  /// **'Direction'**
  String get colDirectorate;

  /// No description provided for @colStatus.
  ///
  /// In fr, this message translates to:
  /// **'Statut'**
  String get colStatus;

  /// No description provided for @colActions.
  ///
  /// In fr, this message translates to:
  /// **'Actions'**
  String get colActions;

  /// No description provided for @colType.
  ///
  /// In fr, this message translates to:
  /// **'Accès'**
  String get colType;

  /// No description provided for @colRole.
  ///
  /// In fr, this message translates to:
  /// **'Rôle'**
  String get colRole;

  /// No description provided for @colCode.
  ///
  /// In fr, this message translates to:
  /// **'Code tablette'**
  String get colCode;

  /// No description provided for @statusVisible.
  ///
  /// In fr, this message translates to:
  /// **'Visible'**
  String get statusVisible;

  /// No description provided for @statusHidden.
  ///
  /// In fr, this message translates to:
  /// **'Masqué'**
  String get statusHidden;

  /// No description provided for @filterSearchPeople.
  ///
  /// In fr, this message translates to:
  /// **'Filtrer par nom ou fonction'**
  String get filterSearchPeople;

  /// No description provided for @filterSearchAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Filtrer par nom ou e-mail'**
  String get filterSearchAccounts;

  /// No description provided for @menu.
  ///
  /// In fr, this message translates to:
  /// **'Menu'**
  String get menu;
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
