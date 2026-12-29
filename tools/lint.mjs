// Checks every BrightScript and XML file. Problems upstream already has are
// counted in tools/lint-baseline.json; only new ones fail.
// After a merge from upstream: npm run lint -- --update
import { spawnSync } from "node:child_process";
import { closeSync, mkdtempSync, openSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { ROOT } from "./build.mjs";

const baselineFile = join(ROOT, "tools/lint-baseline.json");
const temp = mkdtempSync(join(tmpdir(), "roku-lint-"));
const project = join(temp, "bsconfig.json");
writeFileSync(
  project,
  JSON.stringify({
    rootDir: ROOT,
    files: ["manifest", "source/**/*", "components/**/*", "locale/**/*"],
    noEmit: true,
    createPackage: false
  })
);
// Into a file, not a pipe: the checker can exit before a pipe has taken all its output.
const outFile = join(temp, "out.txt");
const out = openSync(outFile, "w");
const run = spawnSync(process.execPath, [join(ROOT, "node_modules/brighterscript/dist/cli.js"), "--project", project], {
  stdio: ["ignore", out, out],
  cwd: ROOT
});
closeSync(out);
const output = readFileSync(outFile, "utf8");
rmSync(temp, { recursive: true, force: true });
const text = output.replace(/\x1b\[[0-9;]*m/g, "");
if (!/Validating project/.test(text)) {
  console.error(text || run.error);
  process.exit(2);
}
const found = {};
for (const [, file, message] of text.matchAll(/((?:components|source)\/[^\s:]+|manifest):\d+:\d+ - error (.+)/g)) {
  const key = `${file} ${message.trim()}`;
  found[key] = (found[key] || 0) + 1;
}
const total = Object.values(found).reduce((sum, n) => sum + n, 0);
const reported = Number(text.match(/Found (\d+) errors?/)?.[1] || 0);
if (total !== reported) {
  console.error(`Read ${total} problems but the checker reported ${reported}:\n${text}`);
  process.exit(2);
}
if (process.argv.includes("--update")) {
  writeFileSync(baselineFile, JSON.stringify(Object.fromEntries(Object.entries(found).sort()), null, 2) + "\n");
  console.log(`Saved ${total} known problems.`);
  process.exit(0);
}
const known = JSON.parse(readFileSync(baselineFile, "utf8"));
const fresh = Object.keys(found).filter((key) => found[key] > (known[key] || 0));
if (fresh.length) {
  console.error("New problems:\n" + fresh.join("\n"));
  process.exit(1);
}
console.log(`No new problems (${total} known from upstream).`);
