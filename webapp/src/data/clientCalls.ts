import type { Api, Watch } from './api';
import { isCallOpen } from './lines';
import type { AppUser, VoiceCall } from './models';
import type { Query, Store } from './store';

interface Tools {
  store: Store;
  clock: () => Date;
  user: () => AppUser;
  list: <T>(q: Query, shape?: (rows: T[]) => T[]) => Watch<T[]>;
}

/** The records two devices exchange to find each other; no sound goes here. */
export function callCommands({ store, clock, user, list }: Tools): Pick<
  Api,
  'calls' | 'startCall' | 'answerCall' | 'closeCall' | 'callCandidates' | 'sendCandidate'
> {
  return {
    calls: (from) =>
      list<VoiceCall>({ collection: 'calls', where: [['createdAt', '>=', from]] }, (r) =>
        r.sort((a, b) => b.createdAt.getTime() - a.createdAt.getTime()),
      ),
    async startCall(d) {
      const call: VoiceCall = {
        ...d,
        id: store.newId('calls'),
        fromUid: user().uid,
        createdAt: clock(),
        status: 'ringing',
        answeredAt: null,
        endedAt: null,
        answer: null,
      };
      const { id, ...data } = call;
      await store.commit([{ kind: 'set', collection: 'calls', id, data }]);
      return call;
    },
    // Two devices may share a line: the first to answer has the call.
    answerCall: async (id, answer) => {
      let taken = false;
      await store.change('calls', id, (c) => {
        taken = c.status === 'ringing';
        return taken ? { status: 'accepted', answer, answeredAt: clock() } : null;
      });
      return taken;
    },
    closeCall: (id, status) =>
      store.change('calls', id, (c) =>
        isCallOpen(c.status as VoiceCall['status']) ? { status, endedAt: clock() } : null,
      ),
    callCandidates: (id, side) =>
      list({ collection: `calls/${id}/candidates`, where: [['side', '==', side]] }),
    sendCandidate: (id, side, c) =>
      store.commit([
        {
          kind: 'set',
          collection: `calls/${id}/candidates`,
          id: store.newId(`calls/${id}/candidates`),
          data: { ...c, side },
        },
      ]),
  };
}
