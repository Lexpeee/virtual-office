import { createEngine, ZOOMS } from './engine.js';
import { createChat } from './chat.js';
import { css } from './styles.js';
import { seatCoworkers, screenLines, boardRows, soundVolume } from './desks.js';
import { createSound } from './sound.js';

const elderLines = [
  'Good to see you. Have you tried the arcade machine?',
  'The pond is nicest in the morning.',
  'Meeting room is free, if you need it.',
  'Take a seat. Press C, the grass is soft.',
];

const COWORKER_SPRITES = ['blue-sweater', 'green-sweater', 'violet-sweater'];

export const STATUSES = { available: 'Available', busy: 'Busy', away: 'Away' };

export function createOffice(container, {
  assetBaseUrl = '/office', user = { name: 'John' }, coworkers = [], onMessage, onDeskChange, onStatusChange,
} = {}) {
  const make = (tag, className, parent) => {
    const node = document.createElement(tag);
    if (className) node.className = className;
    parent.appendChild(node);
    return node;
  };
  const root = make('div', 'po-office', container);
  root.tabIndex = 0;
  root.setAttribute('role', 'application');
  root.setAttribute('aria-label', 'Office. Arrows or WASD walk, Shift runs, Space jumps, C sits, Enter chats.');
  make('style', '', root).textContent = css;
  const stage = make('div', 'po-stage', root);
  const canvas = make('canvas', 'po-canvas', stage);
  const overlay = make('div', 'po-overlay', stage);
  const panel = make('div', 'po-panel', root);

  const zoomBar = make('div', 'po-zoom', stage);
  let zoomStep = 0;
  const zoomBy = (change) => {
    zoomStep = Math.max(0, Math.min(ZOOMS.length - 1, zoomStep + change));
    engine.setZoom(ZOOMS[zoomStep]);
    showZoom();
  };
  const [zoomOut, zoomIn] = [['Zoom out', '\u2212', -1], ['Zoom in', '+', 1]].map(([label, sign, change]) => {
    const button = make('button', 'po-zoom-button', zoomBar);
    button.type = 'button';
    button.textContent = sign;
    button.title = label;
    button.setAttribute('aria-label', label);
    button.disabled = true;
    button.addEventListener('click', (event) => {
      zoomBy(change);
      if (event.detail) root.focus(); // a mouse click goes back to walking; keyboard users stay
    });
    return button;
  });
  const showZoom = () => {
    zoomOut.disabled = zoomStep === 0;
    zoomIn.disabled = zoomStep === ZOOMS.length - 1;
  };
  // Mutes what helpers say on their own; asking a helper still works.
  const bell = make('button', 'po-zoom-button', zoomBar);
  bell.type = 'button';
  bell.textContent = '\u266A';
  bell.title = 'Helper chatter';
  bell.setAttribute('aria-label', 'Helper chatter');
  bell.setAttribute('aria-pressed', 'false');
  bell.addEventListener('click', (event) => {
    muted = !muted;
    bell.setAttribute('aria-pressed', String(muted));
    bell.style.textDecoration = muted ? 'line-through' : '';
    if (event.detail) root.focus();
  });
  // Office sound: keyboard ticks from busy helpers nearby, and a chime when one finishes.
  const sfx = make('button', 'po-zoom-button', zoomBar);
  sfx.type = 'button';
  sfx.textContent = '\u266B';
  sfx.title = 'Office sound';
  sfx.setAttribute('aria-label', 'Office sound');
  sfx.setAttribute('aria-pressed', 'false');
  sfx.style.textDecoration = 'line-through';
  sfx.addEventListener('click', (event) => {
    sound.setOn(!sound.isOn());
    sfx.setAttribute('aria-pressed', String(sound.isOn()));
    sfx.style.textDecoration = sound.isOn() ? '' : 'line-through';
    if (event.detail) root.focus();
  });
  // Enter presses the button; it must not also open the chat.
  zoomBar.addEventListener('keydown', (event) => {
    if (event.key === 'Enter') event.stopPropagation();
  });

  const actors = [
    { id: 'you', name: user.name, sprite: user.sprite ?? 'red-sweater', player: true },
    { id: 'elder', name: 'Elder', sprite: 'elder', tile: { x: 8, y: 22 }, dir: 'front' },
  ];
  const names = Object.fromEntries(actors.map((a) => [a.id, a.name]));
  const status = new Map([['you', user.status ?? 'available']]);
  const deskOwner = new Map();
  if (user.desk !== undefined) deskOwner.set(user.desk, 'you');
  let wanted = coworkers;
  let seated = new Map(); // coworker id -> desk
  let known = new Map(); // coworker id -> the last list entry, with task and step
  let primed = false; // the first list from the host is taken in quietly
  let muted = false;
  const sound = createSound(); // off until the sound button is pressed
  const lastTick = new Map(); // helper id -> time of its last keyboard tick
  const lastSpoke = new Map(); // coworker id -> time of its last step line
  const STEP_GAP_MS = 10000;

  const picker = make('label', 'po-field', panel);
  make('span', 'po-label', picker).textContent = 'Your status';
  const select = make('select', 'po-status', picker);
  for (const [value, label] of Object.entries(STATUSES)) {
    const option = make('option', '', select);
    option.value = value;
    option.textContent = label;
  }
  select.value = status.get('you');
  make('span', 'po-hint', panel).textContent =
    'Click the office, then arrows or WASD walk. Shift runs, Space jumps, C sits, E claims a desk.';
  const team = make('ul', 'po-team', panel);
  team.setAttribute('aria-label', 'Team');
  const showTeam = () => {
    team.replaceChildren();
    for (const [id, value] of status) make('li', '', team).textContent = `${names[id]}: ${STATUSES[value]}`;
  };
  showTeam();
  let engine, observer, latest = [], typing = false, destroyed = false, line = 0;

  // Helpers talk on their own when they start, change step or finish.
  // Steps are throttled; starting and finishing always speak. Quiet on the first list.
  const announce = (list, quiet) => {
    const before = known;
    known = new Map(list.map((c) => [c.id, c]));
    if (quiet) return;
    const now = Date.now();
    for (const c of list) {
      const was = before.get(c.id);
      const busy = c.status === 'busy';
      const wasBusy = was?.status === 'busy';
      if (!busy && wasBusy) sound.chime();
      let line = null;
      if (busy && !wasBusy) line = `On it${c.task ? `: ${c.task}` : '!'}`;
      else if (!busy && wasBusy) line = `All done${c.task ? `: ${c.task}` : '.'}`;
      else if (busy && was && c.step !== was.step && c.step) {
        if (now - (lastSpoke.get(c.id) ?? 0) >= STEP_GAP_MS) line = c.step;
      }
      if (!line || muted) continue;
      if (line === c.step) lastSpoke.set(c.id, now);
      say(c.id, line);
    }
    // A finished helper leaves the list at once, so its last line is written here.
    for (const [id, was] of before) {
      if (was.status === 'busy' && !list.some((c) => c.id === id)) sound.chime();
      if (was.status === 'busy' && !list.some((c) => c.id === id) && !muted) {
        chat.addMessage(was.name, `All done${was.task ? `: ${was.task}` : '.'}`);
      }
    }
  };
  // Asking a helper: it says what it is doing, and when it is done, that.
  const replyFrom = (id) => {
    const c = known.get(id);
    const task = c.task ? `: ${c.task}` : '';
    say(id, c.status === 'busy' ? `I'm on it${task}. Right now: ${c.step || 'working'}.` : `I'm finished${task}.`);
  };

  // Needs the loaded map to know how many desks there are.
  const seat = (quiet = false) => {
    const userDesk = [...deskOwner].find(([, id]) => id === 'you')?.[0];
    const list = seatCoworkers(wanted, engine.deskCount, userDesk, seated);
    for (const id of seated.keys()) {
      deskOwner.delete(seated.get(id));
      status.delete(id);
      delete names[id];
    }
    seated = new Map(list.map((c) => [c.id, c.desk]));
    for (const c of list) {
      deskOwner.set(c.desk, c.id);
      status.set(c.id, c.status ?? 'available');
      names[c.id] = c.name;
    }
    announce(list, quiet); // after the names are set, so lines carry the name
    engine.setGuests(list.map(({ id, name, desk, sprite }) => ({
      id, name, desk, sprite: sprite ?? COWORKER_SPRITES[desk % COWORKER_SPRITES.length],
    })));
    engine.setScreens(list.map((c) => ({ desk: c.desk, lines: screenLines(c) })));
    engine.setBoard(boardRows(list));
    showTeam();
  };
  const timers = new Set();

  const say = (actorId, text) => {
    if (destroyed) return;
    chat.addMessage(names[actorId] ?? actorId, text);
    chat.showBubble(actorId, text);
  };
  const setStatus = (id, value) => {
    if (destroyed || !status.has(id) || !STATUSES[value] || status.get(id) === value) return;
    status.set(id, value);
    if (id === 'you') select.value = value;
    showTeam();
  };
  select.addEventListener('change', () => {
    setStatus('you', select.value);
    onStatusChange?.(select.value);
    root.focus();
  });
  const claim = (desk) => {
    const owner = deskOwner.get(desk);
    if (owner === 'you') return;
    if (owner && known.has(owner)) return replyFrom(owner);
    if (owner) return chat.addMessage('Office', `That desk belongs to ${names[owner]}.`);
    for (const [other, id] of deskOwner) if (id === 'you') deskOwner.delete(other);
    deskOwner.set(desk, 'you');
    chat.addMessage('Office', 'This desk is yours now.');
    onDeskChange?.(desk);
  };
  const elderIsNear = () => {
    const [you, elder] = ['you', 'elder'].map((id) => latest.find((a) => a.id === id)?.tile);
    return Boolean(you && elder) && Math.abs(you.x - elder.x) <= 2 && Math.abs(you.y - elder.y) <= 2;
  };
  const chat = createChat({
    keyTarget: root,
    panel,
    overlay,
    onSend(text) {
      say('you', text);
      onMessage?.(text);
      if (status.get('you') === 'busy' || !elderIsNear()) return;
      const timer = setTimeout(() => {
        timers.delete(timer);
        say('elder', elderLines[line++ % elderLines.length]);
      }, 1000);
      timers.add(timer);
    },
    onFocusChange(focused) {
      typing = focused;
      engine?.setInputEnabled(!focused);
    },
    onEscape: () => root.focus(),
  });

  const resize = () => engine.resize(stage.clientWidth, stage.clientHeight);
  const ready = createEngine({
    canvas,
    keyTarget: root,
    assetBaseUrl,
    actors,
    sprites: COWORKER_SPRITES,
    onFrame(people, plates) {
      latest = people;
      // A plate marks a claimed desk while its owner is elsewhere.
      const away = plates.filter(({ desk, seat }) => {
        const tile = people.find((p) => p.id === deskOwner.get(desk))?.tile;
        return tile && (tile.x !== seat.x || tile.y !== seat.y);
      });
      // Keyboard ticks for busy helpers near you; nearer means louder.
      const me = people.find((p) => p.id === 'you')?.tile;
      const now = performance.now();
      for (const p of people) {
        if (!me || p.id === 'you' || status.get(p.id) !== 'busy') continue;
        const volume = soundVolume(Math.hypot(p.tile.x - me.x, p.tile.y - me.y));
        if (volume > 0 && now - (lastTick.get(p.id) ?? 0) >= 500) {
          lastTick.set(p.id, now);
          sound.tick(volume);
        }
      }
      chat.updateOverlays([
        ...people.map((p) => ({ ...p, status: status.get(p.id) })),
        ...away.map((p) => ({ ...p, id: `desk-${p.desk}`, kind: 'plate', name: `${names[deskOwner.get(p.desk)]}'s desk` })),
      ]);
    },
    onDesk: claim,
  }).then(
    (loaded) => {
      if (destroyed) return loaded.destroy();
      engine = loaded;
      showZoom();
      seat(true);
      engine.setInputEnabled(!typing);
      observer = new ResizeObserver(resize);
      observer.observe(stage);
      resize();
    },
    (error) => {
      if (destroyed) return;
      const message = make('p', 'po-error', stage);
      message.setAttribute('role', 'alert');
      message.textContent = `The office could not load. ${error.message}`;
      throw error;
    },
  );
  ready.catch(() => {}); // already shown in the box; hosts may also await `ready`

  return {
    ready,
    say,
    setStatus,
    setCoworkers(list) {
      if (destroyed) return;
      const quiet = !primed;
      primed = true;
      wanted = list;
      if (engine) seat(quiet);
    },
    destroy() {
      if (destroyed) return;
      destroyed = true;
      timers.forEach(clearTimeout);
      observer?.disconnect();
      engine?.destroy();
      sound.destroy();
      chat.destroy();
      root.remove();
    },
  };
}
