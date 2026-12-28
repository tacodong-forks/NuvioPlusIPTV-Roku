// Runs tests/*.test.mjs (tools) and tests/*.test.brs (app code, in the simulator).
// The first line of a .brs test names the app files it needs: ' uses: components/A.brs
import { spawnSync } from "node:child_process";
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { ROOT } from "./build.mjs";

const files = readdirSync(join(ROOT, "tests"));
const js = files.filter((name) => name.endsWith(".test.mjs")).map((name) => join(ROOT, "tests", name));
let failed = spawnSync(process.execPath, ["--test", ...js], { stdio: "inherit" }).status !== 0;
for (const name of files.filter((file) => file.endsWith(".test.brs"))) {
  const file = join(ROOT, "tests", name);
  const uses = readFileSync(file, "utf8").split("\n")[0].replace("' uses:", "").trim().split(/\s+/);
  const args = [join(ROOT, "node_modules/brs-node/bin/brs.cli.js"), "-c", "0", ...uses.map((path) => join(ROOT, path)), file];
  const run = spawnSync(process.execPath, args, { encoding: "utf8", timeout: 30000, cwd: ROOT });
  const text = `${run.stdout}${run.stderr}`;
  const ok = /ALL PASSED/.test(text) && !/FAILED/.test(text);
  console.log(`${ok ? "ok" : "not ok"} ${name}`);
  if (!ok) console.error(text);
  failed ||= !ok;
}
process.exit(failed ? 1 : 0);
