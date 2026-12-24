import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/reception.dart';
import '../../app/staff.dart';
import '../../core/photo.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';
import '../staff/staff_ui.dart' show PresenceDot;
import '../summons/bring_in.dart' show deskNameOf;
import 'orders.dart';

/// Draws who or what an order is about, large on its own or in a list.
typedef Picture = Widget Function(double size);

/// An order as one sees it: what will be done, to whom, and when.
class Face {
  const Face({
    this.verb = '',
    required this.icon,
    required this.color,
    required this.title,
    this.lines = const [],
    this.picture,
    this.sentence = false,
  });

  /// « Appeler », « Faire entrer »…
  final String verb;
  final IconData icon;
  final Color color;
  final String title;
  final List<String> lines;
  final Picture? picture;

  /// Something to read again rather than a name.
  final bool sentence;
}

Picture _tile(IconData icon, Color color) =>
    (size) => IconBadge(icon, color: color, size: size > 60 ? 52 : 40);

/// Someone of the ministry, with where they are.
Widget portraitOf(Person p, Presence? presence, double size) => Stack(
  clipBehavior: Clip.none,
  children: [
    // The photo takes a moment the first time: the initials wait under it.
    for (final photo in {null, photoProvider(p.photoUrl)})
      GoldAvatar(
        initials: p.initials,
        size: size,
        letters: size > 60 ? 28 : 14,
        photo: photo,
      ),
    if (presence != null)
      PositionedDirectional(
        end: size > 60 ? 2 : -1,
        bottom: size > 60 ? 2 : -1,
        child: PresenceDot(presence, size: size > 60 ? 18 : 13),
      ),
  ],
);

/// A visitor: their photo, else their category.
Widget visitorPicture(String? photo, VisitorCategory? c, double size) =>
    photo == null || photo.isEmpty
    ? IconBadge(
        categoryIcon(c),
        color: categoryColor(c),
        size: size > 60 ? 52 : 40,
      )
    : SizedBox.square(
        dimension: size,
        child: PersonPortrait(
          name: '',
          initials: '',
          radius: size > 60 ? 24 : 12,
          photo: photoProvider(photo),
        ),
      );

Face faceOf(BuildContext context, WidgetRef ref, Order o) {
  final l = AppLocalizations.of(context);
  final ar = isArabic(context);
  final categories = ref.watch(visitorCategoryMapProvider);
  final presence = ref.watch(presenceProvider).value ?? const {};
  final people = ref.watch(staffPeopleProvider).value ?? const <Person>[];

  Picture portrait(Person p) =>
      (size) => portraitOf(p, presence[p.id], size);
  Picture visitor(String? category, [String? photo]) =>
      (size) => visitorPicture(photo, categories[category], size);
  Face who(String verb, IconData icon, Color color, Target to) => switch (to) {
    Desk(:final office) => Face(
      verb: verb,
      icon: icon,
      color: color,
      title: deskNameOf(l, office),
      picture: _tile(AppIcons.desk, BoxTone.people.ink),
    ),
    Someone(:final person) => Face(
      verb: verb,
      icon: icon,
      color: color,
      title: person.fullName,
      lines: [ar ? person.titleAr : person.titleFr],
      picture: portrait(person),
    ),
  };
  Picture event(Appointment a) => a.kind.isVisit
      ? visitor(a.categoryId)
      : _tile(AppIcons.calendarBlank, BoxTone.agenda.ink);

  switch (o) {
    case CallOrder(:final to):
      return who(l.spokenCall, AppIconsFill.phone, Palette.ok, to);
    case SummonOrder(:final to, :final urgency):
      return who(
        switch (urgency) {
          SummonUrgency.normal => l.spokenSummon,
          SummonUrgency.urgent => l.spokenSummonUrgent,
          SummonUrgency.immediate => l.spokenSummonNow,
        },
        AppIconsFill.bellRinging,
        urgency == SummonUrgency.normal ? BoxTone.people.ink : Palette.urgent,
        to,
      );
    case WithdrawOrder(:final summon):
      final p = people.where((p) => p.id == summon.toPersonId).firstOrNull;
      return p != null
          ? who(l.spokenWithdraw, AppIcons.prohibit, Palette.urgent, Someone(p))
          : Face(
              verb: l.spokenWithdraw,
              icon: AppIcons.prohibit,
              color: Palette.urgent,
              title: summon.toName,
            );
    case AdmitOrder(:final visit) || FinishOrder(:final visit):
      final enter = o is AdmitOrder;
      return Face(
        verb: enter ? l.spokenAdmit : l.spokenFinish,
        icon: enter ? AppIcons.signIn : AppIconsFill.checkCircle,
        color: Palette.ok,
        title: visit.visitorName,
        lines: _some([visit.organisation, visit.purpose]),
        picture: visitor(visit.categoryId, visit.photo),
      );
    case AvailableOrder(:final on):
      final icon = on ? AppIconsFill.handWaving : AppIconsFill.moon;
      final color = on ? Palette.ok : Palette.violet;
      return Face(
        icon: icon,
        color: color,
        title: on ? l.spokenAvailable : l.spokenUnavailable,
        lines: [on ? l.spokenAvailableHint : l.spokenUnavailableHint],
        picture: _tile(icon, color),
      );
    case AddOrder():
      return Face(
        verb: l.spokenAdd,
        icon: AppIcons.calendarPlus,
        color: BoxTone.agenda.ink,
        title: o.name,
        lines: _some([
          if (o.start case final start?)
            facts([
              dayAndTime(context, start),
              duration(l, Duration(minutes: o.minutes)),
            ])
          else if (o.day case final day?)
            longDay(context, day),
          o.subject,
        ]),
        picture: visitor(o.categoryId),
      );
    case MoveOrder(:final appointment, :final start):
      final from = appointment.start;
      return Face(
        verb: l.spokenMove,
        icon: AppIconsFill.clockCounterClockwise,
        color: BoxTone.agenda.ink,
        title: appointment.visitorName,
        lines: [
          dayAndTime(context, start),
          l.spokenFrom(
            DateUtils.isSameDay(start, from)
                ? hm(context, from)
                : dayAndTime(context, from),
          ),
        ],
        picture: event(appointment),
      );
    case CancelOrder(:final appointment):
      return Face(
        verb: l.spokenCancel,
        icon: AppIconsFill.calendarX,
        color: Palette.urgent,
        title: appointment.visitorName,
        lines: [dayAndTime(context, appointment.start)],
        picture: event(appointment),
      );
    case AnswerOrder(:final request, :final accept):
      final p = people.where((p) => p.id == request.fromPersonId).firstOrNull;
      return Face(
        verb: accept ? l.spokenAccept : l.spokenDecline,
        icon: accept ? AppIconsFill.handWaving : AppIcons.prohibit,
        color: accept ? BoxTone.people.ink : Palette.urgent,
        title: request.fromName,
        lines: [request.subject],
        picture: p == null ? null : portrait(p),
      );
    case InstructOrder(:final to, :final title, :final due):
      return Face(
        verb: l.spokenInstruct,
        icon: AppIconsFill.clipboardText,
        color: BoxTone.instructions.ink,
        title: title,
        sentence: true,
        lines: _some([
          to.map((p) => p.fullName).join(ar ? '، ' : ', '),
          if (due != null) l.spokenDue(dayAndTime(context, due)),
        ]),
        picture: to.length == 1 ? portrait(to.single) : null,
      );
    case BringOrder(:final folder):
      return Face(
        verb: l.spokenBring,
        icon: AppIconsFill.signature,
        color: BoxTone.folders.ink,
        title: folder.subject,
        sentence: true,
        lines: [folder.fromName(ar)],
        picture: _tile(AppIcons.signature, BoxTone.folders.ink),
      );
    default:
      return Face(
        icon: AppIcons.calendarBlank,
        color: Palette.muted,
        title: '',
      );
  }
}

List<String> _some(List<String?> lines) => [
  for (final x in lines)
    if (x != null && x.trim().isNotEmpty) x,
];
