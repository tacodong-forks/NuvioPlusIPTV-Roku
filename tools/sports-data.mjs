// Writes components/data/sports.json from the Smart TV fork, so both apps know
// the same leagues and channel names. Leagues that don't come from ESPN's
// score feed are left out.
//   node tools/sports-data.mjs ../NuvioPlusIPTV-SmartTV
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { pathToFileURL } from "node:url";
import { ROOT } from "./build.mjs";

const from = process.argv[2];
if (!from) throw new Error("Give the folder of the Smart TV fork");
const read = (name) =>
  execFileSync("git", ["-C", resolve(from), "show", `origin/main:js/livetv/sports/${name}`], { encoding: "utf8", maxBuffer: 1e8 });
const temp = mkdtempSync(join(tmpdir(), "sports-"));
try {
  const load = async (name, text) => {
    writeFileSync(join(temp, name), text);
    return import(pathToFileURL(join(temp, name)));
  };
  const constants = (text, names) =>
    names.map((name) => {
      const found = new RegExp(`(?:export )?const ${name} =[\\s\\S]*?\\n(?:\\]\\)?|\\});`).exec(text);
      if (!found) throw new Error(`${name} not found`);
      return found[0].replace(/^export /, "").replace(/^const/, "export const");
    });
  const { LEAGUES } = await load("leagues.mjs", read("sportsLeagues.js"));
  const matcher = read("sportsMatcher.js");
  const nbc = matcher.match(/const NBC_(?:CA|BA) = .*;/g).join("\n");
  const words = await load(
    "words.mjs",
    `${nbc}\n${constants(matcher, ["NATIONAL", "GENERIC_NETWORK_WORDS", "NETWORKS", "NETWORK_NOT", "SPORT_WORDS", "GENERIC_EVENT_WORDS", "REGION_WORDS", "LANGUAGE_WORDS"]).join("\n")}`
  );
  const catalog = await load("catalog.mjs", constants(read("sportsCatalog.js"), ["NOT_LIVE_WORDS", "ALIASES", "FIGHT_NOISE"]).join("\n"));
  const leagues = LEAGUES.filter((l) => !l.guideOnly && !l.feed && !l.id.startsWith("guide/")).map((l) => ({
    id: l.id, sport: l.sport, name: l.name, short: l.short, words: l.guideWords, regions: l.regions, minutes: l.minutes,
    ...(l.schoolNames ? { school: true } : {}), ...(l.espnQuery ? { query: l.espnQuery } : {}), ...(l.kind ? { kind: l.kind } : {})
  }));
  const lines = (list) => `[\n${list.map((item) => JSON.stringify(item)).join(",\n")}\n]`;
  mkdirSync(join(ROOT, "components/data"), { recursive: true });
  writeFileSync(
    join(ROOT, "components/data/sports.json"),
    `{"leagues":${lines(leagues)},\n${Object.entries({
      networks: words.NETWORKS, networkNot: words.NETWORK_NOT, national: [...words.NATIONAL], genericNetwork: words.GENERIC_NETWORK_WORDS,
      sportWords: words.SPORT_WORDS, genericEvent: words.GENERIC_EVENT_WORDS, regions: words.REGION_WORDS, languages: words.LANGUAGE_WORDS,
      notLive: catalog.NOT_LIVE_WORDS, aliases: catalog.ALIASES, fightNoise: catalog.FIGHT_NOISE
    }).map(([key, value]) => `"${key}":${JSON.stringify(value)}`).join(",\n")}}\n`
  );
  console.log(`${leagues.length} leagues`);
} finally {
  rmSync(temp, { recursive: true, force: true });
}
