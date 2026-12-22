import '../data/repositories.dart' show ServerFailure;
import '../l10n/app_localizations.dart';

/// Why the ministry's server did not do it, said plainly.
String refusalText(AppLocalizations l, ServerFailure e) => switch (e.code) {
  'network' => l.networkError,
  'certificate' => l.certificateError,
  'stale' => l.refusedStale,
  'wrong-state' || 'not-found' || 'conflict' => l.refusedState,
  'not-authorized' || 'signed-out' => l.refusedRights,
  _ => l.refusedOther,
};

extension WhenRefused<T> on Future<T> {
  /// A form that waits for the server is freed when the server says no, so
  /// that the person can correct it and try again. The app says why.
  Future<T> whenRefused(void Function() free) async {
    try {
      return await this;
    } on Object {
      free();
      rethrow;
    }
  }
}
