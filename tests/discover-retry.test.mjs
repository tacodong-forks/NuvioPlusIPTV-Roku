import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const ui = readFileSync(new URL('../components/Discover.brs', import.meta.url), 'utf8');
const task = readFileSync(new URL('../components/tasks/DiscoverTask.brs', import.meta.url), 'utf8');
test('failed catalog pages keep offset and pause automatic paging until Retry', () => {
  assert.match(task, /count: 0, failed: true/);
  assert.match(ui, /if r\.failed = true[\s\S]*?return\s+end if[\s\S]*?m\.disc\.skip = m\.disc\.skip \+/);
  assert.match(ui, /m\.disc\.more and m\.disc\.failed <> true/);
  assert.match(ui, /if chip = "retryPage"\s+if .* then Disc_Load\(false\)/);
});
