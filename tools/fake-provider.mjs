// Serves a made-up playlist and guide of any size, to measure loading on a Roku.
// Try: node tools/fake-provider.mjs --channels 20000 --lan
import { createServer } from "node:http";
import { networkInterfaces } from "node:os";
import { Readable } from "node:stream";
import { pathToFileURL } from "node:url";

const HELP = `node tools/fake-provider.mjs [options]
  --channels N   how many channels (5000)
  --programs N   how many one-hour programs per channel in the guide (24)
  --movies N     how many movies, Xtream only (0)
  --port N       (8099)
  --lan          let other devices on your network connect; without it only this computer can`;

export function readOptions(args) {
  const options = { channels: 5000, programs: 24, movies: 0, port: 8099, lan: false };
  for (let i = 0; i < args.length; i++) {
    const name = args[i].replace(/^--/, "");
    if (name === "lan") options.lan = true;
    else if (args[i].startsWith("--") && name in options && /^\d+$/.test(args[i + 1] || "")) options[name] = Number(args[++i]);
    else throw new Error(`Can't use ${args[i]}\n${HELP}`);
  }
  return options;
}

const GROUP = 100;
const TITLES = ["Morning News", "Cooking Hour", "Travel Diary", "Late Movie", "Science Today"];
const TEXT = "A made-up program used to measure how long a big guide takes to load. ".repeat(2).trim();
const base64 = (text) => Buffer.from(text).toString("base64");
const hour = () => Math.floor(Date.now() / 3600000) * 3600;
const stamp = (seconds) => new Date(seconds * 1000).toISOString().replace(/[-:T]/g, "").slice(0, 14) + " +0000";

function* jsonList(count, item) {
  yield "[";
  for (let i = 1; i <= count; i++) yield (i > 1 ? "," : "") + JSON.stringify(item(i));
  yield "]";
}

function* playlist({ channels }, base) {
  yield `#EXTM3U url-tvg="${base}/xmltv.php"\n`;
  for (let i = 1; i <= channels; i++)
    yield `#EXTINF:-1 tvg-id="ch${i}.test" tvg-logo="${base}/logo/${i}.png" group-title="Group ${Math.ceil(i / GROUP)}",Channel ${i}\n${base}/live/u/p/${i}.m3u8\n`;
}

function* guide({ channels, programs }) {
  const start = hour() - 2 * 3600;
  yield '<?xml version="1.0" encoding="UTF-8"?>\n<tv>\n';
  for (let i = 1; i <= channels; i++) yield `<channel id="ch${i}.test"><display-name>Channel ${i}</display-name></channel>\n`;
  for (let i = 1; i <= channels; i++)
    for (let k = 0; k < programs; k++)
      yield `<programme start="${stamp(start + k * 3600)}" stop="${stamp(start + (k + 1) * 3600)}" channel="ch${i}.test"><title>${TITLES[(i + k) % 5]}</title><desc>${TEXT}</desc></programme>\n`;
  yield "</tv>\n";
}

// Joins small pieces so that big answers aren't sent a line at a time.
function* chunks(pieces) {
  let text = "";
  for (const piece of pieces) {
    text += piece;
    if (text.length > 65536) {
      yield text;
      text = "";
    }
  }
  if (text) yield text;
}

export function provider(options) {
  return createServer((request, response) => {
    const url = new URL(request.url, "http://localhost");
    const base = `http://${request.headers.host}`;
    const action = url.searchParams.get("action");
    const send = (type, pieces) => {
      response.setHeader("content-type", type);
      const body = Readable.from(chunks(pieces));
      response.on("close", () => body.destroy());
      body.pipe(response);
    };
    const json = (value) => send("application/json", [JSON.stringify(value)]);
    const groups = (count) => jsonList(Math.ceil(count / GROUP), (i) => ({ category_id: String(i), category_name: `Group ${i}` }));

    if (url.pathname === "/list.m3u") return send("audio/x-mpegurl", playlist(options, base));
    if (url.pathname === "/xmltv.php") return send("application/xml", guide(options));
    if (url.pathname !== "/player_api.php") {
      response.statusCode = 404;
      return response.end();
    }
    if (!action) return json({ user_info: { auth: 1, status: "Active" }, server_info: { timestamp_now: Math.floor(Date.now() / 1000) } });
    if (action === "get_live_categories") return send("application/json", groups(options.channels));
    if (action === "get_live_streams")
      return send(
        "application/json",
        jsonList(options.channels, (i) => ({
          num: i,
          name: `Channel ${i}`,
          stream_type: "live",
          stream_id: i,
          stream_icon: `${base}/logo/${i}.png`,
          epg_channel_id: `ch${i}.test`,
          category_id: String(Math.ceil(i / GROUP)),
          tv_archive: 0,
          tv_archive_duration: 0
        }))
      );
    if (action === "get_vod_categories") return send("application/json", groups(options.movies));
    if (action === "get_vod_streams") {
      const group = Number(url.searchParams.get("category_id") || 1);
      const count = Math.max(0, Math.min(GROUP, options.movies - (group - 1) * GROUP));
      return send(
        "application/json",
        jsonList(count, (i) => ({ stream_id: (group - 1) * GROUP + i, name: `Movie ${(group - 1) * GROUP + i} (2020)`, category_id: String(group), container_extension: "mp4" }))
      );
    }
    if (action === "get_short_epg") {
      const count = Math.min(Number(url.searchParams.get("limit")) || 4, options.programs);
      return json({
        epg_listings: Array.from({ length: count }, (_, k) => ({
          title: base64(TITLES[k % 5]),
          description: base64(TEXT),
          start_timestamp: String(hour() + k * 3600),
          stop_timestamp: String(hour() + (k + 1) * 3600)
        }))
      });
    }
    return json([]);
  });
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  let options;
  try {
    options = readOptions(process.argv.slice(2));
  } catch (error) {
    console.error(error.message);
    process.exit(1);
  }
  const server = provider(options);
  server.on("error", (error) => {
    console.error(error.message);
    process.exit(1);
  });
  server.listen(options.port, options.lan ? "0.0.0.0" : "127.0.0.1", () => {
    const { port } = server.address();
    const hosts = options.lan
      ? Object.values(networkInterfaces()).flat().filter((net) => net.family === "IPv4" && !net.internal).map((net) => net.address)
      : ["127.0.0.1"];
    console.log(`${options.channels} channels, ${options.programs} programs each, ${options.movies} movies. Nothing plays; it only measures loading.`);
    for (const host of hosts) console.log(`Xtream: server http://${host}:${port}  user u  password p\nM3U:    http://${host}:${port}/list.m3u`);
    if (!options.lan) console.log("Only this computer can connect. Add --lan to use it from a Roku.");
    console.log("After loading, open http://ROKU-ADDRESS:8888/perf");
  });
}
