# Roadmap

Main test device: Roku Ultra. Cheaper Rokus should work too, so memory use is checked in every step.

"Upstream" means we offer it to [Esmequiinn/NuvioTVSmart-Roku](https://github.com/Esmequiinn/NuvioTVSmart-Roku). "Fork" means it stays here unless they want it.

| Step | What | Where it goes | Needs a real Roku |
|---|---|---|---|
| 1 | **Base:** own name, build, checks and simulator start test | Fork | To confirm it installs |
| 2 | **Measure:** log load time and lowest free memory for playlists and guides of several sizes, on an Ultra and a cheap Roku | Upstream | Yes |
| 3 | **Catch-up** (built, needs a real Roku): watch past programs from the guide, for Xtream and M3U playlists | Offer upstream | Yes, for playback |
| 4 | **Light mode by itself:** choose the Lite loading method from the Roku's free memory and the playlist's size, so there is one zip instead of two | Upstream | Yes |
| 5 | **Playlist sync** with our other apps, off until turned on | Fork | Yes |
| 6 | **Sports:** scores and games matched to channels first, then game pages and the calendar | Fork | Yes |

Not planned: multiview, recording, downloads and VPN. NuTube is on hold because our version needs JavaScript, which Roku can't run.

## Notes for each step

**Catch-up.** Built, but only tried in the simulator, which doesn't play video. The address rules are in `components/Catch.brs`, the work done in a Task is in `components/CatchData.brs`, and the menus are in `components/CatchUi.brs`. To check on a real Roku:

- That Xtream replays open as HLS, how long the fallbacks take when they don't, and whether `.ts` replays can seek.
- Guide loading time and storage for M3U playlists with catch-up. Their past programs come from the guide file: titles only, up to 7 days and 16 MB (Lite: 2 days and 4 MB).
- Programs from before a clock change can open an hour off, because the provider only tells us its current time.

**Sports.** This is about 15,000 lines of JavaScript in the Smart TV fork (`js/livetv/sports/`) and has to be rewritten. Do matching in a Task, not on the screen's thread, and load only the leagues someone picked.

**Playlist sync.** Sign-in has to work first, which needs the Nuvio server address and keys in `local.properties`.
