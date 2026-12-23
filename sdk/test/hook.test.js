import test from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describeStep } from '../../tools/office-hook.mjs';

const script = fileURLToPath(new URL('../../tools/office-hook.mjs', import.meta.url));

function setup(t) {
  const root = mkdtempSync(join(tmpdir(), 'office-hook-'));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const dir = join(root, 'helpers');
  const send = (event) => execFileSync(process.execPath, [script], {
    input: JSON.stringify({ session_id: 's1', transcript_path: join(root, 's1.jsonl'), ...event }),
    env: { ...process.env, OFFICE_HELPERS_DIR: dir },
  });
  const read = (id = 'abc') => JSON.parse(readFileSync(join(dir, `${id}.json`), 'utf8'));
  return { root, send, read, dir };
}

test('a helper starting and finishing is recorded without private text', (t) => {
  const { send, read, dir } = setup(t);
  send({ hook_event_name: 'SubagentStart', agent_id: 'abc', agent_type: 'Explore', prompt: 'secret' });
  assert.equal(read().state, 'busy');
  send({ hook_event_name: 'SubagentStop', agent_id: 'abc', last_assistant_message: 'secret' });
  assert.equal(read().state, 'done');
  assert.equal(read().type, 'Explore');
  assert.doesNotMatch(readFileSync(join(dir, 'abc.json'), 'utf8'), /secret/);
  send({ hook_event_name: 'SubagentStop', agent_id: 'never-started' });
  assert.equal(existsSync(join(dir, 'never-started.json')), false);
});

test('a tool step shows the file name, never a command or file contents', (t) => {
  const { send, read } = setup(t);
  send({ hook_event_name: 'SubagentStart', agent_id: 'abc', agent_type: 'general-purpose' });
  send({ hook_event_name: 'PreToolUse', agent_id: 'abc', tool_name: 'Read', tool_input: { file_path: '/home/x/notes/README.md' } });
  assert.equal(read().step, 'Reading README.md');
  send({ hook_event_name: 'PreToolUse', agent_id: 'abc', tool_name: 'Bash', tool_input: { command: 'curl -H "token: hunter2"' } });
  assert.equal(read().step, 'Running a command');
  assert.doesNotMatch(JSON.stringify(read()), /hunter2|curl/);
});

test('the task title comes from the helper name Claude Code keeps', (t) => {
  const { root, send, read } = setup(t);
  const sub = join(root, 's1', 'subagents');
  mkdirSync(sub, { recursive: true });
  writeFileSync(join(sub, 'agent-abc.meta.json'), JSON.stringify({ description: 'Full-screen office, chat on right' }));
  send({ hook_event_name: 'SubagentStart', agent_id: 'abc', agent_type: 'general-purpose' });
  assert.equal(read().task, 'Full-screen office, chat on right');
});

test('a long title is cut to 80 characters', (t) => {
  const { root, send, read } = setup(t);
  const sub = join(root, 's1', 'subagents');
  mkdirSync(sub, { recursive: true });
  writeFileSync(join(sub, 'agent-abc.meta.json'), JSON.stringify({ description: 'x'.repeat(200) }));
  send({ hook_event_name: 'SubagentStart', agent_id: 'abc' });
  assert.equal(read().task.length, 80);
});

test('main-conversation tool calls are ignored', (t) => {
  const { send, dir } = setup(t);
  send({ hook_event_name: 'PreToolUse', tool_name: 'Read', tool_input: { file_path: 'a.md' } });
  assert.equal(existsSync(dir), false);
});

test('describeStep names the kind of work and nothing private', () => {
  assert.equal(describeStep('Edit', { file_path: '/a/b/styles.js' }), 'Editing styles.js');
  assert.equal(describeStep('Grep', { pattern: 'secret' }), 'Searching files');
  assert.equal(describeStep('WebFetch', { url: 'https://x' }), 'Using WebFetch');
});
