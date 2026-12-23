# Helpers that talk: plan for approval

**Status:** waiting for your approval. Nothing here has been built.

## What you will see

| Moment | What the helper does |
|---|---|
| It starts working | Speech bubble: "On it! Full-screen office, chat on right." |
| It moves to a different kind of work | Speech bubble: "Editing styles.js" |
| It finishes | Speech bubble: "All done: full-screen office." |
| You walk up and press **E** | It answers: "I'm working on <task>. Right now: editing styles.js." |

- A bubble floats above the helper's head for 4 seconds, like the chat bubbles now.
- The same line is added to the chat panel, so you can read what you missed.
- A bell button next to the zoom buttons mutes helper bubbles. Pressing E still works.
- The elder stays as it is. You cannot send instructions to a helper; they only talk.

This replaces the corner pop-up mentioned on the call: the bubble and the chat
panel already cover it, so a third place is left out.

## What gets saved

Today: helper ID, type, busy or done, times. This plan adds two short texts:

- **Task title:** the few words the helper was given as a name, at most 80 characters.
- **Current step:** an action and a file name only, such as "Reading README.md" or
  "Running a command".

Still never saved: prompts, answers, file contents, full folder paths, commands.
Both texts stay in `.office/helpers/` on your computer. A task title can mention
whatever the task is about, so delete that folder if you don't want it kept.

## Decisions for you

1. **Current step lines** (recommended: yes). Without them a bubble can only say the
   task title, started and finished. With them the tracking script runs on every
   tool a helper uses, which adds a split second to each.
2. **How often a helper speaks** (recommended: at most once every 10 seconds, and
   only when the line changes), so the office does not fill with bubbles.

## Build steps

### 1. Confirm what Claude Code tells the script

Run one tiny helper with a temporary logging hook, then remove it.

- Does a `PreToolUse` hook inside a helper carry `agent_id`, `tool_name` and `tool_input`?
- Where can the task title be read? A file beside the session record
  (`subagents/agent-<id>.meta.json`, field `description`) holds it today. It is not
  a documented feature, so it may change in a later version.

**If either answer is no:** stop and tell you. The fallback is bubbles for started
and finished only, using the helper's type.

### 2. Tracking script

Files: `tools/office-hook.mjs`, `.claude/settings.json`, `sdk/test/hook.test.js`

- Add `task` and `step` to each helper's record.
- Add a `PreToolUse` entry to the settings.
- Tests: title is cut at 80 characters; only the file name is kept; a command's text
  is never saved; a missing title file does not break anything.

### 3. Office (SDK)

Files: `sdk/src/index.js`, new `sdk/src/lines.js`, `sdk/index.d.ts`,
`sdk/test/lines.test.js`

- `Coworker` gains optional `task` and `step`.
- `lines.js` turns a change between two updates into the line to say (or none).
- Speak through the existing `say()` bubble; apply the 10-second limit.
- **E** next to a helper makes it answer; anywhere else it claims a desk as before.
- Bell button to mute.
- Helpers already there when the page loads stay quiet, so a reload is not noisy.

### 4. Demo, guide and check

Files: `demo/src/app/api/helpers/route.ts`, `docs/helper-tracking.md`

- Pass `task` and `step` to the office.
- Update "What is saved" in the guide, and the settings block for other projects.
  If you added the old block to your personal settings, you need to add the new
  `PreToolUse` entry too.
- Run tests and the build, then watch one real small helper in the browser.
