import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import 'calls.dart';
import 'folders.dart';
import 'meetings.dart';
import 'reception.dart';
import 'providers.dart' show currentUserProvider;
import 'speeches.dart' show missingSpeechesProvider;
import 'staff.dart';
import 'summons.dart';

/// A counter next to a navigation entry: how many things wait there, and
/// whether one of them is urgent (red instead of gold).
typedef NavCount = ({int count, bool urgent});

/// What waits behind each page, for the sidebar and the phone tabs.
final navCountsProvider = Provider<Map<String, NavCount>>((ref) {
  final now = ref.watch(minuteProvider);
  final missed = ref.watch(missedCallsProvider);
  final folders = ref.watch(waitingFoldersProvider);
  final audiences = ref.watch(pendingAudiencesProvider);
  final instructions = ref.watch(instructionsProvider).value ?? const [];
  final waiting = ref.watch(waitingVisitsProvider);
  final summons = ref.watch(officeSummonsProvider).value ?? const [];
  final photos = ref.watch(photoRequestsProvider).value ?? const [];
  final meetings = ref.watch(visibleMeetingsProvider);
  final myInstructions = ref.watch(myInstructionsProvider).value ?? const [];
  final toValidate = instructions
      .where((i) => i.status == InstructionStatus.done)
      .length;
  final late = instructions
      .where((i) => i.isOpen && i.dueAt != null && i.dueAt!.isBefore(now))
      .length;
  final meetingsLeft = meetings
      .where(
        (m) =>
            !m.cancelled &&
            m.start.year == now.year &&
            m.start.month == now.month &&
            m.start.day == now.day &&
            m.start.add(Duration(minutes: m.minutes)).isAfter(now),
      )
      .length;
  // One's own space: what is to be done, and the calls to answer.
  final me = ref.watch(currentUserProvider.select((u) => u.value?.personId));
  final myOpen =
      myInstructions.where((i) => i.isOpen).length +
      (ref.watch(todaySummonsProvider).value ?? const [])
          .where((s) => s.isOpen && s.toPersonId == me)
          .length;
  final missing = ref.watch(missingSpeechesProvider);
  // The minister's single inbox: what the three lists above wait on him for.
  final decide = folders.length + audiences.length + toValidate;
  return {
    '/decide': (
      count: decide,
      urgent:
          folders.any((f) => f.priority == FolderPriority.veryUrgent) ||
          audiences.any((r) => r.urgent),
    ),
    '/folders': (
      count: folders.length,
      urgent: folders.any(
        (f) => f.priority == FolderPriority.veryUrgent || f.isLate(now),
      ),
    ),
    '/audiences': (
      count: audiences.length,
      urgent: audiences.any((r) => r.urgent),
    ),
    '/instructions': (count: toValidate + late, urgent: late > 0),
    '/visitors': (count: waiting.length, urgent: false),
    '/summons': (
      count: summons.where((s) => s.isOpen).length,
      urgent: summons.any(
        (s) => s.isOpen && s.urgency == SummonUrgency.immediate,
      ),
    ),
    '/meetings': (count: meetingsLeft, urgent: false),
    '/speeches': (count: missing.length, urgent: missing.any((e) => e.urgent)),
    '/calls': (count: missed.length, urgent: missed.isNotEmpty),
    '/admin/directory': (count: photos.length, urgent: false),
    if (myOpen > 0) '/me': (count: myOpen, urgent: false),
  };
});
