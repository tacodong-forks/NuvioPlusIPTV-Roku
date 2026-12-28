import test from "node:test";
import assert from "node:assert/strict";
import { FORK_KEYS, fillConfig, mergeManifest, stage } from "../tools/build.mjs";
import { existsSync, mkdtempSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

test("fork values replace upstream's manifest lines and new ones are added", () => {
  assert.equal(
    mergeManifest("title=Nuvio TV\r\nui_resolutions=fhd\r\n", { title: "Nuvio + IPTV", edition: "iptv" }),
    "title=Nuvio + IPTV\nui_resolutions=fhd\nedition=iptv\n"
  );
});

test("app keys go in Config.brs, without a trailing slash, and quotes are refused", () => {
  const source = readFileSync(new URL("../components/Config.brs", import.meta.url), "utf8");
  const filled = fillConfig(source, { NUVIO_SERVER_URL: "https://example.test/", TRAKT_CLIENT_ID: "a$1b" });
  assert.match(filled, /Config_NuvioServer\(\) as string\s+return "https:\/\/example\.test"/);
  assert.match(filled, /Config_TraktClientId\(\) as string\s+return "a\$1b"/);
  assert.match(filled, /Config_TmdbKey\(\) as string\s+return ""/);
  assert.throws(() => fillConfig(source, { TMDB_API_KEY: 'x"y' }));
});

test("the Setup Sync address goes in ForkConfig.brs, and is blank in the source", () => {
  const source = readFileSync(new URL("../components/ForkConfig.brs", import.meta.url), "utf8");
  assert.match(source, /Config_SetupSyncUrl\(\) as string\s+return ""/);
  assert.throws(() => fillConfig(source, { LIVETV_SYNC_URL: "http://sync.test" }, FORK_KEYS));
  const folder = mkdtempSync(join(tmpdir(), "roku-stage-"));
  try {
    stage(folder, { properties: { LIVETV_SYNC_URL: "https://sync.test/" } });
    assert.match(readFileSync(join(folder, "components/ForkConfig.brs"), "utf8"), /return "https:\/\/sync\.test"/);
    stage(folder);
    assert.equal(readFileSync(join(folder, "components/ForkConfig.brs"), "utf8"), source);
    assert.ok(!existsSync(join(folder, "shared")), "the shared test cases stay out of the zip");
  } finally {
    rmSync(folder, { recursive: true, force: true });
  }
});
