import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../features/reception/reception_ui.dart'
    show CategoryPill, categoryColor, categoryIcon, categoryName;
import 'boxes.dart' show FormLabel;
import '../../l10n/app_localizations.dart';
import '../theme/app_icons.dart';
import '../theme/scheme.dart' show BoxTone;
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
        FormLabel(l.urgencyLabel),
        const Padding(padding: EdgeInsets.only(top: 10.5)),
        Segmented<bool>(
          value: urgent,
          segments: [
            Segment(false, l.urgencyNormal, icon: AppIcons.bell),
            Segment(true, l.urgencyUrgent, icon: AppIcons.warningCircle),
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
    icon: AppIcons.warningCircle,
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
  EventKind.visit => AppIcons.user,
  EventKind.mission => AppIcons.airplaneTilt,
  EventKind.protocol => AppIcons.flag,
  EventKind.ceremony => AppIcons.confetti,
  EventKind.outsideMeeting => AppIcons.handshake,
  null => AppIcons.usersFour,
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

/// The same colour as a plain surface, without letters on it: a stripe.
Color appointmentFill(Appointment a, VisitorCategory? c) =>
    !a.kind.isVisit && a.kind != EventKind.visit
    ? BoxTone.progress.fill
    : switch (a.kind.isVisit ? c?.alert : null) {
        AlertStyle.special => BoxTone.people.fill,
        AlertStyle.priority => BoxTone.instructions.fill,
        _ => BoxTone.past.fill,
      };

IconData appointmentIcon(Appointment a, VisitorCategory? c) =>
    a.kind.isVisit ? categoryIcon(c) : eventKindIcon(a.kind);

class AppointmentPill extends StatelessWidget {
  const AppointmentPill({
    super.key,
    required this.appointment,
    this.category,
    this.wash = .12,
  });

  /// How strong its colour is behind the word.
  final double wash;
  final Appointment appointment;
  final VisitorCategory? category;

  @override
  Widget build(BuildContext context) => appointment.kind.isVisit
      ? CategoryPill(
          category: category,
          detail: appointment.categoryDetail,
          wash: wash,
        )
      : EventKindPill(appointment.kind, wash: wash);
}

class EventKindPill extends StatelessWidget {
  const EventKindPill(this.kind, {super.key, this.wash = .12});
  final double wash;

  /// Null: a meeting.
  final EventKind? kind;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Pill(
      label: kind == null ? l.kindMeeting : eventKindName(l, kind!),
      icon: eventKindIcon(kind),
      color: eventKindColor(kind),
      wash: wash,
    );
  }
}
