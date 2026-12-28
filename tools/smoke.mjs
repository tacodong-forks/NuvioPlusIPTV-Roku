// Starts each built zip in the simulator and fails if the app stops or crashes.
// It shows that the app starts, not how fast it is or that video plays on a Roku.
import { spawn } from "node:child_process";
import { readdirSync } from "node:fs";
import { join } from "node:path";
import { ROOT } from "./build.mjs";

const SECONDS = 15;
const zips = process.argv.slice(2);
if (!zips.length) {
  const dist = join(ROOT, "dist");
  zips.push(...readdirSync(dist).filter((name) => name.endsWith(".zip")).map((name) => join(dist, name)));
}
if (!zips.length) throw new Error("Nothing to start: run npm run build first.");

function start(zip) {
  return new Promise((resolve) => {
    const app = spawn(process.execPath, [join(ROOT, "node_modules/brs-node/bin/brs.cli.js"), "-c", "0", zip]);
    let text = "";
    let stopped = false;
    const timer = setTimeout(() => {
      stopped = true;
      app.kill("SIGKILL");
    }, SECONDS * 1000);
    app.stdout.on("data", (data) => (text += data));
    app.stderr.on("data", (data) => (text += data));
    app.on("close", (code) => {
      clearTimeout(timer);
      const launched = /\[package\] App: Nuvio \+ IPTV/.test(text);
      const crash = /runtime error|backtrace|syntax error|EXIT_BRIGHTSCRIPT_CRASH/i.test(text);
      const ok = launched && stopped && !crash;
      console.log(`${ok ? "ok" : "not ok"} ${zip.split("/").pop()}`);
      if (!ok) console.error(`exit ${code}\n${text.split("\n").filter((line) => !/ReadAsciiFile: file open/.test(line)).join("\n")}`);
      resolve(ok);
    });
  });
}
const results = await Promise.all(zips.map(start));
process.exit(results.every(Boolean) ? 0 : 1);
