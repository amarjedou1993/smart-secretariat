import call from '../../../assets/sounds/call.wav?url';
import carillon from '../../../assets/sounds/carillon.wav?url';
import crystal from '../../../assets/sounds/crystal.wav?url';
import marimba from '../../../assets/sounds/marimba.wav?url';
import soft from '../../../assets/sounds/soft.wav?url';
import strings from '../../../assets/sounds/strings.wav?url';
import urgent from '../../../assets/sounds/urgent.wav?url';
import type { SoundName } from '../data/models';

const files: Record<Exclude<SoundName, 'silent'>, string> = { soft, crystal, marimba, carillon, strings, call, urgent };
let last: HTMLAudioElement | null = null;

/** Browsers stay silent until the first click: nothing to tell the person. */
export function play(sound: SoundName) {
  hush();
  if (sound === 'silent') return;
  try {
    last = new Audio(files[sound]);
    void last.play()?.catch(() => {});
  } catch {
    // No sound on this device.
  }
}
/** Stops what is ringing: it was answered, or another sound is tried. */
export function hush() {
  last?.pause();
  last = null;
}
