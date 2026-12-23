import test from 'node:test';
import assert from 'node:assert/strict';
import { createSound } from '../src/sound.js';

// A stand-in audio context that records what would have played.
function fakeContext() {
  const made = [];
  const audio = {
    currentTime: 0,
    destination: {},
    createOscillator: () => { const o = { frequency: {}, connect: () => o, start() {}, stop() {} }; made.push(o); return o; },
    createGain: () => ({ gain: {}, connect: () => ({}) }),
    close() {},
  };
  return { audio, made };
}

test('nothing plays and no audio is made while sound is off', () => {
  let asked = 0;
  const { audio, made } = fakeContext();
  const sound = createSound(() => { asked += 1; return audio; });
  sound.tick(1);
  sound.chime();
  assert.equal(made.length, 0);
  assert.equal(asked, 0);
});

test('turning sound on makes the audio context and ticks play', () => {
  const { audio, made } = fakeContext();
  const sound = createSound(() => audio);
  sound.setOn(true);
  sound.tick(0.5);
  assert.equal(made.length, 1);
  sound.tick(0);
  assert.equal(made.length, 1, 'no tick at zero volume');
});

test('a chime plays two notes when on', () => {
  const { audio, made } = fakeContext();
  const sound = createSound(() => audio);
  sound.setOn(true);
  sound.chime();
  assert.equal(made.length, 2);
});
