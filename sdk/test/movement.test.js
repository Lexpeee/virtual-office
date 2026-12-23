import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import {
  createMover, press, release, jump, sit, clear, update, position, WALK_MS, RUN_MS, TAP_MS,
  createBlocker, desksOf, deskNear, animFrame, drawOrder, scaleFor, cameraAxis,
} from '../src/movement.js';
import { createEngine } from '../src/engine.js';

const asset = (p) => new URL(`../assets/${p}`, import.meta.url);
const map = JSON.parse(readFileSync(asset('office/map.json'), 'utf8'));
const sheet = JSON.parse(readFileSync(asset('characters/red-sweater-sheet.json'), 'utf8'));
const elder = { x: 8, y: 22 };
const isBlocked = createBlocker(map, [elder]);
const env = { isBlocked: () => false, jumpMs: () => 600 };
const mover = (dir = 'front', x = 5, y = 5) => createMover({ tile: { x, y }, dir });
const run = (s, ms, e = env) => update(s, ms, e);

test('tap in a new direction turns without moving', () => {
  const s = mover('front');
  press(s, 'ArrowRight');
  assert.equal(s.dir, 'right');
  run(s, TAP_MS - 1);
  release(s, 'ArrowRight');
  run(s, 1000);
  assert.deepEqual(s.tile, { x: 5, y: 5 });
  assert.equal(s.mode, 'idle');
});

test('a tap between two frames still turns', () => {
  const s = mover('front');
  press(s, 'KeyA');
  release(s, 'KeyA');
  run(s, 16);
  assert.equal(s.dir, 'left');
  assert.deepEqual(s.tile, { x: 5, y: 5 });
});

test('holding a new direction walks after the tap window; same direction walks at once', () => {
  const s = mover('front');
  press(s, 'ArrowRight');
  run(s, TAP_MS + WALK_MS);
  assert.deepEqual(s.tile, { x: 6, y: 5 });
  const t = mover('right');
  press(t, 'ArrowRight');
  run(t, 0);
  assert.equal(t.mode, 'step');
  run(t, WALK_MS / 2);
  assert.deepEqual(position(t), { x: 5.5, y: 5 });
});

test('continuous walking carries leftover time', () => {
  const s = mover('right');
  press(s, 'ArrowRight');
  for (let i = 0; i < 30; i++) run(s, WALK_MS * 3 / 30);
  assert.deepEqual(s.tile, { x: 8, y: 5 });
});

test('Shift runs', () => {
  const s = mover('right');
  s.shift = true;
  press(s, 'ArrowRight');
  run(s, RUN_MS);
  assert.deepEqual(s.tile, { x: 6, y: 5 });
  assert.ok(RUN_MS < WALK_MS);
});

test('last pressed wins; releasing one of two codes for a direction keeps walking', () => {
  const s = mover('back');
  press(s, 'ArrowUp');
  press(s, 'KeyW');
  release(s, 'KeyW');
  run(s, WALK_MS);
  assert.deepEqual(s.tile, { x: 5, y: 4 });
  press(s, 'ArrowRight');
  run(s, WALK_MS * 3);
  assert.equal(s.dir, 'right');
});

test('a step finishes before turning; mid-step tap only turns', () => {
  const s = mover('right');
  press(s, 'ArrowRight');
  run(s, 100);
  release(s, 'ArrowRight');
  press(s, 'ArrowDown');
  assert.equal(s.dir, 'right');
  run(s, 20);
  release(s, 'ArrowDown');
  run(s, 1000);
  assert.deepEqual(s.tile, { x: 6, y: 5 });
  assert.equal(s.dir, 'front');
});

test('mid-step change held past 100ms continues with no pause', () => {
  const s = mover('right');
  press(s, 'ArrowRight');
  run(s, 50);
  press(s, 'ArrowDown');
  run(s, WALK_MS - 50 + WALK_MS);
  assert.deepEqual(s.tile, { x: 6, y: 6 });
});

test('jump: hops in place, ignores Space and C while airborne, then resumes walking', () => {
  const s = mover('front');
  jump(s);
  assert.equal(s.mode, 'jump');
  run(s, 300);
  jump(s); sit(s);
  run(s, 300);
  assert.equal(s.mode, 'idle');
  run(s, 1000);
  assert.equal(s.mode, 'idle');
  assert.deepEqual(s.tile, { x: 5, y: 5 });
  jump(s);
  press(s, 'ArrowDown');
  run(s, 600 + WALK_MS);
  assert.deepEqual(s.tile, { x: 5, y: 6 });
});

test('Space and C mid-step are buffered, latest only', () => {
  const s = mover('right');
  press(s, 'ArrowRight');
  run(s, 50);
  jump(s); sit(s);
  assert.equal(s.mode, 'step');
  run(s, WALK_MS - 50);
  assert.equal(s.mode, 'sit');
  assert.deepEqual(s.tile, { x: 6, y: 5 });
  const t = mover('right');
  press(t, 'ArrowRight');
  run(t, 50);
  sit(t); jump(t);
  run(t, WALK_MS - 50);
  assert.equal(t.mode, 'jump');
});

test('C sits facing the same way; held direction does not stand; new press does', () => {
  const s = mover('right');
  press(s, 'ArrowRight');
  run(s, 10);
  sit(s);
  run(s, 2000);
  assert.equal(s.mode, 'sit');
  assert.equal(s.dir, 'right');
  jump(s);
  assert.equal(s.mode, 'sit');
  press(s, 'ArrowDown');
  assert.equal(s.mode, 'idle');
  assert.equal(s.dir, 'front');
  release(s, 'ArrowDown');
  const t = mover('left');
  sit(t); sit(t);
  assert.equal(t.mode, 'idle');
});

test('uncovering an older held key does not stand up', () => {
  const s = mover('right');
  press(s, 'ArrowRight');
  press(s, 'ArrowDown');
  sit(s);
  release(s, 'ArrowDown');
  run(s, 1000);
  assert.equal(s.mode, 'sit');
});

test('clear drops held keys and buffered actions but lets the step finish', () => {
  const s = mover('right');
  press(s, 'ArrowRight');
  run(s, 50);
  jump(s);
  clear(s);
  run(s, 2000);
  assert.deepEqual(s.tile, { x: 6, y: 5 });
  assert.equal(s.mode, 'idle');
});

const DIRS = { ArrowUp: [0, -1], ArrowDown: [0, 1], ArrowLeft: [-1, 0], ArrowRight: [1, 0] };
const solidAt = (x, y) => map.solid[y]?.[x] === '1';
const open = (x, y) => !isBlocked(x, y);

// Walk into (tx,ty) from every open neighbour; the mover must stay put but face it.
function blocksFromOpenSides(tx, ty) {
  let sides = 0;
  for (const [code, [dx, dy]] of Object.entries(DIRS)) {
    const x = tx - dx, y = ty - dy;
    if (!open(x, y)) continue;
    const s = mover('front', x, y);
    press(s, code);
    update(s, 2000, { isBlocked, jumpMs: () => 600 });
    assert.deepEqual(s.tile, { x, y }, `${code} into ${tx},${ty}`);
    assert.equal(s.mode, 'idle');
    sides++;
  }
  return sides;
}

test('walls, furniture, pond and elder block from all four sides', () => {
  for (const [dx, dy] of Object.values(DIRS)) assert.ok(isBlocked(elder.x, elder.y) && !solidAt(elder.x + dx, elder.y + dy));
  assert.equal(blocksFromOpenSides(elder.x, elder.y), 4);
  const sides = (pred) => {
    const seen = new Set();
    for (let y = 0; y < map.height; y++) for (let x = 0; x < map.width; x++) {
      if (!pred(x, y)) continue;
      for (const [code, [dx, dy]] of Object.entries(DIRS)) if (open(x - dx, y - dy)) seen.add(code);
      blocksFromOpenSides(x, y);
    }
    return seen.size;
  };
  const covered = (kind) => (x, y) => map.objects.some((o) => {
    const k = map.kinds[o.kind];
    return kind(o.kind) && x >= o.x && x < o.x + k.sw / 32 && y >= o.y && y < o.y + k.h;
  });
  assert.equal(sides((x, y) => solidAt(x, y) && !covered(() => true)(x, y)), 4, 'walls and pond');
  assert.equal(sides(covered((n) => map.kinds[n].solid)), 4, 'furniture');
  for (const o of map.objects) if (!map.kinds[o.kind].solid) assert.ok(!solidAt(o.x, o.y), o.kind);
  assert.ok(isBlocked(-1, 0) && isBlocked(0, map.height));
});

test('spawn reaches most of the map with the elder solid', () => {
  const seen = new Set([`${map.spawn.x},${map.spawn.y}`]);
  const todo = [map.spawn];
  while (todo.length) {
    const { x, y } = todo.pop();
    for (const [dx, dy] of Object.values(DIRS)) {
      const n = { x: x + dx, y: y + dy }, key = `${n.x},${n.y}`;
      if (open(n.x, n.y) && !seen.has(key)) { seen.add(key); todo.push(n); }
    }
  }
  let total = 0;
  for (let y = 0; y < map.height; y++) for (let x = 0; x < map.width; x++) if (open(x, y)) total++;
  assert.equal(seen.size, total);
});

test('object and character y-sort', () => {
  const desk = { y: 3, h: 1, solid: true, n: 0 };
  const chair = { y: 4, h: 1, solid: false, n: 1 };
  const me = (py) => ({ py, char: true, n: 0 });
  const names = (list) => drawOrder(list).map((d) => d.id);
  assert.deepEqual(names([{ ...me(128), id: 'me' }, { ...desk, id: 'desk' }]), ['desk', 'me']);
  assert.deepEqual(names([{ ...desk, id: 'desk' }, { ...me(64), id: 'me' }]), ['me', 'desk']);
  // tie: the character wins
  assert.deepEqual(names([{ ...me(96), id: 'me' }, { ...desk, id: 'desk' }]), ['desk', 'me']);
  assert.deepEqual(names([{ ...me(128), id: 'me' }, { ...chair, id: 'chair' }]), ['chair', 'me']);
  assert.deepEqual(names([{ ...desk, n: 2, id: 'b' }, { ...desk, n: 1, id: 'a' }]), ['a', 'b']);
});

test('walk frames play half a tag per step, alternating; idle loops; jump holds its last frame', () => {
  const tag = (n) => sheet.meta.frameTags.find((t) => t.name === n);
  const s = mover('right');
  press(s, 'ArrowRight');
  run(s, 0);
  const w = tag('walk-right');
  assert.equal(animFrame(s, sheet), w.from);
  run(s, WALK_MS - 1);
  assert.equal(animFrame(s, sheet), w.from + 3);
  run(s, 1);
  assert.equal(animFrame(s, sheet), w.from + 4);
  const i = mover('front');
  assert.equal(animFrame(i, sheet), 0);
  run(i, 1200);
  assert.equal(animFrame(i, sheet), 1);
  run(i, 1200 + 220 + 220 + 1100 + 280 + 300); // one full loop later
  assert.equal(animFrame(i, sheet), 1);
  const j = mover('front');
  jump(j);
  run(j, 5000, { ...env, jumpMs: () => 100000 });
  assert.equal(animFrame(j, sheet), tag('jump-front').to);
});

test('scale and camera: narrow view keeps the player, large view centres the map', () => {
  assert.equal(scaleFor(200, 100, 768, 576), 1);
  assert.equal(scaleFor(1180, 900, 768, 576), 1);
  assert.equal(scaleFor(1180, 900, 768, 576, 2), 1.5);
  assert.equal(scaleFor(1600, 1200, 768, 576), 2);
  assert.equal(cameraAxis(240, 100, 768), 190);
  assert.equal(cameraAxis(10, 100, 768), 0);
  assert.equal(cameraAxis(760, 100, 768), 668);
  assert.equal(cameraAxis(240, 968, 768), -100);
});

// ---- engine lifecycle with fake browser globals ----

const emitter = () => {
  const t = new EventTarget(), live = new Map();
  const add = t.addEventListener.bind(t), remove = t.removeEventListener.bind(t);
  t.addEventListener = (type, fn) => { live.set(fn, type); add(type, fn); };
  t.removeEventListener = (type, fn) => { live.delete(fn); remove(type, fn); };
  t.live = live;
  t.contains = (n) => n === t || n?.parent === t;
  return t;
};
const fire = (target, type, props = {}) => {
  const e = new Event(type, { cancelable: true });
  for (const [k, v] of Object.entries(props)) Object.defineProperty(e, k, { value: v });
  target.dispatchEvent(e);
  return e;
};

function fakeBrowser({ missing, badImage } = {}) {
  const frames = new Map(), urls = [];
  let id = 0, now = 0;
  const win = emitter(), keyTarget = emitter();
  Object.assign(globalThis, {
    window: win,
    requestAnimationFrame: (fn) => { frames.set(++id, fn); return id; },
    cancelAnimationFrame: (n) => frames.delete(n),
    fetch: async (url) => {
      urls.push(url);
      if (url === missing) return { ok: false, status: 404 };
      const path = url.replace('/base/', '');
      return { ok: true, json: async () => JSON.parse(readFileSync(asset(path), 'utf8')) };
    },
    Image: class {
      set src(url) { urls.push(url); queueMicrotask(() => (url === badImage || url === missing ? this.onerror() : this.onload())); }
    },
  });
  const ctx = new Proxy({}, { get: (o, k) => (k in o ? o[k] : () => {}) });
  const canvas = { width: 0, height: 0, clientWidth: 768, clientHeight: 576, style: {}, getContext: () => ctx };
  let last;
  const tick = (ms) => {
    for (let left = ms; left >= 0; left -= 10) {
      now += 10;
      const due = [...frames.values()];
      frames.clear();
      due.forEach((fn) => fn(now));
    }
  };
  const create = () => createEngine({
    canvas, keyTarget, assetBaseUrl: '/base', onFrame: (list) => { last = list; },
    actors: [
      { id: 'john', name: 'John', sprite: 'red-sweater', player: true },
      { id: 'elder', name: 'Elder', sprite: 'elder', tile: elder, dir: 'front' },
    ],
  });
  const idle = () => !frames.size && !win.live.size && !keyTarget.live.size;
  return { win, keyTarget, canvas, urls, tick, create, idle, frames, me: () => last[0], list: () => last };
}

test('engine: loads the interface URLs, attaches nothing before load, destroy removes everything', async () => {
  const b = fakeBrowser();
  const pending = b.create();
  assert.ok(b.idle(), 'nothing runs while loading');
  const engine = await pending;
  assert.deepEqual([...b.urls].sort(), [
    '/base/characters/elder-sheet.json', '/base/characters/elder-sheet.png',
    '/base/characters/red-sweater-sheet.json', '/base/characters/red-sweater-sheet.png',
    '/base/office/ground.png', '/base/office/map.json', '/base/office/objects.png',
  ]);
  b.tick(20);
  assert.deepEqual(b.me().tile, map.spawn);
  const { headX, headY } = b.me();
  assert.equal(headX % 1, 0);
  assert.ok(headX > 0 && headY > 0);
  engine.destroy();
  engine.destroy();
  assert.ok(b.idle());
  engine.resize(100, 100);
  assert.ok(b.idle());
});

test('engine: a missing asset rejects with a readable Error and leaves nothing running', async () => {
  for (const [opt, url] of [
    ['missing', '/base/office/map.json'],
    ['badImage', '/base/office/ground.png'],
    ['missing', '/base/characters/elder-sheet.json'],
  ]) {
    const b = fakeBrowser({ [opt]: url });
    await assert.rejects(b.create(), (e) => e instanceof Error && e.message.includes(url));
    assert.ok(b.idle());
  }
});

test('engine: keys, disabled input, focus leaving, window blur', async () => {
  const b = fakeBrowser();
  const engine = await b.create();
  const key = (type, code, extra) => fire(b.keyTarget, type, { code, ...extra });
  const x = () => b.me().tile.x;
  b.tick(20);
  const start = x();

  assert.ok(key('keydown', 'ArrowRight').defaultPrevented);
  fire(b.keyTarget, 'focusout', { relatedTarget: { parent: b.keyTarget } });
  b.tick(700);
  assert.ok(x() > start, 'focus moving to a child keeps walking');

  fire(b.keyTarget, 'focusout', { relatedTarget: null });
  b.tick(500);
  const stopped = x();
  key('keydown', 'ArrowRight', { repeat: true });
  b.tick(1000);
  assert.equal(x(), stopped, 'focus leaving stops the walk and repeat cannot revive it');

  key('keydown', 'ArrowLeft');
  fire(b.win, 'blur');
  b.tick(1000);
  assert.equal(x(), stopped);

  engine.setInputEnabled(false);
  assert.equal(key('keydown', 'Space').defaultPrevented, false);
  assert.equal(key('keydown', 'ArrowLeft').defaultPrevented, false);
  key('keydown', 'KeyC'); key('keydown', 'KeyA');
  b.tick(1000);
  assert.equal(x(), stopped);
  engine.setInputEnabled(true);

  assert.equal(key('keydown', 'ArrowLeft', { metaKey: true }).defaultPrevented, false);
  assert.equal(key('keydown', 'ArrowLeft', { target: { tagName: 'INPUT' } }).defaultPrevented, false);
  b.tick(1000);
  assert.equal(x(), stopped);
  engine.destroy();
});

test('engine: resize keeps an even scale and survives zero size', async () => {
  const b = fakeBrowser();
  const engine = await b.create();
  engine.resize(2048, 1664);
  assert.deepEqual([b.canvas.width, b.canvas.height, b.canvas.style.width], [1024, 832, '2048px']);
  engine.resize(120, 90);
  b.tick(20);
  assert.ok(b.me().headX > 0 && b.me().headX < 120);
  engine.resize(0, 0);
  b.tick(20);
  engine.destroy();
});

test('engine: destroy from inside onFrame stops the loop', async () => {
  const b = fakeBrowser();
  let engine;
  engine = await createEngine({
    canvas: b.canvas, keyTarget: b.keyTarget, assetBaseUrl: '/base', onFrame: () => engine.destroy(),
    actors: [{ id: 'john', name: 'John', sprite: 'red-sweater', player: true }],
  });
  b.tick(50);
  assert.ok(b.idle());
});

test('desks come from the map, each with a seat below it; only a nearby desk is picked', () => {
  const desks = desksOf(map);
  assert.equal(desks.length, 9);
  assert.deepEqual(desks[0], { desk: 0, x: 2, y: 3, seat: { x: 2, y: 4 } });
  assert.equal(deskNear(desks, { x: 2, y: 4 }).desk, 0);
  assert.equal(deskNear(desks, { x: 2, y: 5 }).desk, 0);
  assert.equal(deskNear(desks, { x: 7, y: 6 }), null);
});
