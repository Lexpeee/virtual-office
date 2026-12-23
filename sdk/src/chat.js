// Chat panel, name tags and speech bubbles. Nothing here touches window/document
// at import time: every node comes from the ownerDocument of the elements passed in.

const BUBBLE_MS = 4000;
const GAP = 4; // px between a bubble and its name tag
const HEAD_SLACK = 96; // how far above the top edge a tag may be while its body can still show

const clamp = (value, min, max) => Math.max(min, Math.min(value, max));

export function createChat({ keyTarget, panel, overlay, onSend, onFocusChange, onEscape }) {
  const panelDoc = panel.ownerDocument;
  const overlayDoc = overlay.ownerDocument;
  const actorsById = new Map(); // id -> { tag, bubble, timer, name, tagSize, bubbleSize }
  let destroyed = false;

  function make(doc, tag, className, text) {
    const node = doc.createElement(tag);
    node.className = className;
    if (text !== undefined) node.textContent = text;
    return node;
  }

  const log = make(panelDoc, 'div', 'po-log');
  log.setAttribute('role', 'log');
  log.setAttribute('aria-live', 'polite');
  log.setAttribute('aria-label', 'Chat messages');

  const label = make(panelDoc, 'label', 'po-field');
  const input = make(panelDoc, 'input', 'po-input');
  input.setAttribute('type', 'text');
  input.setAttribute('maxlength', '200');
  input.setAttribute('autocomplete', 'off');
  input.setAttribute('placeholder', 'Press Enter to chat');
  label.appendChild(make(panelDoc, 'span', 'po-label', 'Message'));
  label.appendChild(input);
  label.appendChild(make(panelDoc, 'span', 'po-hint', 'Enter sends. Esc returns to walking.'));

  panel.appendChild(log);
  panel.appendChild(label);

  function onInputKey(event) {
    if (event.isComposing) return; // Enter/Esc belong to the IME while composing
    if (event.key === 'Enter') {
      event.preventDefault();
      if (event.repeat) return;
      const text = input.value.trim();
      if (!text) return;
      input.value = '';
      onSend?.(text);
    } else if (event.key === 'Escape') {
      event.preventDefault();
      input.blur();
      onEscape?.();
    }
  }

  function onBoxKey(event) {
    // Keys typed in the input bubble up to here; they were handled above.
    if (event.target === input || event.key !== 'Enter') return;
    if (event.repeat || event.isComposing || event.ctrlKey || event.metaKey) return;
    event.preventDefault();
    input.focus();
  }

  const onFocus = () => onFocusChange?.(true);
  const onBlur = () => onFocusChange?.(false);

  input.addEventListener('keydown', onInputKey);
  input.addEventListener('focus', onFocus);
  input.addEventListener('blur', onBlur);
  keyTarget.addEventListener('keydown', onBoxKey);

  function entry(id) {
    let actor = actorsById.get(id);
    if (!actor) {
      actor = { tag: null, bubble: null, timer: null, name: null, tagSize: null, bubbleSize: null };
      actorsById.set(id, actor);
    }
    return actor;
  }

  function overlayNode(className, text) {
    const node = make(overlayDoc, 'div', className, text);
    node.setAttribute('aria-hidden', 'true'); // the log already announces messages
    node.style.visibility = 'hidden'; // until positioned; still measurable
    overlay.appendChild(node);
    return node;
  }

  function measure(node) {
    const size = { w: node.offsetWidth, h: node.offsetHeight };
    return size.w && size.h ? size : null; // not laid out yet: try again next frame
  }

  function place(node, x, y) {
    node.style.transform = `translate(${Math.round(x)}px, ${Math.round(y)}px)`;
    node.style.visibility = 'visible';
  }

  function removeBubble(actor) {
    clearTimeout(actor.timer);
    actor.bubble?.remove();
    actor.timer = actor.bubble = actor.bubbleSize = null;
  }

  function addMessage(name, text) {
    if (destroyed) return;
    const line = make(panelDoc, 'div', 'po-message');
    line.appendChild(make(panelDoc, 'span', 'po-message-name', name));
    line.appendChild(make(panelDoc, 'span', 'po-message-text', text));
    log.appendChild(line);
    log.scrollTop = log.scrollHeight;
  }

  function showBubble(actorId, text) {
    if (destroyed) return;
    const actor = entry(actorId);
    if (actor.bubble) {
      clearTimeout(actor.timer);
      actor.bubble.textContent = text;
      actor.bubbleSize = null;
    } else {
      actor.bubble = overlayNode('po-bubble', text);
    }
    actor.timer = setTimeout(() => removeBubble(actor), BUBBLE_MS);
  }

  function updateOverlays(actors) {
    if (destroyed) return;
    const seen = new Set();
    for (const { id, name, status, kind } of actors) {
      seen.add(id);
      const actor = entry(id);
      if (!actor.tag) actor.tag = overlayNode(kind === 'plate' ? 'po-tag po-plate' : 'po-tag');
      if (status && actor.status !== status) {
        actor.status = status;
        actor.tag.setAttribute('data-status', status);
        actor.tagSize = null;
      }
      if (actor.name !== name) {
        actor.name = name;
        actor.tag.textContent = name;
        actor.tagSize = null;
      }
    }
    for (const [id, actor] of actorsById) {
      // Entries without a tag only hold a bubble for an actor not yet positioned.
      if (seen.has(id) || !actor.tag) continue;
      removeBubble(actor);
      actor.tag.remove();
      actorsById.delete(id);
    }

    // All layout reads before any position writes.
    const width = overlay.clientWidth;
    const height = overlay.clientHeight;
    for (const { id } of actors) {
      const actor = actorsById.get(id);
      actor.tagSize ??= measure(actor.tag);
      if (actor.bubble) actor.bubbleSize ??= measure(actor.bubble);
    }

    // Each actor is one column (bubble over tag). Earlier actors keep their place;
    // a later one that would cover them is lifted above.
    const taken = [];
    for (const { id, headX, headY } of actors) {
      const { tag, bubble, tagSize, bubbleSize } = actorsById.get(id);
      const offScreen = !tagSize
        || headX + tagSize.w / 2 < 0
        || headX - tagSize.w / 2 > width
        || headY - tagSize.h > height
        || headY < -HEAD_SLACK;
      if (offScreen) {
        tag.style.visibility = 'hidden';
        if (bubble) bubble.style.visibility = 'hidden';
        continue;
      }
      // headX/headY is the bottom-centre of the tag. The bubble stacks above it,
      // so at the top edge the tag is pushed down to make room.
      const room = bubbleSize ? bubbleSize.h + GAP : 0;
      const w = Math.max(tagSize.w, bubbleSize?.w ?? 0);
      const x = clamp(headX - w / 2, 0, width - w);
      let top = clamp(headY - tagSize.h, room, height - tagSize.h);
      for (let hit; (hit = taken.find((r) => x < r.x + r.w && r.x < x + w
        && top - room < r.bottom && r.top < top + tagSize.h));) {
        const lifted = hit.top - GAP - tagSize.h;
        if (lifted < room) break; // no space above: overlap rather than leave the view
        top = lifted;
      }
      taken.push({ x, w, top: top - room, bottom: top + tagSize.h });
      place(tag, clamp(headX - tagSize.w / 2, 0, width - tagSize.w), top);
      if (bubbleSize) {
        place(
          bubble,
          clamp(headX - bubbleSize.w / 2, 0, width - bubbleSize.w),
          Math.max(0, top - room),
        );
      }
    }
  }

  function destroy() {
    if (destroyed) return;
    destroyed = true;
    // Listeners first: removing a focused input fires blur in some browsers.
    input.removeEventListener('keydown', onInputKey);
    input.removeEventListener('focus', onFocus);
    input.removeEventListener('blur', onBlur);
    keyTarget.removeEventListener('keydown', onBoxKey);
    for (const actor of actorsById.values()) {
      removeBubble(actor);
      actor.tag?.remove();
    }
    actorsById.clear();
    log.remove();
    label.remove();
  }

  return { addMessage, showBubble, updateOverlays, destroy };
}
