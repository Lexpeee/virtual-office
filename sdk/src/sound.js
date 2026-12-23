// Office sound, made in code so no files are needed. Silent until turned on, and
// the audio context is only made then, because browsers want a click first.
export function createSound(makeContext = () => new AudioContext()) {
  let on = false;
  let ctx = null;
  const ready = () => {
    if (!ctx) ctx = makeContext();
    return ctx;
  };
  const blip = (freq, at, len, gain) => {
    const audio = ready();
    const osc = audio.createOscillator();
    const amp = audio.createGain();
    osc.frequency.value = freq;
    amp.gain.value = gain;
    osc.connect(amp).connect(audio.destination);
    osc.start(audio.currentTime + at);
    osc.stop(audio.currentTime + at + len);
  };
  return {
    setOn(value) {
      on = !!value;
      if (on) ready();
    },
    isOn: () => on,
    // A keyboard tick, quieter the further away the desk is (volume 0 to 1).
    tick(volume) {
      if (on && volume > 0) blip(1800, 0, 0.012, 0.05 * volume);
    },
    // Two short notes when a helper finishes.
    chime() {
      if (!on) return;
      blip(880, 0, 0.12, 0.08);
      blip(1320, 0.14, 0.18, 0.08);
    },
    destroy() {
      ctx?.close?.();
      ctx = null;
      on = false;
    },
  };
}
