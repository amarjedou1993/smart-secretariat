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
  String get signInSubtitle => 'Connectez-vous pour gérer l\'annuaire, l\'agenda et les écrans.';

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
  String get welcomeBody => 'Les fondations sont prêtes. L\'annuaire du personnel arrive à la phase 1.';

  @override
  String sunArcLabel(String time) {
    return 'Course du soleil, $time';
  }

  @override
  String get demoHint => 'Démo : code 1234';

  @override
  String get notAuthorized => 'Ce compte n\'a pas encore accès au tableau de bord.';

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
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count personnes', one: '1 personne', zero: 'Aucune personne');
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
  String get categoryInUse => 'Impossible : des personnes sont encore dans cette catégorie.';

  @override
  String get moveUp => 'Monter';

  @override
  String get moveDown => 'Descendre';

  @override
  String get saved => 'Enregistré.';

  @override
  String get photoError => 'Cette image n\'a pas pu être lue. Essayez une photo JPG ou PNG.';
}
