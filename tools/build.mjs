// Builds the zips to sideload: upstream's files, plus the name, version and
// images in fork/, plus the app keys in local.properties if there are any.
import { execFileSync } from "node:child_process";
import { cpSync, existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

export const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..");
const FOLDERS = ["source", "components", "images", "web", "locale", "LICENSE"];
const KEYS = {
  Config_NuvioServer: "NUVIO_SERVER_URL",
  Config_NuvioWeb: "TV_LOGIN_WEB_BASE_URL",
  Config_TmdbKey: "TMDB_API_KEY",
  Config_TraktClientId: "TRAKT_CLIENT_ID",
  Config_TraktClientSecret: "TRAKT_CLIENT_SECRET",
  Config_SimklClientId: "SIMKL_CLIENT_ID",
  Config_MdbClientId: "MDBLIST_CLIENT_ID"
};
// Ours, in components/ForkConfig.brs.
export const FORK_KEYS = { Config_SetupSyncUrl: "LIVETV_SYNC_URL", Config_TraktRedirect: "TRAKT_REDIRECT_URI" };

// Not needed: a Trakt app registered for apps like ours has no secret.
const OPTIONAL = ["TRAKT_CLIENT_SECRET", "TRAKT_REDIRECT_URI"];

export function mergeManifest(text, values) {
  const left = { ...values };
  const lines = text.trimEnd().split(/\r?\n/).map((line) => {
    const key = line.split("=")[0];
    if (!(key in left)) return line;
    const value = left[key];
    delete left[key];
    return `${key}=${value}`;
  });
  for (const [key, value] of Object.entries(left)) lines.push(`${key}=${value}`);
  return lines.join("\n") + "\n";
}

export function fillConfig(text, properties, keys = KEYS) {
  for (const [name, key] of Object.entries(keys)) {
    const value = (properties[key] || "").replace(/\/+$/, "");
    const body = new RegExp(`(function ${name}\\(\\) as string\\s+return )"[^"]*"`);
    if (!body.test(text)) throw new Error(`The app's config file no longer has ${name}`);
    if (/["\r\n]/.test(value)) throw new Error(`${key} has a character that can't be used`);
    // The Nuvio sign-in is sent there.
    if (key === "LIVETV_SYNC_URL" && value && !value.startsWith("https://")) throw new Error(`${key} must start with https://`);
    if (value) text = text.replace(body, (_, start) => `${start}"${value}"`);
  }
  return text;
}

function readProperties() {
  const file = join(ROOT, "local.properties");
  if (!existsSync(file)) return {};
  return Object.fromEntries(
    readFileSync(file, "utf8")
      .split(/\r?\n/)
      .filter((line) => /^[A-Z_]+=/.test(line))
      .map((line) => [line.slice(0, line.indexOf("=")), line.slice(line.indexOf("=") + 1).trim()])
  );
}

export function stage(folder, { lite = false, properties = {} } = {}) {
  rmSync(folder, { recursive: true, force: true });
  mkdirSync(folder, { recursive: true });
  for (const name of FOLDERS) cpSync(join(ROOT, name), join(folder, name), { recursive: true });
  if (!lite) cpSync(join(ROOT, "fonts"), join(folder, "fonts"), { recursive: true });
  cpSync(join(ROOT, "fork/images"), join(folder, "images"), { recursive: true });
  const values = JSON.parse(readFileSync(join(ROOT, "fork/manifest.json"), "utf8"));
  if (lite) values.lite = "1";
  writeFileSync(join(folder, "manifest"), mergeManifest(readFileSync(join(ROOT, "manifest"), "utf8"), values));
  for (const [file, keys] of [["Config.brs", KEYS], ["ForkConfig.brs", FORK_KEYS]]) {
    const config = join(folder, "components", file);
    writeFileSync(config, fillConfig(readFileSync(config, "utf8"), properties, keys));
  }
  return `${values.major_version}.${values.minor_version}.${values.build_version}`;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const dist = join(ROOT, "dist");
  const properties = readProperties();
  rmSync(dist, { recursive: true, force: true });
  for (const lite of [false, true]) {
    const folder = join(dist, lite ? "stage-lite" : "stage");
    const version = stage(folder, { lite, properties });
    const zip = join(dist, `NuvioPlusIPTV-Roku-${version}${lite ? "-Lite" : ""}.zip`);
    execFileSync("zip", ["-qrX", zip, "."], { cwd: folder });
    console.log(zip);
  }
  const missing = Object.values({ ...KEYS, ...FORK_KEYS }).filter((key) => !properties[key] && !OPTIONAL.includes(key));
  if (missing.length) console.log(`Built without: ${missing.join(", ")}`);
}
