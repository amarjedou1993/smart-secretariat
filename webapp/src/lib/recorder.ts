import type { VoiceNote } from '../data/api';
import { soundType } from '../data/clientSpeeches';

/** Longest spoken instruction: at 32 kbit/s it stays under the demo's file limit. */
export const maxVoiceSeconds = 180;
/** Recordings in one instruction, as on the server. */
export const maxRecordings = 10;

export interface Recording {
  /** How loud it is now, 0 to 1. */
  level(): number;
  /** null: there is nothing to hear. */
  stop(): Promise<VoiceNote | null>;
  cancel(): void;
}

/** The first the browser can write; the tablets read them all. */
const formats = ['audio/mp4;codecs=mp4a.40.2', 'audio/webm;codecs=opus', 'audio/mp4', 'audio/ogg;codecs=opus'];

/** Opens the microphone. Fails when the person, or the browser, refuses it. */
export async function record(): Promise<Recording> {
  const mic = await navigator.mediaDevices.getUserMedia({
    audio: { channelCount: 1, noiseSuppression: true, autoGainControl: true, echoCancellation: true },
  });
  const sound = new AudioContext();
  const close = () => {
    mic.getTracks().forEach((track) => track.stop());
    void sound.close().catch(() => {});
  };
  try {
    const ear = sound.createAnalyser();
    ear.fftSize = 512;
    sound.createMediaStreamSource(mic).connect(ear);
    const wave = new Float32Array(ear.fftSize);
    const recorder = new MediaRecorder(mic, {
      mimeType: formats.find((f) => MediaRecorder.isTypeSupported(f)),
      audioBitsPerSecond: 32_000,
    });
    const parts: Blob[] = [];
    recorder.addEventListener('dataavailable', (e) => parts.push(e.data));
    const since = performance.now();
    recorder.start(1000);
    return {
      level() {
        ear.getFloatTimeDomainData(wave);
        const loud = 20 * Math.log10(Math.sqrt(wave.reduce((sum, v) => sum + v * v, 0) / wave.length) || 1e-6);
        // From -45 dB (a quiet room) to 0.
        return Math.min(1, Math.max(0, (loud + 45) / 45));
      },
      stop: () =>
        new Promise((done, fail) => {
          const seconds = Math.max(1, Math.round((performance.now() - since) / 1000));
          recorder.addEventListener(
            'stop',
            () => {
              close();
              new Blob(parts).arrayBuffer().then((buffer) => {
                const data = new Uint8Array(buffer);
                done(data.length ? { data, mime: soundType(data), seconds } : null);
              }, fail);
            },
            { once: true },
          );
          if (recorder.state === 'inactive') recorder.dispatchEvent(new Event('stop'));
          else recorder.stop();
        }),
      cancel() {
        if (recorder.state !== 'inactive') recorder.stop();
        close();
      },
    };
  } catch (e) {
    close();
    throw e;
  }
}
