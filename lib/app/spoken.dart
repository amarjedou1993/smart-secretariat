import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import '../features/spoken/orders.dart';
import 'admin.dart';
import 'folders.dart';
import 'providers.dart';
import 'reception.dart';
import 'staff.dart';
import 'summons.dart';

/// How far ahead a spoken « lundi » or « le 12 janvier » finds an
/// appointment.
const _daysAhead = 31;

/// « Parler »: for the Minister and the SG, unless the ministry switched it
/// off.
final maySpeakProvider = Provider<bool>((ref) {
  final role = ref.watch(currentUserProvider.select((u) => u.value?.role));
  return (role?.isPrincipal ?? false) &&
      ref.watch(moduleOnProvider(AppModule.spoken));
});

/// The office's appointments from today on, only while someone speaks.
final spokenAgendaProvider = StreamProvider.autoDispose<List<Appointment>>((
  ref,
) {
  final from = ref.watch(todayProvider).value;
  if (from == null) return const Stream.empty();
  return ref
      .watch(agendaRepositoryProvider)
      .watchRange(
        ref.watch(hostIdProvider),
        from,
        from.add(const Duration(days: _daysAhead)),
      );
});

/// What the office has at this moment, for a sentence to speak of.
final spokenWorldProvider = Provider.autoDispose<World>((ref) {
  final (id, role) = ref.watch(
    currentUserProvider.select((u) => (u.value?.personId, u.value?.role)),
  );
  final people = ref.watch(staffPeopleProvider).value ?? const <Person>[];
  return World(
    now: ref.watch(minuteProvider),
    office: ref.watch(officeProvider),
    me: id == null || id.isEmpty
        ? people.where((p) => p.role == role).firstOrNull?.id
        : id,
    people: people,
    visits: ref.watch(todayVisitsProvider).value ?? const [],
    appointments: ref.watch(spokenAgendaProvider).value ?? const [],
    requests: ref.watch(audiencesProvider).value ?? const [],
    folders: ref.watch(foldersProvider).value ?? const [],
    summons: ref.watch(officeSummonsProvider).value ?? const [],
    categories: ref.watch(visitorCategoriesProvider).value ?? const [],
  );
});

/// The page where the same thing is done by touch; null: always there.
String? spokenPageOf(Order o) => switch (o) {
  CallOrder() => '/calls',
  InstructOrder() || DictateOrder() => '/instructions',
  BringOrder() => '/folders',
  AnswerOrder() => '/audiences',
  OpenOrder(:final path) => path,
  ListOrder(list: SpokenList.sign) => '/folders',
  ListOrder(list: SpokenList.instructions) => '/instructions',
  _ => null,
};
