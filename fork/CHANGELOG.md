# Nuvio + IPTV for Roku: changes in this fork

Upstream's own changes are in [CHANGELOG.md](../CHANGELOG.md).

## 0.1.0

Not released yet.

- Fixed: with a very large playlist (about 16,000 channels), the screen froze and the Roku closed the app. Channels now appear without a freeze.
- Fixed: channels didn't play with providers that send the raw stream instead of a playlist. The app now tries both and remembers which one works for each playlist. If your Roku can't decode a channel, it says so instead of retrying.
- Based on Nuvio TV for Roku 0.2.2, IPTV edition.
- Own name, icon and splash screen.
- Looks for new versions in this repository.
- The side menu is in the same order as our Android TV app: Home, Discover, Search, Library, Calendar, Live TV, Sports, NuTube, Settings.
- **Catch-up**, on channels whose provider keeps past programs (Xtream accounts and M3U playlists). These show "Catch-up" and the number of days in the guide.
  - Press `*` on a channel for **Watch from the beginning** and **Past programs**, sorted by day.
  - While watching, press Left to go back to an earlier program and OK to play it.
  - Replays have pause and seeking, remember where you stopped, and stay out of Continue Watching, Trakt and Simkl.
- **Sports**, in the side menu of Live TV builds: scores and games from a week back to 60 days ahead, for the leagues you pick from 206.
  - Each game shows which of your channels has it. Press OK for the game's page: your channels, watching from the beginning if a channel has catch-up, score by period, plays, key players, stats, line-ups and tables.
  - Press `*` to pick leagues, hide scores, or show only games on your channels.
  - Channels you hid or locked with a PIN are left out.
  - On the Lite version with an Xtream playlist, games are found by channel and network name only, because Lite doesn't load the whole guide.
- **Channel and guide loading**, in the Live TV settings: Automatic, Normal or Light. Automatic switches to Light, from the next start, if the Roku runs out of memory or keeps closing while it loads your channels. Light uses less memory but loads less of the guide and fewer movies.
- The last playlist and guide loads, with their times and lowest free memory, are at `/perf` on the app's phone page address.
- **Playlist sync**, in the Live TV settings when signed in to Nuvio: keeps this profile's playlists the same as in our other apps. Off until you turn it on. It only appears in builds that have the sync service's address.
- **Channel and program search**: find channels, and programs on now or in the next 24 hours, from Groups or the `*` menu in Live TV. Channels also show up in the app's own search.
- **NEW and LIVE tags** in the guide, instead of the marks some providers put in the title.
- **Your own order**: move channels, favorites and groups from the `*` menu, or go back to the playlist's order.
- **Sleep timer**: 15 to 120 minutes or the end of the program, with a warning first.
- **Catch-up carries on** into the next program.
- **Stalker portals** as a playlist type, with their guide and catch-up. Portal movies and series aren't included.
- **More for your playlists**: backup servers for Xtream accounts, channel names, order and logos from an M3U link, playlists that only Sports uses, and TV channels from your addons.
- **Follow teams, leagues and names**: their games come first in Sports, even from leagues you haven't picked. Start reminders and score alerts are off until you turn them on.
- **Fix channel**: choose the right channel for a game when the app picked the wrong one.
- **More in Sports**: ESPN's game videos, replays from catch-up, boxing, wrestling, international cricket and minor league baseball, and an optional check of whether channels work.
- **Calendar**: upcoming episodes and movies from your library and the shows you watch.
- **Original-language titles**, for all languages or the ones you pick. Off until you turn it on. Languages the Roku can't draw keep their titles in your own language.
- **Speak to search** with the Roku remote's microphone. Roku decides the language.
- **NuTube** (experimental, off until you turn it on in Settings): YouTube search, channels, playlists and playback without signing in.
- **Fixed:** playlist changes made at the same time from the phone page, the TV and playlist sync no longer overwrite each other.
- **Fixed:** changing playlists twice in a row no longer makes an M3U playlist fail to load.
