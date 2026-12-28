import test from "node:test";
import assert from "node:assert/strict";
import { fillConfig, mergeManifest } from "../tools/build.mjs";
import { readFileSync } from "node:fs";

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
