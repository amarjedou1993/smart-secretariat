import call from '../../../assets/sounds/call.wav?url';
import soft from '../../../assets/sounds/soft.wav?url';
import urgent from '../../../assets/sounds/urgent.wav?url';

const files = { call, soft, urgent };
export type Sound = keyof typeof files;

/** Browsers stay silent until the first click: nothing to tell the person. */
export function play(sound: Sound) {
  try {
    void new Audio(files[sound]).play()?.catch(() => {});
  } catch {
    // No sound on this device.
  }
}
