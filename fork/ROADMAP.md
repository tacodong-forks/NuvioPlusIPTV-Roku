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
| 7 | **Original-language titles**, shared with our other apps (built, needs a real Roku) | Fork | Yes |

Not planned: multiview, recording, downloads and VPN. NuTube is on hold because our version needs JavaScript, which Roku can't run.

## Notes for each step

**Catch-up.** Built, but only tried in the simulator, which doesn't play video. The address rules are in `components/Catch.brs`, the work done in a Task is in `components/CatchData.brs`, and the menus are in `components/CatchUi.brs`. To check on a real Roku:

- That Xtream replays open as HLS, how long the fallbacks take when they don't, and whether `.ts` replays can seek.
- Guide loading time and storage for M3U playlists with catch-up. Their past programs come from the guide file: titles only, up to 7 days and 16 MB (Lite: 2 days and 4 MB).
- Programs from before a clock change can open an hour off, because the provider only tells us its current time.

**Measuring.** Each playlist and guide load is recorded: sizes, the time of each step, and the lowest free memory. The app's phone page server shows the last ones at `/perf`. `node tools/fake-provider.mjs --channels 20000 --lan` serves a made-up playlist of any size to test with; the app shows at most 20,000 channels per playlist. `components/LoadPerf.brs` has the code.

**Light mode by itself.** `source/LiveMode.brs` has the rules and, in `Lm_Limits()`, the limits: under 20 MB free counts as running out, two such loads or three loads cut short pick Light. These are estimates until they're checked with `/perf` on a real Roku. The Lite zip stays until then.

**Sports.** Scores, channels, a page for each game and a calendar (a week back to 60 days ahead) are built. ESPN refuses a range of days, so each New York day is its own request. `components/Sports.brs` reads scores and has the name rules, `components/SportsMatch.brs` searches the saved channels and guide in a Task, and `components/SportsUi.brs` has the menus. The game page reads ESPN's summary feed in `components/SportsGame.brs`; `components/SportsGameUi.brs` opens and closes it. `node tools/sports-data.mjs <Smart TV fork>` refreshes the leagues and channel names from the Smart TV fork. Compared with that fork, it leaves out sports that ESPN has no scores for (boxing, wrestling, darts, snooker), stream checks and multiview, and matches tournaments and races more simply. To check on a real Roku: how long finding channels takes with a big guide. The app's log (`/log`) has the time on the lines starting with "sports".

**Original-language titles.** The rules come from [nuvio-fork-features](https://github.com/tacodong/nuvio-fork-features/blob/main/features/multi-language/spec.md). `components/OriginalLanguage.brs` has them with the settings and the account sync, `components/OriginalMeta.brs` is the part of loading a title, and `components/OriginalUi.brs` has the menus and the globe. The shared test cases are in `shared/`, which stays out of the zip; copy them again with `node <nuvio-fork-features>/tools/vendor.mjs --to . --features multi-language`. `tests/original-language.test.brs` lists where our own language codes differ from the shared ones. Text with letters Roku's font lacks stays in the metadata language (`Str_HasForeign`), and those shows skip the extra season requests; showing it would need our own font. To check on a real Roku: how long a show with many seasons takes to open with the option on, free memory on a cheap Roku, and how the globe looks.

**Playlist sync.** Sign-in has to work first, which needs the Nuvio server address and keys in `local.properties`. It also needs `LIVETV_SYNC_URL`; without it the settings are hidden. The rules follow the Smart TV fork's Setup Sync, in `components/SetupSync.brs`. Everything in the saved setup except the playlists is kept as the text that came in. Each profile sends only its own playlists, and one that is missing here is only removed from the account if someone removed it.
