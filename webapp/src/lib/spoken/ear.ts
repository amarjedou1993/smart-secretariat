/**
 * Turns the voice into words with the browser's own speech service, in
 * French. Chrome and Edge have one; it may send the sound to its maker, so the
 * ministry's version will put its own listener behind [Ear].
 */
export interface Ear {
  /** The sentence is over: understand what was heard so far. */
  stop(): void;
  /** Nothing of it is wanted any more. */
  cancel(): void;
}
export type Deaf = 'refused' | 'offline' | 'silence' | 'failed';
export interface EarEvents {
  /** The words so far; they may still change. */
  onWords(text: string): void;
  onVoice(heard: boolean): void;
  /** What may have been said, the likeliest first. */
  onEnd(said: string[]): void;
  onFail(why: Deaf): void;
}

interface Result {
  readonly isFinal: boolean;
  readonly length: number;
  readonly [i: number]: { readonly transcript: string };
}
interface Recognition extends EventTarget {
  lang: string;
  interimResults: boolean;
  maxAlternatives: number;
  start(): void;
  stop(): void;
  abort(): void;
}
type Open = new () => Recognition;
const service = () => {
  const w = window as unknown as { SpeechRecognition?: Open; webkitSpeechRecognition?: Open };
  return w.SpeechRecognition ?? w.webkitSpeechRecognition;
};
export const canHear = () => !!service();

const reasons: Record<string, Deaf> = {
  'not-allowed': 'refused',
  'service-not-allowed': 'refused',
  'audio-capture': 'refused',
  network: 'offline',
  'no-speech': 'silence',
};
/** Nobody speaks for this long: the microphone closes. */
const patience = 9000;

export function listen(on: EarEvents): Ear {
  const Service = service()!;
  const ear = new Service();
  let over = false;
  let words: string[] = [];
  const close = (tell: () => void) => {
    if (over) return;
    over = true;
    clearTimeout(quiet);
    tell();
  };
  const quiet = setTimeout(() => {
    close(() => on.onFail('silence'));
    ear.abort();
  }, patience);
  ear.lang = 'fr-FR';
  ear.interimResults = true;
  ear.maxAlternatives = 4;
  ear.addEventListener('speechstart', () => !over && on.onVoice(true));
  ear.addEventListener('speechend', () => !over && on.onVoice(false));
  ear.addEventListener('result', (e) => {
    if (over) return;
    clearTimeout(quiet);
    const all = [...((e as unknown as { results: ArrayLike<Result> }).results as unknown as Result[])];
    const first = all.map((r) => r[0].transcript).join(' ');
    // The other ways to hear it only make sense for a single sentence.
    const others = all.length === 1 ? Array.from({ length: all[0].length }, (_, i) => all[0][i].transcript) : [first];
    words = [...new Set(others.map((w) => w.trim()).filter(Boolean))];
    on.onWords(first.trim());
  });
  ear.addEventListener('error', (e) => {
    const { error } = e as unknown as { error: string };
    // Words came before the trouble: they are used.
    if (error !== 'aborted' && !words.length) close(() => on.onFail(reasons[error] ?? 'failed'));
  });
  ear.addEventListener('end', () => close(() => (words.length ? on.onEnd(words) : on.onFail('silence'))));
  try {
    ear.start();
  } catch {
    close(() => on.onFail('failed'));
  }
  return {
    stop: () => ear.stop(),
    cancel: () => {
      close(() => {});
      ear.abort();
    },
  };
}
