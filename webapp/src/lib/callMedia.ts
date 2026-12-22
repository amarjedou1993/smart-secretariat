/** The sound of a call, apart from its record: screens never touch WebRTC. */
export interface CallMedia {
  /** Caller: opens the microphone and describes the connection. */
  offer(): Promise<RTCSessionDescriptionInit>;
  /** Callee: opens the microphone and answers. */
  answerTo(offer: RTCSessionDescriptionInit): Promise<RTCSessionDescriptionInit>;
  /** Caller: takes in the callee's answer. */
  accept(answer: RTCSessionDescriptionInit): Promise<void>;
  addCandidate(c: RTCIceCandidateInit): Promise<void>;
  mute(on: boolean): void;
  close(): void;
}
export interface CallEvents {
  onCandidate: (c: RTCIceCandidateInit) => void;
  /** The two devices hear each other; false: the line dropped for good. */
  onConnected: (on: boolean) => void;
}
export type OpenMedia = (events: CallEvents) => CallMedia;

/**
 * Real audio between two devices. On the ministry's network they meet
 * directly; [iceServers] names a public STUN server for the online demo.
 */
export const webRtcMedia =
  (iceServers: RTCIceServer[] = []): OpenMedia =>
  ({ onCandidate, onConnected }) => {
    let pc: RTCPeerConnection | undefined;
    let mic: MediaStream | undefined;
    let closed = false;
    const voice = new Audio();
    const early: RTCIceCandidateInit[] = [];

    async function open() {
      const stream = await navigator.mediaDevices.getUserMedia({
        audio: { echoCancellation: true, noiseSuppression: true, autoGainControl: true },
        video: false,
      });
      // Hung up while the browser was asking for the microphone.
      if (closed) {
        stream.getTracks().forEach((t) => t.stop());
        throw new Error('closed');
      }
      mic = stream;
      const c = (pc = new RTCPeerConnection({ iceServers }));
      stream.getTracks().forEach((t) => c.addTrack(t, stream));
      c.onicecandidate = (e) => {
        if (e.candidate?.candidate) {
          const { candidate, sdpMid, sdpMLineIndex } = e.candidate;
          onCandidate({ candidate, sdpMid, sdpMLineIndex });
        }
      };
      c.oniceconnectionstatechange = () => {
        const s = c.iceConnectionState;
        if (s === 'connected' || s === 'completed') onConnected(true);
        else if (s === 'failed') onConnected(false);
      };
      c.ontrack = (e) => {
        voice.srcObject = e.streams[0];
        void voice.play().catch(() => {});
      };
      return c;
    }
    async function remote(d: RTCSessionDescriptionInit) {
      await pc!.setRemoteDescription(d);
      for (const c of early.splice(0)) await pc!.addIceCandidate(c);
    }
    const local = async (d: RTCSessionDescriptionInit) => {
      await pc!.setLocalDescription(d);
      return { type: d.type, sdp: d.sdp };
    };
    return {
      offer: async () => local(await (await open()).createOffer()),
      async answerTo(offer) {
        const c = await open();
        await remote(offer);
        return local(await c.createAnswer());
      },
      accept: remote,
      async addCandidate(c) {
        if (pc?.remoteDescription) await pc.addIceCandidate(c);
        else early.push(c);
      },
      mute: (on) => mic?.getAudioTracks().forEach((t) => (t.enabled = !on)),
      close() {
        closed = true;
        mic?.getTracks().forEach((t) => t.stop());
        pc?.close();
        voice.srcObject = null;
      },
    };
  };

/** Demos and tests: no microphone; it « connects » once both agree. */
export const fakeMedia: OpenMedia = ({ onConnected }) => {
  let timer: ReturnType<typeof setTimeout> | undefined;
  const soon = () => (timer = setTimeout(() => onConnected(true), 600));
  return {
    offer: async () => ({ type: 'offer', sdp: 'fake' }),
    async answerTo() {
      soon();
      return { type: 'answer', sdp: 'fake' };
    },
    async accept() {
      soon();
    },
    addCandidate: async () => {},
    mute() {},
    close: () => clearTimeout(timer),
  };
};
