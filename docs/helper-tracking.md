# Showing Claude Code helpers in the office

When Claude Code starts a helper (a "subagent"), a character sits down at a free
desk and shows **Busy**. It speaks in a bubble above its head when it starts, when
it changes what it is doing, and when it finishes. Walk up to its chair and press
**E** to ask what it is doing. When it finishes, the character shows **Available**
and leaves as soon as it finishes. The ♪ button turns the helper's own chatter off;
asking still works.

## Try it

1. Start the office:

   ```bash
   npm run dev
   ```

2. Open http://localhost:3000
3. Open a **new** Claude Code session in this project folder. If it asks whether
   you trust the folder, say yes.
4. Ask: "Use a subagent to list the files in docs."

Someone should sit down within a few seconds.

## Other sessions

### Any session in this project folder

Nothing to do. The settings file `.claude/settings.json` in this folder already
has the tracking, so new sessions here use it.

### Sessions in your other projects

Add the same entry to your personal settings file, `~/.claude/settings.json`,
which applies to every project on your computer. Use the **full path** to the
script, so it always writes into this project.

If the file has no `"hooks"` section yet, add this one next to what is there
(keep your other settings):

```json
"hooks": {
  "SubagentStart": [
    { "hooks": [{ "type": "command", "command": "node \"/FULL/PATH/TO/pixels-gamers/tools/office-hook.mjs\"", "timeout": 10 }] }
  ],
  "PreToolUse": [
    { "hooks": [{ "type": "command", "command": "node \"/FULL/PATH/TO/pixels-gamers/tools/office-hook.mjs\"", "timeout": 10 }] }
  ],
  "SubagentStop": [
    { "hooks": [{ "type": "command", "command": "node \"/FULL/PATH/TO/pixels-gamers/tools/office-hook.mjs\"", "timeout": 10 }] }
  ]
}
```

Replace `/FULL/PATH/TO/pixels-gamers` with the folder's real path (run `pwd`
inside it). If you already have `SubagentStart` or `SubagentStop` entries, add
the new item inside the existing list instead.

To add it to **one** other project only, put the same block in that project's
`.claude/settings.json`.

Once it is in your personal settings, you can delete the `hooks` block from this
project's `.claude/settings.json`; having both is harmless.

To turn it off, delete the entries you added.

## What is saved

One small file per helper in `.office/helpers/`, holding its ID, its type, busy
or done, its name (the title Claude Code gives it, up to 80 characters), what it is
doing now such as "Editing styles.js" or "Running a command", and two times. Never
prompts, answers, file contents or commands. Nothing is sent anywhere. Delete the
folder at any time. A task name can mention what the work is about, so delete it if
you don't want it kept.

## Limits

- Only helpers are shown, not the main conversation.
- It works while the office runs on this same computer. Cloud sessions cannot
  reach it.
- There are nine desks. Working helpers get them first.
- If a session is closed while a helper is working, its character can stay Busy
  for up to 2 hours.
- Using the SDK in another app? Call `office.setCoworkers(list)` with your own
  list; `demo/src/app/api/helpers/route.ts` shows how this demo builds it.
- Without Node on your computer the script cannot run.
