# Roadmap

Main test device: Roku Ultra. Cheaper Rokus should work too, so memory use is checked in every step.

"Upstream" means we offer it to [Esmequiinn/NuvioTVSmart-Roku](https://github.com/Esmequiinn/NuvioTVSmart-Roku). "Fork" means it stays here unless they want it.

| Step | What | Where it goes | Needs a real Roku |
|---|---|---|---|
| 1 | **Base:** own name, build, checks and simulator start test | Fork | To confirm it installs |
| 2 | **Measure** (tools built, needs a real Roku)**:** log load time and lowest free memory for playlists and guides of several sizes, on an Ultra and a cheap Roku | Upstream | Yes |
| 3 | **Catch-up** (built, needs a real Roku): watch past programs from the guide, for Xtream and M3U playlists | Offer upstream | Yes, for playback |
| 4 | **Light mode by itself** (built, limits are estimates)**:** choose the Lite loading method from the Roku's free memory and from loads that were cut short, so there is one zip instead of two | Upstream | Yes |
| 5 | **Playlist sync** with our other apps, off until turned on (built, needs keys and a real Roku) | Fork | Yes |
| 6 | **Sports:** scores, games matched to channels, game pages and calendar (built, needs a real Roku) | Fork | Yes |
| 7 | **Live TV extras:** search, NEW and LIVE tags, own order, sleep timer, catch-up that carries on (built, needs a real Roku) | Offer upstream | Yes |
| 8 | **More playlist types:** Stalker portals, backup servers, lineups, Sports-only playlists, addon channels (built, needs a real Roku) | Fork | Yes |
| 9 | **Sports extras:** following, alerts, Fix channel, videos and replays (built, needs a real Roku) | Fork | Yes |
| 10 | **Calendar and original-language titles** (built, needs a real Roku) | Offer upstream | Yes |
| 11 | **NuTube:** YouTube with your account's home page, subscriptions, history and playlists (built and tried on a real Roku with a real account) | Fork | Yes |
| 12 | **Music:** player, Home, Explore, Search, albums, artists and playlists, account Library and likes, and lyrics | Fork | Yes |

Not planned: multiview, recording, downloads and VPN. Voice search languages aren't possible: Roku doesn't let an app choose the voice language.

## Notes for each step

**Catch-up.** Built, but only tried in the simulator, which doesn't play video. The address rules are in `components/Catch.brs`, the work done in a Task is in `components/CatchData.brs`, and the menus are in `components/CatchUi.brs`. To check on a real Roku:

- That Xtream replays open as HLS, how long the fallbacks take when they don't, and whether `.ts` replays can seek.
- Guide loading time and storage for M3U playlists with catch-up. Their past programs come from the guide file: titles only, up to 7 days and 16 MB (Lite: 2 days and 4 MB).
- Programs from before a clock change can open an hour off, because the provider only tells us its current time.

**Measuring.** Each playlist and guide load is recorded: sizes, the time of each step, and the lowest free memory. The app's phone page server shows the last ones at `/perf`. `node tools/fake-provider.mjs --channels 20000 --lan` serves a made-up playlist of any size to test with; the app shows at most 20,000 channels per playlist. `components/LoadPerf.brs` has the code.

**Light mode by itself.** `source/LiveMode.brs` has the rules and, in `Lm_Limits()`, the limits: under 20 MB free counts as running out, two such loads or three loads cut short pick Light. These are estimates until they're checked with `/perf` on a real Roku. The Lite zip stays until then.

**Sports.** Scores, channels, a page for each game and a calendar (a week back to 60 days ahead) are built. ESPN refuses a range of days, so each New York day is its own request. `components/Sports.brs` reads scores and has the name rules, `components/SportsMatch.brs` searches the saved channels and guide in a Task, and `components/SportsUi.brs` has the menus. The game page reads ESPN's summary feed in `components/SportsGame.brs`; `components/SportsGameUi.brs` opens and closes it. `node tools/sports-data.mjs <Smart TV fork>` refreshes the leagues and channel names from the Smart TV fork. Compared with that fork, it leaves out sports that ESPN has no scores for (boxing, wrestling, darts, snooker), stream checks and multiview, and matches tournaments and races more simply. To check on a real Roku: how long finding channels takes with a big guide. The app's log (`/log`) has the time on the lines starting with "sports".

**Playlist sync.** Sign-in has to work first, which needs the Nuvio server address and keys in `local.properties`. It also needs `LIVETV_SYNC_URL`; without it the settings are hidden. The rules follow the Smart TV fork's Setup Sync, in `components/SetupSync.brs`. Everything in the saved setup except the playlists is kept as the text that came in. Each profile sends only its own playlists, and one that is missing here is only removed from the account if someone removed it.

**NuTube.** Playback uses the ready-made HLS address of YouTube's VISIONOS client, and works on a Roku Ultra. Signing in uses YouTube's own TV sign-in with a code, and the app's id is read from YouTube's TV page each time, so nothing secret is in this repository. YouTube only sends a video to the address that asked for it. The app asks over IPv4 but the Roku's player prefers IPv6, so after a 403 `components/tasks/NuTubeRelay.brs` fetches the parts inside the app, and the choice is remembered for a week. The account is kept per profile on the Roku and is never synced or logged. `components/NuTubeAccount.brs` reads the account's pages. Differences from Android TV: no downloads, because Roku apps can't keep video files, no playback speed, and the player's options open with Up, because Roku keeps `*` for itself during a full-screen video.

**Music.** `components/Music.brs` reads YouTube Music's pages and has the queue's rules. `components/views/MusicPlayer.brs` plays: an Audio node with only the sound's HLS list, always through `NuTubeRelay`, because YouTube refuses the Roku's own player in some homes. The next song's address is asked for 30 seconds before the end. While it plays Roku keeps `*` for its own menu, so Right on a song opens ours. Roku apps can't play in the background, so leaving the app stops the music. Trailers that start on their own wait while music plays. Explore has colored mood cards, releases and charts. Library and likes share NuTube’s TV sign-in; Library and its private queue stay in memory. Lyrics are LRCLIB's when a recording is as long as the song, or else YouTube Music's text. Liking, saving to a playlist and removing were tried on a real Roku; making a new playlist wasn't yet. Differences from Android TV: no Discover or files of your own, and no downloads, party, equalizer or moving covers.

**Chinese text.** Roku's own font has no Chinese. `fonts/cjk.ttf` (Noto Sans SC, made smaller with `tools/cjk-font.py`) has the common characters, and `Cjk_Text` uses it only for text that needs it. Lite leaves out the 3,073,656-byte font to save package space and avoid custom font memory use on smaller players. It uses readable metadata or the Latin text already in the title, and shows a localized “Untitled” when neither is available. There is no measured font-memory budget for Lite yet.

**Signs in source names.** `fonts/signs.ttf` (from Noto Sans, Symbols, Symbols 2, Emoji and Math, made with `tools/signs-font.py`) has the signs, raised letters, small capitals and one-color emoji that Roku's font lacks. `components/Rich.brs` marks the parts of a text that need it, and the source cards draw those in a `MultiStyleLabel`. Flags show as the language's name. Lite leaves this font out as well and shows the text without the signs.