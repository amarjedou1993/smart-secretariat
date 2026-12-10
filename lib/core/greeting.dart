import '../l10n/app_localizations.dart';

/// « Bonjour » until 18:00 in French; in Arabic « مساء الخير » from
/// noon, as people say it. One rule for every greeting in the app.
String greetingFor(AppLocalizations l, DateTime now) =>
    now.hour < (l.localeName.startsWith('ar') ? 12 : 18)
    ? l.goodMorning
    : l.goodEvening;
