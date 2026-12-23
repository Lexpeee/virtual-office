import test from 'node:test';
import assert from 'node:assert/strict';
import { seatCoworkers, screenLines, boardRows, soundVolume } from '../src/desks.js';

const desks = (list) => list.map((c) => [c.id, c.desk]);

test('fills free desks and leaves the user desk alone', () => {
  assert.deepEqual(desks(seatCoworkers([{ id: 'a' }, { id: 'b' }], 5, 0)), [['a', 1], ['b', 2]]);
});

test('a coworker keeps their desk when others leave', () => {
  const previous = new Map([['b', 3]]);
  assert.deepEqual(desks(seatCoworkers([{ id: 'b' }, { id: 'c' }], 5, undefined, previous)), [['b', 3], ['c', 0]]);
});

test('an asked-for desk wins and nobody shares', () => {
  const list = [{ id: 'a' }, { id: 'b', desk: 0 }];
  assert.deepEqual(desks(seatCoworkers(list, 5)), [['a', 1], ['b', 0]]);
});

test('leaves out whoever does not fit', () => {
  assert.deepEqual(desks(seatCoworkers([{ id: 'a' }, { id: 'b' }, { id: 'c' }], 2)), [['a', 0], ['b', 1]]);
});

test('a busy helper shows its task and step on its screen', () => {
  assert.deepEqual(screenLines({ task: 'Full-screen office', step: 'Editing styles.js', status: 'busy' }), ['Full-screen office', 'Editing styles.js']);
});

test('a long line is cut to 22 characters with an ellipsis', () => {
  const [title] = screenLines({ task: 'x'.repeat(80), status: 'busy' });
  assert.equal(title.length, 22);
  assert.equal(title.at(-1), '…');
});

test('a finished helper shows Done, and a helper with no task says Working', () => {
  assert.deepEqual(screenLines({ task: 'Build', step: '', status: 'available' }), ['Build', 'Done']);
  assert.deepEqual(screenLines({ status: 'available' }), ['Working', 'Done']);
});

test('the wall board lists busy helpers first, at most five, and counts the rest', () => {
  const list = [
    { task: 'Done one', status: 'available' },
    { task: 'A', step: 'Reading a.md', status: 'busy' },
    { task: 'B', step: 'Editing b.js', status: 'busy' },
    { task: 'C', status: 'busy' },
    { task: 'D', status: 'busy' },
    { task: 'E', status: 'busy' },
    { task: 'F', status: 'busy' },
  ];
  const { rows, more } = boardRows(list);
  assert.deepEqual(rows.map((r) => r.title), ['A', 'B', 'C', 'D', 'E']);
  assert.equal(more, 2);
  assert.equal(rows[0].status, 'Reading a.md'.slice(0, 8) + '…');
});

test('sound fades from full at the desk to silent at 8 tiles', () => {
  assert.equal(soundVolume(0), 1);
  assert.equal(soundVolume(4), 0.5);
  assert.equal(soundVolume(8), 0);
  assert.equal(soundVolume(12), 0);
});
