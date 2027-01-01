import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const read = name => readFileSync(new URL(`../components/${name}.brs`, import.meta.url), 'utf8');
test('shuffle persists on preview selection and advances before Continue Watching is saved', () => {
  assert.match(read('EpisodeShuffle'), /St_Set\(Shuffle_Key\(\), \{ "titleId":/);
  assert.match(read('EpisodeShuffle'), /choice = "off"[\s\S]*?St_Set\(Shuffle_Key\(\), \{\}\)/);
  assert.match(read('Playback'), /Watched_Finish\(\)\s+Shuffle_Finished\(\)\s+NextUp_Save\(\)/);
  assert.match(read('Playback'), /function nextEpisode\(\) as dynamic\s+if Shuffle_Active\(\) then return Shuffle_Next\(\)/);
});
