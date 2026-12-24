import { useCallEngine } from '../../app/calls';
import { useCallTargets } from '../../app/entrusted';
import { useSession } from '../../app/session';
import { deskLine } from '../../data/lines';
import type { OfficeId } from '../../data/models';
import { useI18n } from '../../i18n';
import { addMinutes } from '../../lib/time';
import { isDeskTarget, type Order } from '../../lib/spoken/orders';
import { useAct } from '../../ui/kit';

/** Whether it was done, and the sentence that says so; none: another screen says it. */
export type Outcome = { ok: boolean; words?: string };

/** Carries out an order, exactly as its button would. */
export function useCarryOut() {
  const { t } = useI18n();
  const { api, office } = useSession();
  const { engine } = useCallEngine();
  const act = useAct();
  const close = useCallTargets();
  const desk = (o: OfficeId) => t(o === 'sg' ? 'callDeskSg' : 'callDeskMinister');

  return async (o: Order): Promise<Outcome> => {
    const done = async (work: () => Promise<unknown>, words: string): Promise<Outcome> => ({
      ok: await act(async () => void (await work())),
      words,
    });
    switch (o.do) {
      case 'call':
        void (isDeskTarget(o.to) ? engine.start(deskLine(o.to.desk), desk(o.to.desk)) : engine.start(o.to.id, o.to.fullName));
        return { ok: true };
      case 'summon': {
        const { to, urgency } = o;
        if (isDeskTarget(to))
          return done(() => api.callIn(office, null, desk(office)), t('spokenDoneSummon', { name: desk(office) }));
        const oneTap = urgency === 'normal' && close.some((p) => p?.id === to.id);
        return done(
          () => (oneTap ? api.callIn(office, to, desk(office)) : api.summon(office, to, urgency, '')),
          t('spokenDoneSummon', { name: to.fullName }),
        );
      }
      case 'withdraw':
        return done(() => api.withdrawSummon(o.summon), t('spokenDoneWithdraw'));
      case 'admit':
        return done(() => api.admit(o.visit), t('spokenDoneAdmit', { name: o.visit.visitorName }));
      case 'finish':
        return done(() => api.finish(o.visit), t('spokenDoneFinish'));
      case 'available':
        return done(() => api.setAvailable(office, o.on), t(o.on ? 'spokenDoneAvailable' : 'spokenDoneUnavailable'));
      case 'add':
        return done(
          () =>
            api.createAppointments(
              {
                hostId: office,
                visitorName: o.name,
                organisation: '',
                categoryId: o.categoryId,
                subject: o.subject,
                location: '',
                start: o.start!,
                minutes: o.minutes,
                onWall: false,
                kind: 'visit',
                urgent: o.urgent,
                speechWanted: false,
                notes: '',
                categoryDetail: '',
              },
              [o.start!],
            ),
          t('spokenDoneAdd'),
        );
      case 'move':
        return done(() => api.reschedule(o.appointment, o.start), t('spokenDoneMove'));
      case 'cancel':
        return done(() => api.cancelAppointment(o.appointment), t('spokenDoneCancel'));
      case 'decline':
        return done(() => api.declineAudience(o.request, ''), t('spokenDoneDecline'));
      case 'instruct':
        return done(
          () =>
            api.sendInstruction(office, {
              to: o.to,
              title: o.title,
              priority: o.urgent ? 'urgent' : 'normal',
              dueAt: o.due,
            }),
          t('spokenDoneInstruct'),
        );
      case 'bring':
        return done(() => api.wantFolder(o.folder), t('spokenDoneBring'));
      default:
        return { ok: true };
    }
  };
}

/** When the order would take place, for what cannot be at any hour. */
export function hoursOf(o: Order): { start: Date; end: Date } | null {
  if (o.do === 'add' && o.start) return { start: o.start, end: addMinutes(o.start, o.minutes) };
  if (o.do === 'move') return { start: o.start, end: addMinutes(o.start, o.appointment.minutes) };
  return null;
}
