import { test, mock, beforeEach, afterEach } from 'node:test';
import assert from 'node:assert/strict';
import { createChat } from '../src/chat.js';
import { css } from '../src/styles.js';

// Just enough DOM: tree, bubbling events, focus, settable sizes.
class Node {
  constructor(doc, tag) {
    Object.assign(this, { ownerDocument: doc, tag, children: [], parent: null });
    Object.assign(this, { attributes: {}, style: {}, listeners: {}, value: '', text: '', className: '' });
  }
  appendChild(child) {
    child.parent = this;
    this.children.push(child);
    return child;
  }
  remove() {
    if (this.ownerDocument.active === this) this.blur();
    if (this.parent) this.parent.children.splice(this.parent.children.indexOf(this), 1);
    this.parent = null;
  }
  setAttribute(name, value) { this.attributes[name] = value; }
  set textContent(value) { this.children = []; this.text = String(value); }
  get textContent() { return this.text + this.children.map((c) => c.textContent).join(''); }
  set innerHTML(_) { throw new Error('innerHTML is not allowed'); }
  get offsetWidth() { return this.textContent.length * 10; }
  get offsetHeight() { return 20; }
  addEventListener(type, fn) { (this.listeners[type] ??= new Set()).add(fn); }
  removeEventListener(type, fn) { this.listeners[type]?.delete(fn); }
  dispatch(type, init = {}, bubbles = true) {
    const event = { target: this, defaultPrevented: false, ...init };
    event.preventDefault = () => { event.defaultPrevented = true; };
    for (let node = this; node; node = bubbles ? node.parent : null) {
      for (const fn of node.listeners[type] ?? []) fn(event);
    }
    return event;
  }
  focus() {
    if (this.ownerDocument.active === this) return;
    this.ownerDocument.active = this;
    this.dispatch('focus', {}, false);
  }
  blur() {
    if (this.ownerDocument.active !== this) return;
    this.ownerDocument.active = null;
    this.dispatch('blur', {}, false);
  }
  find(className) {
    return this.children.flatMap((c) => [...(c.className === className ? [c] : []), ...c.find(className)]);
  }
}

let box, panel, overlay, calls, chat, input;

beforeEach(() => {
  mock.timers.enable({ apis: ['setTimeout'] });
  const doc = { active: null, createElement: (tag) => new Node(doc, tag) };
  box = new Node(doc, 'div');
  panel = box.appendChild(new Node(doc, 'div'));
  overlay = box.appendChild(new Node(doc, 'div'));
  Object.assign(overlay, { clientWidth: 400, clientHeight: 300 });
  calls = [];
  chat = createChat({
    keyTarget: box,
    panel,
    overlay,
    onSend: (text) => calls.push(['send', text]),
    onFocusChange: (focused) => calls.push(['focus', focused]),
    onEscape: () => calls.push(['escape']),
  });
  [input] = panel.find('po-input');
});

afterEach(() => mock.timers.reset());

const press = (node, key, extra) => node.dispatch('keydown', { key, ...extra });
const at = (node) => node.style.transform.match(/-?\d+/g).map(Number);
const john = (headX, headY) => [{ id: 'john', name: 'John', headX, headY }];

test('input is labelled and log is announced', () => {
  const [log] = panel.find('po-log');
  assert.equal(log.attributes['aria-live'], 'polite');
  assert.equal(log.attributes.role, 'log');
  assert.equal(input.parent.tag, 'label');
  assert.equal(panel.find('po-label')[0].textContent, 'Message');
});

test('empty, whitespace and composing Enter send nothing', () => {
  input.focus();
  calls.length = 0;
  for (const value of ['', '   \t ']) {
    input.value = value;
    assert.ok(press(input, 'Enter').defaultPrevented);
  }
  input.value = 'kana';
  press(input, 'Enter', { isComposing: true });
  assert.deepEqual(calls, []);
  assert.equal(input.value, 'kana');
});

test('Enter sends trimmed text once, clears, keeps focus', () => {
  input.focus();
  calls.length = 0;
  input.value = '  hi there ';
  press(input, 'Enter');
  assert.deepEqual(calls, [['send', 'hi there']]);
  assert.equal(input.value, '');
  assert.equal(input.ownerDocument.active, input);
});

test('Enter on the box focuses the input and reports it', () => {
  assert.ok(press(box, 'Enter').defaultPrevented);
  assert.equal(input.ownerDocument.active, input);
  assert.deepEqual(calls, [['focus', true]]);
});

test('Escape blurs, then calls onEscape', () => {
  input.focus();
  calls.length = 0;
  press(input, 'Escape');
  assert.deepEqual(calls, [['focus', false], ['escape']]);
});

test('markup shows literally', () => {
  chat.addMessage('<i>n</i>', '<b>');
  chat.showBubble('john', '<b>');
  assert.equal(panel.find('po-message-name')[0].textContent, '<i>n</i>');
  assert.equal(panel.find('po-message-text')[0].textContent, '<b>');
  assert.equal(overlay.find('po-bubble')[0].textContent, '<b>');
});

test('bubble lasts 4 s and a new one restarts the clock', () => {
  chat.showBubble('john', 'one');
  mock.timers.tick(3000);
  chat.showBubble('john', 'two');
  mock.timers.tick(3999);
  assert.equal(overlay.find('po-bubble').length, 1);
  assert.equal(overlay.find('po-bubble')[0].textContent, 'two');
  mock.timers.tick(1);
  assert.equal(overlay.find('po-bubble').length, 0);
});

test('tag sits on the head point, bubble above it', () => {
  chat.showBubble('john', 'hey');
  chat.updateOverlays(john(100, 100));
  assert.deepEqual(at(overlay.find('po-tag')[0]), [80, 80]); // 40x20
  assert.deepEqual(at(overlay.find('po-bubble')[0]), [85, 56]); // 30x20
});

test('tag and bubble clamp inside the overlay without overlapping', () => {
  chat.showBubble('john', 'a longer line');
  chat.updateOverlays(john(5, 10));
  assert.deepEqual(at(overlay.find('po-bubble')[0]), [0, 0]);
  assert.deepEqual(at(overlay.find('po-tag')[0]), [0, 24]);
  chat.updateOverlays(john(398, 305));
  assert.deepEqual(at(overlay.find('po-tag')[0]), [360, 280]);
  assert.deepEqual(at(overlay.find('po-bubble')[0]), [270, 256]);
});

test('off-screen actors are hidden, not pinned to the edge', () => {
  chat.showBubble('john', 'hey');
  for (const [x, y] of [[-50, 100], [450, 100], [100, 400], [100, -200]]) {
    chat.updateOverlays(john(x, y));
    assert.equal(overlay.find('po-tag')[0].style.visibility, 'hidden');
    assert.equal(overlay.find('po-bubble')[0].style.visibility, 'hidden');
  }
  chat.updateOverlays(john(100, 100));
  assert.equal(overlay.find('po-tag')[0].style.visibility, 'visible');
});

test('elements are reused per actor and removed when the actor goes', () => {
  chat.updateOverlays(john(100, 100));
  const [tag] = overlay.find('po-tag');
  chat.updateOverlays(john(120, 100));
  assert.deepEqual(overlay.find('po-tag'), [tag]);
  chat.updateOverlays([]);
  assert.equal(overlay.children.length, 0);
});

test('destroy clears timers, listeners and nodes, and fires no callbacks', () => {
  input.focus();
  chat.showBubble('john', 'hey');
  chat.updateOverlays(john(100, 100));
  const [bubble] = overlay.find('po-bubble');
  const clear = mock.method(globalThis, 'clearTimeout');
  calls.length = 0;
  chat.destroy();
  chat.destroy();
  assert.equal(clear.mock.callCount(), 1);
  clear.mock.restore();
  assert.equal(panel.children.length, 0);
  assert.equal(overlay.children.length, 0);
  assert.equal(bubble.parent, null);
  for (const node of [box, input]) {
    for (const set of Object.values(node.listeners)) assert.equal(set.size, 0);
  }
  press(box, 'Enter');
  chat.addMessage('a', 'b');
  chat.showBubble('john', 'late');
  chat.updateOverlays(john(1, 1));
  mock.timers.tick(10000);
  assert.deepEqual(calls, []);
  assert.equal(panel.children.length + overlay.children.length, 0);
});

test('every CSS selector starts with .po-', () => {
  const preludes = [...css.replace(/\/\*[\s\S]*?\*\//g, '').matchAll(/([^{};]+)\{/g)];
  const selectors = preludes
    .map((m) => m[1].trim())
    .filter((s) => !s.startsWith('@'))
    .flatMap((s) => s.split(','));
  assert.ok(selectors.length > 10);
  for (const selector of selectors) assert.match(selector.trim(), /^\.po-/);
});

test('tags and bubbles of neighbouring actors do not cover each other', () => {
  const near = [{ id: 'john', name: 'John', headX: 100, headY: 200 }, { id: 'elder', name: 'Elder', headX: 120, headY: 200 }];
  chat.showBubble('john', 'hello there');
  chat.showBubble('elder', 'good to see you');
  chat.updateOverlays(near);
  const rects = [...overlay.find('po-tag'), ...overlay.find('po-bubble')].map((node) => {
    const [x, y] = at(node);
    return { x, y, w: node.offsetWidth, h: node.offsetHeight };
  });
  for (const [i, a] of rects.entries()) {
    for (const b of rects.slice(i + 1)) {
      assert.ok(a.x + a.w <= b.x || b.x + b.w <= a.x || a.y + a.h <= b.y || b.y + b.h <= a.y, JSON.stringify([a, b]));
    }
  }
});

test('a tag shows its status, and a desk plate is styled as a plate', () => {
  chat.updateOverlays([{ id: 'john', name: 'John', status: 'busy', headX: 100, headY: 200 },
    { id: 'desk-1', name: "John's desk", kind: 'plate', headX: 300, headY: 200 }]);
  const [tag] = overlay.find('po-tag');
  assert.equal(tag.attributes['data-status'], 'busy');
  assert.equal(overlay.find('po-tag po-plate')[0].textContent, "John's desk");
});
