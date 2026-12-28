import assert from "node:assert/strict";
import { test } from "node:test";
import { provider, readOptions } from "../tools/fake-provider.mjs";

test("options", () => {
  assert.equal(readOptions([]).lan, false);
  assert.equal(readOptions(["--channels", "20000", "--lan"]).channels, 20000);
  assert.throws(() => readOptions(["--channels", "many"]));
});

test("serves the size asked for", async () => {
  const server = provider(readOptions(["--channels", "1500", "--programs", "3", "--movies", "150"]));
  await new Promise((done) => server.listen(0, "127.0.0.1", done));
  const base = `http://127.0.0.1:${server.address().port}`;
  const text = async (path) => (await fetch(base + path)).text();
  try {
    const live = JSON.parse(await text("/player_api.php?action=get_live_streams"));
    assert.equal(live.length, 1500);
    assert.equal((await text("/list.m3u")).match(/#EXTINF/g).length, 1500);
    const guide = await text("/xmltv.php");
    assert.equal(guide.match(/<programme /g).length, 4500);
    assert.ok(guide.endsWith("</tv>\n") && guide.includes(live[0].epg_channel_id));
    assert.equal(JSON.parse(await text("/player_api.php?action=get_vod_streams&category_id=2")).length, 50);
    assert.equal(JSON.parse(await text("/player_api.php?action=get_short_epg&limit=2")).epg_listings.length, 2);
  } finally {
    server.close();
  }
});
