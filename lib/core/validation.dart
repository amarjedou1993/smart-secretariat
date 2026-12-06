import '../l10n/app_localizations.dart';

final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// The message for an e-mail field: empty, then badly formed. Null if fine.
String? emailError(AppLocalizations l, String? v) {
  final t = v?.trim() ?? '';
  if (t.isEmpty) return l.errEmailEmpty;
  if (!_email.hasMatch(t)) return l.invalidEmail;
  return null;
}
