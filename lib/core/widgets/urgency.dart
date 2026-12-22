import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../features/reception/reception_ui.dart'
    show CategoryPill, categoryColor, categoryIcon, categoryName;
import '../../l10n/app_localizations.dart';
import '../theme/phosphor.dart';
import '../theme/tokens.dart';
import 'app_shell.dart' show Pill;
import 'segmented.dart';

/// « Normale | Urgente », the same everywhere something can be urgent.
class UrgencyChoice extends StatelessWidget {
  const UrgencyChoice({
    super.key,
    required this.urgent,
    required this.onChanged,
  });
  final bool urgent;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.urgencyLabel, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: Space.s),
        Segmented<bool>(
          value: urgent,
          segments: [
            Segment(false, l.urgencyNormal, icon: PhosphorIconsBold.bell),
            Segment(
              true,
              l.urgencyUrgent,
              icon: PhosphorIconsBold.warningCircle,
            ),
          ],
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// The mark of what cannot wait. Never shown for the normal: calm by
/// default.
class UrgentPill extends StatelessWidget {
  const UrgentPill({super.key});

  @override
  Widget build(BuildContext context) => Pill(
    label: AppLocalizations.of(context).urgentPill,
    icon: PhosphorIconsBold.warningCircle,
    color: Palette.urgent,
    filled: true,
  );
}

String eventKindName(AppLocalizations l, EventKind k) => switch (k) {
  EventKind.visit => l.kindVisit,
  EventKind.mission => l.kindMission,
  EventKind.protocol => l.kindProtocol,
  EventKind.ceremony => l.kindCeremony,
  EventKind.outsideMeeting => l.kindOutsideMeeting,
};

IconData eventKindIcon(EventKind? k) => switch (k) {
  EventKind.visit => PhosphorIconsBold.user,
  EventKind.mission => PhosphorIconsBold.airplaneTilt,
  EventKind.protocol => PhosphorIconsBold.flag,
  EventKind.ceremony => PhosphorIconsBold.confetti,
  EventKind.outsideMeeting => PhosphorIconsBold.handshake,
  null => PhosphorIconsBold.usersFour,
};

/// Missions and ceremonies wear one colour of their own in the agenda.
Color eventKindColor(EventKind? k) =>
    k == null || k == EventKind.visit ? Palette.muted : Palette.info;

/// What an appointment is, in one word, one colour and one icon: the
/// visitor's category, or the kind of event.
String appointmentTypeName(
  BuildContext context,
  Appointment a,
  VisitorCategory? c,
) => a.kind.isVisit
    ? categoryName(context, c, detail: a.categoryDetail)
    : eventKindName(AppLocalizations.of(context), a.kind);

Color appointmentColor(Appointment a, VisitorCategory? c) =>
    a.kind.isVisit ? categoryColor(c) : eventKindColor(a.kind);

IconData appointmentIcon(Appointment a, VisitorCategory? c) =>
    a.kind.isVisit ? categoryIcon(c) : eventKindIcon(a.kind);

class AppointmentPill extends StatelessWidget {
  const AppointmentPill({super.key, required this.appointment, this.category});
  final Appointment appointment;
  final VisitorCategory? category;

  @override
  Widget build(BuildContext context) => appointment.kind.isVisit
      ? CategoryPill(category: category, detail: appointment.categoryDetail)
      : EventKindPill(appointment.kind);
}

class EventKindPill extends StatelessWidget {
  const EventKindPill(this.kind, {super.key});

  /// Null: a meeting.
  final EventKind? kind;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Pill(
      label: kind == null ? l.kindMeeting : eventKindName(l, kind!),
      icon: eventKindIcon(kind),
      color: eventKindColor(kind),
    );
  }
}
