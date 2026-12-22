import { createContext, type ReactNode, useContext, useEffect, useMemo, useSyncExternalStore } from 'react';
import type { Api } from '../data/api';
import { callRings, isCallOpen, lineOf } from '../data/lines';
import type { AppUser, CallStatus, SoundName, VoiceCall } from '../data/models';
import type { CallMedia, OpenMedia } from '../lib/callMedia';
import { play } from '../lib/sounds';
import { useCalls } from './data';
import { useSounds } from './entrusted';
import { useSession } from './session';

export interface CallState {
  /** null while the record is being written. */
  call: VoiceCall | null;
  outgoing: boolean;
  otherLine: string;
  otherName: string;
  phase: 'dialing' | 'incoming' | 'connecting' | 'live' | 'ended';
  muted: boolean;
  minimized: boolean;
  liveSince: number | null;
  endedAs: CallStatus | null;
  /** The microphone or the server refused: said instead of « cancelled ». */
  failed: boolean;
}

/** How long the screen says how it ended. */
const farewell = 1800;

/** The one call this page is in, or rings for. */
export class CallEngine {
  private state: CallState | null = null;
  private readonly listeners = new Set<() => void>();
  private media: CallMedia | null = null;
  private stops: (() => void)[] = [];
  private timers: ReturnType<typeof setTimeout>[] = [];
  private ring: ReturnType<typeof setInterval> | undefined;
  /** Shown once, whatever the list says again. */
  private readonly handled = new Set<string>();
  /** What this person chose for « Appels ». */
  ringtone: SoundName = 'call';
  private readonly api: Api;
  private readonly user: AppUser;
  private readonly openMedia: OpenMedia;

  constructor(api: Api, user: AppUser, openMedia: OpenMedia) {
    this.api = api;
    this.user = user;
    this.openMedia = openMedia;
  }

  subscribe = (fn: () => void) => {
    this.listeners.add(fn);
    return () => this.listeners.delete(fn);
  };
  get = () => this.state;

  private set(patch: Partial<CallState> | null) {
    this.state = patch && { ...this.state!, ...patch };
    this.listeners.forEach((fn) => fn());
  }
  private get busy() {
    return !!this.state && this.state.phase !== 'ended';
  }
  private begin(s: Pick<CallState, 'call' | 'outgoing' | 'otherLine' | 'otherName' | 'phase'>) {
    this.release();
    this.set({ ...s, muted: false, minimized: false, liveSince: null, endedAs: null, failed: false });
  }

  async start(line: string, name: string) {
    if (this.busy) return;
    this.begin({ call: null, outgoing: true, otherLine: line, otherName: name, phase: 'dialing' });
    // Found before the record exists: kept until there is where to send them.
    let ready: RTCIceCandidateInit[] | null = [];
    let id = '';
    const send = (c: RTCIceCandidateInit) => this.quietly(this.api.sendCandidate(id, 'caller', c));
    const media = this.open((c) => (ready ? ready.push(c) : send(c)));
    let call: VoiceCall;
    try {
      const offer = await media.offer();
      if (this.media !== media) return;
      call = await this.api.startCall({
        fromLine: lineOf(this.user),
        fromName: this.user.displayName,
        toLine: line,
        toName: name,
        offer,
      });
    } catch (e) {
      // No microphone, or the server refused.
      console.warn('call', e);
      if (this.media === media) this.finish('cancelled', true);
      return;
    }
    if (this.media !== media) {
      // Hung up while it was being written.
      this.quietly(this.api.closeCall(call.id, 'cancelled'));
      return;
    }
    id = call.id;
    this.handled.add(id);
    this.set({ call });
    ready.forEach(send);
    ready = null;
    this.follow(call, 'callee');
    this.ringEvery(3000, 'soft');
    this.timers.push(
      setTimeout(() => {
        if (this.state?.phase !== 'dialing') return;
        this.quietly(this.api.closeCall(id, 'missed'));
        this.finish('missed');
      }, callRings),
    );
  }

  /** The list of calls: rings for a new one, says « busy » during another. */
  notice(calls: VoiceCall[]) {
    for (const c of calls) {
      const fresh = Date.now() - c.createdAt.getTime() < callRings;
      if (c.status !== 'ringing' || c.toLine !== lineOf(this.user) || c.fromUid === this.user.uid || !fresh) continue;
      if (this.handled.has(c.id)) continue;
      this.handled.add(c.id);
      if (this.busy) {
        this.quietly(this.api.closeCall(c.id, 'busy'));
        continue;
      }
      this.begin({ call: c, outgoing: false, otherLine: c.fromLine, otherName: c.fromName, phase: 'incoming' });
      this.watch(c.id);
      this.ringEvery(2500, this.ringtone);
      // The caller's page may be closed: never ring forever.
      this.timers.push(
        setTimeout(() => {
          if (this.state?.phase !== 'incoming') return;
          this.quietly(this.api.closeCall(c.id, 'missed'));
          this.finish('missed');
        }, callRings + 5000),
      );
    }
  }

  async answer() {
    const s = this.state;
    if (s?.phase !== 'incoming' || !s.call?.offer) return this.hangUp();
    const { id, offer } = s.call;
    this.silence();
    this.set({ phase: 'connecting' });
    const media = this.open((c) => this.quietly(this.api.sendCandidate(id, 'callee', c)));
    try {
      const answer = await media.answerTo(offer);
      if (this.media !== media) return;
      if (!(await this.api.answerCall(id, answer))) {
        // Taken on another device, or the caller gave up.
        if (this.media === media) this.finish('ended');
        return;
      }
    } catch (e) {
      console.warn('call', e);
      this.quietly(this.api.closeCall(id, 'declined'));
      if (this.media === media) this.finish('declined', true);
      return;
    }
    if (this.media === media) this.candidates(id, 'caller');
  }

  hangUp() {
    const s = this.state;
    if (!s || s.phase === 'ended') return;
    const how = s.phase === 'incoming' ? 'declined' : s.phase === 'dialing' ? 'cancelled' : 'ended';
    if (s.call) this.quietly(this.api.closeCall(s.call.id, how));
    this.finish(how);
  }

  toggleMute() {
    if (!this.state) return;
    this.media?.mute(!this.state.muted);
    this.set({ muted: !this.state.muted });
  }
  minimize(minimized: boolean) {
    if (this.state) this.set({ minimized });
  }

  /** Signing out, or closing the page: the other side is not left waiting. */
  dispose() {
    if (this.busy) this.hangUp();
    this.release();
    this.state = null;
  }

  private open(onCandidate: (c: RTCIceCandidateInit) => void) {
    const media: CallMedia = this.openMedia({
      onCandidate,
      onConnected: (on) => {
        if (this.media !== media || !this.busy) return;
        if (!on) this.hangUp();
        else if (this.state!.phase !== 'live') this.set({ phase: 'live', liveSince: Date.now() });
      },
    });
    this.media = media;
    return media;
  }
  private follow(call: VoiceCall, other: 'caller' | 'callee') {
    this.watch(call.id);
    this.candidates(call.id, other);
  }
  private candidates(id: string, side: 'caller' | 'callee') {
    const known = new Set<string>();
    this.stops.push(
      this.api.callCandidates(id, side)(
        (list) => {
          for (const c of list) {
            if (known.has(c.id)) continue;
            known.add(c.id);
            const { candidate, sdpMid, sdpMLineIndex } = c;
            this.media?.addCandidate({ candidate, sdpMid, sdpMLineIndex }).catch((e: unknown) => console.warn('call', e));
          }
        },
        (e) => console.warn('call', e),
      ),
    );
  }
  private watch(id: string) {
    this.stops.push(
      this.api.calls(new Date(Date.now() - 86_400_000))(
        (all) => {
          const c = all.find((x) => x.id === id);
          const s = this.state;
          if (!c || s?.call?.id !== id || s.phase === 'ended') return;
          if (!isCallOpen(c.status)) this.finish(c.status);
          else if (c.status === 'accepted' && s.outgoing && s.phase === 'dialing' && c.answer) {
            this.silence();
            this.set({ call: c, phase: 'connecting' });
            this.media?.accept(c.answer).catch((e: unknown) => {
              console.warn('call', e);
              this.hangUp();
            });
          } else if (c.status === 'accepted' && s.phase === 'incoming') {
            // Someone else on this line took it.
            this.finish('ended');
          }
        },
        (e) => console.warn('call', e),
      ),
    );
  }

  private ringEvery(ms: number, sound: SoundName) {
    play(sound);
    this.ring = setInterval(() => play(sound), ms);
  }
  private silence() {
    clearInterval(this.ring);
  }
  private finish(how: CallStatus, failed = false) {
    this.release();
    this.set({ phase: 'ended', endedAs: how, failed, minimized: false });
    this.timers.push(setTimeout(() => this.state?.phase === 'ended' && this.set(null), failed ? 3 * farewell : farewell));
  }
  private release() {
    this.silence();
    this.timers.splice(0).forEach(clearTimeout);
    this.stops.splice(0).forEach((stop) => stop());
    this.media?.close();
    this.media = null;
  }
  private quietly(work: Promise<unknown>) {
    work.catch((e: unknown) => console.warn('call', e));
  }
}

const Context = createContext<CallEngine | null>(null);

/** Inside the signed-in frame; [media] says how sound travels. */
export function CallProvider({ media, children }: { media: OpenMedia; children: ReactNode }) {
  const { api, user } = useSession();
  const engine = useMemo(() => new CallEngine(api, user!, media), [api, user, media]);
  const calls = useCalls().data;
  const ringtone = useSounds().call;
  useEffect(() => {
    engine.ringtone = ringtone;
  }, [engine, ringtone]);
  useEffect(() => {
    if (calls) engine.notice(calls);
  }, [engine, calls]);
  useEffect(() => {
    const leave = () => engine.dispose();
    addEventListener('pagehide', leave);
    return () => {
      removeEventListener('pagehide', leave);
      leave();
    };
  }, [engine]);
  return <Context value={engine}>{children}</Context>;
}

export function useCallEngine() {
  const engine = useContext(Context);
  if (!engine) throw new Error('CallProvider missing');
  const state = useSyncExternalStore(engine.subscribe, engine.get);
  return { engine, state };
}
