// Claude Code hook (SubagentStart / PreToolUse / SubagentStop): notes which helpers
// are working and what they are doing, so the office can show it. Saves only a
// helper's id, type, state, task title (from its own name) and a short step such as
// "Reading README.md". Never prompts, answers, file contents or command text.
// One file per helper, so helpers that start together cannot overwrite each other.
import { existsSync, mkdirSync, readFileSync, renameSync, writeFileSync } from 'node:fs';
import { basename, dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const TITLE_MAX = 80;

// Claude Code keeps each helper's own name next to the session record.
function taskTitle(event, id) {
  try {
    const meta = join(dirname(event.transcript_path), event.session_id, 'subagents', `agent-${id}.meta.json`);
    const { description } = JSON.parse(readFileSync(meta, 'utf8'));
    return String(description ?? '').slice(0, TITLE_MAX);
  } catch {
    return '';
  }
}

// What a helper is doing right now, in words that never include a command or a prompt.
export function describeStep(tool, input = {}) {
  const file = input.file_path ? basename(String(input.file_path)).slice(0, TITLE_MAX) : '';
  if (tool === 'Read') return `Reading ${file}`;
  if (tool === 'Edit' || tool === 'Write' || tool === 'NotebookEdit') return `Editing ${file}`;
  if (tool === 'Bash') return 'Running a command';
  if (tool === 'Grep' || tool === 'Glob') return 'Searching files';
  return `Using ${String(tool ?? 'a tool').slice(0, 30)}`;
}

function run() {
  const event = JSON.parse(readFileSync(0, 'utf8'));
  const id = String(event.agent_id ?? '').replace(/[^\w-]/g, '');
  if (!id) return; // the main conversation, not a helper
  const dir = process.env.OFFICE_HELPERS_DIR
    ?? join(dirname(fileURLToPath(import.meta.url)), '..', '.office', 'helpers');
  const file = join(dir, `${id}.json`);
  const before = existsSync(file) ? JSON.parse(readFileSync(file, 'utf8')) : null;
  const now = Date.now();
  const base = before ?? { id, state: 'busy', startedAt: now, task: taskTitle(event, id) };
  let record;

  if (event.hook_event_name === 'SubagentStop') {
    // A stop without a start is a background chore of Claude Code itself, not a helper.
    if (!before) return;
    record = { ...base, state: 'done', step: '', updatedAt: now };
  } else if (event.hook_event_name === 'PreToolUse') {
    record = { ...base, state: 'busy', step: describeStep(event.tool_name, event.tool_input), updatedAt: now };
  } else if (event.hook_event_name === 'SubagentStart') {
    record = { ...base, state: 'busy', step: 'Starting', updatedAt: now };
  } else {
    return;
  }
  record.type = String(event.agent_type || before?.type || '').slice(0, 40);
  record.task = record.task || taskTitle(event, id);

  mkdirSync(dir, { recursive: true });
  writeFileSync(`${file}.tmp`, JSON.stringify(record));
  renameSync(`${file}.tmp`, file);
}

// Only when Claude Code runs it; tests import describeStep without running a hook.
if (process.argv[1] === fileURLToPath(import.meta.url)) {
  try {
    run();
  } catch (error) {
    // Never get in the way of the session that is being watched.
    console.error(`office hook: ${error.message}`);
  }
}
