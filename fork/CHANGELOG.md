# Nuvio + IPTV for Roku: changes in this fork

Upstream's own changes are in [CHANGELOG.md](../CHANGELOG.md).

## 0.1.0

Not released yet.

- Based on Nuvio TV for Roku 0.2.2, IPTV edition.
- Own name, icon and splash screen.
- Looks for new versions in this repository.
- **Catch-up**, on channels whose provider keeps past programs (Xtream accounts and M3U playlists). These show "Catch-up" and the number of days in the guide.
  - Press `*` on a channel for **Watch from the beginning** and **Past programs**, sorted by day.
  - While watching, press Left to go back to an earlier program and OK to play it.
  - Replays have pause and seeking, remember where you stopped, and stay out of Continue Watching, Trakt and Simkl.
- **Sports**, in the side menu of Live TV builds: scores and games from yesterday to four days ahead, for the leagues you pick from 206.
  - Each game shows which of your channels has it. Press OK for the game's page: your channels, watching from the beginning if a channel has catch-up, score by period, plays, key players, stats, line-ups and tables.
  - Press `*` to pick leagues, hide scores, or show only games on your channels.
  - Channels you hid or locked with a PIN are left out.
  - On the Lite version with an Xtream playlist, games are found by channel and network name only, because Lite doesn't load the whole guide.
- **Channel and guide loading**, in the Live TV settings: Automatic, Normal or Light. Automatic switches to Light, from the next start, if the Roku runs out of memory or keeps closing while it loads your channels. Light uses less memory but loads less of the guide and fewer movies.
- The last playlist and guide loads, with their times and lowest free memory, are at `/perf` on the app's phone page address.
- **Playlist sync**, in the Live TV settings when signed in to Nuvio: keeps this profile's playlists the same as in our other apps. Off until you turn it on. It only appears in builds that have the sync service's address.
