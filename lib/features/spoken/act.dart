import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/calls.dart';
import '../../app/folders.dart';
import '../../app/reception.dart';
import '../../app/speeches.dart' show callTargetsProvider;
import '../../app/staff.dart';
import '../../app/summons.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../summons/bring_in.dart' show deskNameOf;
import 'orders.dart';

/// Carries out an order, exactly as its button would, and gives the sentence
/// that says so; null: another screen says it.
Future<String?> carryOut(WidgetRef ref, AppLocalizations l, Order o) async {
  switch (o) {
    case CallOrder(:final to):
      final (line, name) = switch (to) {
        Desk(:final office) => (deskLine(office), deskNameOf(l, office)),
        Someone(:final person) => (person.id, person.fullName),
      };
      // The call has its own screen, and lasts longer than this panel.
      ref
          .read(callControllerProvider.notifier)
          .call(line: line, name: name)
          .ignore();
      return null;
    case SummonOrder(:final to, :final urgency):
      final service = ref.read(summonServiceProvider);
      switch (to) {
        case Desk(:final office):
          final desk = deskNameOf(l, office);
          await service.call(null, deskName: desk);
          return l.spokenDoneSummon(desk);
        case Someone(:final person):
          final oneTap =
              urgency == SummonUrgency.normal &&
              ref
                  .read(callTargetsProvider)
                  .any((t) => t.person?.id == person.id);
          await (oneTap
              ? service.call(person, deskName: person.fullName)
              : service.send(person, urgency: urgency));
          return l.spokenDoneSummon(person.fullName);
      }
    case WithdrawOrder(:final summon):
      await ref.read(summonServiceProvider).withdraw(summon);
      return l.spokenDoneWithdraw;
    case AdmitOrder(:final visit):
      await ref.read(receptionProvider).admit(visit);
      return l.spokenDoneAdmit(visit.visitorName);
    case FinishOrder(:final visit):
      await ref.read(receptionProvider).finish(visit);
      return l.spokenDoneFinish;
    case AvailableOrder(:final on):
      await ref.read(staffServiceProvider).setMinisterAvailable(on);
      return on ? l.spokenDoneAvailable : l.spokenDoneUnavailable;
    case AddOrder():
      await ref
          .read(receptionProvider)
          .saveAppointment(
            Appointment(
              id: '',
              hostId: ref.read(hostIdProvider),
              visitorName: o.name,
              categoryId: o.categoryId,
              subject: o.subject,
              start: o.start!,
              minutes: o.minutes,
              urgent: o.urgent,
            ),
          );
      return l.spokenDoneAdd;
    case MoveOrder(:final appointment, :final start):
      await ref.read(receptionProvider).reschedule(appointment, start);
      return l.spokenDoneMove;
    case CancelOrder(:final appointment):
      await ref.read(receptionProvider).cancel(appointment);
      return l.spokenDoneCancel;
    case AnswerOrder(:final request, accept: false):
      await ref.read(staffServiceProvider).decline(request);
      return l.spokenDoneDecline;
    case InstructOrder():
      await ref
          .read(staffServiceProvider)
          .sendInstruction(
            to: o.to,
            title: o.title,
            priority: o.urgent
                ? InstructionPriority.urgent
                : InstructionPriority.normal,
            dueAt: o.due,
          );
      return l.spokenDoneInstruct;
    case BringOrder(:final folder):
      await ref.read(folderServiceProvider).want(folder);
      return l.spokenDoneBring;
    default:
      return null;
  }
}

/// When the order would take place, for what cannot be at any hour.
(DateTime, int)? hoursOf(Order o) => switch (o) {
  AddOrder(:final start?, :final minutes) => (start, minutes),
  MoveOrder(:final start, :final appointment) => (start, appointment.minutes),
  _ => null,
};
