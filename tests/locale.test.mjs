import { test } from "node:test";
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";

// The texts our own files use. Upstream's may have gaps of their own.
const OURS = /^(Sports|Catch|SetupSync|LoadPerf|LiveSearch|LiveMarks|LiveOptionsPlus|LiveMembershipUi|Order|Sleep|Source(?!sPanel)|Stalker|Calendar|OrigLang|Util|NuTube|Music)/;
const root = new URL("..", import.meta.url).pathname;
const texts = new Set();
for (const folder of ["components", "components/views", "components/tasks"])
  for (const file of readdirSync(root + folder))
    if (OURS.test(file) && file.endsWith(".brs"))
      for (const [, text] of readFileSync(`${root}${folder}/${file}`, "utf8").matchAll(/\bL\("([^"]+)"\)/g)) texts.add(text);

for (const file of readdirSync(root + "locale")) {
  test(`${file} can be read and has every text of ours`, () => {
    const table = JSON.parse(readFileSync(`${root}locale/${file}`, "utf8"));
    assert.deepEqual([...texts].filter((text) => !table[text]), []);
  });
}
