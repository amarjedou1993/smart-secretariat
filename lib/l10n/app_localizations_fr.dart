// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'Smart Secretariat';

  @override
  String get ministryName => 'Ministère de la Culture';

  @override
  String get cabinetOfMinister => 'Cabinet du Ministre de la Culture';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageArabic => 'العربية';

  @override
  String get enterPin => 'Entrez votre code personnel';

  @override
  String get wrongPin => 'Code incorrect, réessayez';

  @override
  String get deletePinDigit => 'Effacer un chiffre';

  @override
  String pinDigitsEntered(int count) {
    return '$count chiffres saisis sur 4';
  }

  @override
  String get signInTitle => 'Administration';

  @override
  String get signInSubtitle =>
      'Connectez-vous pour gérer l\'annuaire, l\'agenda et les écrans.';

  @override
  String get emailLabel => 'Adresse e-mail';

  @override
  String get passwordLabel => 'Mot de passe';

  @override
  String get signInButton => 'Se connecter';

  @override
  String get signInError => 'E-mail ou mot de passe incorrect';

  @override
  String get signOut => 'Se déconnecter';

  @override
  String welcomeTitle(String name) {
    return 'Bienvenue, $name';
  }

  @override
  String get welcomeBody =>
      'Les fondations sont prêtes. L\'annuaire du personnel arrive à la phase 1.';

  @override
  String sunArcLabel(String time) {
    return 'Course du soleil, $time';
  }

  @override
  String get demoHint => 'Démo : code 1234';

  @override
  String get notAuthorized =>
      'Ce compte n\'a pas encore accès au tableau de bord.';

  @override
  String get directoryTitle => 'Annuaire';

  @override
  String get openDirectory => 'Ouvrir l\'annuaire';

  @override
  String get searchHint => 'Rechercher un nom, une fonction, une direction';

  @override
  String get allCategories => 'Tous';

  @override
  String get noResults => 'Aucune personne ne correspond à cette recherche.';

  @override
  String peopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes',
      one: '1 personne',
      zero: 'Aucune personne',
    );
    return '$_temp0';
  }

  @override
  String get officeLabel => 'Bureau';

  @override
  String get extensionLabel => 'Poste';

  @override
  String get close => 'Fermer';

  @override
  String get back => 'Retour';

  @override
  String get manageDirectory => 'Gérer l\'annuaire';

  @override
  String get peopleTab => 'Personnes';

  @override
  String get categoriesTab => 'Catégories';

  @override
  String get addPerson => 'Ajouter une personne';

  @override
  String get editPerson => 'Modifier la fiche';

  @override
  String get fullNameLabel => 'Nom complet';

  @override
  String get titleFrLabel => 'Fonction (français)';

  @override
  String get titleArLabel => 'Fonction (arabe)';

  @override
  String get categoryLabel => 'Catégorie';

  @override
  String get directorateLabel => 'Direction';

  @override
  String get noneOption => 'Aucune';

  @override
  String get choosePhoto => 'Choisir une photo';

  @override
  String get removePhoto => 'Retirer la photo';

  @override
  String get save => 'Enregistrer';

  @override
  String get cancel => 'Annuler';

  @override
  String get edit => 'Modifier';

  @override
  String get activeLabel => 'Visible dans l\'annuaire';

  @override
  String get requiredField => 'Champ obligatoire';

  @override
  String get addCategory => 'Ajouter une catégorie';

  @override
  String get editCategory => 'Modifier la catégorie';

  @override
  String get nameFrLabel => 'Nom (français)';

  @override
  String get nameArLabel => 'Nom (arabe)';

  @override
  String get deleteCategory => 'Supprimer';

  @override
  String get categoryInUse =>
      'Impossible : des personnes sont encore dans cette catégorie.';

  @override
  String get moveUp => 'Monter';

  @override
  String get moveDown => 'Descendre';

  @override
  String get saved => 'Enregistré.';

  @override
  String get photoError =>
      'Cette image n\'a pas pu être lue. Essayez une photo JPG ou PNG.';

  @override
  String get enrolTitle => 'Attribuer cette tablette';

  @override
  String get enrolSubtitle =>
      'Saisissez le code d\'attribution affiché dans le tableau de bord (Comptes).';

  @override
  String get enrolCodeLabel => 'Code d\'attribution';

  @override
  String get enrolButton => 'Attribuer';

  @override
  String get wrongCode => 'Code inconnu. Vérifiez-le dans le tableau de bord.';

  @override
  String get networkError => 'Pas de connexion au serveur. Réessayez.';

  @override
  String get notThisPerson => 'Ce n\'est pas vous ? Changer de personne';

  @override
  String get accountsTitle => 'Comptes et rôles';

  @override
  String get manageAccounts => 'Comptes et rôles';

  @override
  String get addAccount => 'Créer un compte';

  @override
  String get accountKindDevice => 'Tablette (code PIN)';

  @override
  String get accountKindDashboard => 'Tableau de bord (e-mail)';

  @override
  String get personLabel => 'Personne de l\'annuaire';

  @override
  String get roleLabel => 'Rôle';

  @override
  String get pinLabel => 'Code PIN (4 chiffres)';

  @override
  String get pinFormat => '4 chiffres';

  @override
  String get displayNameLabel => 'Nom affiché';

  @override
  String get temporaryPasswordLabel => 'Mot de passe (8 caractères minimum)';

  @override
  String get emailInUse => 'Cette adresse e-mail a déjà un compte.';

  @override
  String get weakPassword => 'Mot de passe trop court (8 caractères minimum).';

  @override
  String get invalidEmail => 'Adresse e-mail invalide.';

  @override
  String enrolmentCodeIs(String code) {
    return 'Code d\'attribution : $code';
  }

  @override
  String get enrolmentHelp =>
      'Sur la tablette, ouvrez l\'application et saisissez ce code une seule fois.';

  @override
  String get revoke => 'Retirer l\'accès';

  @override
  String revokeConfirm(String name) {
    return 'Retirer l\'accès de $name ? Le compte ne pourra plus se connecter.';
  }

  @override
  String get roleMinister => 'Ministre';

  @override
  String get roleSecretariat => 'Secrétariat';

  @override
  String get roleReception => 'Accueil';

  @override
  String get roleSecretaryGeneral => 'Secrétaire général';

  @override
  String get roleDirector => 'Directeur';

  @override
  String get roleDeputyDirector => 'Directeur adjoint';

  @override
  String get roleAdviser => 'Conseiller';

  @override
  String get roleChargeDeMission => 'Chargé de mission';

  @override
  String get roleSuperAdmin => 'Super-administrateur';

  @override
  String get navHome => 'Accueil';

  @override
  String get navDirectory => 'Annuaire';

  @override
  String get navManageDirectory => 'Gérer l\'annuaire';

  @override
  String get navAccounts => 'Comptes et rôles';

  @override
  String get goodMorning => 'Bonjour';

  @override
  String get goodEvening => 'Bonsoir';

  @override
  String get homeSubtitle => 'Voici l\'essentiel du cabinet aujourd\'hui.';

  @override
  String get statPeople => 'Personnes dans l\'annuaire';

  @override
  String get statCategories => 'Catégories';

  @override
  String get statAccounts => 'Comptes actifs';

  @override
  String get statTablets => 'Tablettes attribuées';

  @override
  String get quickAccess => 'Accès rapide';

  @override
  String get quickDirectoryBody =>
      'Trouver un responsable, son bureau et son poste.';

  @override
  String get quickManageBody =>
      'Ajouter une personne, une photo, une catégorie.';

  @override
  String get quickAccountsBody =>
      'Créer un compte, attribuer une tablette, changer un rôle.';

  @override
  String get recentlyAdded => 'Dans l\'annuaire';

  @override
  String get seeAll => 'Tout voir';

  @override
  String get directorySubtitle =>
      'Les responsables du ministère, par catégorie.';

  @override
  String get manageSubtitle =>
      'Tenez l\'annuaire à jour : personnes, photos et catégories.';

  @override
  String get accountsSubtitle =>
      'Qui peut se connecter, sur quel appareil et avec quel rôle.';

  @override
  String get colPerson => 'Personne';

  @override
  String get colFunction => 'Fonction';

  @override
  String get colCategory => 'Catégorie';

  @override
  String get colDirectorate => 'Direction';

  @override
  String get colStatus => 'Statut';

  @override
  String get colActions => 'Actions';

  @override
  String get colType => 'Accès';

  @override
  String get colRole => 'Rôle';

  @override
  String get colCode => 'Code tablette';

  @override
  String get statusVisible => 'Visible';

  @override
  String get statusHidden => 'Masqué';

  @override
  String get filterSearchPeople => 'Filtrer par nom ou fonction';

  @override
  String get filterSearchAccounts => 'Filtrer par nom ou e-mail';

  @override
  String get menu => 'Menu';
}
