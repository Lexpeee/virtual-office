// Loads the office, listens for keys on keyTarget and draws every frame.
// Nothing here touches window or document until createEngine is called.
import {
  TILE, KEY_DIRS, createBlocker, createMover, press, release, jump, sit, clear, update,
  position, animFrame, tagDuration, drawOrder, scaleFor, cameraAxis, desksOf, deskNear,
} from './movement.js';

export const ZOOMS = [1, 2, 3]; // times the fitted size
const MAX_FRAME_MS = 100; // a tab that was hidden must not teleport the player
const SEAT_LIFT = 8; // the sit pose was drawn for the floor; on a chair it sits higher

async function loadJson(url) {
  try {
    const res = await fetch(url);
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    return await res.json();
  } catch (cause) {
    throw new Error(`Office SDK: could not load ${url} (${cause.message})`, { cause });
  }
}

function loadImage(url) {
  return new Promise((resolve, reject) => {
    const image = new Image();
    image.onload = () => resolve(image);
    image.onerror = () => reject(new Error(`Office SDK: could not load ${url}`));
    image.src = url;
  });
}

// Keys typed into these belong to them, not to the character.
const ownsKeys = (el) =>
  !!el && (el.isContentEditable || /^(INPUT|TEXTAREA|SELECT|BUTTON|A)$/.test(el.tagName));

export async function createEngine({ canvas, keyTarget, assetBaseUrl, actors, sprites: extra = [], onFrame, onDesk }) {
  const base = String(assetBaseUrl).replace(/\/+$/, '');
  const sprites = [...new Set([...actors.map((a) => a.sprite), ...extra])];
  const [ground, objects, map, ...loaded] = await Promise.all([
    loadImage(`${base}/office/ground.png`),
    loadImage(`${base}/office/objects.png`),
    loadJson(`${base}/office/map.json`),
    ...sprites.map(async (name) => {
      const url = `${base}/characters/${name}-sheet`;
      const [image, sheet] = await Promise.all([loadImage(`${url}.png`), loadJson(`${url}.json`)]);
      return [name, { image, sheet }];
    }),
  ]);
  const sheets = new Map(loaded);

  const desks = desksOf(map);
  const enter = (actor) => {
    const seat = actor.desk === undefined ? null : desks[actor.desk]?.seat;
    const mover = createMover({
      tile: seat ?? actor.tile ?? map.spawn,
      dir: seat ? 'back' : actor.dir ?? 'front',
    });
    if (seat) mover.mode = 'sit';
    return { actor, sprite: sheets.get(actor.sprite) ?? sheets.values().next().value, mover };
  };
  const cast = actors.map(enter);
  const onChair = (m) => m.mode === 'sit' && desks.some((d) => d.seat.x === m.tile.x && d.seat.y === m.tile.y);
  const player = cast.find((c) => c.actor.player) ?? cast[0];
  const blockOthers = () => createBlocker(map, cast.filter((c) => c !== player).map((c) => c.mover.tile));
  let blocked = blockOthers();
  const isBlocked = (x, y) => blocked(x, y);
  const env = { isBlocked, jumpMs: (dir) => tagDuration(player.sprite.sheet, `jump-${dir}`) };
  const present = new Set(cast.map((c) => c.actor.id)); // those here from the start stay

  const scenery = map.objects.map((o, n) => {
    const kind = map.kinds[o.kind];
    return { kind, name: o.kind, x: o.x, y: o.y, h: kind.h, solid: kind.solid, n };
  });

  // Desk screens: the two lines shown on a seated helper's monitor, by desk number.
  let screens = new Map();
  const screenItems = () => [...screens].flatMap(([desk, lines]) => {
    const d = desks[desk];
    if (!d) return [];
    const kind = map.kinds[map.objects.find((o) => o.x === d.x && o.y === d.y && o.kind.startsWith('desk')).kind];
    return [{ kind, x: d.x, y: d.y, h: kind.h, solid: false, n: 10000 + desk, screen: lines }];
  });

  // The wall board: { rows: [{title, status, busy}], more }, or null for none.
  let board = null;
  function drawBoard({ rows, more }) {
    // Hung on the studio wall, between the whiteboard and the shelf.
    const x = 8 * TILE;
    const y = 3;
    const w = 3 * TILE - 2;
    const h = 9 + 8 * rows.length + (more ? 8 : 0);
    ctx.fillStyle = '#14202a';
    ctx.fillRect(x, y, w, h);
    ctx.font = '5px monospace';
    ctx.textAlign = 'left';
    ctx.fillStyle = '#f3ebd8';
    ctx.fillText('HELPERS', x + 2, y + 7);
    rows.forEach((r, i) => {
      const line = y + 15 + i * 8;
      ctx.fillStyle = r.busy ? '#e6e6e6' : '#8a9199';
      ctx.fillText(r.title, x + 2, line);
      ctx.textAlign = 'right';
      ctx.fillStyle = r.busy ? '#7be07b' : '#8a9199';
      ctx.fillText(r.status, x + w - 2, line);
      ctx.textAlign = 'left';
    });
    if (more) {
      ctx.fillStyle = '#8a9199';
      ctx.fillText(`+ ${more} more`, x + 2, y + 15 + rows.length * 8);
    }
  }

  const ctx = canvas.getContext('2d');
  const mapW = map.width * TILE;
  const mapH = map.height * TILE;
  let scale = 1;
  let zoom = 1;
  let size = [mapW, mapH]; // the last box given to resize
  let inputEnabled = true;
  let alive = true;
  let frameId = 0;
  let lastTime = null;

  function drawShadow(px, py) {
    // Row by row so the oval stays made of whole pixels.
    ctx.fillStyle = 'rgba(29, 22, 64, 0.3)';
    for (let dy = -4; dy <= 4; dy++) {
      const half = Math.floor(11 * Math.sqrt(1 - (dy / 4) ** 2));
      ctx.fillRect(px + 16 - half, py + 27 + dy, half * 2 + 1, 1);
    }
  }

  function draw() {
    const placed = cast.map((c, n) => {
      const p = position(c.mover);
      const lift = onChair(c.mover) ? SEAT_LIFT : 0;
      return { char: true, c, n, lift, px: Math.round(p.x * TILE), py: Math.round(p.y * TILE) };
    });
    const me = placed.find((d) => d.c === player);
    const camX = cameraAxis(me.px + 16, canvas.width, mapW);
    const camY = cameraAxis(me.py + 16, canvas.height, mapH);

    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.clearRect(0, 0, canvas.width, canvas.height);
    ctx.setTransform(1, 0, 0, 1, -camX, -camY);
    ctx.drawImage(ground, 0, 0);
    for (const d of placed) if (!d.lift) drawShadow(d.px, d.py);

    // A chair with someone on it, or standing on its cell, is drawn over them.
    const inFront = (s) => s.name?.startsWith('chair') && placed.some((d) => d.c.mover.tile.x === s.x && d.c.mover.tile.y === s.y);
    const drawObject = (d) => {
      const { sx, sw, sh, up } = d.kind;
      ctx.drawImage(objects, sx, 0, sw, sh, d.x * TILE, d.y * TILE - up, sw, sh);
    };
    for (const d of drawOrder([...scenery.filter((s) => !inFront(s)), ...screenItems(), ...placed])) {
      if (d.char) {
        const { image, sheet } = d.c.sprite;
        const f = sheet.frames[animFrame(d.c.mover, sheet)].frame;
        ctx.drawImage(image, f.x, f.y, f.w, f.h, d.px - 8, d.py - 17 - d.lift, f.w, f.h);
      } else if (d.screen) {
        // The monitor's dark glass sits 4px in and 3px down from the desk's top left.
        const x = d.x * TILE + 4;
        const y = d.y * TILE - d.kind.up + 3;
        ctx.fillStyle = '#0f1a1f';
        ctx.fillRect(x, y, 25, 16);
        ctx.save();
        ctx.beginPath();
        ctx.rect(x, y, 25, 16);
        ctx.clip();
        ctx.font = '5px monospace';
        ctx.fillStyle = d.screen[1] === 'Done' ? '#8a9199' : '#7be07b';
        ctx.fillText(d.screen[0], x + 1, y + 6);
        ctx.fillText(d.screen[1], x + 1, y + 13);
        ctx.restore();
      } else {
        drawObject(d);
      }
    }
    for (const s of scenery.filter(inFront)) drawObject(s);

    if (board) drawBoard(board);

    const people = placed.map(({ c, px, py, lift }) => ({
      id: c.actor.id,
      name: c.actor.name,
      tile: { ...c.mover.tile },
      headX: (px + 16 - camX) * scale,
      headY: (py - 15 - lift - camY) * scale,
    }));
    const plates = desks.map((d) => ({
      desk: d.desk,
      seat: d.seat,
      headX: (d.x * TILE + TILE - camX) * scale,
      headY: (d.y * TILE + TILE - camY) * scale,
    }));
    return { people, plates };
  }

  function frame(time) {
    if (!alive) return;
    const ms = lastTime === null ? 0 : Math.max(0, Math.min(MAX_FRAME_MS, time - lastTime));
    lastTime = time;
    for (const c of cast) update(c.mover, ms, c === player ? env : { isBlocked, jumpMs: () => 0 });
    const { people, plates } = draw();
    onFrame?.(people, plates);
    if (alive) frameId = requestAnimationFrame(frame); // onFrame may have destroyed us
  }

  // The canvas holds world pixels and CSS blows it up to the zoom.
  function resize(cssWidth, cssHeight) {
    if (!alive) return;
    size = [cssWidth, cssHeight];
    scale = scaleFor(cssWidth, cssHeight, mapW, mapH, window.devicePixelRatio) * zoom;
    canvas.width = Math.max(1, Math.ceil(cssWidth / scale));
    canvas.height = Math.max(1, Math.ceil(cssHeight / scale));
    canvas.style.width = `${canvas.width * scale}px`;
    canvas.style.height = `${canvas.height * scale}px`;
    canvas.style.imageRendering = 'pixelated';
    ctx.imageSmoothingEnabled = false; // resizing the canvas resets this
    draw(); // resizing also blanks it
  }

  const stopKeys = () => clear(player.mover);

  function onKeyDown(e) {
    const { code } = e;
    if (code === 'MetaLeft' || code === 'MetaRight' || code === 'ControlLeft' || code === 'ControlRight') {
      stopKeys(); // macOS drops keyup events while Cmd is held
      return;
    }
    if (!inputEnabled || e.metaKey || e.ctrlKey || ownsKeys(e.target)) return;
    player.mover.shift = !!e.shiftKey;
    if (code === 'KeyE') {
      const near = !e.repeat && deskNear(desks, player.mover.tile);
      if (near) onDesk?.(near.desk);
      return;
    }
    const action = code === 'Space' ? jump : code === 'KeyC' ? sit : null;
    if (!action && !KEY_DIRS[code]) return;
    if (code === 'Space' || code.startsWith('Arrow')) e.preventDefault();
    if (e.repeat) return;
    if (action) action(player.mover);
    else press(player.mover, code);
  }

  function onKeyUp(e) {
    player.mover.shift = !!e.shiftKey;
    if (e.code === 'MetaLeft' || e.code === 'MetaRight') stopKeys();
    else release(player.mover, e.code);
  }

  function onFocusOut(e) {
    if (!e.relatedTarget || !keyTarget.contains(e.relatedTarget)) stopKeys();
  }

  keyTarget.addEventListener('keydown', onKeyDown);
  keyTarget.addEventListener('keyup', onKeyUp);
  keyTarget.addEventListener('focusout', onFocusOut);
  window.addEventListener('blur', stopKeys);

  resize(canvas.clientWidth || 768, canvas.clientHeight || 576);
  frameId = requestAnimationFrame(frame);

  return {
    deskCount: desks.length,
    // Replaces everyone who joined after the start; each one needs an id and a desk.
    setGuests(guests) {
      if (!alive) return;
      const before = new Map(cast.map((c) => [c.actor.id, c]));
      cast.splice(0, cast.length, ...cast.filter((c) => present.has(c.actor.id)), ...guests.map((actor) => {
        const old = before.get(actor.id);
        if (old && old.actor.desk === actor.desk && old.actor.sprite === actor.sprite) return { ...old, actor };
        return enter(actor);
      }));
      blocked = blockOthers();
    },
    // [{desk, lines: [task, step]}] for each seated helper; empty clears them.
    setScreens(list) {
      if (!alive) return;
      screens = new Map(list.map((s) => [s.desk, s.lines]));
    },
    // The wall board, from boardRows(); null hides it.
    setBoard(data) {
      if (!alive) return;
      board = data;
    },
    setInputEnabled(enabled) {
      inputEnabled = !!enabled;
      if (!inputEnabled) stopKeys();
    },
    resize,
    // One of ZOOMS. Zoomed in, the camera follows the player.
    setZoom(value) {
      if (!alive || !ZOOMS.includes(value)) return;
      zoom = value;
      resize(...size);
    },
    destroy() {
      if (!alive) return;
      alive = false;
      cancelAnimationFrame(frameId);
      keyTarget.removeEventListener('keydown', onKeyDown);
      keyTarget.removeEventListener('keyup', onKeyUp);
      keyTarget.removeEventListener('focusout', onFocusOut);
      window.removeEventListener('blur', stopKeys);
    },
  };
}
