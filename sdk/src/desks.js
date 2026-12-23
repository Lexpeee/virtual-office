// Gives every coworker a desk. An asked-for desk wins; otherwise a coworker keeps
// the one they had, else takes the first free one. Who does not fit is left out.
export function seatCoworkers(coworkers, deskCount, userDesk, previous = new Map()) {
  const desks = new Map();
  const taken = new Set();
  const give = (id, desk) => {
    if (desks.has(id) || taken.has(desk) || !(desk >= 0 && desk < deskCount)) return;
    desks.set(id, desk);
    taken.add(desk);
  };
  for (const c of coworkers) give(c.id, c.desk);
  if (userDesk !== undefined) taken.add(userDesk);
  for (const c of coworkers) give(c.id, previous.get(c.id));
  for (const c of coworkers) {
    for (let desk = 0; desk < deskCount && !desks.has(c.id); desk++) give(c.id, desk);
  }
  return coworkers.filter((c) => desks.has(c.id)).map((c) => ({ ...c, desk: desks.get(c.id) }));
}

// The two lines on a desk's screen: the task, then the step (or Done).
// Cut to what fits on a small screen; the full title stays in the chat log.
const SCREEN_CHARS = 22;
const cut = (text) => (text.length > SCREEN_CHARS ? `${text.slice(0, SCREEN_CHARS - 1)}…` : text);
export function screenLines(coworker) {
  const title = cut(coworker.task || 'Working');
  const status = coworker.status === 'busy' ? cut(coworker.step || 'Working') : 'Done';
  return [title, status];
}

// The wall board: busy helpers first, up to five rows, each line cut to fit.
export function boardRows(coworkers) {
  const sorted = [...coworkers.filter((c) => c.status === 'busy'), ...coworkers.filter((c) => c.status !== 'busy')];
  const short = (text, n) => (text.length > n ? `${text.slice(0, n - 1)}…` : text);
  return {
    rows: sorted.slice(0, 5).map((c) => ({
      title: short(c.task || 'Working', 14),
      status: c.status === 'busy' ? short(c.step || 'Working', 9) : 'Done',
      busy: c.status === 'busy',
    })),
    more: Math.max(0, sorted.length - 5),
  };
}

// How loud a desk's keyboard sound is: full at the desk, silent from 8 tiles away.
export function soundVolume(distance) {
  return Math.max(0, Math.min(1, 1 - distance / 8));
}
