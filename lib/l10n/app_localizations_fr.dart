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
}
