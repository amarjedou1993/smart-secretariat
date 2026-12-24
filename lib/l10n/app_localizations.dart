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
  /// **'Personne, parapheur, réunion'**
  String get searchHint;

  /// No description provided for @allCategories.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get allCategories;

  /// No description provided for @noResults.
  ///
  /// In fr, this message translates to:
  /// **'Aucun résultat'**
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

  /// No description provided for @nobodyOption.
  ///
  /// In fr, this message translates to:
  /// **'Personne en particulier'**
  String get nobodyOption;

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

  /// No description provided for @choose.
  ///
  /// In fr, this message translates to:
  /// **'Choisir'**
  String get choose;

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
  /// **'Tablette\n(code PIN)'**
  String get accountKindDevice;

  /// No description provided for @accountKindDashboard.
  ///
  /// In fr, this message translates to:
  /// **'Tableau de bord\n(e-mail)'**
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
  /// **'Le code PIN doit contenir exactement 4 chiffres.'**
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
  /// **'Adresse e-mail incomplète. Exemple : nom@culture.gov.mr'**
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

  /// No description provided for @ministerAddress.
  ///
  /// In fr, this message translates to:
  /// **'Monsieur le Ministre'**
  String get ministerAddress;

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
  /// **'Comptes'**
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

  /// No description provided for @organHideHint.
  ///
  /// In fr, this message translates to:
  /// **'Désactivé, l\'organisme disparaît des listes ; rien n\'est supprimé.'**
  String get organHideHint;

  /// No description provided for @statusHidden.
  ///
  /// In fr, this message translates to:
  /// **'Masqué'**
  String get statusHidden;

  /// No description provided for @filterSearchPeople.
  ///
  /// In fr, this message translates to:
  /// **'Nom ou fonction'**
  String get filterSearchPeople;

  /// No description provided for @filterSearchAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Nom ou e-mail'**
  String get filterSearchAccounts;

  /// No description provided for @menu.
  ///
  /// In fr, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @navAgenda.
  ///
  /// In fr, this message translates to:
  /// **'Agenda'**
  String get navAgenda;

  /// No description provided for @navVisitors.
  ///
  /// In fr, this message translates to:
  /// **'Salle d\'attente'**
  String get navVisitors;

  /// No description provided for @navVisitorCategories.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get navVisitorCategories;

  /// No description provided for @agendaTitle.
  ///
  /// In fr, this message translates to:
  /// **'Agenda du {head}'**
  String agendaTitle(String head);

  /// No description provided for @agendaSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Les rendez-vous de la semaine, heure par heure.'**
  String get agendaSubtitle;

  /// No description provided for @today.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get today;

  /// No description provided for @previousWeek.
  ///
  /// In fr, this message translates to:
  /// **'Semaine précédente'**
  String get previousWeek;

  /// No description provided for @nextWeek.
  ///
  /// In fr, this message translates to:
  /// **'Semaine suivante'**
  String get nextWeek;

  /// No description provided for @newAppointment.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau rendez-vous'**
  String get newAppointment;

  /// No description provided for @editAppointment.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le rendez-vous'**
  String get editAppointment;

  /// No description provided for @noAppointments.
  ///
  /// In fr, this message translates to:
  /// **'Aucun rendez-vous'**
  String get noAppointments;

  /// No description provided for @visitorNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom du visiteur'**
  String get visitorNameLabel;

  /// No description provided for @organisationLabel.
  ///
  /// In fr, this message translates to:
  /// **'Organisme'**
  String get organisationLabel;

  /// No description provided for @subjectLabel.
  ///
  /// In fr, this message translates to:
  /// **'Objet'**
  String get subjectLabel;

  /// No description provided for @locationLabel.
  ///
  /// In fr, this message translates to:
  /// **'Lieu'**
  String get locationLabel;

  /// No description provided for @dateLabel.
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// No description provided for @timeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Heure'**
  String get timeLabel;

  /// No description provided for @durationLabel.
  ///
  /// In fr, this message translates to:
  /// **'Durée'**
  String get durationLabel;

  /// No description provided for @visitorCategoryLabel.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie du visiteur'**
  String get visitorCategoryLabel;

  /// No description provided for @reschedule.
  ///
  /// In fr, this message translates to:
  /// **'Reporter'**
  String get reschedule;

  /// No description provided for @rescheduleTitle.
  ///
  /// In fr, this message translates to:
  /// **'Reporter le rendez-vous'**
  String get rescheduleTitle;

  /// No description provided for @cancelAppointment.
  ///
  /// In fr, this message translates to:
  /// **'Annuler le rendez-vous'**
  String get cancelAppointment;

  /// No description provided for @markDone.
  ///
  /// In fr, this message translates to:
  /// **'Marquer terminé'**
  String get markDone;

  /// No description provided for @statusDone.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get statusDone;

  /// No description provided for @statusCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Annulé'**
  String get statusCancelled;

  /// No description provided for @statusUpcoming.
  ///
  /// In fr, this message translates to:
  /// **'À venir'**
  String get statusUpcoming;

  /// No description provided for @statusNow.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get statusNow;

  /// No description provided for @defaultLocation.
  ///
  /// In fr, this message translates to:
  /// **'Bureau du Ministre'**
  String get defaultLocation;

  /// No description provided for @visitorsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Salle d\'attente'**
  String get visitorsTitle;

  /// No description provided for @visitorsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Les visiteurs arrivés, dans l\'ordre où ils seront reçus.'**
  String get visitorsSubtitle;

  /// No description provided for @registerVisitor.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau visiteur'**
  String get registerVisitor;

  /// No description provided for @waitingNow.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get waitingNow;

  /// No description provided for @withMinister.
  ///
  /// In fr, this message translates to:
  /// **'Avec le {head}'**
  String withMinister(String head);

  /// No description provided for @receivedToday.
  ///
  /// In fr, this message translates to:
  /// **'Reçus aujourd\'hui'**
  String get receivedToday;

  /// No description provided for @admit.
  ///
  /// In fr, this message translates to:
  /// **'Faire entrer'**
  String get admit;

  /// No description provided for @finishVisit.
  ///
  /// In fr, this message translates to:
  /// **'Terminer'**
  String get finishVisit;

  /// No description provided for @visitorLeft.
  ///
  /// In fr, this message translates to:
  /// **'Parti sans être reçu'**
  String get visitorLeft;

  /// No description provided for @giveAppointment.
  ///
  /// In fr, this message translates to:
  /// **'Donner un rendez-vous'**
  String get giveAppointment;

  /// No description provided for @emptyQueue.
  ///
  /// In fr, this message translates to:
  /// **'Personne n\'attend'**
  String get emptyQueue;

  /// No description provided for @ministerAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Disponible'**
  String get ministerAvailable;

  /// No description provided for @ministerUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Indisponible'**
  String get ministerUnavailable;

  /// No description provided for @ministerUnavailableLine.
  ///
  /// In fr, this message translates to:
  /// **'Le {head} est indisponible.'**
  String ministerUnavailableLine(String head);

  /// No description provided for @availabilityHint.
  ///
  /// In fr, this message translates to:
  /// **'Touchez pour changer. Indisponible : seules les arrivées VIP et diplomates vous alertent.'**
  String get availabilityHint;

  /// No description provided for @nobodyWithMinister.
  ///
  /// In fr, this message translates to:
  /// **'Le {head} est disponible.'**
  String nobodyWithMinister(String head);

  /// No description provided for @withoutAppointment.
  ///
  /// In fr, this message translates to:
  /// **'Sans rendez-vous'**
  String get withoutAppointment;

  /// No description provided for @linkAppointment.
  ///
  /// In fr, this message translates to:
  /// **'A un rendez-vous aujourd\'hui'**
  String get linkAppointment;

  /// No description provided for @purposeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Motif de la visite'**
  String get purposeLabel;

  /// No description provided for @dragToReorder.
  ///
  /// In fr, this message translates to:
  /// **'Faites glisser pour changer l\'ordre'**
  String get dragToReorder;

  /// No description provided for @later.
  ///
  /// In fr, this message translates to:
  /// **'Plus tard'**
  String get later;

  /// No description provided for @notices.
  ///
  /// In fr, this message translates to:
  /// **'Alertes'**
  String get notices;

  /// No description provided for @noNotices.
  ///
  /// In fr, this message translates to:
  /// **'Aucune alerte.'**
  String get noNotices;

  /// No description provided for @noticeInformVisitor.
  ///
  /// In fr, this message translates to:
  /// **'Pensez à prévenir le visiteur.'**
  String get noticeInformVisitor;

  /// No description provided for @visitorCategoriesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Catégories de visiteurs'**
  String get visitorCategoriesTitle;

  /// No description provided for @visitorCategoriesSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'La priorité et l\'alerte de chaque catégorie de visiteur.'**
  String get visitorCategoriesSubtitle;

  /// No description provided for @addVisitorCategory.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une catégorie'**
  String get addVisitorCategory;

  /// No description provided for @editVisitorCategory.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la catégorie'**
  String get editVisitorCategory;

  /// No description provided for @priorityLabel.
  ///
  /// In fr, this message translates to:
  /// **'Priorité'**
  String get priorityLabel;

  /// No description provided for @alertLabel.
  ///
  /// In fr, this message translates to:
  /// **'Alerte au Ministre'**
  String get alertLabel;

  /// No description provided for @alertStandard.
  ///
  /// In fr, this message translates to:
  /// **'Normale'**
  String get alertStandard;

  /// No description provided for @alertPriority.
  ///
  /// In fr, this message translates to:
  /// **'Prioritaire'**
  String get alertPriority;

  /// No description provided for @alertSpecial.
  ///
  /// In fr, this message translates to:
  /// **'Spéciale'**
  String get alertSpecial;

  /// No description provided for @alertStandardHelp.
  ///
  /// In fr, this message translates to:
  /// **'Le visiteur apparaît dans la salle d\'attente.'**
  String get alertStandardHelp;

  /// No description provided for @alertPriorityHelp.
  ///
  /// In fr, this message translates to:
  /// **'Bandeau visible sur la tablette du Ministre.'**
  String get alertPriorityHelp;

  /// No description provided for @alertSpecialHelp.
  ///
  /// In fr, this message translates to:
  /// **'Alerte plein écran, même en « Ne pas déranger ».'**
  String get alertSpecialHelp;

  /// No description provided for @bypassDndLabel.
  ///
  /// In fr, this message translates to:
  /// **'Passe outre « Ne pas déranger »'**
  String get bypassDndLabel;

  /// No description provided for @notifyRescheduleLabel.
  ///
  /// In fr, this message translates to:
  /// **'Prévenir le secrétariat si le rendez-vous est reporté'**
  String get notifyRescheduleLabel;

  /// No description provided for @colOptions.
  ///
  /// In fr, this message translates to:
  /// **'Options'**
  String get colOptions;

  /// No description provided for @statWaiting.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get statWaiting;

  /// No description provided for @statAppointmentsToday.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous du jour'**
  String get statAppointmentsToday;

  /// No description provided for @nextAppointment.
  ///
  /// In fr, this message translates to:
  /// **'Prochain rendez-vous'**
  String get nextAppointment;

  /// No description provided for @noMoreAppointments.
  ///
  /// In fr, this message translates to:
  /// **'Plus de rendez-vous aujourd\'hui.'**
  String get noMoreAppointments;

  /// No description provided for @quickAgendaBody.
  ///
  /// In fr, this message translates to:
  /// **'Les rendez-vous de la semaine.'**
  String get quickAgendaBody;

  /// No description provided for @quickVisitorsBody.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer et suivre les visiteurs.'**
  String get quickVisitorsBody;

  /// No description provided for @queueFirst.
  ///
  /// In fr, this message translates to:
  /// **'Prochain à entrer'**
  String get queueFirst;

  /// No description provided for @dismiss.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get dismiss;

  /// No description provided for @visitorRegistered.
  ///
  /// In fr, this message translates to:
  /// **'Visiteur enregistré.'**
  String get visitorRegistered;

  /// No description provided for @chooseCategory.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez une catégorie'**
  String get chooseCategory;

  /// No description provided for @dayView.
  ///
  /// In fr, this message translates to:
  /// **'Jour'**
  String get dayView;

  /// No description provided for @weekView.
  ///
  /// In fr, this message translates to:
  /// **'Semaine'**
  String get weekView;

  /// No description provided for @appointmentsCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun rendez-vous} =1{1 rendez-vous} other{{count} rendez-vous}}'**
  String appointmentsCount(int count);

  /// Duration over an hour, e.g. 1 h 05.
  ///
  /// In fr, this message translates to:
  /// **'{hours} h {minutes}'**
  String hoursMinutes(int hours, String minutes);

  /// No description provided for @minutesShort.
  ///
  /// In fr, this message translates to:
  /// **'{count} min'**
  String minutesShort(int count);

  /// No description provided for @waitingFor.
  ///
  /// In fr, this message translates to:
  /// **'Attend depuis {duration}'**
  String waitingFor(String duration);

  /// No description provided for @arrivedAt.
  ///
  /// In fr, this message translates to:
  /// **'Arrivé à {time}'**
  String arrivedAt(String time);

  /// No description provided for @appointmentAt.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous à {time}'**
  String appointmentAt(String time);

  /// No description provided for @rescheduledFrom.
  ///
  /// In fr, this message translates to:
  /// **'Reporté, prévu à l\'origine {time}'**
  String rescheduledFrom(String time);

  /// No description provided for @cancelAppointmentConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Annuler le rendez-vous avec {name} ?'**
  String cancelAppointmentConfirm(String name);

  /// No description provided for @arrivalTitle.
  ///
  /// In fr, this message translates to:
  /// **'Arrivée · {category}'**
  String arrivalTitle(String category);

  /// No description provided for @arrivalBody.
  ///
  /// In fr, this message translates to:
  /// **'{name} vient d\'arriver à la réception.'**
  String arrivalBody(String name);

  /// No description provided for @noticeRescheduled.
  ///
  /// In fr, this message translates to:
  /// **'Le {head} a déplacé le rendez-vous avec {name} du {from} au {to}.'**
  String noticeRescheduled(String head, String name, String from, String to);

  /// No description provided for @noticeCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Le {head} a annulé le rendez-vous avec {name} prévu le {from}.'**
  String noticeCancelled(String head, String name, String from);

  /// No description provided for @inDuration.
  ///
  /// In fr, this message translates to:
  /// **'dans {duration}'**
  String inDuration(String duration);

  /// No description provided for @unreadNotices.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune alerte non lue} =1{1 alerte non lue} other{{count} alertes non lues}}'**
  String unreadNotices(int count);

  /// No description provided for @queuePosition.
  ///
  /// In fr, this message translates to:
  /// **'Rang {n} dans la file'**
  String queuePosition(int n);

  /// No description provided for @bypassDndShort.
  ///
  /// In fr, this message translates to:
  /// **'Même en « Ne pas déranger »'**
  String get bypassDndShort;

  /// No description provided for @notifyRescheduleShort.
  ///
  /// In fr, this message translates to:
  /// **'Secrétariat prévenu des reports'**
  String get notifyRescheduleShort;

  /// No description provided for @summon.
  ///
  /// In fr, this message translates to:
  /// **'Convoquer'**
  String get summon;

  /// No description provided for @urgencyLabel.
  ///
  /// In fr, this message translates to:
  /// **'Urgence'**
  String get urgencyLabel;

  /// No description provided for @urgencyNormal.
  ///
  /// In fr, this message translates to:
  /// **'Normale'**
  String get urgencyNormal;

  /// No description provided for @urgencyUrgent.
  ///
  /// In fr, this message translates to:
  /// **'Urgente'**
  String get urgencyUrgent;

  /// No description provided for @urgencyImmediate.
  ///
  /// In fr, this message translates to:
  /// **'Immédiate'**
  String get urgencyImmediate;

  /// No description provided for @summonNote.
  ///
  /// In fr, this message translates to:
  /// **'Message (facultatif)'**
  String get summonNote;

  /// No description provided for @sendSummon.
  ///
  /// In fr, this message translates to:
  /// **'Convoquer'**
  String get sendSummon;

  /// No description provided for @summonSent.
  ///
  /// In fr, this message translates to:
  /// **'Convocation envoyée.'**
  String get summonSent;

  /// No description provided for @navSummons.
  ///
  /// In fr, this message translates to:
  /// **'Convocations'**
  String get navSummons;

  /// No description provided for @summonsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Convocations'**
  String get summonsTitle;

  /// No description provided for @summonsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Les personnes appelées au bureau du {head} aujourd\'hui.'**
  String summonsSubtitle(String head);

  /// No description provided for @summonAlertTitle.
  ///
  /// In fr, this message translates to:
  /// **'Convocation du {head}'**
  String summonAlertTitle(String head);

  /// No description provided for @summonAlertBody.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes attendu au bureau du {head}.'**
  String summonAlertBody(String head);

  /// No description provided for @replyComing.
  ///
  /// In fr, this message translates to:
  /// **'J\'arrive'**
  String get replyComing;

  /// No description provided for @replyDelayed.
  ///
  /// In fr, this message translates to:
  /// **'Dans 10 minutes'**
  String get replyDelayed;

  /// No description provided for @replyUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Indisponible'**
  String get replyUnavailable;

  /// No description provided for @summonStatusSent.
  ///
  /// In fr, this message translates to:
  /// **'Envoyée'**
  String get summonStatusSent;

  /// No description provided for @summonStatusComing.
  ///
  /// In fr, this message translates to:
  /// **'En route'**
  String get summonStatusComing;

  /// No description provided for @summonStatusUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Indisponible'**
  String get summonStatusUnavailable;

  /// No description provided for @summonStatusArrived.
  ///
  /// In fr, this message translates to:
  /// **'Arrivé'**
  String get summonStatusArrived;

  /// No description provided for @summonStatusCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Annulée'**
  String get summonStatusCancelled;

  /// No description provided for @markArrived.
  ///
  /// In fr, this message translates to:
  /// **'Marquer arrivé'**
  String get markArrived;

  /// No description provided for @withdrawSummon.
  ///
  /// In fr, this message translates to:
  /// **'Retirer'**
  String get withdrawSummon;

  /// No description provided for @noSummons.
  ///
  /// In fr, this message translates to:
  /// **'Aucune convocation'**
  String get noSummons;

  /// No description provided for @openSummons.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get openSummons;

  /// No description provided for @pastSummons.
  ///
  /// In fr, this message translates to:
  /// **'Terminées'**
  String get pastSummons;

  /// No description provided for @quickSummonsBody.
  ///
  /// In fr, this message translates to:
  /// **'Appeler un responsable au bureau du {head}.'**
  String quickSummonsBody(String head);

  /// No description provided for @summonFromDirectory.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez une personne dans l\'annuaire.'**
  String get summonFromDirectory;

  /// No description provided for @summonReplyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réponse à la convocation'**
  String get summonReplyTitle;

  /// No description provided for @summonTitle.
  ///
  /// In fr, this message translates to:
  /// **'Convoquer {name}'**
  String summonTitle(String name);

  /// No description provided for @summonStatusDelayed.
  ///
  /// In fr, this message translates to:
  /// **'Dans {minutes} min'**
  String summonStatusDelayed(int minutes);

  /// No description provided for @sentAt.
  ///
  /// In fr, this message translates to:
  /// **'Envoyée à {time}'**
  String sentAt(String time);

  /// No description provided for @summonFrom.
  ///
  /// In fr, this message translates to:
  /// **'De la part de {name}'**
  String summonFrom(String name);

  /// No description provided for @summonReplyBody.
  ///
  /// In fr, this message translates to:
  /// **'{name} : {status}'**
  String summonReplyBody(String name, String status);

  /// No description provided for @upNext.
  ///
  /// In fr, this message translates to:
  /// **'Programme du jour'**
  String get upNext;

  /// No description provided for @noMoreToday.
  ///
  /// In fr, this message translates to:
  /// **'Plus de rendez-vous'**
  String get noMoreToday;

  /// No description provided for @now.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get now;

  /// No description provided for @navMySpace.
  ///
  /// In fr, this message translates to:
  /// **'Mon espace'**
  String get navMySpace;

  /// No description provided for @navAudiences.
  ///
  /// In fr, this message translates to:
  /// **'Audiences'**
  String get navAudiences;

  /// No description provided for @mySpaceSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Votre profil, votre disponibilité et vos demandes.'**
  String get mySpaceSubtitle;

  /// No description provided for @myStatus.
  ///
  /// In fr, this message translates to:
  /// **'Ma disponibilité'**
  String get myStatus;

  /// No description provided for @presenceOffice.
  ///
  /// In fr, this message translates to:
  /// **'Au bureau'**
  String get presenceOffice;

  /// No description provided for @presenceMeeting.
  ///
  /// In fr, this message translates to:
  /// **'En réunion'**
  String get presenceMeeting;

  /// No description provided for @presenceAway.
  ///
  /// In fr, this message translates to:
  /// **'Absent'**
  String get presenceAway;

  /// No description provided for @presenceUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Disponibilité inconnue'**
  String get presenceUnknown;

  /// No description provided for @changePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Changer ma photo'**
  String get changePhoto;

  /// No description provided for @photoPending.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle photo en attente de validation'**
  String get photoPending;

  /// No description provided for @photoPendingShort.
  ///
  /// In fr, this message translates to:
  /// **'En validation'**
  String get photoPendingShort;

  /// No description provided for @withdraw.
  ///
  /// In fr, this message translates to:
  /// **'Retirer'**
  String get withdraw;

  /// No description provided for @photoSent.
  ///
  /// In fr, this message translates to:
  /// **'Photo envoyée au secrétariat pour validation.'**
  String get photoSent;

  /// No description provided for @myCalls.
  ///
  /// In fr, this message translates to:
  /// **'Convocations'**
  String get myCalls;

  /// No description provided for @noCallsToday.
  ///
  /// In fr, this message translates to:
  /// **'Aucune convocation'**
  String get noCallsToday;

  /// No description provided for @requestAudience.
  ///
  /// In fr, this message translates to:
  /// **'Demander une audience'**
  String get requestAudience;

  /// No description provided for @requestAudienceBody.
  ///
  /// In fr, this message translates to:
  /// **'Un entretien au bureau, avec un ou deux horaires souhaités.'**
  String get requestAudienceBody;

  /// No description provided for @myRequests.
  ///
  /// In fr, this message translates to:
  /// **'Mes demandes'**
  String get myRequests;

  /// No description provided for @noRequests.
  ///
  /// In fr, this message translates to:
  /// **'Aucune demande'**
  String get noRequests;

  /// No description provided for @audienceSubject.
  ///
  /// In fr, this message translates to:
  /// **'Objet de l\'audience'**
  String get audienceSubject;

  /// No description provided for @audienceSubjectHint.
  ///
  /// In fr, this message translates to:
  /// **'Ex. : validation du programme du festival'**
  String get audienceSubjectHint;

  /// No description provided for @audienceUrgent.
  ///
  /// In fr, this message translates to:
  /// **'Urgent'**
  String get audienceUrgent;

  /// No description provided for @audienceNormal.
  ///
  /// In fr, this message translates to:
  /// **'Normal'**
  String get audienceNormal;

  /// No description provided for @audienceDuration.
  ///
  /// In fr, this message translates to:
  /// **'Durée souhaitée'**
  String get audienceDuration;

  /// No description provided for @preferredTimes.
  ///
  /// In fr, this message translates to:
  /// **'Moments possibles'**
  String get preferredTimes;

  /// No description provided for @addTime.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un moment'**
  String get addTime;

  /// No description provided for @sendRequest.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get sendRequest;

  /// No description provided for @requestSent.
  ///
  /// In fr, this message translates to:
  /// **'Demande envoyée au {head}.'**
  String requestSent(String head);

  /// No description provided for @audiencePending.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get audiencePending;

  /// No description provided for @audienceAccepted.
  ///
  /// In fr, this message translates to:
  /// **'Acceptée'**
  String get audienceAccepted;

  /// No description provided for @audienceProposed.
  ///
  /// In fr, this message translates to:
  /// **'Autre moment'**
  String get audienceProposed;

  /// No description provided for @audienceDeclined.
  ///
  /// In fr, this message translates to:
  /// **'Refusée'**
  String get audienceDeclined;

  /// No description provided for @audienceCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Retirée'**
  String get audienceCancelled;

  /// No description provided for @acceptedFor.
  ///
  /// In fr, this message translates to:
  /// **'Reçu le {when}'**
  String acceptedFor(String when);

  /// No description provided for @proposedFor.
  ///
  /// In fr, this message translates to:
  /// **'Proposé : {when}'**
  String proposedFor(String when);

  /// No description provided for @noteFrom.
  ///
  /// In fr, this message translates to:
  /// **'Note de {name}'**
  String noteFrom(String name);

  /// No description provided for @confirmTime.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer'**
  String get confirmTime;

  /// No description provided for @askAnotherTime.
  ///
  /// In fr, this message translates to:
  /// **'Autre moment'**
  String get askAnotherTime;

  /// No description provided for @cancelRequest.
  ///
  /// In fr, this message translates to:
  /// **'Retirer la demande'**
  String get cancelRequest;

  /// No description provided for @accept.
  ///
  /// In fr, this message translates to:
  /// **'Accepter'**
  String get accept;

  /// No description provided for @proposeTime.
  ///
  /// In fr, this message translates to:
  /// **'Autre moment'**
  String get proposeTime;

  /// No description provided for @decline.
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get decline;

  /// No description provided for @optionalNote.
  ///
  /// In fr, this message translates to:
  /// **'Note (facultative)'**
  String get optionalNote;

  /// No description provided for @optionalNoteHint.
  ///
  /// In fr, this message translates to:
  /// **'Visible par la personne'**
  String get optionalNoteHint;

  /// No description provided for @chooseTime.
  ///
  /// In fr, this message translates to:
  /// **'Choisir le moment'**
  String get chooseTime;

  /// No description provided for @otherTime.
  ///
  /// In fr, this message translates to:
  /// **'Autre moment…'**
  String get otherTime;

  /// No description provided for @acceptAudienceTitle.
  ///
  /// In fr, this message translates to:
  /// **'Accepter l\'audience'**
  String get acceptAudienceTitle;

  /// No description provided for @proposeAudienceTitle.
  ///
  /// In fr, this message translates to:
  /// **'Proposer un autre moment'**
  String get proposeAudienceTitle;

  /// No description provided for @declineAudienceTitle.
  ///
  /// In fr, this message translates to:
  /// **'Refuser l\'audience'**
  String get declineAudienceTitle;

  /// No description provided for @audiencesSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Voir le Ministre, ou réunir des collègues et des organismes sous tutelle.'**
  String get audiencesSubtitle;

  /// No description provided for @toDecide.
  ///
  /// In fr, this message translates to:
  /// **'À traiter'**
  String get toDecide;

  /// No description provided for @answered.
  ///
  /// In fr, this message translates to:
  /// **'Traitées'**
  String get answered;

  /// No description provided for @noPendingAudiences.
  ///
  /// In fr, this message translates to:
  /// **'Aucune demande en attente'**
  String get noPendingAudiences;

  /// No description provided for @requestedAt.
  ///
  /// In fr, this message translates to:
  /// **'Demandé {when}'**
  String requestedAt(String when);

  /// No description provided for @newAudienceAlert.
  ///
  /// In fr, this message translates to:
  /// **'Demande d\'audience'**
  String get newAudienceAlert;

  /// No description provided for @audienceAnswerAlert.
  ///
  /// In fr, this message translates to:
  /// **'Réponse à votre demande'**
  String get audienceAnswerAlert;

  /// No description provided for @audienceAcceptedBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre audience est confirmée : {when}.'**
  String audienceAcceptedBody(String when);

  /// No description provided for @audienceProposedBody.
  ///
  /// In fr, this message translates to:
  /// **'Le {head} propose : {when}.'**
  String audienceProposedBody(String head, String when);

  /// No description provided for @audienceDeclinedBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre demande n\'a pas été retenue.'**
  String get audienceDeclinedBody;

  /// No description provided for @photosToApprove.
  ///
  /// In fr, this message translates to:
  /// **'Photos à valider'**
  String get photosToApprove;

  /// No description provided for @approve.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get reject;

  /// No description provided for @statPendingAudiences.
  ///
  /// In fr, this message translates to:
  /// **'Audiences'**
  String get statPendingAudiences;

  /// No description provided for @requesterAsks.
  ///
  /// In fr, this message translates to:
  /// **'Demande un autre moment'**
  String get requesterAsks;

  /// No description provided for @currentlyAway.
  ///
  /// In fr, this message translates to:
  /// **'{name} est absent(e) actuellement.'**
  String currentlyAway(String name);

  /// No description provided for @currentlyInMeeting.
  ///
  /// In fr, this message translates to:
  /// **'{name} est en réunion actuellement.'**
  String currentlyInMeeting(String name);

  /// No description provided for @audiencesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Audiences et réunions'**
  String get audiencesTitle;

  /// No description provided for @navInstructions.
  ///
  /// In fr, this message translates to:
  /// **'Instructions'**
  String get navInstructions;

  /// No description provided for @instructionsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Ce que le {head} a demandé, et où en est chacun.'**
  String instructionsSubtitle(String head);

  /// No description provided for @newInstruction.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle instruction'**
  String get newInstruction;

  /// No description provided for @instructionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Instruction'**
  String get instructionTitle;

  /// No description provided for @instructionTitleHint.
  ///
  /// In fr, this message translates to:
  /// **'Ex. : préparer la note sur le budget 2027'**
  String get instructionTitleHint;

  /// No description provided for @instructionDetails.
  ///
  /// In fr, this message translates to:
  /// **'Précisions (facultatif)'**
  String get instructionDetails;

  /// No description provided for @recipients.
  ///
  /// In fr, this message translates to:
  /// **'Destinataires'**
  String get recipients;

  /// No description provided for @dueDate.
  ///
  /// In fr, this message translates to:
  /// **'Échéance'**
  String get dueDate;

  /// No description provided for @noDueDate.
  ///
  /// In fr, this message translates to:
  /// **'Sans échéance'**
  String get noDueDate;

  /// No description provided for @setDueDate.
  ///
  /// In fr, this message translates to:
  /// **'Fixer l\'échéance'**
  String get setDueDate;

  /// No description provided for @priorityNormal.
  ///
  /// In fr, this message translates to:
  /// **'Normale'**
  String get priorityNormal;

  /// No description provided for @priorityHigh.
  ///
  /// In fr, this message translates to:
  /// **'Importante'**
  String get priorityHigh;

  /// No description provided for @priorityUrgent.
  ///
  /// In fr, this message translates to:
  /// **'Urgente'**
  String get priorityUrgent;

  /// No description provided for @send.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get send;

  /// No description provided for @instructionSent.
  ///
  /// In fr, this message translates to:
  /// **'Instruction envoyée.'**
  String get instructionSent;

  /// No description provided for @insSent.
  ///
  /// In fr, this message translates to:
  /// **'Envoyée'**
  String get insSent;

  /// No description provided for @insAcknowledged.
  ///
  /// In fr, this message translates to:
  /// **'Reçue'**
  String get insAcknowledged;

  /// No description provided for @insInProgress.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get insInProgress;

  /// No description provided for @insBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Bloquée'**
  String get insBlocked;

  /// No description provided for @insDone.
  ///
  /// In fr, this message translates to:
  /// **'Terminée'**
  String get insDone;

  /// No description provided for @insValidated.
  ///
  /// In fr, this message translates to:
  /// **'Validée'**
  String get insValidated;

  /// No description provided for @insCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Retirée'**
  String get insCancelled;

  /// No description provided for @late.
  ///
  /// In fr, this message translates to:
  /// **'En retard'**
  String get late;

  /// No description provided for @dueOn.
  ///
  /// In fr, this message translates to:
  /// **'Pour le {when}'**
  String dueOn(String when);

  /// No description provided for @toValidate.
  ///
  /// In fr, this message translates to:
  /// **'À valider'**
  String get toValidate;

  /// No description provided for @lateSection.
  ///
  /// In fr, this message translates to:
  /// **'En retard'**
  String get lateSection;

  /// No description provided for @openSection.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get openSection;

  /// No description provided for @closedSection.
  ///
  /// In fr, this message translates to:
  /// **'Validées'**
  String get closedSection;

  /// No description provided for @validate.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get validate;

  /// No description provided for @sendBack.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer'**
  String get sendBack;

  /// No description provided for @sendBackTitle.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer l\'instruction'**
  String get sendBackTitle;

  /// No description provided for @reason.
  ///
  /// In fr, this message translates to:
  /// **'Motif'**
  String get reason;

  /// No description provided for @myInstructions.
  ///
  /// In fr, this message translates to:
  /// **'Mes instructions'**
  String get myInstructions;

  /// No description provided for @noInstructions.
  ///
  /// In fr, this message translates to:
  /// **'Aucune instruction pour le moment.'**
  String get noInstructions;

  /// No description provided for @acknowledge.
  ///
  /// In fr, this message translates to:
  /// **'Bien reçu'**
  String get acknowledge;

  /// No description provided for @markInProgress.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get markInProgress;

  /// No description provided for @markBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Bloqué'**
  String get markBlocked;

  /// No description provided for @progressNoteTitle.
  ///
  /// In fr, this message translates to:
  /// **'Où en êtes-vous ?'**
  String get progressNoteTitle;

  /// No description provided for @progressNoteHint.
  ///
  /// In fr, this message translates to:
  /// **'Un mot pour le {head} (facultatif)'**
  String progressNoteHint(String head);

  /// No description provided for @blockedReason.
  ///
  /// In fr, this message translates to:
  /// **'Qu\'est-ce qui bloque ?'**
  String get blockedReason;

  /// No description provided for @newInstructionAlert.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle instruction du {head}'**
  String newInstructionAlert(String head);

  /// No description provided for @instructionUpdateAlert.
  ///
  /// In fr, this message translates to:
  /// **'Suivi des instructions'**
  String get instructionUpdateAlert;

  /// No description provided for @instructionUpdateBody.
  ///
  /// In fr, this message translates to:
  /// **'{name} : {status}'**
  String instructionUpdateBody(String name, String status);

  /// No description provided for @dueSoonAlert.
  ///
  /// In fr, this message translates to:
  /// **'Échéance proche'**
  String get dueSoonAlert;

  /// No description provided for @sentBackLabel.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyée : {note}'**
  String sentBackLabel(String note);

  /// No description provided for @statOpenInstructions.
  ///
  /// In fr, this message translates to:
  /// **'Instructions en cours'**
  String get statOpenInstructions;

  /// No description provided for @withdrawInstruction.
  ///
  /// In fr, this message translates to:
  /// **'Retirer l\'instruction'**
  String get withdrawInstruction;

  /// No description provided for @noOpenInstructions.
  ///
  /// In fr, this message translates to:
  /// **'Rien en attente'**
  String get noOpenInstructions;

  /// No description provided for @chooseRecipients.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez au moins une personne.'**
  String get chooseRecipients;

  /// No description provided for @reportDone.
  ///
  /// In fr, this message translates to:
  /// **'Instructions terminées'**
  String get reportDone;

  /// No description provided for @quickAudiencesBody.
  ///
  /// In fr, this message translates to:
  /// **'Traiter les demandes d’audience des collaborateurs.'**
  String get quickAudiencesBody;

  /// No description provided for @quickInstructionsBody.
  ///
  /// In fr, this message translates to:
  /// **'Suivre ce que le {head} a demandé.'**
  String quickInstructionsBody(String head);

  /// No description provided for @appointmentCancelledTitle.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous annulé'**
  String get appointmentCancelledTitle;

  /// No description provided for @undo.
  ///
  /// In fr, this message translates to:
  /// **'Rétablir'**
  String get undo;

  /// No description provided for @hideCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Masquer les annulés'**
  String get hideCancelled;

  /// No description provided for @showCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Voir les annulés ({count})'**
  String showCancelled(int count);

  /// No description provided for @errVisitorName.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le nom du visiteur.'**
  String get errVisitorName;

  /// No description provided for @errFullName.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le prénom et le nom.'**
  String get errFullName;

  /// No description provided for @errTitleFr.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez la fonction en français.'**
  String get errTitleFr;

  /// No description provided for @errTitleAr.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez la fonction en arabe.'**
  String get errTitleAr;

  /// No description provided for @errCategory.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez une catégorie.'**
  String get errCategory;

  /// No description provided for @errNameFr.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le nom en français.'**
  String get errNameFr;

  /// No description provided for @errNameAr.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le nom en arabe.'**
  String get errNameAr;

  /// No description provided for @errDevicePerson.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez la personne qui utilisera cette tablette.'**
  String get errDevicePerson;

  /// No description provided for @errDisplayName.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le nom affiché sur ce compte.'**
  String get errDisplayName;

  /// No description provided for @errEmailEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez l\'adresse e-mail.'**
  String get errEmailEmpty;

  /// No description provided for @errPasswordEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le mot de passe.'**
  String get errPasswordEmpty;

  /// No description provided for @errCodeEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le code affiché dans le tableau de bord.'**
  String get errCodeEmpty;

  /// No description provided for @pinLocked.
  ///
  /// In fr, this message translates to:
  /// **'Trop d\'essais. Réessayez dans une minute.'**
  String get pinLocked;

  /// No description provided for @accountFailed.
  ///
  /// In fr, this message translates to:
  /// **'Le compte n\'a pas pu être créé. Réessayez.'**
  String get accountFailed;

  /// No description provided for @notifToHandle.
  ///
  /// In fr, this message translates to:
  /// **'À traiter'**
  String get notifToHandle;

  /// No description provided for @notifNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau'**
  String get notifNew;

  /// No description provided for @markAllRead.
  ///
  /// In fr, this message translates to:
  /// **'Tout lu'**
  String get markAllRead;

  /// No description provided for @notifPhoto.
  ///
  /// In fr, this message translates to:
  /// **'{name} propose une nouvelle photo'**
  String notifPhoto(String name);

  /// No description provided for @notifAudience.
  ///
  /// In fr, this message translates to:
  /// **'{name} demande une audience'**
  String notifAudience(String name);

  /// No description provided for @notifInstructionDone.
  ///
  /// In fr, this message translates to:
  /// **'{name} a terminé une instruction'**
  String notifInstructionDone(String name);

  /// No description provided for @notifAllClear.
  ///
  /// In fr, this message translates to:
  /// **'Tout est à jour'**
  String get notifAllClear;

  /// No description provided for @remove.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get remove;

  /// No description provided for @removeAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout supprimer'**
  String get removeAll;

  /// No description provided for @removedToast.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Supprimé} other{{count} supprimés}}'**
  String removedToast(int count);

  /// No description provided for @notifOpen.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir'**
  String get notifOpen;

  /// No description provided for @notifCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Rien de nouveau} =1{1 élément} other{{count} éléments}}'**
  String notifCount(int count);

  /// No description provided for @justNow.
  ///
  /// In fr, this message translates to:
  /// **'À l\'instant'**
  String get justNow;

  /// No description provided for @minutesAgo.
  ///
  /// In fr, this message translates to:
  /// **'Il y a {count} min'**
  String minutesAgo(int count);

  /// No description provided for @pageRange.
  ///
  /// In fr, this message translates to:
  /// **'{from}–{to} sur {total}'**
  String pageRange(int from, int to, int total);

  /// No description provided for @showMore.
  ///
  /// In fr, this message translates to:
  /// **'Afficher {count} de plus'**
  String showMore(int count);

  /// No description provided for @navMeetings.
  ///
  /// In fr, this message translates to:
  /// **'Réunions'**
  String get navMeetings;

  /// No description provided for @meetingsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Convoquer, suivre les réponses, noter les décisions.'**
  String get meetingsSubtitle;

  /// No description provided for @newMeeting.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle réunion'**
  String get newMeeting;

  /// No description provided for @editMeeting.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la réunion'**
  String get editMeeting;

  /// No description provided for @upcomingMeetings.
  ///
  /// In fr, this message translates to:
  /// **'À venir'**
  String get upcomingMeetings;

  /// No description provided for @pastMeetings.
  ///
  /// In fr, this message translates to:
  /// **'Passées'**
  String get pastMeetings;

  /// No description provided for @liveNow.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get liveNow;

  /// No description provided for @noMeetings.
  ///
  /// In fr, this message translates to:
  /// **'Aucune réunion prévue'**
  String get noMeetings;

  /// No description provided for @meetingTitleLabel.
  ///
  /// In fr, this message translates to:
  /// **'Objet de la réunion'**
  String get meetingTitleLabel;

  /// No description provided for @meetingTitleHint.
  ///
  /// In fr, this message translates to:
  /// **'Ex. Préparation du Festival des villes anciennes'**
  String get meetingTitleHint;

  /// No description provided for @meetingAgendaLabel.
  ///
  /// In fr, this message translates to:
  /// **'Ordre du jour (un point par ligne)'**
  String get meetingAgendaLabel;

  /// No description provided for @meetingWhen.
  ///
  /// In fr, this message translates to:
  /// **'Date et heure'**
  String get meetingWhen;

  /// No description provided for @participants.
  ///
  /// In fr, this message translates to:
  /// **'Participants'**
  String get participants;

  /// No description provided for @convene.
  ///
  /// In fr, this message translates to:
  /// **'Convoquer'**
  String get convene;

  /// No description provided for @meetingSaved.
  ///
  /// In fr, this message translates to:
  /// **'Réunion enregistrée : les invitations sont parties.'**
  String get meetingSaved;

  /// No description provided for @errMeetingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez l\'objet de la réunion.'**
  String get errMeetingTitle;

  /// No description provided for @errMeetingInvitees.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez au moins un participant.'**
  String get errMeetingInvitees;

  /// No description provided for @responsePending.
  ///
  /// In fr, this message translates to:
  /// **'Sans réponse'**
  String get responsePending;

  /// No description provided for @responsePresent.
  ///
  /// In fr, this message translates to:
  /// **'Présent'**
  String get responsePresent;

  /// No description provided for @responseAbsent.
  ///
  /// In fr, this message translates to:
  /// **'Absent'**
  String get responseAbsent;

  /// No description provided for @responseRepresented.
  ///
  /// In fr, this message translates to:
  /// **'Représenté'**
  String get responseRepresented;

  /// No description provided for @representedBy.
  ///
  /// In fr, this message translates to:
  /// **'Représenté par {name}'**
  String representedBy(String name);

  /// No description provided for @delegateTitle.
  ///
  /// In fr, this message translates to:
  /// **'Fonction'**
  String get delegateTitle;

  /// No description provided for @delegateHint.
  ///
  /// In fr, this message translates to:
  /// **'Nom et fonction'**
  String get delegateHint;

  /// No description provided for @yourAnswer.
  ///
  /// In fr, this message translates to:
  /// **'Votre réponse'**
  String get yourAnswer;

  /// No description provided for @agendaSection.
  ///
  /// In fr, this message translates to:
  /// **'Ordre du jour'**
  String get agendaSection;

  /// No description provided for @decisions.
  ///
  /// In fr, this message translates to:
  /// **'Décisions'**
  String get decisions;

  /// No description provided for @addDecision.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une décision'**
  String get addDecision;

  /// No description provided for @decisionText.
  ///
  /// In fr, this message translates to:
  /// **'Décision'**
  String get decisionText;

  /// No description provided for @decisionOwner.
  ///
  /// In fr, this message translates to:
  /// **'Responsable (facultatif)'**
  String get decisionOwner;

  /// No description provided for @sendAsInstruction.
  ///
  /// In fr, this message translates to:
  /// **'L\'envoyer aussi comme instruction'**
  String get sendAsInstruction;

  /// No description provided for @sentAsInstruction.
  ///
  /// In fr, this message translates to:
  /// **'Envoyée comme instruction'**
  String get sentAsInstruction;

  /// No description provided for @closeMinutes.
  ///
  /// In fr, this message translates to:
  /// **'Clore la réunion'**
  String get closeMinutes;

  /// No description provided for @meetingClosed.
  ///
  /// In fr, this message translates to:
  /// **'Réunion close'**
  String get meetingClosed;

  /// No description provided for @minutesButton.
  ///
  /// In fr, this message translates to:
  /// **'Compte rendu'**
  String get minutesButton;

  /// No description provided for @minutesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Compte rendu de réunion'**
  String get minutesTitle;

  /// No description provided for @minutesDraft.
  ///
  /// In fr, this message translates to:
  /// **'Provisoire'**
  String get minutesDraft;

  /// No description provided for @minutesChair.
  ///
  /// In fr, this message translates to:
  /// **'Le président de séance'**
  String get minutesChair;

  /// No description provided for @minutesSecretary.
  ///
  /// In fr, this message translates to:
  /// **'Le secrétaire de séance'**
  String get minutesSecretary;

  /// No description provided for @minutesFile.
  ///
  /// In fr, this message translates to:
  /// **'compte-rendu'**
  String get minutesFile;

  /// No description provided for @minutesShare.
  ///
  /// In fr, this message translates to:
  /// **'Partager'**
  String get minutesShare;

  /// No description provided for @cancelMeeting.
  ///
  /// In fr, this message translates to:
  /// **'Annuler la réunion'**
  String get cancelMeeting;

  /// No description provided for @meetingCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Annulée'**
  String get meetingCancelled;

  /// No description provided for @noDecisions.
  ///
  /// In fr, this message translates to:
  /// **'Aucune décision'**
  String get noDecisions;

  /// No description provided for @meetingInvitation.
  ///
  /// In fr, this message translates to:
  /// **'Invitation à une réunion'**
  String get meetingInvitation;

  /// No description provided for @meetingSoon.
  ///
  /// In fr, this message translates to:
  /// **'Réunion dans {minutes} min'**
  String meetingSoon(int minutes);

  /// No description provided for @meetingAnswer.
  ///
  /// In fr, this message translates to:
  /// **'{name} : {answer}'**
  String meetingAnswer(String name, String answer);

  /// No description provided for @myMeetings.
  ///
  /// In fr, this message translates to:
  /// **'Mes réunions'**
  String get myMeetings;

  /// No description provided for @errDecisionText.
  ///
  /// In fr, this message translates to:
  /// **'Écrivez la décision.'**
  String get errDecisionText;

  /// No description provided for @cancelMeetingConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Annuler « {title} » ? Les participants le verront.'**
  String cancelMeetingConfirm(String title);

  /// No description provided for @meetingAnswers.
  ///
  /// In fr, this message translates to:
  /// **'Réponses'**
  String get meetingAnswers;

  /// No description provided for @meetingChair.
  ///
  /// In fr, this message translates to:
  /// **'Convoquée par'**
  String get meetingChair;

  /// No description provided for @chairedBy.
  ///
  /// In fr, this message translates to:
  /// **'Convoquée par {name}'**
  String chairedBy(String name);

  /// No description provided for @meetingStartsIn.
  ///
  /// In fr, this message translates to:
  /// **'Commence {when}'**
  String meetingStartsIn(String when);

  /// No description provided for @meetingAnswerAlert.
  ///
  /// In fr, this message translates to:
  /// **'Réponse à une convocation'**
  String get meetingAnswerAlert;

  /// No description provided for @meetingCancelledAlert.
  ///
  /// In fr, this message translates to:
  /// **'Réunion annulée'**
  String get meetingCancelledAlert;

  /// No description provided for @meetingMovedAlert.
  ///
  /// In fr, this message translates to:
  /// **'Réunion déplacée'**
  String get meetingMovedAlert;

  /// No description provided for @navAudit.
  ///
  /// In fr, this message translates to:
  /// **'Journal'**
  String get navAudit;

  /// No description provided for @auditSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Qui a fait quoi, et quand. Rien ne peut y être modifié.'**
  String get auditSubtitle;

  /// No description provided for @navDevices.
  ///
  /// In fr, this message translates to:
  /// **'Appareils'**
  String get navDevices;

  /// No description provided for @devicesSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Les tablettes du cabinet, en direct.'**
  String get devicesSubtitle;

  /// No description provided for @navSettings.
  ///
  /// In fr, this message translates to:
  /// **'Réglages'**
  String get navSettings;

  /// No description provided for @settingsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui vaut pour toute l\'installation.'**
  String get settingsSubtitle;

  /// No description provided for @auditAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout'**
  String get auditAll;

  /// No description provided for @auditToday.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get auditToday;

  /// No description provided for @auditYesterday.
  ///
  /// In fr, this message translates to:
  /// **'Hier'**
  String get auditYesterday;

  /// No description provided for @auditTodayCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune action aujourd\'hui} =1{1 action aujourd\'hui} other{{count} actions aujourd\'hui}}'**
  String auditTodayCount(int count);

  /// No description provided for @auditPeopleCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{par 1 personne} other{par {count} personnes}}'**
  String auditPeopleCount(int count);

  /// No description provided for @auditSearch.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get auditSearch;

  /// No description provided for @auditEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune action'**
  String get auditEmpty;

  /// No description provided for @areaAgenda.
  ///
  /// In fr, this message translates to:
  /// **'Agenda'**
  String get areaAgenda;

  /// No description provided for @areaReception.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get areaReception;

  /// No description provided for @areaSummons.
  ///
  /// In fr, this message translates to:
  /// **'Convocations'**
  String get areaSummons;

  /// No description provided for @areaAudiences.
  ///
  /// In fr, this message translates to:
  /// **'Audiences'**
  String get areaAudiences;

  /// No description provided for @areaInstructions.
  ///
  /// In fr, this message translates to:
  /// **'Instructions'**
  String get areaInstructions;

  /// No description provided for @areaMeetings.
  ///
  /// In fr, this message translates to:
  /// **'Réunions'**
  String get areaMeetings;

  /// No description provided for @areaDirectory.
  ///
  /// In fr, this message translates to:
  /// **'Annuaire'**
  String get areaDirectory;

  /// No description provided for @areaAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Comptes'**
  String get areaAccounts;

  /// No description provided for @areaSettings.
  ///
  /// In fr, this message translates to:
  /// **'Réglages'**
  String get areaSettings;

  /// No description provided for @auditAppointmentSaved.
  ///
  /// In fr, this message translates to:
  /// **'a enregistré un rendez-vous'**
  String get auditAppointmentSaved;

  /// No description provided for @auditAppointmentMoved.
  ///
  /// In fr, this message translates to:
  /// **'a déplacé un rendez-vous'**
  String get auditAppointmentMoved;

  /// No description provided for @auditAppointmentCancelled.
  ///
  /// In fr, this message translates to:
  /// **'a annulé un rendez-vous'**
  String get auditAppointmentCancelled;

  /// No description provided for @auditVisitorRegistered.
  ///
  /// In fr, this message translates to:
  /// **'a enregistré un visiteur'**
  String get auditVisitorRegistered;

  /// No description provided for @auditVisitorAdmitted.
  ///
  /// In fr, this message translates to:
  /// **'a fait entrer un visiteur'**
  String get auditVisitorAdmitted;

  /// No description provided for @auditQueueReordered.
  ///
  /// In fr, this message translates to:
  /// **'a réordonné la salle d\'attente'**
  String get auditQueueReordered;

  /// No description provided for @auditSummonSent.
  ///
  /// In fr, this message translates to:
  /// **'a convoqué'**
  String get auditSummonSent;

  /// No description provided for @auditSummonWithdrawn.
  ///
  /// In fr, this message translates to:
  /// **'a retiré une convocation'**
  String get auditSummonWithdrawn;

  /// No description provided for @auditAudienceRequested.
  ///
  /// In fr, this message translates to:
  /// **'a demandé une audience'**
  String get auditAudienceRequested;

  /// No description provided for @auditAudienceAccepted.
  ///
  /// In fr, this message translates to:
  /// **'a accordé une audience'**
  String get auditAudienceAccepted;

  /// No description provided for @auditAudienceProposed.
  ///
  /// In fr, this message translates to:
  /// **'a proposé un autre moment'**
  String get auditAudienceProposed;

  /// No description provided for @auditAudienceDeclined.
  ///
  /// In fr, this message translates to:
  /// **'a refusé une audience'**
  String get auditAudienceDeclined;

  /// No description provided for @auditInstructionSent.
  ///
  /// In fr, this message translates to:
  /// **'a donné une instruction'**
  String get auditInstructionSent;

  /// No description provided for @auditInstructionValidated.
  ///
  /// In fr, this message translates to:
  /// **'a validé une instruction'**
  String get auditInstructionValidated;

  /// No description provided for @auditInstructionSentBack.
  ///
  /// In fr, this message translates to:
  /// **'a renvoyé une instruction'**
  String get auditInstructionSentBack;

  /// No description provided for @auditInstructionWithdrawn.
  ///
  /// In fr, this message translates to:
  /// **'a retiré une instruction'**
  String get auditInstructionWithdrawn;

  /// No description provided for @auditMeetingConvened.
  ///
  /// In fr, this message translates to:
  /// **'a convoqué une réunion'**
  String get auditMeetingConvened;

  /// No description provided for @auditMeetingEdited.
  ///
  /// In fr, this message translates to:
  /// **'a modifié une réunion'**
  String get auditMeetingEdited;

  /// No description provided for @auditMeetingCancelled.
  ///
  /// In fr, this message translates to:
  /// **'a annulé une réunion'**
  String get auditMeetingCancelled;

  /// No description provided for @auditMeetingClosed.
  ///
  /// In fr, this message translates to:
  /// **'a clos une réunion'**
  String get auditMeetingClosed;

  /// No description provided for @auditDecisionRecorded.
  ///
  /// In fr, this message translates to:
  /// **'a noté une décision'**
  String get auditDecisionRecorded;

  /// No description provided for @auditPersonSaved.
  ///
  /// In fr, this message translates to:
  /// **'a mis à jour une fiche'**
  String get auditPersonSaved;

  /// No description provided for @auditPersonArchived.
  ///
  /// In fr, this message translates to:
  /// **'a masqué une fiche'**
  String get auditPersonArchived;

  /// No description provided for @auditPhotoApproved.
  ///
  /// In fr, this message translates to:
  /// **'a approuvé une photo'**
  String get auditPhotoApproved;

  /// No description provided for @auditPhotoRejected.
  ///
  /// In fr, this message translates to:
  /// **'a refusé une photo'**
  String get auditPhotoRejected;

  /// No description provided for @auditAccountCreated.
  ///
  /// In fr, this message translates to:
  /// **'a créé un compte'**
  String get auditAccountCreated;

  /// No description provided for @auditRoleChanged.
  ///
  /// In fr, this message translates to:
  /// **'a changé un rôle'**
  String get auditRoleChanged;

  /// No description provided for @auditAccountRevoked.
  ///
  /// In fr, this message translates to:
  /// **'a retiré un accès'**
  String get auditAccountRevoked;

  /// No description provided for @auditCategorySaved.
  ///
  /// In fr, this message translates to:
  /// **'a modifié une catégorie de visiteurs'**
  String get auditCategorySaved;

  /// No description provided for @auditSettingsChanged.
  ///
  /// In fr, this message translates to:
  /// **'a modifié les réglages'**
  String get auditSettingsChanged;

  /// No description provided for @devicesOnline.
  ///
  /// In fr, this message translates to:
  /// **'{online} en ligne sur {total}'**
  String devicesOnline(int online, int total);

  /// No description provided for @deviceOnline.
  ///
  /// In fr, this message translates to:
  /// **'En ligne'**
  String get deviceOnline;

  /// No description provided for @deviceOffline.
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne depuis {since}'**
  String deviceOffline(String since);

  /// No description provided for @devicesEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune tablette connectée'**
  String get devicesEmpty;

  /// No description provided for @devicesHint.
  ///
  /// In fr, this message translates to:
  /// **'Une tablette apparaît ici dès sa première connexion. Elle se signale chaque minute tant que l\'application est ouverte.'**
  String get devicesHint;

  /// No description provided for @addTablet.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une tablette'**
  String get addTablet;

  /// No description provided for @deviceVersion.
  ///
  /// In fr, this message translates to:
  /// **'Version {id}'**
  String deviceVersion(String id);

  /// No description provided for @settingsMinistry.
  ///
  /// In fr, this message translates to:
  /// **'Ministère'**
  String get settingsMinistry;

  /// No description provided for @settingsMinistryHint.
  ///
  /// In fr, this message translates to:
  /// **'Affiché dans le menu et sur l\'accueil.'**
  String get settingsMinistryHint;

  /// No description provided for @ministryFrLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom en français'**
  String get ministryFrLabel;

  /// No description provided for @ministryArLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom en arabe'**
  String get ministryArLabel;

  /// No description provided for @settingsMeetings.
  ///
  /// In fr, this message translates to:
  /// **'Réunions'**
  String get settingsMeetings;

  /// No description provided for @roomsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Lieux proposés'**
  String get roomsLabel;

  /// No description provided for @roomsHint.
  ///
  /// In fr, this message translates to:
  /// **'Un appui suffit pour les choisir en convoquant.'**
  String get roomsHint;

  /// No description provided for @addRoom.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un lieu'**
  String get addRoom;

  /// No description provided for @roomName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du lieu'**
  String get roomName;

  /// No description provided for @reminderLabel.
  ///
  /// In fr, this message translates to:
  /// **'Rappel avant la réunion'**
  String get reminderLabel;

  /// No description provided for @settingsVoice.
  ///
  /// In fr, this message translates to:
  /// **'Annonces vocales'**
  String get settingsVoice;

  /// No description provided for @voiceLabel.
  ///
  /// In fr, this message translates to:
  /// **'Annoncer à voix haute'**
  String get voiceLabel;

  /// No description provided for @voiceHint.
  ///
  /// In fr, this message translates to:
  /// **'Visiteurs prioritaires et convocations sont annoncés par la tablette, en plus du carillon.'**
  String get voiceHint;

  /// No description provided for @settingsSaved.
  ///
  /// In fr, this message translates to:
  /// **'Réglages enregistrés'**
  String get settingsSaved;

  /// No description provided for @errEndAfterStart.
  ///
  /// In fr, this message translates to:
  /// **'La fin doit venir après le début.'**
  String get errEndAfterStart;

  /// No description provided for @errMinistryName.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le nom du ministère.'**
  String get errMinistryName;

  /// No description provided for @auditMeetingRequested.
  ///
  /// In fr, this message translates to:
  /// **'a demandé une réunion'**
  String get auditMeetingRequested;

  /// No description provided for @auditOrganSaved.
  ///
  /// In fr, this message translates to:
  /// **'a mis à jour un organisme'**
  String get auditOrganSaved;

  /// No description provided for @organsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Organismes sous tutelle'**
  String get organsTitle;

  /// No description provided for @navOrgans.
  ///
  /// In fr, this message translates to:
  /// **'Organismes'**
  String get navOrgans;

  /// No description provided for @organsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Les organismes rattachés au ministère, leurs responsables et contacts.'**
  String get organsSubtitle;

  /// No description provided for @addOrgan.
  ///
  /// In fr, this message translates to:
  /// **'Nouvel organisme'**
  String get addOrgan;

  /// No description provided for @editOrgan.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l\'organisme'**
  String get editOrgan;

  /// No description provided for @organNameFr.
  ///
  /// In fr, this message translates to:
  /// **'Nom en français'**
  String get organNameFr;

  /// No description provided for @organNameAr.
  ///
  /// In fr, this message translates to:
  /// **'Nom en arabe'**
  String get organNameAr;

  /// No description provided for @organShort.
  ///
  /// In fr, this message translates to:
  /// **'Sigle'**
  String get organShort;

  /// No description provided for @organHead.
  ///
  /// In fr, this message translates to:
  /// **'Responsable'**
  String get organHead;

  /// No description provided for @organHeadTitle.
  ///
  /// In fr, this message translates to:
  /// **'Fonction du responsable'**
  String get organHeadTitle;

  /// No description provided for @organPhone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get organPhone;

  /// No description provided for @organContacts.
  ///
  /// In fr, this message translates to:
  /// **'Autres contacts'**
  String get organContacts;

  /// No description provided for @addContact.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un contact'**
  String get addContact;

  /// No description provided for @contactName.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get contactName;

  /// No description provided for @contactTitle.
  ///
  /// In fr, this message translates to:
  /// **'Fonction'**
  String get contactTitle;

  /// No description provided for @errOrganName.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le nom de l\'organisme.'**
  String get errOrganName;

  /// No description provided for @organSaved.
  ///
  /// In fr, this message translates to:
  /// **'Organisme enregistré'**
  String get organSaved;

  /// No description provided for @noOrgans.
  ///
  /// In fr, this message translates to:
  /// **'Aucun organisme'**
  String get noOrgans;

  /// No description provided for @outsideGuests.
  ///
  /// In fr, this message translates to:
  /// **'Invités extérieurs'**
  String get outsideGuests;

  /// No description provided for @outsideHint.
  ///
  /// In fr, this message translates to:
  /// **'Hors ministère, sans l\'application : le secrétariat les prévient.'**
  String get outsideHint;

  /// No description provided for @bodiesLabel.
  ///
  /// In fr, this message translates to:
  /// **'Organismes concernés'**
  String get bodiesLabel;

  /// No description provided for @addGuest.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un invité'**
  String get addGuest;

  /// No description provided for @requestMeeting.
  ///
  /// In fr, this message translates to:
  /// **'Demander une réunion'**
  String get requestMeeting;

  /// No description provided for @requestMeetingHint.
  ///
  /// In fr, this message translates to:
  /// **'Avec des collègues ou des organismes, à une date proposée.'**
  String get requestMeetingHint;

  /// No description provided for @meetingRequestBadge.
  ///
  /// In fr, this message translates to:
  /// **'Demande de réunion'**
  String get meetingRequestBadge;

  /// No description provided for @newMeetingRequestAlert.
  ///
  /// In fr, this message translates to:
  /// **'Demande de réunion'**
  String get newMeetingRequestAlert;

  /// No description provided for @urgentMeetingRequest.
  ///
  /// In fr, this message translates to:
  /// **'Demande de réunion urgente'**
  String get urgentMeetingRequest;

  /// No description provided for @meetingRequestAcceptedBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre réunion est convoquée : {when}.'**
  String meetingRequestAcceptedBody(String when);

  /// No description provided for @acceptMeetingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Convoquer cette réunion'**
  String get acceptMeetingTitle;

  /// No description provided for @convokeAction.
  ///
  /// In fr, this message translates to:
  /// **'Convoquer'**
  String get convokeAction;

  /// No description provided for @attendeesWanted.
  ///
  /// In fr, this message translates to:
  /// **'Collègues à inviter'**
  String get attendeesWanted;

  /// No description provided for @meetingRequestSubjectHint.
  ///
  /// In fr, this message translates to:
  /// **'Ex. Couverture médiatique de la Semaine du livre'**
  String get meetingRequestSubjectHint;

  /// No description provided for @errMeetingSubject.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez l\'objet de la réunion.'**
  String get errMeetingSubject;

  /// No description provided for @organPeople.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun contact} =1{1 contact} other{{count} contacts}}'**
  String organPeople(int count);

  /// No description provided for @callOrgan.
  ///
  /// In fr, this message translates to:
  /// **'Appeler'**
  String get callOrgan;

  /// No description provided for @notifMeetingRequest.
  ///
  /// In fr, this message translates to:
  /// **'{name} demande une réunion'**
  String notifMeetingRequest(String name);

  /// No description provided for @navBrief.
  ///
  /// In fr, this message translates to:
  /// **'Point du jour'**
  String get navBrief;

  /// No description provided for @briefSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui compte aujourd\'hui, en un coup d\'œil.'**
  String get briefSubtitle;

  /// No description provided for @briefOpen.
  ///
  /// In fr, this message translates to:
  /// **'Point du jour'**
  String get briefOpen;

  /// No description provided for @briefListen.
  ///
  /// In fr, this message translates to:
  /// **'Écouter le point'**
  String get briefListen;

  /// No description provided for @briefStop.
  ///
  /// In fr, this message translates to:
  /// **'Arrêter'**
  String get briefStop;

  /// No description provided for @briefVip.
  ///
  /// In fr, this message translates to:
  /// **'dont {count} VIP'**
  String briefVip(int count);

  /// No description provided for @briefMeetings.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune réunion} =1{1 réunion} other{{count} réunions}}'**
  String briefMeetings(int count);

  /// No description provided for @briefDecideCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Rien n\'attend votre décision} =1{1 sujet attend votre décision} other{{count} sujets attendent votre décision}}'**
  String briefDecideCount(int count);

  /// No description provided for @briefLateCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune instruction en retard} =1{1 instruction en retard} other{{count} instructions en retard}}'**
  String briefLateCount(int count);

  /// No description provided for @briefFactAppointments.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous'**
  String get briefFactAppointments;

  /// No description provided for @briefFactVip.
  ///
  /// In fr, this message translates to:
  /// **'VIP'**
  String get briefFactVip;

  /// No description provided for @briefFactMeetings.
  ///
  /// In fr, this message translates to:
  /// **'Réunions'**
  String get briefFactMeetings;

  /// No description provided for @briefFactDecide.
  ///
  /// In fr, this message translates to:
  /// **'À décider'**
  String get briefFactDecide;

  /// No description provided for @briefFactLate.
  ///
  /// In fr, this message translates to:
  /// **'En retard'**
  String get briefFactLate;

  /// No description provided for @briefProgramme.
  ///
  /// In fr, this message translates to:
  /// **'Programme du jour'**
  String get briefProgramme;

  /// No description provided for @briefToDecide.
  ///
  /// In fr, this message translates to:
  /// **'À décider'**
  String get briefToDecide;

  /// No description provided for @briefFollowUp.
  ///
  /// In fr, this message translates to:
  /// **'Suivi des instructions'**
  String get briefFollowUp;

  /// No description provided for @briefNoProgramme.
  ///
  /// In fr, this message translates to:
  /// **'Journée libre'**
  String get briefNoProgramme;

  /// No description provided for @briefCalm.
  ///
  /// In fr, this message translates to:
  /// **'Rien n\'attend votre décision, aucun retard. Belle journée.'**
  String get briefCalm;

  /// No description provided for @briefNothingLate.
  ///
  /// In fr, this message translates to:
  /// **'Aucun retard, rien à rendre aujourd\'hui.'**
  String get briefNothingLate;

  /// No description provided for @briefToValidate.
  ///
  /// In fr, this message translates to:
  /// **'À valider'**
  String get briefToValidate;

  /// No description provided for @briefDecisionToAssign.
  ///
  /// In fr, this message translates to:
  /// **'Décision à confier'**
  String get briefDecisionToAssign;

  /// No description provided for @briefLateBy.
  ///
  /// In fr, this message translates to:
  /// **'{days, plural, =0{En retard depuis aujourd\'hui} =1{En retard d\'1 jour} other{En retard de {days} jours}}'**
  String briefLateBy(int days);

  /// No description provided for @briefDueAt.
  ///
  /// In fr, this message translates to:
  /// **'À rendre à {time}'**
  String briefDueAt(String time);

  /// No description provided for @briefMeetingTag.
  ///
  /// In fr, this message translates to:
  /// **'Réunion'**
  String get briefMeetingTag;

  /// No description provided for @briefDone.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get briefDone;

  /// No description provided for @briefNow.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get briefNow;

  /// No description provided for @briefSpeechDay.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui : {items}.'**
  String briefSpeechDay(String items);

  /// No description provided for @reportTitle.
  ///
  /// In fr, this message translates to:
  /// **'Rapport hebdomadaire'**
  String get reportTitle;

  /// No description provided for @reportKeyFigures.
  ///
  /// In fr, this message translates to:
  /// **'Chiffres clés'**
  String get reportKeyFigures;

  /// No description provided for @reportWeekMeetings.
  ///
  /// In fr, this message translates to:
  /// **'Réunions de la semaine'**
  String get reportWeekMeetings;

  /// No description provided for @reportLate.
  ///
  /// In fr, this message translates to:
  /// **'Instructions en retard'**
  String get reportLate;

  /// No description provided for @reportUpcoming.
  ///
  /// In fr, this message translates to:
  /// **'Agenda des sept prochains jours'**
  String get reportUpcoming;

  /// No description provided for @reportAppointments.
  ///
  /// In fr, this message translates to:
  /// **'Audiences tenues'**
  String get reportAppointments;

  /// No description provided for @reportVip.
  ///
  /// In fr, this message translates to:
  /// **'dont visites VIP et diplomatiques'**
  String get reportVip;

  /// No description provided for @reportVisitors.
  ///
  /// In fr, this message translates to:
  /// **'Visiteurs reçus'**
  String get reportVisitors;

  /// No description provided for @reportWait.
  ///
  /// In fr, this message translates to:
  /// **'Attente moyenne en salle'**
  String get reportWait;

  /// No description provided for @reportMeetingsHeld.
  ///
  /// In fr, this message translates to:
  /// **'Réunions tenues'**
  String get reportMeetingsHeld;

  /// No description provided for @reportDecisions.
  ///
  /// In fr, this message translates to:
  /// **'Décisions prises en réunion'**
  String get reportDecisions;

  /// No description provided for @reportGiven.
  ///
  /// In fr, this message translates to:
  /// **'Instructions données'**
  String get reportGiven;

  /// No description provided for @reportOnTime.
  ///
  /// In fr, this message translates to:
  /// **'Terminées dans les délais'**
  String get reportOnTime;

  /// No description provided for @reportLateCount.
  ///
  /// In fr, this message translates to:
  /// **'Instructions en retard'**
  String get reportLateCount;

  /// No description provided for @reportRequests.
  ///
  /// In fr, this message translates to:
  /// **'Demandes reçues / traitées'**
  String get reportRequests;

  /// No description provided for @reportSummons.
  ///
  /// In fr, this message translates to:
  /// **'Convocations envoyées'**
  String get reportSummons;

  /// No description provided for @reportSummonAnswer.
  ///
  /// In fr, this message translates to:
  /// **'Délai moyen de réponse'**
  String get reportSummonAnswer;

  /// No description provided for @reportColDate.
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get reportColDate;

  /// No description provided for @reportColSubject.
  ///
  /// In fr, this message translates to:
  /// **'Objet'**
  String get reportColSubject;

  /// No description provided for @reportColPeople.
  ///
  /// In fr, this message translates to:
  /// **'Participants'**
  String get reportColPeople;

  /// No description provided for @reportColDecisions.
  ///
  /// In fr, this message translates to:
  /// **'Décisions'**
  String get reportColDecisions;

  /// No description provided for @reportColOwner.
  ///
  /// In fr, this message translates to:
  /// **'Responsable'**
  String get reportColOwner;

  /// No description provided for @reportColDue.
  ///
  /// In fr, this message translates to:
  /// **'Échéance'**
  String get reportColDue;

  /// No description provided for @reportColLate.
  ///
  /// In fr, this message translates to:
  /// **'Retard'**
  String get reportColLate;

  /// No description provided for @reportColVisitor.
  ///
  /// In fr, this message translates to:
  /// **'Visiteur'**
  String get reportColVisitor;

  /// No description provided for @reportColCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get reportColCategory;

  /// No description provided for @reportNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucun élément'**
  String get reportNone;

  /// No description provided for @reportFooter.
  ///
  /// In fr, this message translates to:
  /// **'Document interne · généré le {date}'**
  String reportFooter(String date);

  /// No description provided for @reportDays.
  ///
  /// In fr, this message translates to:
  /// **'{days} j'**
  String reportDays(int days);

  /// No description provided for @reportButton.
  ///
  /// In fr, this message translates to:
  /// **'Rapport hebdo'**
  String get reportButton;

  /// No description provided for @reportReady.
  ///
  /// In fr, this message translates to:
  /// **'Le rapport de la semaine est prêt.'**
  String get reportReady;

  /// No description provided for @reportOpen.
  ///
  /// In fr, this message translates to:
  /// **'Voir le rapport'**
  String get reportOpen;

  /// No description provided for @reportPreparing.
  ///
  /// In fr, this message translates to:
  /// **'Préparation du document…'**
  String get reportPreparing;

  /// No description provided for @reportFile.
  ///
  /// In fr, this message translates to:
  /// **'rapport-hebdomadaire'**
  String get reportFile;

  /// No description provided for @reportPrint.
  ///
  /// In fr, this message translates to:
  /// **'Imprimer'**
  String get reportPrint;

  /// No description provided for @reportDownload.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger'**
  String get reportDownload;

  /// No description provided for @navFolders.
  ///
  /// In fr, this message translates to:
  /// **'Courrier à signer'**
  String get navFolders;

  /// No description provided for @foldersSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Les parapheurs papier, de l\'arrivée à la signature.'**
  String get foldersSubtitle;

  /// No description provided for @foldersToSign.
  ///
  /// In fr, this message translates to:
  /// **'À signer'**
  String get foldersToSign;

  /// No description provided for @foldersToHandBack.
  ///
  /// In fr, this message translates to:
  /// **'À rendre'**
  String get foldersToHandBack;

  /// No description provided for @foldersDone.
  ///
  /// In fr, this message translates to:
  /// **'Rendus'**
  String get foldersDone;

  /// No description provided for @foldersWaitingCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun parapheur à signer} =1{1 parapheur attend votre signature} other{{count} parapheurs attendent votre signature}}'**
  String foldersWaitingCount(int count);

  /// No description provided for @foldersVeryUrgentCount.
  ///
  /// In fr, this message translates to:
  /// **'dont {count} très urgent'**
  String foldersVeryUrgentCount(int count);

  /// No description provided for @foldersLateCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} en retard'**
  String foldersLateCount(int count);

  /// No description provided for @folderPriorityNormal.
  ///
  /// In fr, this message translates to:
  /// **'Normal'**
  String get folderPriorityNormal;

  /// No description provided for @folderPriorityUrgent.
  ///
  /// In fr, this message translates to:
  /// **'Urgent'**
  String get folderPriorityUrgent;

  /// No description provided for @folderPriorityVeryUrgent.
  ///
  /// In fr, this message translates to:
  /// **'Très urgent'**
  String get folderPriorityVeryUrgent;

  /// No description provided for @folderWaitingSince.
  ///
  /// In fr, this message translates to:
  /// **'En attente depuis {time}'**
  String folderWaitingSince(String time);

  /// No description provided for @folderDueOn.
  ///
  /// In fr, this message translates to:
  /// **'Pour le {date}'**
  String folderDueOn(String date);

  /// No description provided for @folderDueToday.
  ///
  /// In fr, this message translates to:
  /// **'Pour aujourd\'hui, {time}'**
  String folderDueToday(String time);

  /// No description provided for @folderOverdue.
  ///
  /// In fr, this message translates to:
  /// **'En retard'**
  String get folderOverdue;

  /// No description provided for @folderSign.
  ///
  /// In fr, this message translates to:
  /// **'Marquer signé'**
  String get folderSign;

  /// No description provided for @folderReturn.
  ///
  /// In fr, this message translates to:
  /// **'Retourner'**
  String get folderReturn;

  /// No description provided for @folderWant.
  ///
  /// In fr, this message translates to:
  /// **'Apportez-le moi'**
  String get folderWant;

  /// No description provided for @folderWantedSent.
  ///
  /// In fr, this message translates to:
  /// **'Demande envoyée au secrétariat'**
  String get folderWantedSent;

  /// No description provided for @folderWanted.
  ///
  /// In fr, this message translates to:
  /// **'Le {head} le demande'**
  String folderWanted(String head);

  /// No description provided for @folderBrought.
  ///
  /// In fr, this message translates to:
  /// **'C\'est fait'**
  String get folderBrought;

  /// No description provided for @folderHandBack.
  ///
  /// In fr, this message translates to:
  /// **'Rendu'**
  String get folderHandBack;

  /// No description provided for @folderReopen.
  ///
  /// In fr, this message translates to:
  /// **'Remettre à signer'**
  String get folderReopen;

  /// No description provided for @folderReturnTitle.
  ///
  /// In fr, this message translates to:
  /// **'Retourner sans signer'**
  String get folderReturnTitle;

  /// No description provided for @folderRemarkLabel.
  ///
  /// In fr, this message translates to:
  /// **'Remarque pour la direction'**
  String get folderRemarkLabel;

  /// No description provided for @folderRemarkHint.
  ///
  /// In fr, this message translates to:
  /// **'Ce qu\'il faut revoir (facultatif)'**
  String get folderRemarkHint;

  /// No description provided for @folderStatusWaiting.
  ///
  /// In fr, this message translates to:
  /// **'Chez le {head}'**
  String folderStatusWaiting(String head);

  /// No description provided for @folderStatusSigned.
  ///
  /// In fr, this message translates to:
  /// **'Signé · à rendre'**
  String get folderStatusSigned;

  /// No description provided for @folderStatusReturned.
  ///
  /// In fr, this message translates to:
  /// **'Retourné · à rendre'**
  String get folderStatusReturned;

  /// No description provided for @folderStatusHandedBack.
  ///
  /// In fr, this message translates to:
  /// **'Rendu'**
  String get folderStatusHandedBack;

  /// No description provided for @folderReadyToCollect.
  ///
  /// In fr, this message translates to:
  /// **'Signé · à récupérer au secrétariat'**
  String get folderReadyToCollect;

  /// No description provided for @folderBackToYou.
  ///
  /// In fr, this message translates to:
  /// **'Retourné avec une remarque · à récupérer'**
  String get folderBackToYou;

  /// No description provided for @myFoldersTitle.
  ///
  /// In fr, this message translates to:
  /// **'Parapheurs de ma direction'**
  String get myFoldersTitle;

  /// No description provided for @folderNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau parapheur'**
  String get folderNew;

  /// No description provided for @folderEditTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le parapheur'**
  String get folderEditTitle;

  /// No description provided for @folderSubject.
  ///
  /// In fr, this message translates to:
  /// **'Objet'**
  String get folderSubject;

  /// No description provided for @folderSubjectHint.
  ///
  /// In fr, this message translates to:
  /// **'Ex. Arrêté portant nomination…'**
  String get folderSubjectHint;

  /// No description provided for @folderFrom.
  ///
  /// In fr, this message translates to:
  /// **'Envoyé par'**
  String get folderFrom;

  /// No description provided for @folderPriority.
  ///
  /// In fr, this message translates to:
  /// **'Priorité'**
  String get folderPriority;

  /// No description provided for @folderDue.
  ///
  /// In fr, this message translates to:
  /// **'À signer avant'**
  String get folderDue;

  /// No description provided for @folderDueNone.
  ///
  /// In fr, this message translates to:
  /// **'Pas de date'**
  String get folderDueNone;

  /// No description provided for @folderDueTodayChip.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get folderDueTodayChip;

  /// No description provided for @folderDueTomorrow.
  ///
  /// In fr, this message translates to:
  /// **'Demain'**
  String get folderDueTomorrow;

  /// No description provided for @folderDueWeek.
  ///
  /// In fr, this message translates to:
  /// **'Fin de semaine'**
  String get folderDueWeek;

  /// No description provided for @folderDuePick.
  ///
  /// In fr, this message translates to:
  /// **'Autre date…'**
  String get folderDuePick;

  /// No description provided for @folderPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Première page'**
  String get folderPhoto;

  /// No description provided for @folderPhotoHint.
  ///
  /// In fr, this message translates to:
  /// **'Une photo aide le {head} à reconnaître le dossier.'**
  String folderPhotoHint(String head);

  /// No description provided for @folderPhotoAdd.
  ///
  /// In fr, this message translates to:
  /// **'Photographier'**
  String get folderPhotoAdd;

  /// No description provided for @folderPhotoChange.
  ///
  /// In fr, this message translates to:
  /// **'Changer'**
  String get folderPhotoChange;

  /// No description provided for @folderPhotoRemove.
  ///
  /// In fr, this message translates to:
  /// **'Retirer'**
  String get folderPhotoRemove;

  /// No description provided for @folderPhotoError.
  ///
  /// In fr, this message translates to:
  /// **'Cette image n\'a pas pu être lue.'**
  String get folderPhotoError;

  /// No description provided for @folderNote.
  ///
  /// In fr, this message translates to:
  /// **'Note pour le {head}'**
  String folderNote(String head);

  /// No description provided for @folderNoteHint.
  ///
  /// In fr, this message translates to:
  /// **'Facultatif · ex. le partenaire signe demain'**
  String get folderNoteHint;

  /// No description provided for @errFolderSubject.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez l\'objet du parapheur'**
  String get errFolderSubject;

  /// No description provided for @errFolderFrom.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez la direction qui l\'envoie'**
  String get errFolderFrom;

  /// No description provided for @foldersEmptyMinister.
  ///
  /// In fr, this message translates to:
  /// **'Aucun parapheur en attente'**
  String get foldersEmptyMinister;

  /// No description provided for @foldersEmptyHandBack.
  ///
  /// In fr, this message translates to:
  /// **'Rien à rendre'**
  String get foldersEmptyHandBack;

  /// No description provided for @foldersEmptyDone.
  ///
  /// In fr, this message translates to:
  /// **'Aucun parapheur rendu'**
  String get foldersEmptyDone;

  /// No description provided for @alertFolderVeryUrgent.
  ///
  /// In fr, this message translates to:
  /// **'Parapheur très urgent'**
  String get alertFolderVeryUrgent;

  /// No description provided for @alertFolderNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau parapheur à signer'**
  String get alertFolderNew;

  /// No description provided for @alertFolderWanted.
  ///
  /// In fr, this message translates to:
  /// **'Le {head} demande un parapheur'**
  String alertFolderWanted(String head);

  /// No description provided for @alertFolderSigned.
  ///
  /// In fr, this message translates to:
  /// **'Parapheur signé · à rendre'**
  String get alertFolderSigned;

  /// No description provided for @alertFolderReturned.
  ///
  /// In fr, this message translates to:
  /// **'Parapheur retourné · à rendre'**
  String get alertFolderReturned;

  /// No description provided for @alertFolderReady.
  ///
  /// In fr, this message translates to:
  /// **'Votre parapheur est signé'**
  String get alertFolderReady;

  /// No description provided for @alertFolderBack.
  ///
  /// In fr, this message translates to:
  /// **'Votre parapheur est retourné'**
  String get alertFolderBack;

  /// No description provided for @alertFoldersUrgent.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 parapheur urgent attend votre signature} other{{count} parapheurs urgents attendent votre signature}}'**
  String alertFoldersUrgent(int count);

  /// No description provided for @auditFolderLogged.
  ///
  /// In fr, this message translates to:
  /// **'a enregistré un parapheur'**
  String get auditFolderLogged;

  /// No description provided for @auditFolderSigned.
  ///
  /// In fr, this message translates to:
  /// **'a signé un parapheur'**
  String get auditFolderSigned;

  /// No description provided for @auditFolderReturned.
  ///
  /// In fr, this message translates to:
  /// **'a retourné un parapheur'**
  String get auditFolderReturned;

  /// No description provided for @auditFolderWanted.
  ///
  /// In fr, this message translates to:
  /// **'a demandé un parapheur'**
  String get auditFolderWanted;

  /// No description provided for @auditFolderHandedBack.
  ///
  /// In fr, this message translates to:
  /// **'a rendu un parapheur'**
  String get auditFolderHandedBack;

  /// No description provided for @areaFolders.
  ///
  /// In fr, this message translates to:
  /// **'Parapheurs'**
  String get areaFolders;

  /// No description provided for @folderEvReceived.
  ///
  /// In fr, this message translates to:
  /// **'Reçu par {name}'**
  String folderEvReceived(String name);

  /// No description provided for @folderEvWanted.
  ///
  /// In fr, this message translates to:
  /// **'Demandé par le {head}'**
  String folderEvWanted(String head);

  /// No description provided for @folderEvBrought.
  ///
  /// In fr, this message translates to:
  /// **'Apporté au {head}'**
  String folderEvBrought(String head);

  /// No description provided for @folderEvSigned.
  ///
  /// In fr, this message translates to:
  /// **'Signé'**
  String get folderEvSigned;

  /// No description provided for @folderEvReturned.
  ///
  /// In fr, this message translates to:
  /// **'Retourné'**
  String get folderEvReturned;

  /// No description provided for @folderEvHandedBack.
  ///
  /// In fr, this message translates to:
  /// **'Rendu à la direction'**
  String get folderEvHandedBack;

  /// No description provided for @folderNoteFrom.
  ///
  /// In fr, this message translates to:
  /// **'Note du secrétariat'**
  String get folderNoteFrom;

  /// No description provided for @folderRemark.
  ///
  /// In fr, this message translates to:
  /// **'Remarque du {head}'**
  String folderRemark(String head);

  /// No description provided for @folderHistory.
  ///
  /// In fr, this message translates to:
  /// **'Parcours'**
  String get folderHistory;

  /// No description provided for @agoHours.
  ///
  /// In fr, this message translates to:
  /// **'{count} h'**
  String agoHours(int count);

  /// No description provided for @agoDays.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 jour} other{{count} jours}}'**
  String agoDays(int count);

  /// No description provided for @briefFactSign.
  ///
  /// In fr, this message translates to:
  /// **'À signer'**
  String get briefFactSign;

  /// No description provided for @briefFolders.
  ///
  /// In fr, this message translates to:
  /// **'Parapheurs à signer'**
  String get briefFolders;

  /// No description provided for @reportFolders.
  ///
  /// In fr, this message translates to:
  /// **'Parapheurs reçus / signés'**
  String get reportFolders;

  /// No description provided for @reportSignTime.
  ///
  /// In fr, this message translates to:
  /// **'Délai moyen de signature'**
  String get reportSignTime;

  /// No description provided for @reportOldFolders.
  ///
  /// In fr, this message translates to:
  /// **'Parapheurs en attente depuis plus de 3 jours'**
  String get reportOldFolders;

  /// No description provided for @homeToSign.
  ///
  /// In fr, this message translates to:
  /// **'Parapheurs à signer'**
  String get homeToSign;

  /// No description provided for @briefSignCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun parapheur à signer} =1{1 parapheur à signer} other{{count} parapheurs à signer}}'**
  String briefSignCount(int count);

  /// No description provided for @briefSignVery.
  ///
  /// In fr, this message translates to:
  /// **'dont {count} très urgent'**
  String briefSignVery(int count);

  /// No description provided for @briefNothingToSign.
  ///
  /// In fr, this message translates to:
  /// **'Aucun parapheur en attente.'**
  String get briefNothingToSign;

  /// No description provided for @foldersWaitingDesk.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun parapheur chez le {head}} =1{1 parapheur attend la signature du {head}} other{{count} parapheurs attendent la signature du {head}}}'**
  String foldersWaitingDesk(String head, int count);

  /// No description provided for @foldersEmptyDesk.
  ///
  /// In fr, this message translates to:
  /// **'Aucun parapheur chez le {head}'**
  String foldersEmptyDesk(String head);

  /// No description provided for @navGroupToday.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get navGroupToday;

  /// No description provided for @navGroupCabinet.
  ///
  /// In fr, this message translates to:
  /// **'Cabinet'**
  String get navGroupCabinet;

  /// No description provided for @navGroupFollow.
  ///
  /// In fr, this message translates to:
  /// **'Suivi'**
  String get navGroupFollow;

  /// No description provided for @navGroupResources.
  ///
  /// In fr, this message translates to:
  /// **'Ressources'**
  String get navGroupResources;

  /// No description provided for @navGroupAdmin.
  ///
  /// In fr, this message translates to:
  /// **'Administration'**
  String get navGroupAdmin;

  /// No description provided for @navFoldersShort.
  ///
  /// In fr, this message translates to:
  /// **'À signer'**
  String get navFoldersShort;

  /// No description provided for @navVisitorsShort.
  ///
  /// In fr, this message translates to:
  /// **'Attente'**
  String get navVisitorsShort;

  /// No description provided for @navCountHint.
  ///
  /// In fr, this message translates to:
  /// **'{count} en attente'**
  String navCountHint(int count);

  /// No description provided for @searchButton.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get searchButton;

  /// No description provided for @searchGroupPages.
  ///
  /// In fr, this message translates to:
  /// **'Pages'**
  String get searchGroupPages;

  /// No description provided for @searchGroupPeople.
  ///
  /// In fr, this message translates to:
  /// **'Personnes'**
  String get searchGroupPeople;

  /// No description provided for @searchGroupFolders.
  ///
  /// In fr, this message translates to:
  /// **'Parapheurs'**
  String get searchGroupFolders;

  /// No description provided for @searchGroupMeetings.
  ///
  /// In fr, this message translates to:
  /// **'Réunions'**
  String get searchGroupMeetings;

  /// No description provided for @searchGroupInstructions.
  ///
  /// In fr, this message translates to:
  /// **'Instructions'**
  String get searchGroupInstructions;

  /// No description provided for @searchGroupAudiences.
  ///
  /// In fr, this message translates to:
  /// **'Demandes'**
  String get searchGroupAudiences;

  /// No description provided for @searchToDo.
  ///
  /// In fr, this message translates to:
  /// **'À traiter'**
  String get searchToDo;

  /// No description provided for @searchNoResult.
  ///
  /// In fr, this message translates to:
  /// **'Aucun résultat pour « {query} »'**
  String searchNoResult(String query);

  /// No description provided for @searchKeysChoose.
  ///
  /// In fr, this message translates to:
  /// **'choisir'**
  String get searchKeysChoose;

  /// No description provided for @searchKeysOpen.
  ///
  /// In fr, this message translates to:
  /// **'ouvrir'**
  String get searchKeysOpen;

  /// No description provided for @searchKeysClose.
  ///
  /// In fr, this message translates to:
  /// **'fermer'**
  String get searchKeysClose;

  /// No description provided for @receivedNone.
  ///
  /// In fr, this message translates to:
  /// **'Personne pour l\'instant'**
  String get receivedNone;

  /// No description provided for @expectedToday.
  ///
  /// In fr, this message translates to:
  /// **'Attendus aujourd\'hui'**
  String get expectedToday;

  /// No description provided for @expectedNone.
  ///
  /// In fr, this message translates to:
  /// **'Plus de rendez-vous'**
  String get expectedNone;

  /// No description provided for @expectedIn.
  ///
  /// In fr, this message translates to:
  /// **'dans {time}'**
  String expectedIn(String time);

  /// No description provided for @roleSgSecretariat.
  ///
  /// In fr, this message translates to:
  /// **'Secrétariat du SG'**
  String get roleSgSecretariat;

  /// No description provided for @officeMinister.
  ///
  /// In fr, this message translates to:
  /// **'Ministre'**
  String get officeMinister;

  /// No description provided for @officeSg.
  ///
  /// In fr, this message translates to:
  /// **'Secrétaire général'**
  String get officeSg;

  /// No description provided for @officeSwitch.
  ///
  /// In fr, this message translates to:
  /// **'Bureau'**
  String get officeSwitch;

  /// No description provided for @visitorFor.
  ///
  /// In fr, this message translates to:
  /// **'Pour qui ?'**
  String get visitorFor;

  /// No description provided for @requestWithWhom.
  ///
  /// In fr, this message translates to:
  /// **'Avec qui ?'**
  String get requestWithWhom;

  /// No description provided for @requestWithMinister.
  ///
  /// In fr, this message translates to:
  /// **'Avec le Ministre'**
  String get requestWithMinister;

  /// No description provided for @requestWithSg.
  ///
  /// In fr, this message translates to:
  /// **'Avec le Secrétaire général'**
  String get requestWithSg;

  /// No description provided for @sgAddress.
  ///
  /// In fr, this message translates to:
  /// **'Monsieur le Secrétaire général'**
  String get sgAddress;

  /// No description provided for @folderVisa.
  ///
  /// In fr, this message translates to:
  /// **'Viser · au Ministre'**
  String get folderVisa;

  /// No description provided for @folderVisaed.
  ///
  /// In fr, this message translates to:
  /// **'Visé par le SG'**
  String get folderVisaed;

  /// No description provided for @folderForwarded.
  ///
  /// In fr, this message translates to:
  /// **'Transmis au Ministre'**
  String get folderForwarded;

  /// No description provided for @alertFolderVisaed.
  ///
  /// In fr, this message translates to:
  /// **'Parapheur visé par le SG'**
  String get alertFolderVisaed;

  /// No description provided for @auditFolderVisaed.
  ///
  /// In fr, this message translates to:
  /// **'a visé un parapheur'**
  String get auditFolderVisaed;

  /// No description provided for @headMinister.
  ///
  /// In fr, this message translates to:
  /// **'Ministre'**
  String get headMinister;

  /// No description provided for @headSg.
  ///
  /// In fr, this message translates to:
  /// **'Secrétaire général'**
  String get headSg;

  /// No description provided for @foldersWaitingVisa.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun parapheur à viser} =1{1 parapheur attend votre visa} other{{count} parapheurs attendent votre visa}}'**
  String foldersWaitingVisa(int count);

  /// No description provided for @folderEvVisaed.
  ///
  /// In fr, this message translates to:
  /// **'Visé par {name}'**
  String folderEvVisaed(String name);

  /// No description provided for @homeInAudience.
  ///
  /// In fr, this message translates to:
  /// **'En audience'**
  String get homeInAudience;

  /// No description provided for @homeInAudienceSince.
  ///
  /// In fr, this message translates to:
  /// **'Depuis {time}'**
  String homeInAudienceSince(String time);

  /// No description provided for @homeNextVisitor.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get homeNextVisitor;

  /// No description provided for @homeNextIn.
  ///
  /// In fr, this message translates to:
  /// **'Dans {time}'**
  String homeNextIn(String time);

  /// No description provided for @homeNextAppointment.
  ///
  /// In fr, this message translates to:
  /// **'Prochain rendez-vous'**
  String get homeNextAppointment;

  /// No description provided for @homeCalmTitle.
  ///
  /// In fr, this message translates to:
  /// **'Rien ne presse'**
  String get homeCalmTitle;

  /// No description provided for @homeCalmNext.
  ///
  /// In fr, this message translates to:
  /// **'Prochain : {what} à {time}.'**
  String homeCalmNext(String what, String time);

  /// No description provided for @homeCalmFree.
  ///
  /// In fr, this message translates to:
  /// **'Programme terminé'**
  String get homeCalmFree;

  /// No description provided for @homeDecide.
  ///
  /// In fr, this message translates to:
  /// **'À décider'**
  String get homeDecide;

  /// No description provided for @homeDecideNone.
  ///
  /// In fr, this message translates to:
  /// **'Tout est à jour'**
  String get homeDecideNone;

  /// No description provided for @homeDecideMore.
  ///
  /// In fr, this message translates to:
  /// **'Voir les {count} autres'**
  String homeDecideMore(int count);

  /// No description provided for @homeToday.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get homeToday;

  /// No description provided for @homeTodayEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Journée libre'**
  String get homeTodayEmpty;

  /// No description provided for @homeReply.
  ///
  /// In fr, this message translates to:
  /// **'Répondre'**
  String get homeReply;

  /// No description provided for @homeKindFolder.
  ///
  /// In fr, this message translates to:
  /// **'Parapheur'**
  String get homeKindFolder;

  /// No description provided for @homeKindAudience.
  ///
  /// In fr, this message translates to:
  /// **'Audience'**
  String get homeKindAudience;

  /// No description provided for @homeKindMeetingRequest.
  ///
  /// In fr, this message translates to:
  /// **'Réunion demandée'**
  String get homeKindMeetingRequest;

  /// No description provided for @homeKindInstruction.
  ///
  /// In fr, this message translates to:
  /// **'Instruction terminée'**
  String get homeKindInstruction;

  /// No description provided for @homeMeeting.
  ///
  /// In fr, this message translates to:
  /// **'Réunion'**
  String get homeMeeting;

  /// No description provided for @showLess.
  ///
  /// In fr, this message translates to:
  /// **'Voir moins'**
  String get showLess;

  /// No description provided for @markRead.
  ///
  /// In fr, this message translates to:
  /// **'Marquer comme lu'**
  String get markRead;

  /// No description provided for @settingsModules.
  ///
  /// In fr, this message translates to:
  /// **'Modules'**
  String get settingsModules;

  /// No description provided for @settingsModulesHint.
  ///
  /// In fr, this message translates to:
  /// **'Un module désactivé disparaît partout ; ses données sont gardées.'**
  String get settingsModulesHint;

  /// No description provided for @moduleCore.
  ///
  /// In fr, this message translates to:
  /// **'Toujours actifs : agenda, salle d\'attente, convocations, annuaire, alertes et Mon espace.'**
  String get moduleCore;

  /// No description provided for @packEssential.
  ///
  /// In fr, this message translates to:
  /// **'Essentiel'**
  String get packEssential;

  /// No description provided for @packCabinet.
  ///
  /// In fr, this message translates to:
  /// **'Cabinet'**
  String get packCabinet;

  /// No description provided for @packFull.
  ///
  /// In fr, this message translates to:
  /// **'Complet'**
  String get packFull;

  /// No description provided for @packCustom.
  ///
  /// In fr, this message translates to:
  /// **'Sur mesure'**
  String get packCustom;

  /// No description provided for @moduleAudiencesBody.
  ///
  /// In fr, this message translates to:
  /// **'Les collaborateurs demandent une audience ou une réunion.'**
  String get moduleAudiencesBody;

  /// No description provided for @moduleInstructionsBody.
  ///
  /// In fr, this message translates to:
  /// **'Instructions envoyées et leur suivi.'**
  String get moduleInstructionsBody;

  /// No description provided for @moduleMeetingsBody.
  ///
  /// In fr, this message translates to:
  /// **'Convoquer, suivre les réponses, noter les décisions.'**
  String get moduleMeetingsBody;

  /// No description provided for @moduleFoldersBody.
  ///
  /// In fr, this message translates to:
  /// **'Suivi des parapheurs papier à signer.'**
  String get moduleFoldersBody;

  /// No description provided for @moduleBriefBody.
  ///
  /// In fr, this message translates to:
  /// **'Le point du matin et le rapport de la semaine.'**
  String get moduleBriefBody;

  /// No description provided for @moduleOrgansBody.
  ///
  /// In fr, this message translates to:
  /// **'Fiches des organismes sous tutelle.'**
  String get moduleOrgansBody;

  /// No description provided for @moduleSgOffice.
  ///
  /// In fr, this message translates to:
  /// **'Bureau du SG'**
  String get moduleSgOffice;

  /// No description provided for @moduleSgOfficeBody.
  ///
  /// In fr, this message translates to:
  /// **'Agenda, visiteurs et parapheurs propres au SG.'**
  String get moduleSgOfficeBody;

  /// No description provided for @navPerformance.
  ///
  /// In fr, this message translates to:
  /// **'Bilan'**
  String get navPerformance;

  /// No description provided for @modulePerformanceBody.
  ///
  /// In fr, this message translates to:
  /// **'Les chiffres du cabinet : délais, attente, décisions.'**
  String get modulePerformanceBody;

  /// No description provided for @perfSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Le travail du cabinet en chiffres, comparé à la période précédente.'**
  String get perfSubtitle;

  /// No description provided for @perfDays.
  ///
  /// In fr, this message translates to:
  /// **'{count} jours'**
  String perfDays(Object count);

  /// No description provided for @perfOnTime.
  ///
  /// In fr, this message translates to:
  /// **'À temps'**
  String get perfOnTime;

  /// No description provided for @perfOnTimeSub.
  ///
  /// In fr, this message translates to:
  /// **'{done} terminées · {late} en retard aujourd\'hui'**
  String perfOnTimeSub(Object done, Object late);

  /// No description provided for @perfWait.
  ///
  /// In fr, this message translates to:
  /// **'Attente'**
  String get perfWait;

  /// No description provided for @perfWaitSub.
  ///
  /// In fr, this message translates to:
  /// **'{visitors} visiteurs · {long} ont attendu 30 min ou plus'**
  String perfWaitSub(Object long, Object visitors);

  /// No description provided for @perfSummons.
  ///
  /// In fr, this message translates to:
  /// **'Réponse'**
  String get perfSummons;

  /// No description provided for @perfSummonsSub.
  ///
  /// In fr, this message translates to:
  /// **'{count} convocations'**
  String perfSummonsSub(Object count);

  /// No description provided for @perfRequests.
  ///
  /// In fr, this message translates to:
  /// **'Demandes'**
  String get perfRequests;

  /// No description provided for @perfRequestsSub.
  ///
  /// In fr, this message translates to:
  /// **'{answered} sur {total} · réponse en {time}'**
  String perfRequestsSub(Object answered, Object time, Object total);

  /// No description provided for @perfRequestsSubNone.
  ///
  /// In fr, this message translates to:
  /// **'{answered} sur {total}'**
  String perfRequestsSubNone(Object answered, Object total);

  /// No description provided for @perfSign.
  ///
  /// In fr, this message translates to:
  /// **'Signature'**
  String get perfSign;

  /// No description provided for @perfSignSub.
  ///
  /// In fr, this message translates to:
  /// **'{received} parapheurs reçus · {decided} traités'**
  String perfSignSub(Object decided, Object received);

  /// No description provided for @perfDecisions.
  ///
  /// In fr, this message translates to:
  /// **'Décisions'**
  String get perfDecisions;

  /// No description provided for @perfDecisionsSub.
  ///
  /// In fr, this message translates to:
  /// **'{done} sur {total} décisions de réunion'**
  String perfDecisionsSub(Object done, Object total);

  /// No description provided for @perfNoData.
  ///
  /// In fr, this message translates to:
  /// **'Aucune donnée'**
  String get perfNoData;

  /// No description provided for @perfBetter.
  ///
  /// In fr, this message translates to:
  /// **'Mieux qu\'avant'**
  String get perfBetter;

  /// No description provided for @perfWorse.
  ///
  /// In fr, this message translates to:
  /// **'Moins bien qu\'avant'**
  String get perfWorse;

  /// No description provided for @perfSame.
  ///
  /// In fr, this message translates to:
  /// **'Stable'**
  String get perfSame;

  /// No description provided for @perfPoints.
  ///
  /// In fr, this message translates to:
  /// **'{sign}{count} pts'**
  String perfPoints(Object count, Object sign);

  /// No description provided for @perfWaitChart.
  ///
  /// In fr, this message translates to:
  /// **'Salle d\'attente, jour par jour'**
  String get perfWaitChart;

  /// No description provided for @perfWaitChartHint.
  ///
  /// In fr, this message translates to:
  /// **'Attente moyenne avant d\'être reçu.'**
  String get perfWaitChartHint;

  /// No description provided for @perfWaitTip.
  ///
  /// In fr, this message translates to:
  /// **'{day} · {visitors} visiteurs · {wait}'**
  String perfWaitTip(Object day, Object visitors, Object wait);

  /// No description provided for @perfNoVisitors.
  ///
  /// In fr, this message translates to:
  /// **'aucun visiteur'**
  String get perfNoVisitors;

  /// No description provided for @perfByDirectorate.
  ///
  /// In fr, this message translates to:
  /// **'Par direction'**
  String get perfByDirectorate;

  /// No description provided for @perfLine.
  ///
  /// In fr, this message translates to:
  /// **'{given} instructions · {late} en retard · {folders} parapheurs'**
  String perfLine(Object folders, Object given, Object late);

  /// No description provided for @perfLateBy.
  ///
  /// In fr, this message translates to:
  /// **'retard moyen {time}'**
  String perfLateBy(Object time);

  /// No description provided for @perfOnTimeShort.
  ///
  /// In fr, this message translates to:
  /// **'{rate} % à temps'**
  String perfOnTimeShort(Object rate);

  /// No description provided for @perfTrial.
  ///
  /// In fr, this message translates to:
  /// **'Ces chiffres servent aussi de mesures pour l\'essai.'**
  String get perfTrial;

  /// No description provided for @daysHours.
  ///
  /// In fr, this message translates to:
  /// **'{days} j {hours} h'**
  String daysHours(Object days, Object hours);

  /// No description provided for @perfAverage.
  ///
  /// In fr, this message translates to:
  /// **'moyenne {time}'**
  String perfAverage(Object time);

  /// No description provided for @perfBetterShort.
  ///
  /// In fr, this message translates to:
  /// **'Mieux'**
  String get perfBetterShort;

  /// No description provided for @perfWorseShort.
  ///
  /// In fr, this message translates to:
  /// **'Moins bien'**
  String get perfWorseShort;

  /// No description provided for @moduleProtocol.
  ///
  /// In fr, this message translates to:
  /// **'Protocole'**
  String get moduleProtocol;

  /// No description provided for @moduleProtocolBody.
  ///
  /// In fr, this message translates to:
  /// **'Date hégirienne, jours fériés et fêtes nationales, prière du vendredi, photo et délégation des VIP.'**
  String get moduleProtocolBody;

  /// No description provided for @fridayPrayer.
  ///
  /// In fr, this message translates to:
  /// **'Prière du vendredi'**
  String get fridayPrayer;

  /// No description provided for @errPrayerClash.
  ///
  /// In fr, this message translates to:
  /// **'Ce créneau chevauche la prière du vendredi ({start} – {end}). Choisissez une autre heure.'**
  String errPrayerClash(String end, String start);

  /// No description provided for @holidayWarning.
  ///
  /// In fr, this message translates to:
  /// **'Jour férié : {name}. Vérifiez que le rendez-vous est voulu.'**
  String holidayWarning(String name);

  /// No description provided for @protocolKindHoliday.
  ///
  /// In fr, this message translates to:
  /// **'Jour férié'**
  String get protocolKindHoliday;

  /// No description provided for @protocolKindNational.
  ///
  /// In fr, this message translates to:
  /// **'Fête nationale'**
  String get protocolKindNational;

  /// No description provided for @protocolKindObservance.
  ///
  /// In fr, this message translates to:
  /// **'Journée à marquer'**
  String get protocolKindObservance;

  /// No description provided for @protocolNationalDay.
  ///
  /// In fr, this message translates to:
  /// **'Fête nationale · {country}'**
  String protocolNationalDay(String country);

  /// No description provided for @briefProtocol.
  ///
  /// In fr, this message translates to:
  /// **'Calendrier protocolaire'**
  String get briefProtocol;

  /// No description provided for @briefProtocolHint.
  ///
  /// In fr, this message translates to:
  /// **'Les 7 prochains jours : pensez aux messages de félicitations.'**
  String get briefProtocolHint;

  /// No description provided for @protocolTomorrow.
  ///
  /// In fr, this message translates to:
  /// **'Demain'**
  String get protocolTomorrow;

  /// No description provided for @protocolInDays.
  ///
  /// In fr, this message translates to:
  /// **'Dans {count} jours'**
  String protocolInDays(int count);

  /// No description provided for @protocolCalendar.
  ///
  /// In fr, this message translates to:
  /// **'Calendrier protocolaire'**
  String get protocolCalendar;

  /// No description provided for @protocolCalendarSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Jours fériés, fêtes nationales et journées que le ministère marque. Ils s\'affichent dans l\'agenda et le point du jour.'**
  String get protocolCalendarSubtitle;

  /// No description provided for @protocolAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une date'**
  String get protocolAdd;

  /// No description provided for @protocolEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la date'**
  String get protocolEdit;

  /// No description provided for @protocolNameFr.
  ///
  /// In fr, this message translates to:
  /// **'Nom en français'**
  String get protocolNameFr;

  /// No description provided for @protocolNameAr.
  ///
  /// In fr, this message translates to:
  /// **'Nom en arabe'**
  String get protocolNameAr;

  /// No description provided for @protocolCountryFr.
  ///
  /// In fr, this message translates to:
  /// **'Pays en français'**
  String get protocolCountryFr;

  /// No description provided for @protocolCountryAr.
  ///
  /// In fr, this message translates to:
  /// **'Pays en arabe'**
  String get protocolCountryAr;

  /// No description provided for @protocolHijri.
  ///
  /// In fr, this message translates to:
  /// **'Calendrier hégirien'**
  String get protocolHijri;

  /// No description provided for @protocolGregorian.
  ///
  /// In fr, this message translates to:
  /// **'Calendrier grégorien'**
  String get protocolGregorian;

  /// No description provided for @protocolMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois'**
  String get protocolMonth;

  /// No description provided for @protocolDay.
  ///
  /// In fr, this message translates to:
  /// **'Jour'**
  String get protocolDay;

  /// No description provided for @errProtocolNameFr.
  ///
  /// In fr, this message translates to:
  /// **'Écrivez le nom en français'**
  String get errProtocolNameFr;

  /// No description provided for @errProtocolNameAr.
  ///
  /// In fr, this message translates to:
  /// **'Écrivez le nom en arabe'**
  String get errProtocolNameAr;

  /// No description provided for @protocolRestore.
  ///
  /// In fr, this message translates to:
  /// **'Revenir au calendrier d\'origine'**
  String get protocolRestore;

  /// No description provided for @protocolRestored.
  ///
  /// In fr, this message translates to:
  /// **'Calendrier d\'origine rétabli'**
  String get protocolRestored;

  /// No description provided for @protocolSaved.
  ///
  /// In fr, this message translates to:
  /// **'Calendrier enregistré'**
  String get protocolSaved;

  /// No description provided for @protocolDeleted.
  ///
  /// In fr, this message translates to:
  /// **'Date retirée du calendrier'**
  String get protocolDeleted;

  /// No description provided for @protocolDelete.
  ///
  /// In fr, this message translates to:
  /// **'Retirer du calendrier'**
  String get protocolDelete;

  /// No description provided for @protocolSearch.
  ///
  /// In fr, this message translates to:
  /// **'Pays ou fête'**
  String get protocolSearch;

  /// No description provided for @protocolEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune date ne correspond'**
  String get protocolEmpty;

  /// No description provided for @protocolNextOn.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine fois : {date}'**
  String protocolNextOn(String date);

  /// No description provided for @settingsProtocol.
  ///
  /// In fr, this message translates to:
  /// **'Protocole'**
  String get settingsProtocol;

  /// No description provided for @settingsProtocolHint.
  ///
  /// In fr, this message translates to:
  /// **'La prière du vendredi reste libre dans tous les agendas.'**
  String get settingsProtocolHint;

  /// No description provided for @prayerFrom.
  ///
  /// In fr, this message translates to:
  /// **'Début'**
  String get prayerFrom;

  /// No description provided for @prayerTo.
  ///
  /// In fr, this message translates to:
  /// **'Fin'**
  String get prayerTo;

  /// No description provided for @hijriAdjust.
  ///
  /// In fr, this message translates to:
  /// **'Date hégirienne'**
  String get hijriAdjust;

  /// No description provided for @hijriAdjustHint.
  ///
  /// In fr, this message translates to:
  /// **'Décalez d\'un jour si l\'annonce officielle du croissant diffère. Aujourd\'hui : {date}'**
  String hijriAdjustHint(String date);

  /// No description provided for @delegation.
  ///
  /// In fr, this message translates to:
  /// **'Délégation'**
  String get delegation;

  /// No description provided for @delegationHint.
  ///
  /// In fr, this message translates to:
  /// **'Les personnes qui accompagnent le visiteur, pour le protocole.'**
  String get delegationHint;

  /// No description provided for @delegationAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un membre'**
  String get delegationAdd;

  /// No description provided for @delegateName.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get delegateName;

  /// No description provided for @delegationCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 personne l\'accompagne} other{{count} personnes l\'accompagnent}}'**
  String delegationCount(int count);

  /// No description provided for @visitorPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Photo du visiteur'**
  String get visitorPhoto;

  /// No description provided for @visitorPhotoTake.
  ///
  /// In fr, this message translates to:
  /// **'Prendre la photo'**
  String get visitorPhotoTake;

  /// No description provided for @visitorPhotoRetake.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre'**
  String get visitorPhotoRetake;

  /// No description provided for @delegateRemove.
  ///
  /// In fr, this message translates to:
  /// **'Retirer {name}'**
  String delegateRemove(String name);

  /// No description provided for @settingsUnsaved.
  ///
  /// In fr, this message translates to:
  /// **'Modifications non enregistrées : appuyez sur Enregistrer pour les appliquer sur tous les appareils.'**
  String get settingsUnsaved;

  /// No description provided for @wallShow.
  ///
  /// In fr, this message translates to:
  /// **'Afficher sur l\'écran d\'accueil'**
  String get wallShow;

  /// No description provided for @wallShowHint.
  ///
  /// In fr, this message translates to:
  /// **'Visible par tous dans le hall d\'entrée.'**
  String get wallShowHint;

  /// No description provided for @wallTicket.
  ///
  /// In fr, this message translates to:
  /// **'N° {n}'**
  String wallTicket(int n);

  /// No description provided for @visitorRegisteredTicket.
  ///
  /// In fr, this message translates to:
  /// **'Visiteur enregistré · numéro {n}, à lui indiquer.'**
  String visitorRegisteredTicket(int n);

  /// No description provided for @navWall.
  ///
  /// In fr, this message translates to:
  /// **'Écran d\'accueil'**
  String get navWall;

  /// No description provided for @moduleWall.
  ///
  /// In fr, this message translates to:
  /// **'Écran d\'accueil'**
  String get moduleWall;

  /// No description provided for @moduleWallBody.
  ///
  /// In fr, this message translates to:
  /// **'Programme public du jour et appel des visiteurs par numéro, sur l\'écran du hall.'**
  String get moduleWallBody;

  /// No description provided for @wallProgramme.
  ///
  /// In fr, this message translates to:
  /// **'Programme du jour'**
  String get wallProgramme;

  /// No description provided for @wallCalling.
  ///
  /// In fr, this message translates to:
  /// **'Appel en cours'**
  String get wallCalling;

  /// No description provided for @wallProceed.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez vous présenter.'**
  String get wallProceed;

  /// No description provided for @wallPatience.
  ///
  /// In fr, this message translates to:
  /// **'Merci de votre patience : vous serez appelé par votre numéro.'**
  String get wallPatience;

  /// No description provided for @wallNext.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get wallNext;

  /// No description provided for @wallNoProgramme.
  ///
  /// In fr, this message translates to:
  /// **'Aucun événement public aujourd\'hui.'**
  String get wallNoProgramme;

  /// No description provided for @wallWelcome.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue'**
  String get wallWelcome;

  /// No description provided for @wallExit.
  ///
  /// In fr, this message translates to:
  /// **'Quitter l\'écran d\'accueil'**
  String get wallExit;

  /// No description provided for @wallOfficeMinister.
  ///
  /// In fr, this message translates to:
  /// **'Bureau du Ministre'**
  String get wallOfficeMinister;

  /// No description provided for @wallOfficeSg.
  ///
  /// In fr, this message translates to:
  /// **'Bureau du SG'**
  String get wallOfficeSg;

  /// No description provided for @wallNobodyWaiting.
  ///
  /// In fr, this message translates to:
  /// **'Personne en attente'**
  String get wallNobodyWaiting;

  /// No description provided for @visitorMoreDetails.
  ///
  /// In fr, this message translates to:
  /// **'Organisation et motif (facultatif)'**
  String get visitorMoreDetails;

  /// No description provided for @mySpaceTabMe.
  ///
  /// In fr, this message translates to:
  /// **'Moi'**
  String get mySpaceTabMe;

  /// No description provided for @mySpaceTabRequests.
  ///
  /// In fr, this message translates to:
  /// **'Demandes'**
  String get mySpaceTabRequests;

  /// No description provided for @mySpaceTabFollow.
  ///
  /// In fr, this message translates to:
  /// **'Suivi'**
  String get mySpaceTabFollow;

  /// No description provided for @perfTabFigures.
  ///
  /// In fr, this message translates to:
  /// **'Chiffres'**
  String get perfTabFigures;

  /// No description provided for @perfTabWait.
  ///
  /// In fr, this message translates to:
  /// **'Attente'**
  String get perfTabWait;

  /// No description provided for @perfTabDirectorates.
  ///
  /// In fr, this message translates to:
  /// **'Directions'**
  String get perfTabDirectorates;

  /// No description provided for @wallOpenAtStart.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir cet écran au démarrage de l\'appareil'**
  String get wallOpenAtStart;

  /// No description provided for @wallOpenAtStartOn.
  ///
  /// In fr, this message translates to:
  /// **'Cet écran s\'ouvrira au démarrage de l\'appareil'**
  String get wallOpenAtStartOn;

  /// No description provided for @wallOpenAtStartOff.
  ///
  /// In fr, this message translates to:
  /// **'Cet écran ne s\'ouvrira plus au démarrage'**
  String get wallOpenAtStartOff;

  /// No description provided for @roleWallScreen.
  ///
  /// In fr, this message translates to:
  /// **'Écran d\'accueil'**
  String get roleWallScreen;

  /// No description provided for @wallSignOut.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter de l\'écran d\'accueil'**
  String get wallSignOut;

  /// No description provided for @wallSignOutTitle.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter ?'**
  String get wallSignOutTitle;

  /// No description provided for @wallSignOutBody.
  ///
  /// In fr, this message translates to:
  /// **'Cet écran reviendra à la page de connexion.'**
  String get wallSignOutBody;

  /// No description provided for @navCalls.
  ///
  /// In fr, this message translates to:
  /// **'Appels'**
  String get navCalls;

  /// No description provided for @moduleCallsBody.
  ///
  /// In fr, this message translates to:
  /// **'Appels vocaux entre les tablettes du cabinet, sur le réseau local, sans téléphone.'**
  String get moduleCallsBody;

  /// No description provided for @callAction.
  ///
  /// In fr, this message translates to:
  /// **'Appeler'**
  String get callAction;

  /// No description provided for @callIncoming.
  ///
  /// In fr, this message translates to:
  /// **'Appel entrant'**
  String get callIncoming;

  /// No description provided for @callDialing.
  ///
  /// In fr, this message translates to:
  /// **'Appel en cours…'**
  String get callDialing;

  /// No description provided for @callConnecting.
  ///
  /// In fr, this message translates to:
  /// **'Connexion…'**
  String get callConnecting;

  /// No description provided for @callAnswer.
  ///
  /// In fr, this message translates to:
  /// **'Répondre'**
  String get callAnswer;

  /// No description provided for @callDecline.
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get callDecline;

  /// No description provided for @callHangUp.
  ///
  /// In fr, this message translates to:
  /// **'Raccrocher'**
  String get callHangUp;

  /// No description provided for @callKeypad.
  ///
  /// In fr, this message translates to:
  /// **'Clavier'**
  String get callKeypad;

  /// No description provided for @callKeypadHint.
  ///
  /// In fr, this message translates to:
  /// **'Poste ou nom'**
  String get callKeypadHint;

  /// No description provided for @callKeypadNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucun poste à ce numéro'**
  String get callKeypadNone;

  /// No description provided for @callMute.
  ///
  /// In fr, this message translates to:
  /// **'Couper le micro'**
  String get callMute;

  /// No description provided for @callSpeaker.
  ///
  /// In fr, this message translates to:
  /// **'Haut-parleur'**
  String get callSpeaker;

  /// No description provided for @callMinimize.
  ///
  /// In fr, this message translates to:
  /// **'Réduire'**
  String get callMinimize;

  /// No description provided for @callOpen.
  ///
  /// In fr, this message translates to:
  /// **'Revenir à l\'appel'**
  String get callOpen;

  /// No description provided for @callEnded.
  ///
  /// In fr, this message translates to:
  /// **'Appel terminé'**
  String get callEnded;

  /// No description provided for @callDeclined.
  ///
  /// In fr, this message translates to:
  /// **'Appel refusé'**
  String get callDeclined;

  /// No description provided for @callNoAnswer.
  ///
  /// In fr, this message translates to:
  /// **'Pas de réponse'**
  String get callNoAnswer;

  /// No description provided for @callBusy.
  ///
  /// In fr, this message translates to:
  /// **'Occupé : déjà en ligne'**
  String get callBusy;

  /// No description provided for @callCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Appel annulé'**
  String get callCancelled;

  /// No description provided for @callMissedFrom.
  ///
  /// In fr, this message translates to:
  /// **'Appel manqué de {name}'**
  String callMissedFrom(String name);

  /// No description provided for @callDeskMinister.
  ///
  /// In fr, this message translates to:
  /// **'Secrétariat du Ministre'**
  String get callDeskMinister;

  /// No description provided for @callDeskSg.
  ///
  /// In fr, this message translates to:
  /// **'Secrétariat du SG'**
  String get callDeskSg;

  /// No description provided for @callsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Le cabinet en un geste, sans téléphone.'**
  String get callsSubtitle;

  /// No description provided for @callsQuick.
  ///
  /// In fr, this message translates to:
  /// **'Appel rapide'**
  String get callsQuick;

  /// No description provided for @callsRecent.
  ///
  /// In fr, this message translates to:
  /// **'Récents'**
  String get callsRecent;

  /// No description provided for @callsEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun appel récent'**
  String get callsEmpty;

  /// No description provided for @callBack.
  ///
  /// In fr, this message translates to:
  /// **'Rappeler'**
  String get callBack;

  /// No description provided for @callOutgoing.
  ///
  /// In fr, this message translates to:
  /// **'Sortant'**
  String get callOutgoing;

  /// No description provided for @callIncomingShort.
  ///
  /// In fr, this message translates to:
  /// **'Entrant'**
  String get callIncomingShort;

  /// No description provided for @callMissedShort.
  ///
  /// In fr, this message translates to:
  /// **'Manqué'**
  String get callMissedShort;

  /// No description provided for @callsHint.
  ///
  /// In fr, this message translates to:
  /// **'Pour appeler quelqu\'un d\'autre, ouvrez sa fiche dans l\'annuaire.'**
  String get callsHint;

  /// No description provided for @sidebarCollapse.
  ///
  /// In fr, this message translates to:
  /// **'Replier le menu'**
  String get sidebarCollapse;

  /// No description provided for @sidebarExpand.
  ///
  /// In fr, this message translates to:
  /// **'Déplier le menu'**
  String get sidebarExpand;

  /// No description provided for @officeSgShort.
  ///
  /// In fr, this message translates to:
  /// **'SG'**
  String get officeSgShort;

  /// No description provided for @agendaViewList.
  ///
  /// In fr, this message translates to:
  /// **'Liste'**
  String get agendaViewList;

  /// No description provided for @agendaView.
  ///
  /// In fr, this message translates to:
  /// **'Affichage'**
  String get agendaView;

  /// No description provided for @agendaViewDay.
  ///
  /// In fr, this message translates to:
  /// **'Jour'**
  String get agendaViewDay;

  /// No description provided for @agendaViewWeek.
  ///
  /// In fr, this message translates to:
  /// **'Semaine'**
  String get agendaViewWeek;

  /// No description provided for @agendaFree.
  ///
  /// In fr, this message translates to:
  /// **'Libre · {duration}'**
  String agendaFree(String duration);

  /// No description provided for @agendaPreviousMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois précédent'**
  String get agendaPreviousMonth;

  /// No description provided for @agendaNextMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois suivant'**
  String get agendaNextMonth;

  /// No description provided for @previousDay.
  ///
  /// In fr, this message translates to:
  /// **'Jour précédent'**
  String get previousDay;

  /// No description provided for @nextDay.
  ///
  /// In fr, this message translates to:
  /// **'Jour suivant'**
  String get nextDay;

  /// No description provided for @settingsUnsavedShort.
  ///
  /// In fr, this message translates to:
  /// **'Modifications non enregistrées'**
  String get settingsUnsavedShort;

  /// No description provided for @navAccountsShort.
  ///
  /// In fr, this message translates to:
  /// **'Comptes'**
  String get navAccountsShort;

  /// No description provided for @loadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger\nVérifiez la connexion, puis réessayez.'**
  String get loadError;

  /// No description provided for @retry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get retry;

  /// No description provided for @navNow.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get navNow;

  /// No description provided for @navDecide.
  ///
  /// In fr, this message translates to:
  /// **'À décider'**
  String get navDecide;

  /// No description provided for @navShowAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout afficher'**
  String get navShowAll;

  /// No description provided for @navSimpleMode.
  ///
  /// In fr, this message translates to:
  /// **'Mode simple'**
  String get navSimpleMode;

  /// No description provided for @navShowAllHint.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les pages'**
  String get navShowAllHint;

  /// No description provided for @navSimpleHint.
  ///
  /// In fr, this message translates to:
  /// **'Revenir à l\'essentiel'**
  String get navSimpleHint;

  /// No description provided for @decideSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Tout ce qui attend votre décision, le plus urgent d\'abord.'**
  String get decideSubtitle;

  /// No description provided for @delegateToDesk.
  ///
  /// In fr, this message translates to:
  /// **'Confier au secrétariat'**
  String get delegateToDesk;

  /// No description provided for @delegateNoteHint.
  ///
  /// In fr, this message translates to:
  /// **'Un mot pour le secrétariat (facultatif)'**
  String get delegateNoteHint;

  /// No description provided for @delegateDone.
  ///
  /// In fr, this message translates to:
  /// **'Confié au secrétariat'**
  String get delegateDone;

  /// No description provided for @noticeDelegated.
  ///
  /// In fr, this message translates to:
  /// **'Le {head} vous confie : {title}'**
  String noticeDelegated(String head, String title);

  /// No description provided for @appointmentSaveFailed.
  ///
  /// In fr, this message translates to:
  /// **'Le rendez-vous n\'a pas été enregistré : le serveur l\'a refusé ({code}). Vérifiez la connexion ; si cela continue, les règles Firebase sont peut-être à recoller.'**
  String appointmentSaveFailed(String code);

  /// No description provided for @noticeAgendaAdded.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau rendez-vous dans votre agenda : {name}, {when}.'**
  String noticeAgendaAdded(String name, String when);

  /// No description provided for @noticeAgendaMoved.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous avec {name} déplacé du {from} au {to}.'**
  String noticeAgendaMoved(String name, String from, String to);

  /// No description provided for @noticeAgendaCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous avec {name} du {from} annulé.'**
  String noticeAgendaCancelled(String name, String from);

  /// No description provided for @lookTitle.
  ///
  /// In fr, this message translates to:
  /// **'Apparence'**
  String get lookTitle;

  /// No description provided for @lookAuto.
  ///
  /// In fr, this message translates to:
  /// **'Auto'**
  String get lookAuto;

  /// No description provided for @lookLight.
  ///
  /// In fr, this message translates to:
  /// **'Clair'**
  String get lookLight;

  /// No description provided for @lookNight.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get lookNight;

  /// No description provided for @lookDevice.
  ///
  /// In fr, this message translates to:
  /// **'Appareil'**
  String get lookDevice;

  /// No description provided for @lookAutoHint.
  ///
  /// In fr, this message translates to:
  /// **'Clair le jour, sombre de 19 h à 7 h.'**
  String get lookAutoHint;

  /// No description provided for @lookDeviceHint.
  ///
  /// In fr, this message translates to:
  /// **'Suit le mode sombre de l’appareil.'**
  String get lookDeviceHint;

  /// No description provided for @lookLightHint.
  ///
  /// In fr, this message translates to:
  /// **'Toujours clair.'**
  String get lookLightHint;

  /// No description provided for @lookNightHint.
  ///
  /// In fr, this message translates to:
  /// **'Toujours sombre, plus doux pour les yeux le soir.'**
  String get lookNightHint;

  /// No description provided for @loginTitle.
  ///
  /// In fr, this message translates to:
  /// **'Connexion'**
  String get loginTitle;

  /// No description provided for @loginShowcaseTitle.
  ///
  /// In fr, this message translates to:
  /// **'Le cabinet, en un coup d\'œil.'**
  String get loginShowcaseTitle;

  /// No description provided for @loginShowcaseBody.
  ///
  /// In fr, this message translates to:
  /// **'Agenda, visiteurs, parapheurs et appels : tout ce qui compte pour le Ministre, au bon moment.'**
  String get loginShowcaseBody;

  /// No description provided for @loginSecure.
  ///
  /// In fr, this message translates to:
  /// **'Connexion chiffrée · réservée au personnel du cabinet'**
  String get loginSecure;

  /// No description provided for @showPassword.
  ///
  /// In fr, this message translates to:
  /// **'Afficher le mot de passe'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In fr, this message translates to:
  /// **'Masquer le mot de passe'**
  String get hidePassword;

  /// No description provided for @loginSampleKicker.
  ///
  /// In fr, this message translates to:
  /// **'Prochain à entrer · 12 min'**
  String get loginSampleKicker;

  /// No description provided for @loginSampleTime.
  ///
  /// In fr, this message translates to:
  /// **'09:00 · Conseil de cabinet'**
  String get loginSampleTime;

  /// No description provided for @loginSampleSign.
  ///
  /// In fr, this message translates to:
  /// **'3 parapheurs à signer'**
  String get loginSampleSign;

  /// No description provided for @callLive.
  ///
  /// In fr, this message translates to:
  /// **'En communication'**
  String get callLive;

  /// No description provided for @callFrom.
  ///
  /// In fr, this message translates to:
  /// **'{name} vous appelle'**
  String callFrom(String name);

  /// No description provided for @callTo.
  ///
  /// In fr, this message translates to:
  /// **'Vous appelez {name}'**
  String callTo(String name);

  /// No description provided for @callLiveWith.
  ///
  /// In fr, this message translates to:
  /// **'En communication avec {name}'**
  String callLiveWith(String name);

  /// No description provided for @agendaViewMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois'**
  String get agendaViewMonth;

  /// No description provided for @previousMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois précédent'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois suivant'**
  String get nextMonth;

  /// No description provided for @agendaConflict.
  ///
  /// In fr, this message translates to:
  /// **'Ce créneau chevauche {name} ({time}).'**
  String agendaConflict(String name, String time);

  /// No description provided for @appointmentMovedTo.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous déplacé à {time}.'**
  String appointmentMovedTo(String time);

  /// No description provided for @agendaFilter.
  ///
  /// In fr, this message translates to:
  /// **'Filtrer par catégorie'**
  String get agendaFilter;

  /// No description provided for @agendaFilterAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout afficher'**
  String get agendaFilterAll;

  /// No description provided for @appointmentSoon.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous dans {minutes} min'**
  String appointmentSoon(int minutes);

  /// No description provided for @daySheetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Programme du jour'**
  String get daySheetTitle;

  /// No description provided for @daySheetPrint.
  ///
  /// In fr, this message translates to:
  /// **'Imprimer la journée'**
  String get daySheetPrint;

  /// No description provided for @daySheetFile.
  ///
  /// In fr, this message translates to:
  /// **'programme'**
  String get daySheetFile;

  /// No description provided for @daySheetColTime.
  ///
  /// In fr, this message translates to:
  /// **'Heure'**
  String get daySheetColTime;

  /// No description provided for @daySheetColSeen.
  ///
  /// In fr, this message translates to:
  /// **'Reçu'**
  String get daySheetColSeen;

  /// No description provided for @repeatLabel.
  ///
  /// In fr, this message translates to:
  /// **'Répéter'**
  String get repeatLabel;

  /// No description provided for @repeatNone.
  ///
  /// In fr, this message translates to:
  /// **'Une fois'**
  String get repeatNone;

  /// No description provided for @repeatDaily.
  ///
  /// In fr, this message translates to:
  /// **'Chaque jour ouvré'**
  String get repeatDaily;

  /// No description provided for @repeatWeekly.
  ///
  /// In fr, this message translates to:
  /// **'Chaque semaine'**
  String get repeatWeekly;

  /// No description provided for @repeatTimes.
  ///
  /// In fr, this message translates to:
  /// **'{n} fois'**
  String repeatTimes(int n);

  /// No description provided for @repeatCreated.
  ///
  /// In fr, this message translates to:
  /// **'{n} rendez-vous créés.'**
  String repeatCreated(int n);

  /// No description provided for @appointmentResized.
  ///
  /// In fr, this message translates to:
  /// **'Durée changée : {duration}.'**
  String appointmentResized(String duration);

  /// No description provided for @seriesCancelAll.
  ///
  /// In fr, this message translates to:
  /// **'Toute la série'**
  String get seriesCancelAll;

  /// No description provided for @seriesCancelOne.
  ///
  /// In fr, this message translates to:
  /// **'Celui-ci seulement'**
  String get seriesCancelOne;

  /// No description provided for @seriesCancelled.
  ///
  /// In fr, this message translates to:
  /// **'{n} rendez-vous annulés'**
  String seriesCancelled(int n);

  /// No description provided for @seriesApplyAll.
  ///
  /// In fr, this message translates to:
  /// **'Appliquer aux suivants de la série'**
  String get seriesApplyAll;

  /// No description provided for @seriesApplyAllHint.
  ///
  /// In fr, this message translates to:
  /// **'Nom, objet, lieu, catégorie et durée ; l\'heure de chacun ne change pas.'**
  String get seriesApplyAllHint;

  /// No description provided for @seriesBadge.
  ///
  /// In fr, this message translates to:
  /// **'Série'**
  String get seriesBadge;

  /// No description provided for @forgotPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oublié ?'**
  String get forgotPassword;

  /// No description provided for @resetSent.
  ///
  /// In fr, this message translates to:
  /// **'Si un compte existe pour {email}, un lien pour choisir un nouveau mot de passe vient d\'y être envoyé.'**
  String resetSent(String email);

  /// No description provided for @resetNeedsEmail.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez d\'abord votre e-mail, puis touchez « Mot de passe oublié ? ».'**
  String get resetNeedsEmail;

  /// No description provided for @tooManyTries.
  ///
  /// In fr, this message translates to:
  /// **'Trop d\'essais. Réessayez dans quelques minutes.'**
  String get tooManyTries;

  /// No description provided for @adminHomeSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'L\'état du système et du cabinet aujourd\'hui.'**
  String get adminHomeSubtitle;

  /// No description provided for @adminActiveAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Comptes'**
  String get adminActiveAccounts;

  /// No description provided for @adminPendingCodes.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Tous activés} =1{1 tablette en attente de code} other{{count} tablettes en attente de code}}'**
  String adminPendingCodes(int count);

  /// No description provided for @adminDevicesOnline.
  ///
  /// In fr, this message translates to:
  /// **'En ligne'**
  String get adminDevicesOnline;

  /// No description provided for @adminAllOnline.
  ///
  /// In fr, this message translates to:
  /// **'Tous en ligne'**
  String get adminAllOnline;

  /// No description provided for @adminOneOffline.
  ///
  /// In fr, this message translates to:
  /// **'{name} hors ligne'**
  String adminOneOffline(String name);

  /// No description provided for @adminModulesOn.
  ///
  /// In fr, this message translates to:
  /// **'Modules'**
  String get adminModulesOn;

  /// No description provided for @adminAllModules.
  ///
  /// In fr, this message translates to:
  /// **'Tous activés'**
  String get adminAllModules;

  /// No description provided for @adminModulesOffCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 désactivé} other{{count} désactivés}}'**
  String adminModulesOffCount(int count);

  /// No description provided for @adminLastBackup.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde'**
  String get adminLastBackup;

  /// No description provided for @adminBackupToday.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui, réussie'**
  String get adminBackupToday;

  /// No description provided for @adminBackupNone.
  ///
  /// In fr, this message translates to:
  /// **'Avec le serveur du ministère'**
  String get adminBackupNone;

  /// No description provided for @adminOffline.
  ///
  /// In fr, this message translates to:
  /// **'{count} hors ligne'**
  String adminOffline(int count);

  /// No description provided for @adminOneModuleOff.
  ///
  /// In fr, this message translates to:
  /// **'{name} désactivé'**
  String adminOneModuleOff(String name);

  /// No description provided for @adminRecentActivity.
  ///
  /// In fr, this message translates to:
  /// **'Activité récente'**
  String get adminRecentActivity;

  /// No description provided for @adminFullJournal.
  ///
  /// In fr, this message translates to:
  /// **'Journal complet'**
  String get adminFullJournal;

  /// No description provided for @adminCreateAccount.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get adminCreateAccount;

  /// No description provided for @moreActions.
  ///
  /// In fr, this message translates to:
  /// **'Plus d\'actions'**
  String get moreActions;

  /// No description provided for @roleCabinetDirector.
  ///
  /// In fr, this message translates to:
  /// **'Directeur de Cabinet'**
  String get roleCabinetDirector;

  /// No description provided for @auditAppointmentRestored.
  ///
  /// In fr, this message translates to:
  /// **'a rétabli un rendez-vous'**
  String get auditAppointmentRestored;

  /// No description provided for @auditSpeechAdded.
  ///
  /// In fr, this message translates to:
  /// **'a ajouté un discours'**
  String get auditSpeechAdded;

  /// No description provided for @auditSpeechRemoved.
  ///
  /// In fr, this message translates to:
  /// **'a retiré un discours'**
  String get auditSpeechRemoved;

  /// No description provided for @auditDecisionRemoved.
  ///
  /// In fr, this message translates to:
  /// **'a retiré une décision'**
  String get auditDecisionRemoved;

  /// No description provided for @auditFolderEdited.
  ///
  /// In fr, this message translates to:
  /// **'a modifié un parapheur'**
  String get auditFolderEdited;

  /// No description provided for @auditFolderReopened.
  ///
  /// In fr, this message translates to:
  /// **'a remis un parapheur à signer'**
  String get auditFolderReopened;

  /// No description provided for @auditFolderBrought.
  ///
  /// In fr, this message translates to:
  /// **'a apporté un parapheur'**
  String get auditFolderBrought;

  /// No description provided for @auditPermissionsChanged.
  ///
  /// In fr, this message translates to:
  /// **'a changé des autorisations'**
  String get auditPermissionsChanged;

  /// No description provided for @auditSecretChanged.
  ///
  /// In fr, this message translates to:
  /// **'a changé son code ou son mot de passe'**
  String get auditSecretChanged;

  /// No description provided for @auditSecretReset.
  ///
  /// In fr, this message translates to:
  /// **'a donné un nouveau code ou mot de passe'**
  String get auditSecretReset;

  /// No description provided for @auditEnrolmentCodeCreated.
  ///
  /// In fr, this message translates to:
  /// **'a créé un code de tablette'**
  String get auditEnrolmentCodeCreated;

  /// No description provided for @auditDeviceEnrolled.
  ///
  /// In fr, this message translates to:
  /// **'a activé une tablette'**
  String get auditDeviceEnrolled;

  /// No description provided for @auditDeviceRemoved.
  ///
  /// In fr, this message translates to:
  /// **'a retiré une tablette'**
  String get auditDeviceRemoved;

  /// No description provided for @categoryDetailLabel.
  ///
  /// In fr, this message translates to:
  /// **'Précisez la catégorie'**
  String get categoryDetailLabel;

  /// No description provided for @categoryDetailHint.
  ///
  /// In fr, this message translates to:
  /// **'Exemple : entrepreneur, voisin…'**
  String get categoryDetailHint;

  /// No description provided for @resetAskAdmin.
  ///
  /// In fr, this message translates to:
  /// **'Demandez un nouveau mot de passe au super-administrateur.'**
  String get resetAskAdmin;

  /// No description provided for @refusedStale.
  ///
  /// In fr, this message translates to:
  /// **'Quelqu\'un vient de modifier cet élément. Voici la version à jour, réessayez.'**
  String get refusedStale;

  /// No description provided for @refusedState.
  ///
  /// In fr, this message translates to:
  /// **'Cette action n\'est plus possible : l\'élément a changé.'**
  String get refusedState;

  /// No description provided for @refusedRights.
  ///
  /// In fr, this message translates to:
  /// **'Votre compte ne permet pas cette action.'**
  String get refusedRights;

  /// No description provided for @refusedOther.
  ///
  /// In fr, this message translates to:
  /// **'Le serveur a refusé cette action. Rien n\'a été enregistré.'**
  String get refusedOther;

  /// No description provided for @certificateError.
  ///
  /// In fr, this message translates to:
  /// **'Le certificat de ce serveur n\'est pas reconnu. Prévenez l\'informatique.'**
  String get certificateError;

  /// No description provided for @serverAddress.
  ///
  /// In fr, this message translates to:
  /// **'Adresse du serveur'**
  String get serverAddress;

  /// No description provided for @serverAddressHelp.
  ///
  /// In fr, this message translates to:
  /// **'Donnée par l\'informatique du ministère. Vide : la démonstration en ligne.'**
  String get serverAddressHelp;

  /// No description provided for @serverAddressHint.
  ///
  /// In fr, this message translates to:
  /// **'secretariat.culture.lan'**
  String get serverAddressHint;

  /// No description provided for @serverNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Aucun serveur Smart Secretariat à cette adresse.'**
  String get serverNotFound;

  /// No description provided for @serverNotPrivate.
  ///
  /// In fr, this message translates to:
  /// **'Une adresse hors du réseau du ministère doit commencer par https.'**
  String get serverNotPrivate;

  /// No description provided for @serverUnencrypted.
  ///
  /// In fr, this message translates to:
  /// **'Connexion non chiffrée : pour les essais seulement.'**
  String get serverUnencrypted;

  /// No description provided for @serverConnect.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter à ce serveur'**
  String get serverConnect;

  /// No description provided for @newEnrolmentCode.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau code de tablette'**
  String get newEnrolmentCode;

  /// No description provided for @newPassword.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe'**
  String get newPassword;

  /// No description provided for @newPin.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau code PIN'**
  String get newPin;

  /// No description provided for @secretReset.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau code enregistré. Donnez-le à la personne.'**
  String get secretReset;

  /// No description provided for @weakPin.
  ///
  /// In fr, this message translates to:
  /// **'Code trop simple. Évitez 1234 ou 0000.'**
  String get weakPin;

  /// No description provided for @signInWithEmail.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter avec un e-mail'**
  String get signInWithEmail;

  /// No description provided for @signInWithCode.
  ///
  /// In fr, this message translates to:
  /// **'Utiliser un code de tablette'**
  String get signInWithCode;

  /// No description provided for @accountKeys.
  ///
  /// In fr, this message translates to:
  /// **'Codes et mot de passe'**
  String get accountKeys;

  /// No description provided for @urgentPill.
  ///
  /// In fr, this message translates to:
  /// **'Urgent'**
  String get urgentPill;

  /// No description provided for @kindVisit.
  ///
  /// In fr, this message translates to:
  /// **'Visite'**
  String get kindVisit;

  /// No description provided for @kindMission.
  ///
  /// In fr, this message translates to:
  /// **'Mission'**
  String get kindMission;

  /// No description provided for @kindProtocol.
  ///
  /// In fr, this message translates to:
  /// **'Protocole'**
  String get kindProtocol;

  /// No description provided for @kindCeremony.
  ///
  /// In fr, this message translates to:
  /// **'Cérémonie'**
  String get kindCeremony;

  /// No description provided for @kindOutsideMeeting.
  ///
  /// In fr, this message translates to:
  /// **'Réunion extérieure'**
  String get kindOutsideMeeting;

  /// No description provided for @kindMeeting.
  ///
  /// In fr, this message translates to:
  /// **'Réunion'**
  String get kindMeeting;

  /// No description provided for @kindLabel.
  ///
  /// In fr, this message translates to:
  /// **'Type d\'événement'**
  String get kindLabel;

  /// No description provided for @eventNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouvel événement'**
  String get eventNew;

  /// No description provided for @eventEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l\'événement'**
  String get eventEdit;

  /// No description provided for @eventTitleLabel.
  ///
  /// In fr, this message translates to:
  /// **'Titre de l\'événement'**
  String get eventTitleLabel;

  /// No description provided for @errEventTitle.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez le titre de l\'événement'**
  String get errEventTitle;

  /// No description provided for @eventNotesLabel.
  ///
  /// In fr, this message translates to:
  /// **'Notes pour le cabinet (cortège, tenue…)'**
  String get eventNotesLabel;

  /// No description provided for @eventNotes.
  ///
  /// In fr, this message translates to:
  /// **'Notes'**
  String get eventNotes;

  /// No description provided for @speechWanted.
  ///
  /// In fr, this message translates to:
  /// **'Discours attendu'**
  String get speechWanted;

  /// No description provided for @speechWantedHint.
  ///
  /// In fr, this message translates to:
  /// **'Le rédacteur est prévenu, et le discours manquant est signalé.'**
  String get speechWantedHint;

  /// No description provided for @moduleSpeeches.
  ///
  /// In fr, this message translates to:
  /// **'Discours'**
  String get moduleSpeeches;

  /// No description provided for @navSpeeches.
  ///
  /// In fr, this message translates to:
  /// **'Discours'**
  String get navSpeeches;

  /// No description provided for @speechesSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Les prochains discours du {head}, prêts ou attendus'**
  String speechesSubtitle(String head);

  /// No description provided for @speechesToCome.
  ///
  /// In fr, this message translates to:
  /// **'À préparer'**
  String get speechesToCome;

  /// No description provided for @speechesReady.
  ///
  /// In fr, this message translates to:
  /// **'Prêts'**
  String get speechesReady;

  /// No description provided for @speechesNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucun discours attendu'**
  String get speechesNone;

  /// No description provided for @speechReady.
  ///
  /// In fr, this message translates to:
  /// **'Prêt'**
  String get speechReady;

  /// No description provided for @speechVersion.
  ///
  /// In fr, this message translates to:
  /// **'Version {n}'**
  String speechVersion(int n);

  /// No description provided for @speechMissing.
  ///
  /// In fr, this message translates to:
  /// **'Discours manquant'**
  String get speechMissing;

  /// No description provided for @speechRead.
  ///
  /// In fr, this message translates to:
  /// **'Lire le discours'**
  String get speechRead;

  /// No description provided for @speechSend.
  ///
  /// In fr, this message translates to:
  /// **'Déposer le discours'**
  String get speechSend;

  /// No description provided for @speechSendVersion.
  ///
  /// In fr, this message translates to:
  /// **'Déposer une nouvelle version'**
  String get speechSendVersion;

  /// No description provided for @speechBy.
  ///
  /// In fr, this message translates to:
  /// **'{name}, {when}'**
  String speechBy(String name, String when);

  /// No description provided for @speechVersions.
  ///
  /// In fr, this message translates to:
  /// **'Versions'**
  String get speechVersions;

  /// No description provided for @speechCurrent.
  ///
  /// In fr, this message translates to:
  /// **'Version actuelle'**
  String get speechCurrent;

  /// No description provided for @speechRemove.
  ///
  /// In fr, this message translates to:
  /// **'Retirer cette version'**
  String get speechRemove;

  /// No description provided for @speechRemoveConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Retirer « {name} » ? La version précédente redevient la version actuelle.'**
  String speechRemoveConfirm(String name);

  /// No description provided for @speechRemoved.
  ///
  /// In fr, this message translates to:
  /// **'Version retirée'**
  String get speechRemoved;

  /// No description provided for @speechNotPdf.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez un fichier PDF.'**
  String get speechNotPdf;

  /// No description provided for @speechTooLarge.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier est trop lourd ({max} au plus).'**
  String speechTooLarge(String max);

  /// No description provided for @speechSent.
  ///
  /// In fr, this message translates to:
  /// **'Discours déposé. Le cabinet est prévenu.'**
  String get speechSent;

  /// No description provided for @speechSending.
  ///
  /// In fr, this message translates to:
  /// **'Envoi du discours…'**
  String get speechSending;

  /// No description provided for @speechPick.
  ///
  /// In fr, this message translates to:
  /// **'Choisir le PDF'**
  String get speechPick;

  /// No description provided for @speechPickHint.
  ///
  /// In fr, this message translates to:
  /// **'Un fichier PDF, {max} au plus'**
  String speechPickHint(String max);

  /// No description provided for @speechOpenFailed.
  ///
  /// In fr, this message translates to:
  /// **'Ce discours n\'a pas pu être ouvert.'**
  String get speechOpenFailed;

  /// No description provided for @speechPage.
  ///
  /// In fr, this message translates to:
  /// **'Page {n} sur {total}'**
  String speechPage(int n, int total);

  /// No description provided for @speechPrint.
  ///
  /// In fr, this message translates to:
  /// **'Imprimer'**
  String get speechPrint;

  /// No description provided for @megabytes.
  ///
  /// In fr, this message translates to:
  /// **'{n} Mo'**
  String megabytes(String n);

  /// No description provided for @kilobytes.
  ///
  /// In fr, this message translates to:
  /// **'{n} Ko'**
  String kilobytes(int n);

  /// No description provided for @programmeOf.
  ///
  /// In fr, this message translates to:
  /// **'Programme du {head}'**
  String programmeOf(String head);

  /// No description provided for @programmeAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un événement'**
  String get programmeAdd;

  /// No description provided for @programmeBusy.
  ///
  /// In fr, this message translates to:
  /// **'Occupé'**
  String get programmeBusy;

  /// No description provided for @programmeEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Rien de prévu'**
  String get programmeEmpty;

  /// No description provided for @voiceInstruction.
  ///
  /// In fr, this message translates to:
  /// **'Instruction vocale'**
  String get voiceInstruction;

  /// No description provided for @voiceInstructionHint.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez, parlez, envoyez.'**
  String get voiceInstructionHint;

  /// No description provided for @voiceStart.
  ///
  /// In fr, this message translates to:
  /// **'Dicter l\'instruction'**
  String get voiceStart;

  /// No description provided for @voiceStartHint.
  ///
  /// In fr, this message translates to:
  /// **'Touchez, parlez, touchez encore. Trois minutes au plus.'**
  String get voiceStartHint;

  /// No description provided for @voiceStop.
  ///
  /// In fr, this message translates to:
  /// **'Arrêter'**
  String get voiceStop;

  /// No description provided for @clearDate.
  ///
  /// In fr, this message translates to:
  /// **'Effacer la date'**
  String get clearDate;

  /// No description provided for @searchPeople.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une personne'**
  String get searchPeople;

  /// No description provided for @voiceDiscard.
  ///
  /// In fr, this message translates to:
  /// **'Effacer l\'enregistrement'**
  String get voiceDiscard;

  /// No description provided for @voiceRefused.
  ///
  /// In fr, this message translates to:
  /// **'Le micro n\'est pas autorisé. Autorisez-le dans les réglages de l\'appareil.'**
  String get voiceRefused;

  /// No description provided for @voiceListen.
  ///
  /// In fr, this message translates to:
  /// **'Écouter'**
  String get voiceListen;

  /// No description provided for @voicePause.
  ///
  /// In fr, this message translates to:
  /// **'Pause'**
  String get voicePause;

  /// No description provided for @voiceFailed.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrement illisible. Touchez pour réessayer.'**
  String get voiceFailed;

  /// No description provided for @voiceAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un enregistrement'**
  String get voiceAdd;

  /// No description provided for @voiceNumber.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrement {n}'**
  String voiceNumber(int n);

  /// No description provided for @voiceDeleted.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrement effacé.'**
  String get voiceDeleted;

  /// No description provided for @voiceMore.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 autre enregistrement} other{{count} autres enregistrements}}'**
  String voiceMore(int count);

  /// No description provided for @instructionTitleOptional.
  ///
  /// In fr, this message translates to:
  /// **'Instruction écrite (facultatif)'**
  String get instructionTitleOptional;

  /// No description provided for @bringIn.
  ///
  /// In fr, this message translates to:
  /// **'Faire venir'**
  String get bringIn;

  /// No description provided for @bringInHint.
  ///
  /// In fr, this message translates to:
  /// **'Appeler tout de suite'**
  String get bringInHint;

  /// No description provided for @bringInPerson.
  ///
  /// In fr, this message translates to:
  /// **'Faire venir : {name}'**
  String bringInPerson(String name);

  /// No description provided for @bringInCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler l\'appel'**
  String get bringInCancel;

  /// No description provided for @bringInDesk.
  ///
  /// In fr, this message translates to:
  /// **'Secrétariat'**
  String get bringInDesk;

  /// No description provided for @reminderIn.
  ///
  /// In fr, this message translates to:
  /// **'Dans {n} min'**
  String reminderIn(int n);

  /// No description provided for @reminderNow.
  ///
  /// In fr, this message translates to:
  /// **'C\'est l\'heure'**
  String get reminderNow;

  /// No description provided for @reminderUntil.
  ///
  /// In fr, this message translates to:
  /// **'{time} · début dans'**
  String reminderUntil(String time);

  /// No description provided for @reminderOk.
  ///
  /// In fr, this message translates to:
  /// **'Compris'**
  String get reminderOk;

  /// No description provided for @reminderSnooze.
  ///
  /// In fr, this message translates to:
  /// **'Rappeler dans 5 min'**
  String get reminderSnooze;

  /// No description provided for @noticeSpeechAdded.
  ///
  /// In fr, this message translates to:
  /// **'Discours déposé pour « {event} », {when}'**
  String noticeSpeechAdded(String event, String when);

  /// No description provided for @noticeSpeechMissing.
  ///
  /// In fr, this message translates to:
  /// **'Le discours de « {event} » n\'est pas arrivé, {when}'**
  String noticeSpeechMissing(String event, String when);

  /// No description provided for @soundsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Sons des alertes'**
  String get soundsTitle;

  /// No description provided for @soundsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Un son pour chaque type d\'alerte. Ce choix vous suit sur tous vos appareils.'**
  String get soundsSubtitle;

  /// No description provided for @soundsOf.
  ///
  /// In fr, this message translates to:
  /// **'Son : {alert}'**
  String soundsOf(String alert);

  /// No description provided for @soundTry.
  ///
  /// In fr, this message translates to:
  /// **'Essayer'**
  String get soundTry;

  /// No description provided for @alertVip.
  ///
  /// In fr, this message translates to:
  /// **'Diplomates et VIP'**
  String get alertVip;

  /// No description provided for @alertUrgent.
  ///
  /// In fr, this message translates to:
  /// **'Tout ce qui est urgent'**
  String get alertUrgent;

  /// No description provided for @alertMeeting.
  ///
  /// In fr, this message translates to:
  /// **'Rappel de réunion'**
  String get alertMeeting;

  /// No description provided for @alertProtocol.
  ///
  /// In fr, this message translates to:
  /// **'Missions et protocole'**
  String get alertProtocol;

  /// No description provided for @alertSummons.
  ///
  /// In fr, this message translates to:
  /// **'Faire venir et convocations'**
  String get alertSummons;

  /// No description provided for @alertCall.
  ///
  /// In fr, this message translates to:
  /// **'Appels'**
  String get alertCall;

  /// No description provided for @alertFolder.
  ///
  /// In fr, this message translates to:
  /// **'Parapheurs'**
  String get alertFolder;

  /// No description provided for @alertUpdate.
  ///
  /// In fr, this message translates to:
  /// **'Autres nouvelles'**
  String get alertUpdate;

  /// No description provided for @soundSoft.
  ///
  /// In fr, this message translates to:
  /// **'Doux'**
  String get soundSoft;

  /// No description provided for @soundCrystal.
  ///
  /// In fr, this message translates to:
  /// **'Cristal'**
  String get soundCrystal;

  /// No description provided for @soundMarimba.
  ///
  /// In fr, this message translates to:
  /// **'Marimba'**
  String get soundMarimba;

  /// No description provided for @soundCarillon.
  ///
  /// In fr, this message translates to:
  /// **'Carillon'**
  String get soundCarillon;

  /// No description provided for @soundStrings.
  ///
  /// In fr, this message translates to:
  /// **'Cordes'**
  String get soundStrings;

  /// No description provided for @soundCall.
  ///
  /// In fr, this message translates to:
  /// **'Sonnerie'**
  String get soundCall;

  /// No description provided for @soundUrgent.
  ///
  /// In fr, this message translates to:
  /// **'Pressant'**
  String get soundUrgent;

  /// No description provided for @soundSilent.
  ///
  /// In fr, this message translates to:
  /// **'Silencieux'**
  String get soundSilent;

  /// No description provided for @grantsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Droits'**
  String get grantsTitle;

  /// No description provided for @grantsFor.
  ///
  /// In fr, this message translates to:
  /// **'Ce que {name} peut faire en plus de sa fonction'**
  String grantsFor(String name);

  /// No description provided for @grantProtocol.
  ///
  /// In fr, this message translates to:
  /// **'Missions et protocole'**
  String get grantProtocol;

  /// No description provided for @grantProtocolHint.
  ///
  /// In fr, this message translates to:
  /// **'Ajoute des événements au programme. Voit les autres rendez-vous comme « Occupé ».'**
  String get grantProtocolHint;

  /// No description provided for @grantSpeeches.
  ///
  /// In fr, this message translates to:
  /// **'Discours'**
  String get grantSpeeches;

  /// No description provided for @grantSpeechesHint.
  ///
  /// In fr, this message translates to:
  /// **'Dépose et lit les discours. Ne voit que les événements qui en demandent un.'**
  String get grantSpeechesHint;

  /// No description provided for @grantsSaved.
  ///
  /// In fr, this message translates to:
  /// **'Autorisations enregistrées'**
  String get grantsSaved;

  /// No description provided for @attachedSg.
  ///
  /// In fr, this message translates to:
  /// **'Travaille auprès du SG'**
  String get attachedSg;

  /// No description provided for @attachedSgHint.
  ///
  /// In fr, this message translates to:
  /// **'Le SG peut le faire venir en un geste.'**
  String get attachedSgHint;

  /// No description provided for @moduleSpeechesBody.
  ///
  /// In fr, this message translates to:
  /// **'Les discours en PDF, attachés aux événements du programme.'**
  String get moduleSpeechesBody;

  /// No description provided for @bringInShort.
  ///
  /// In fr, this message translates to:
  /// **'Appeler'**
  String get bringInShort;

  /// No description provided for @programmeBusyAt.
  ///
  /// In fr, this message translates to:
  /// **'Occupé, {range}'**
  String programmeBusyAt(String range);

  /// No description provided for @agendaConflictBusy.
  ///
  /// In fr, this message translates to:
  /// **'Ce créneau est déjà pris ({time}).'**
  String agendaConflictBusy(String time);

  /// No description provided for @homeVisitors.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{visiteur} other{visiteurs}}'**
  String homeVisitors(int count);

  /// No description provided for @homeUrgentOf.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{aucun urgent} one{dont 1 urgent} other{dont {count} urgents}}'**
  String homeUrgentOf(int count);

  /// No description provided for @homeDoneOf.
  ///
  /// In fr, this message translates to:
  /// **'sur {total} faites'**
  String homeDoneOf(int total);

  /// No description provided for @homeInsDetail.
  ///
  /// In fr, this message translates to:
  /// **'{late} en retard · {validate} à valider'**
  String homeInsDetail(int late, int validate);

  /// No description provided for @homeDueWeek.
  ///
  /// In fr, this message translates to:
  /// **'Échéances de la semaine'**
  String get homeDueWeek;

  /// No description provided for @homeAppointments.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Agenda} one{1 rendez-vous} other{{count} rendez-vous}}'**
  String homeAppointments(int count);

  /// No description provided for @postToConfirm.
  ///
  /// In fr, this message translates to:
  /// **'À confirmer'**
  String get postToConfirm;

  /// No description provided for @postsToConfirm.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{1 poste à confirmer} other{{count} postes à confirmer}}'**
  String postsToConfirm(int count);

  /// No description provided for @servicesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Services'**
  String get servicesTitle;

  /// No description provided for @postLabel.
  ///
  /// In fr, this message translates to:
  /// **'Poste officiel'**
  String get postLabel;

  /// No description provided for @speechTitle.
  ///
  /// In fr, this message translates to:
  /// **'Discours'**
  String get speechTitle;

  /// No description provided for @removeContact.
  ///
  /// In fr, this message translates to:
  /// **'Retirer ce contact'**
  String get removeContact;

  /// No description provided for @agendaViewYear.
  ///
  /// In fr, this message translates to:
  /// **'Année'**
  String get agendaViewYear;

  /// No description provided for @previousYear.
  ///
  /// In fr, this message translates to:
  /// **'Année précédente'**
  String get previousYear;

  /// No description provided for @nextYear.
  ///
  /// In fr, this message translates to:
  /// **'Année suivante'**
  String get nextYear;

  /// No description provided for @bigScreen.
  ///
  /// In fr, this message translates to:
  /// **'Grand écran'**
  String get bigScreen;

  /// No description provided for @bigScreenHint.
  ///
  /// In fr, this message translates to:
  /// **'Des boîtes que vous placez vous-même'**
  String get bigScreenHint;

  /// No description provided for @bigScreenLeave.
  ///
  /// In fr, this message translates to:
  /// **'Accueil habituel'**
  String get bigScreenLeave;

  /// No description provided for @bigScreenLeaveHint.
  ///
  /// In fr, this message translates to:
  /// **'Avec le menu sur le côté'**
  String get bigScreenLeaveHint;

  /// No description provided for @boardEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get boardEdit;

  /// No description provided for @boardEditTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l\'écran'**
  String get boardEditTitle;

  /// No description provided for @boardEditHint.
  ///
  /// In fr, this message translates to:
  /// **'Glissez une boîte pour la déplacer. Tirez son coin pour changer sa taille.'**
  String get boardEditHint;

  /// No description provided for @boardDone.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get boardDone;

  /// No description provided for @boardAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get boardAdd;

  /// No description provided for @boardAddTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une boîte'**
  String get boardAddTitle;

  /// No description provided for @boardShown.
  ///
  /// In fr, this message translates to:
  /// **'Affichée'**
  String get boardShown;

  /// No description provided for @boardUndo.
  ///
  /// In fr, this message translates to:
  /// **'Revenir en arrière'**
  String get boardUndo;

  /// No description provided for @boardReset.
  ///
  /// In fr, this message translates to:
  /// **'Disposition d\'origine'**
  String get boardReset;

  /// No description provided for @boardMore.
  ///
  /// In fr, this message translates to:
  /// **'Autres actions'**
  String get boardMore;

  /// No description provided for @boardPages.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les pages'**
  String get boardPages;

  /// No description provided for @boardMenu.
  ///
  /// In fr, this message translates to:
  /// **'Options de la boîte {name}'**
  String boardMenu(String name);

  /// No description provided for @boardHide.
  ///
  /// In fr, this message translates to:
  /// **'Retirer de l\'écran'**
  String get boardHide;

  /// No description provided for @boardHideNamed.
  ///
  /// In fr, this message translates to:
  /// **'Retirer {name}'**
  String boardHideNamed(String name);

  /// No description provided for @boardResize.
  ///
  /// In fr, this message translates to:
  /// **'Changer la taille de {name}'**
  String boardResize(String name);

  /// No description provided for @boardSmall.
  ///
  /// In fr, this message translates to:
  /// **'Petite'**
  String get boardSmall;

  /// No description provided for @boardMedium.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne'**
  String get boardMedium;

  /// No description provided for @boardLarge.
  ///
  /// In fr, this message translates to:
  /// **'Grande'**
  String get boardLarge;

  /// No description provided for @boardLeft.
  ///
  /// In fr, this message translates to:
  /// **'Déplacer à gauche'**
  String get boardLeft;

  /// No description provided for @boardRight.
  ///
  /// In fr, this message translates to:
  /// **'Déplacer à droite'**
  String get boardRight;

  /// No description provided for @boardUp.
  ///
  /// In fr, this message translates to:
  /// **'Monter'**
  String get boardUp;

  /// No description provided for @boardDown.
  ///
  /// In fr, this message translates to:
  /// **'Descendre'**
  String get boardDown;

  /// No description provided for @boardEmpty.
  ///
  /// In fr, this message translates to:
  /// **'L\'écran est vide. Ajoutez une première boîte.'**
  String get boardEmpty;

  /// No description provided for @boardOpen.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir {name}'**
  String boardOpen(String name);

  /// No description provided for @boxNow.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get boxNow;

  /// No description provided for @boxNowAbout.
  ///
  /// In fr, this message translates to:
  /// **'La personne reçue, le prochain visiteur ou le prochain rendez-vous'**
  String get boxNowAbout;

  /// No description provided for @boxDecideAbout.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui attend votre signature ou votre réponse'**
  String get boxDecideAbout;

  /// No description provided for @boxToday.
  ///
  /// In fr, this message translates to:
  /// **'Programme du jour'**
  String get boxToday;

  /// No description provided for @boxTodayAbout.
  ///
  /// In fr, this message translates to:
  /// **'Les rendez-vous et réunions d\'aujourd\'hui'**
  String get boxTodayAbout;

  /// No description provided for @boxWaitingAbout.
  ///
  /// In fr, this message translates to:
  /// **'Qui attend, et depuis quand'**
  String get boxWaitingAbout;

  /// No description provided for @boxWaitingNone.
  ///
  /// In fr, this message translates to:
  /// **'Personne n\'attend'**
  String get boxWaitingNone;

  /// No description provided for @boxPeopleAbout.
  ///
  /// In fr, this message translates to:
  /// **'Appeler un collaborateur dans votre bureau'**
  String get boxPeopleAbout;

  /// No description provided for @boxVoiceAbout.
  ///
  /// In fr, this message translates to:
  /// **'Dicter une instruction à voix haute'**
  String get boxVoiceAbout;

  /// No description provided for @boxClock.
  ///
  /// In fr, this message translates to:
  /// **'Horloge'**
  String get boxClock;

  /// No description provided for @boxClockAbout.
  ///
  /// In fr, this message translates to:
  /// **'L\'heure et la date, lisibles de loin'**
  String get boxClockAbout;

  /// No description provided for @boxNext.
  ///
  /// In fr, this message translates to:
  /// **'Jours à venir'**
  String get boxNext;

  /// No description provided for @boxNextAbout.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui vous attend après aujourd\'hui'**
  String get boxNextAbout;

  /// No description provided for @boxNextNone.
  ///
  /// In fr, this message translates to:
  /// **'Rien de prévu'**
  String get boxNextNone;

  /// No description provided for @boxMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois'**
  String get boxMonth;

  /// No description provided for @boxMonthAbout.
  ///
  /// In fr, this message translates to:
  /// **'Le calendrier du mois, avec les jours chargés'**
  String get boxMonthAbout;

  /// No description provided for @boxInstructions.
  ///
  /// In fr, this message translates to:
  /// **'Instructions en cours'**
  String get boxInstructions;

  /// No description provided for @boxInstructionsAbout.
  ///
  /// In fr, this message translates to:
  /// **'Où en sont vos instructions, les retards d\'abord'**
  String get boxInstructionsAbout;

  /// No description provided for @boxInstructionsNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucune instruction en cours'**
  String get boxInstructionsNone;

  /// No description provided for @devicesOfTotal.
  ///
  /// In fr, this message translates to:
  /// **'{online} sur {total}'**
  String devicesOfTotal(int online, int total);

  /// No description provided for @accountYou.
  ///
  /// In fr, this message translates to:
  /// **'Vous'**
  String get accountYou;

  /// No description provided for @copyCode.
  ///
  /// In fr, this message translates to:
  /// **'Copier le code'**
  String get copyCode;

  /// No description provided for @codeCopied.
  ///
  /// In fr, this message translates to:
  /// **'Code copié'**
  String get codeCopied;

  /// No description provided for @priorityHint.
  ///
  /// In fr, this message translates to:
  /// **'5 passe en premier dans la salle d’attente.'**
  String get priorityHint;

  /// No description provided for @needsDetailLabel.
  ///
  /// In fr, this message translates to:
  /// **'Préciser à la main'**
  String get needsDetailLabel;

  /// No description provided for @needsDetailHint.
  ///
  /// In fr, this message translates to:
  /// **'L’accueil écrit qui est le visiteur, comme pour « Autre ».'**
  String get needsDetailHint;

  /// No description provided for @folderDetailTitle.
  ///
  /// In fr, this message translates to:
  /// **'Parapheur'**
  String get folderDetailTitle;

  /// No description provided for @audienceDetailTitle.
  ///
  /// In fr, this message translates to:
  /// **'Audience'**
  String get audienceDetailTitle;

  /// No description provided for @instructionDetailTitle.
  ///
  /// In fr, this message translates to:
  /// **'Instruction'**
  String get instructionDetailTitle;

  /// No description provided for @wishedTimes.
  ///
  /// In fr, this message translates to:
  /// **'Moments souhaités'**
  String get wishedTimes;

  /// No description provided for @errVoice.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrez l\'instruction, ou écrivez-la.'**
  String get errVoice;

  /// No description provided for @errInstruction.
  ///
  /// In fr, this message translates to:
  /// **'Écrivez l\'instruction.'**
  String get errInstruction;

  /// No description provided for @errRecipients.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez au moins une personne.'**
  String get errRecipients;

  /// No description provided for @personHideHint.
  ///
  /// In fr, this message translates to:
  /// **'Masquée, la personne disparaît de l\'annuaire ; rien n\'est supprimé.'**
  String get personHideHint;

  /// No description provided for @spokenName.
  ///
  /// In fr, this message translates to:
  /// **'Commande vocale'**
  String get spokenName;

  /// No description provided for @moduleSpoken.
  ///
  /// In fr, this message translates to:
  /// **'Commande vocale'**
  String get moduleSpoken;

  /// No description provided for @moduleSpokenBody.
  ///
  /// In fr, this message translates to:
  /// **'Le Ministre et le SG donnent leurs ordres en parlant, en français.'**
  String get moduleSpokenBody;

  /// No description provided for @spokenOpen.
  ///
  /// In fr, this message translates to:
  /// **'Parler'**
  String get spokenOpen;

  /// No description provided for @spokenAsk.
  ///
  /// In fr, this message translates to:
  /// **'Que voulez-vous faire ?'**
  String get spokenAsk;

  /// No description provided for @spokenListening.
  ///
  /// In fr, this message translates to:
  /// **'Je vous écoute'**
  String get spokenListening;

  /// No description provided for @spokenHint.
  ///
  /// In fr, this message translates to:
  /// **'Dites par exemple'**
  String get spokenHint;

  /// No description provided for @spokenTyped.
  ///
  /// In fr, this message translates to:
  /// **'Écrivez votre demande'**
  String get spokenTyped;

  /// No description provided for @spokenStop.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai fini de parler'**
  String get spokenStop;

  /// No description provided for @spokenAgain.
  ///
  /// In fr, this message translates to:
  /// **'Parler encore'**
  String get spokenAgain;

  /// No description provided for @spokenConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer'**
  String get spokenConfirm;

  /// No description provided for @spokenNow.
  ///
  /// In fr, this message translates to:
  /// **'Maintenant'**
  String get spokenNow;

  /// No description provided for @spokenIn.
  ///
  /// In fr, this message translates to:
  /// **'Dans {n} s'**
  String spokenIn(int n);

  /// No description provided for @spokenCheck.
  ///
  /// In fr, this message translates to:
  /// **'C\'est bien cela ?'**
  String get spokenCheck;

  /// No description provided for @spokenWhich.
  ///
  /// In fr, this message translates to:
  /// **'Lequel ?'**
  String get spokenWhich;

  /// No description provided for @spokenHeard.
  ///
  /// In fr, this message translates to:
  /// **'« {text} »'**
  String spokenHeard(String text);

  /// No description provided for @spokenUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Je n\'ai pas compris'**
  String get spokenUnknown;

  /// No description provided for @spokenUnknownHint.
  ///
  /// In fr, this message translates to:
  /// **'Essayez une de ces phrases.'**
  String get spokenUnknownHint;

  /// No description provided for @spokenAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout ce que vous pouvez dire'**
  String get spokenAll;

  /// No description provided for @spokenRefused.
  ///
  /// In fr, this message translates to:
  /// **'Le micro n\'est pas autorisé'**
  String get spokenRefused;

  /// No description provided for @spokenRefusedHint.
  ///
  /// In fr, this message translates to:
  /// **'Autorisez-le dans les réglages, ou écrivez votre demande.'**
  String get spokenRefusedHint;

  /// No description provided for @spokenOffline.
  ///
  /// In fr, this message translates to:
  /// **'La voix n\'est pas disponible'**
  String get spokenOffline;

  /// No description provided for @spokenOfflineHint.
  ///
  /// In fr, this message translates to:
  /// **'Il faut une connexion internet. Vous pouvez écrire votre demande.'**
  String get spokenOfflineHint;

  /// No description provided for @spokenSilence.
  ///
  /// In fr, this message translates to:
  /// **'Je n\'ai rien entendu'**
  String get spokenSilence;

  /// No description provided for @spokenSilenceHint.
  ///
  /// In fr, this message translates to:
  /// **'Touchez le micro et parlez plus près.'**
  String get spokenSilenceHint;

  /// No description provided for @spokenNone.
  ///
  /// In fr, this message translates to:
  /// **'La voix n\'existe pas sur ce navigateur'**
  String get spokenNone;

  /// No description provided for @spokenNoneHint.
  ///
  /// In fr, this message translates to:
  /// **'Utilisez Chrome, ou écrivez votre demande.'**
  String get spokenNoneHint;

  /// No description provided for @spokenOff.
  ///
  /// In fr, this message translates to:
  /// **'Cette fonction n\'est pas activée'**
  String get spokenOff;

  /// No description provided for @spokenCall.
  ///
  /// In fr, this message translates to:
  /// **'Appeler'**
  String get spokenCall;

  /// No description provided for @spokenSummon.
  ///
  /// In fr, this message translates to:
  /// **'Faire venir'**
  String get spokenSummon;

  /// No description provided for @spokenSummonUrgent.
  ///
  /// In fr, this message translates to:
  /// **'Faire venir, urgent'**
  String get spokenSummonUrgent;

  /// No description provided for @spokenSummonNow.
  ///
  /// In fr, this message translates to:
  /// **'Faire venir tout de suite'**
  String get spokenSummonNow;

  /// No description provided for @spokenWithdraw.
  ///
  /// In fr, this message translates to:
  /// **'Annuler la convocation'**
  String get spokenWithdraw;

  /// No description provided for @spokenAdmit.
  ///
  /// In fr, this message translates to:
  /// **'Faire entrer'**
  String get spokenAdmit;

  /// No description provided for @spokenFinish.
  ///
  /// In fr, this message translates to:
  /// **'Terminer la visite'**
  String get spokenFinish;

  /// No description provided for @spokenAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Vous serez disponible'**
  String get spokenAvailable;

  /// No description provided for @spokenUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Vous serez indisponible'**
  String get spokenUnavailable;

  /// No description provided for @spokenAvailableHint.
  ///
  /// In fr, this message translates to:
  /// **'Le secrétariat fait entrer les visiteurs.'**
  String get spokenAvailableHint;

  /// No description provided for @spokenUnavailableHint.
  ///
  /// In fr, this message translates to:
  /// **'Seules les arrivées VIP et diplomates vous seront signalées.'**
  String get spokenUnavailableHint;

  /// No description provided for @spokenAdd.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau rendez-vous'**
  String get spokenAdd;

  /// No description provided for @spokenMove.
  ///
  /// In fr, this message translates to:
  /// **'Déplacer le rendez-vous'**
  String get spokenMove;

  /// No description provided for @spokenCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler le rendez-vous'**
  String get spokenCancel;

  /// No description provided for @spokenDecline.
  ///
  /// In fr, this message translates to:
  /// **'Refuser la demande'**
  String get spokenDecline;

  /// No description provided for @spokenAccept.
  ///
  /// In fr, this message translates to:
  /// **'Accepter la demande'**
  String get spokenAccept;

  /// No description provided for @spokenInstruct.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle instruction'**
  String get spokenInstruct;

  /// No description provided for @spokenBring.
  ///
  /// In fr, this message translates to:
  /// **'Demander le dossier'**
  String get spokenBring;

  /// No description provided for @spokenFrom.
  ///
  /// In fr, this message translates to:
  /// **'Au lieu de {when}'**
  String spokenFrom(String when);

  /// No description provided for @spokenPickTime.
  ///
  /// In fr, this message translates to:
  /// **'Choisir l\'heure'**
  String get spokenPickTime;

  /// No description provided for @spokenDue.
  ///
  /// In fr, this message translates to:
  /// **'Pour {when}'**
  String spokenDue(String when);

  /// No description provided for @spokenDoneSummon.
  ///
  /// In fr, this message translates to:
  /// **'{name} est prévenu'**
  String spokenDoneSummon(String name);

  /// No description provided for @spokenDoneAdmit.
  ///
  /// In fr, this message translates to:
  /// **'Le secrétariat fait entrer {name}'**
  String spokenDoneAdmit(String name);

  /// No description provided for @spokenDoneFinish.
  ///
  /// In fr, this message translates to:
  /// **'Visite terminée'**
  String get spokenDoneFinish;

  /// No description provided for @spokenDoneWithdraw.
  ///
  /// In fr, this message translates to:
  /// **'Convocation annulée'**
  String get spokenDoneWithdraw;

  /// No description provided for @spokenDoneAdd.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous ajouté'**
  String get spokenDoneAdd;

  /// No description provided for @spokenDoneMove.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous déplacé'**
  String get spokenDoneMove;

  /// No description provided for @spokenDoneCancel.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous annulé'**
  String get spokenDoneCancel;

  /// No description provided for @spokenDoneDecline.
  ///
  /// In fr, this message translates to:
  /// **'Demande refusée'**
  String get spokenDoneDecline;

  /// No description provided for @spokenDoneInstruct.
  ///
  /// In fr, this message translates to:
  /// **'Instruction envoyée'**
  String get spokenDoneInstruct;

  /// No description provided for @spokenDoneBring.
  ///
  /// In fr, this message translates to:
  /// **'Le secrétariat apporte le dossier'**
  String get spokenDoneBring;

  /// No description provided for @spokenDoneAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes disponible'**
  String get spokenDoneAvailable;

  /// No description provided for @spokenDoneUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes indisponible'**
  String get spokenDoneUnavailable;

  /// No description provided for @spokenNoPerson.
  ///
  /// In fr, this message translates to:
  /// **'Je ne trouve pas cette personne'**
  String get spokenNoPerson;

  /// No description provided for @spokenNoWaiting.
  ///
  /// In fr, this message translates to:
  /// **'Personne n\'attend'**
  String get spokenNoWaiting;

  /// No description provided for @spokenNoVisit.
  ///
  /// In fr, this message translates to:
  /// **'Aucune visite en cours'**
  String get spokenNoVisit;

  /// No description provided for @spokenNoAppointment.
  ///
  /// In fr, this message translates to:
  /// **'Je ne trouve pas ce rendez-vous'**
  String get spokenNoAppointment;

  /// No description provided for @spokenNoRequest.
  ///
  /// In fr, this message translates to:
  /// **'Aucune demande à ce nom'**
  String get spokenNoRequest;

  /// No description provided for @spokenNoFolder.
  ///
  /// In fr, this message translates to:
  /// **'Je ne trouve pas ce dossier'**
  String get spokenNoFolder;

  /// No description provided for @spokenNoSummon.
  ///
  /// In fr, this message translates to:
  /// **'Aucune convocation en cours'**
  String get spokenNoSummon;

  /// No description provided for @spokenNoTime.
  ///
  /// In fr, this message translates to:
  /// **'À quelle heure ?'**
  String get spokenNoTime;

  /// No description provided for @spokenNoWhat.
  ///
  /// In fr, this message translates to:
  /// **'Que faut-il lui dire ?'**
  String get spokenNoWhat;

  /// No description provided for @spokenNoTimeHint.
  ///
  /// In fr, this message translates to:
  /// **'Dites aussi la nouvelle heure.'**
  String get spokenNoTimeHint;

  /// No description provided for @spokenNoWhatHint.
  ///
  /// In fr, this message translates to:
  /// **'Dites le nom, puis ce qu\'il faut faire.'**
  String get spokenNoWhatHint;

  /// No description provided for @spokenNoHint.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez le nom et réessayez.'**
  String get spokenNoHint;

  /// No description provided for @spokenCannotSummon.
  ///
  /// In fr, this message translates to:
  /// **'{name} ne peut pas être convoqué'**
  String spokenCannotSummon(String name);

  /// No description provided for @spokenClash.
  ///
  /// In fr, this message translates to:
  /// **'C\'est l\'heure de la prière du vendredi'**
  String get spokenClash;

  /// No description provided for @spokenWaiting.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Personne n\'attend} =1{1 personne attend} other{{count} personnes attendent}}'**
  String spokenWaiting(int count);

  /// No description provided for @spokenNext.
  ///
  /// In fr, this message translates to:
  /// **'Prochain rendez-vous'**
  String get spokenNext;

  /// No description provided for @spokenNextNone.
  ///
  /// In fr, this message translates to:
  /// **'Plus de rendez-vous prévu'**
  String get spokenNextNone;

  /// No description provided for @spokenDayNone.
  ///
  /// In fr, this message translates to:
  /// **'Rien de prévu'**
  String get spokenDayNone;

  /// No description provided for @spokenSign.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Rien à signer} =1{1 dossier à signer} other{{count} dossiers à signer}}'**
  String spokenSign(int count);

  /// No description provided for @spokenTasks.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune instruction en cours} =1{1 instruction en cours} other{{count} instructions en cours}}'**
  String spokenTasks(int count);

  /// No description provided for @spokenLeft.
  ///
  /// In fr, this message translates to:
  /// **'dans {time}'**
  String spokenLeft(String time);

  /// No description provided for @spokenSee.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir'**
  String get spokenSee;

  /// No description provided for @spokenMore.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{et 1 autre} other{et {count} autres}}'**
  String spokenMore(int count);

  /// No description provided for @spokenPeople.
  ///
  /// In fr, this message translates to:
  /// **'Personnes et visiteurs'**
  String get spokenPeople;

  /// No description provided for @spokenAgenda.
  ///
  /// In fr, this message translates to:
  /// **'Agenda'**
  String get spokenAgenda;

  /// No description provided for @spokenWork.
  ///
  /// In fr, this message translates to:
  /// **'Travail'**
  String get spokenWork;

  /// No description provided for @spokenMoveAround.
  ///
  /// In fr, this message translates to:
  /// **'Se déplacer'**
  String get spokenMoveAround;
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
