# Nuvio + IPTV for Roku: changes in this fork

Upstream's own changes are in [CHANGELOG.md](../CHANGELOG.md).

## 0.1.2

The third beta. The [README](../.github/README.md) says what hasn't been tried yet.

- **Sources**: when an add-on finds nothing for a title, the app asks it again with the title's other ID. Some add-ons only know a title by its TMDB ID and others only by its IMDb ID, so results could be missing, such as AIOStreams' web results for a new title.
- **The list of sources** now looks like our Android TV app's. It shows an add-on's text as the add-on wrote it, with its signs, small capitals and line breaks, so AIOStreams formats come through. Before, the Roku left out every sign its own font doesn't have.
- **Badges**: only the badges from your account and the file's size are shown, as on your other devices. The 4K, HEVC and similar tags the Roku made up itself are gone. Badge rules that name characters by their code, as some WEB-DL rules do, now work too.
- **Subtitles**: a video's own subtitles no longer get a black box when the background is off. The text's opacity and the outline you chose now apply to them as well.
- **After a movie**: "Because you watched" no longer covers a movie near its start when the online list of credits has a wrong time for it, and "Skip credits" no longer shows there.
- **Your place in a video**: when a link can't jump to where you were and starts over, your place is kept for the first five minutes, so you can go back and choose another source. Another source then starts at that place, and Trakt, Simkl and MDBList get it too.
- **Home**: cards no longer say "Untitled" while names are still loading.

## 0.1.1

The second beta. The [README](../.github/README.md) says what hasn't been tried yet.

- **Ratings on Home**: with MDBList set up, the title at the top of Home shows the ratings from IMDb, Rotten Tomatoes, Metacritic, Letterboxd and the others you turned on, each in its own color. Before, only title pages had them.
- **Sports**: when the TV guide is renewed while Sports looks for channels, it looks again with the new guide. Before, games could be left without their channels for ten minutes. While a large guide is still loading, games now show the channels of their two teams, and event channels named "no event streaming" are left out.
- **Channel groups**: groups that a playlist marks with a star, as EPGenius does, now show a dot in front. Roku can't draw the star, so they looked just like the provider's own groups.
- **TV guide**: a guide too large for the Roku to save no longer leaves the guide empty. With Xtream playlists, the app asks for the programs of the channels on screen instead, also while a large guide is still loading.
- **Several playlists**: in Live TV, each playlist's groups are now under their own heading, which OK opens and closes, as in our Android TV app. Before, the groups of all playlists were mixed into one list. The new button at the top of Live TV (also in Tools) shows one playlist by itself and turns on one that's off. Channel numbers start at 1 in each playlist, and a channel that two playlists have is in both, each with the other as backup.
- **On Demand**: a new page that looks like Home: the chosen title at the top, what you were watching, and a row for each category. At the top you can choose the playlist, movies or series, jump to a category, or search. "See all" opens a category as a grid that keeps going as you move down, in the playlist's order, A to Z or newest first. Before, it was a list of categories beside a small grid with page buttons, and categories with the same name in two playlists were mixed.
- **Search**: movies and series are asked for first and shown first. Before, an add-on with many channel catalogs could hold them back for half a minute.
- **Your lists while a large guide loads**: the Roku empties the app's saved files when a guide needs the room. My List, progress and changes not yet sent now have a second copy, so the Library opens right away and those changes stay. Before, the Library could show "Loading..." for ten seconds or more, and the Calendar could miss your saved titles.
- **Back to where you were**: after closing a title opened from Continue Watching or Up Next, its card is in focus again, not the first one.
- **Playlists with slow servers**: if the names of the groups don't arrive, the app asks again with more time. Before, all channels ended up without groups until the next refresh.
- **TVs that cut off the edges**: the side menu and the panels on the right are further in, so their highlight is no longer cut off.
- **On Demand while the guide loads**: opening it now loads the movies and series right away. Before, they waited until the whole guide was in, which could take minutes. A very large guide also no longer empties the page: the Roku then clears the folder where the titles were kept.
- **NuTube**: laid out like our Android TV app. One line at the top with the sections, search, your account and settings; five videos to a row; your channels beside the videos in Subscriptions; pinned playlists as buttons. In the player, the title is at the top, the controls are in one row, the next videos are a strip below, and the gear holds quality, speed, audio and chapters.
- **Menus**: the highlight in full-screen lists and in On Demand's categories was twice as tall as its row and covered the rows next to it. A profile's options in Settings now open as a panel, and deleting a profile asks first.
- **Tracking**: Trakt, Simkl and MDBList have their own page in Settings, with what each one does, when something counts as watched, which MDBList lists show, Sync now, and a question before disconnecting. Signing in to Trakt and Simkl now works without storing the app's secret on the Roku. A "watched" mark that couldn't be sent is tried again later.
- **Library and lists**: filters by genre and year, and your own Trakt and MDBList lists, which you can make, rename and fill from the Roku. Collections can be edited on the TV, with a search for TMDB, Trakt and MDBList sources.
- **Title pages**: a page for each actor with photo, biography and titles; episode comments with spoilers hidden; shuffle that picks up where you left off; "previous seasons watched"; and Try again when something didn't load. A title can be hidden from Home, and shown again in Settings.
- **Search** suggests titles while you type.
- **Choosing a source**: sort by resolution or quality, or start the best one by itself. A new choice says which add-ons may be started automatically, and how long a source gets to start.
- **Player**: playback speed for more videos, more subtitle style settings, and stream information, reload and backups for live channels.
- **Playlists**: edit a saved playlist in one form on the TV or the phone, without losing its favorites or hidden groups. Each one can have its own guide and replay shift, stream format and user agent. Playlist logins can be hidden behind your PIN.
- **Live TV**: hide groups and channels and bring them back, make your own groups, pick several favorites at once, and see country flags on categories. A clock you can place and size.
- **On Demand**: sort and hide categories, hide titles that aren't in English, play straight from your provider, and lock adult categories and titles with the PIN.
- **Sports**: choose the order of My Sports and your region.
- **Profiles**: set a PIN, avatar and background, copy playback and layout settings from another profile, and choose the order of the side menu. A short setup guide after the first start.
- **Syncing**: a profile change that can't be saved no longer stops everything else from syncing, and changes made on another device at the same time are kept. Setup Sync has separate switches for playlists and sports. An add-on can be switched off without removing it. Live TV favorites, your own groups, and the shows you follow or hide in Calendar now come from your other devices. Changes you make to those on the Roku stay on the Roku.
- **NuTube**: several YouTube accounts per profile, a player for Shorts, going back in live videos, likes on comments and replies, your choice of tabs and videos per row, and a filter by words. Silent previews, and clearer titles and thumbnails from DeArrow, are off until you turn them on.
- **Music**: daily mixes, new releases, radio, a sleep timer, history, sorting, high or low sound quality, and playlists kept on the Roku.
- **Settings**: a pure black background, clearing only temporary files, and looking for a new version yourself.
- After this update the Roku loads your playlists once again.

## 0.1.0

The first release, a beta. The [README](../.github/README.md) says how to install it and what hasn't been tried yet.

- Fixed: with a very large playlist (about 16,000 channels), the screen froze and the Roku closed the app. Channels now appear without a freeze.
- Fixed: channels didn't play with providers that send the raw stream instead of a playlist. The app now tries both and remembers which one works for each playlist. If your Roku can't decode a channel, it says so instead of retrying.
- Fixed: when a channel took more than a few seconds to start, the information at the bottom stayed on screen until you pressed a button.
- Based on Nuvio TV for Roku 0.2.2, IPTV edition.
- Own name, icon and splash screen.
- Looks for new versions in this repository.
- Closer to our Android TV app:
  - The side menu has the same order, colors and size, with a line above Live TV and Settings at the bottom. The profile shows while the menu is open.
  - Back on Home goes to the first card of the row, then to the menu. Back in the menu leaves the app.
  - The pause screen appears after 5 seconds, and Back closes it instead of the movie.
  - White is the usual accent color, and playing the next episode by itself and "Still watching?" are off until you turn them on.
  - Discover no longer covers the bottom row of the Search keyboard.
- The main pages now follow our Android TV app's layout:
  - **Live TV**: a top bar with Guide, Channels, Search and Tools, what's on beside a small player, groups in a column next to the guide, and a Channels page. OK plays a channel in the small player, and OK again opens it full screen.
  - **Watching a channel**: OK opens a bar with buttons, Down shows the channels you watched last, and Left opens the channel list with details of what's on. Up is now the next channel in the list, as on Android TV. "Invert Up and Down" in Settings puts it back.
  - **Sports**: My Sports, all events and each sport along the top, with cards in both teams' colors. A game opens in a panel at the right.
  - **Calendar** by month or as a list, a **Library** you can filter and sort, a wide search field in **Search**, and **On Demand** in the menu when your playlist has movies or series.
  - **Settings** in groups, with a search. **Title pages** with larger episode cards.
- Starts much faster with a large playlist: channels and the guide saved from last time are used until it's time to refresh them (every 12 and 6 hours unless you change it). Before, everything was downloaded again at each start.
- **Movies and shows: choosing a source, audio and subtitles** now works as on Android TV.
  - The source list has cards with quality, format and size, a tab per add-on, and the source you're on marked while watching. **Reload** asks the add-ons again without leaving the video.
  - Audio and subtitles have their own menus. Subtitles are grouped by language, with the style settings beside them.
  - The app remembers the audio and subtitles you pick for a show, for its other episodes too.
- **Music** (new, off until you turn it on in Settings): YouTube Music, with or without an account.
  - Home, Explore (moods, genres, new releases and charts), search with suggestions, and pages for albums, artists and playlists.
  - Signed in to NuTube, your Library has your playlists, Liked Music, songs, albums and artists. You can like songs and save them to playlists. One press on Like is enough, and a message confirms it. New playlist is the first choice when saving, and playlists that have the song already show a check mark, also right after you save it.
  - Now Playing has the cover with its record, lyrics that follow the song (from LRCLIB or YouTube Music, also full screen), seeking, shuffle, repeat and what comes next. Similar songs follow when the list ends. Lyrics in Korean or Japanese can't be shown on a Roku, nor in Chinese on Lite.
  - It keeps playing while you look around the app: the remote's play button pauses it anywhere, and a video, a channel or a trailer pauses it too. Right on a song shows more choices, because Roku keeps `*` for itself while music plays. It stops when you leave the app or change profile.
- **Trailers** play from YouTube, in up to 1080p, and music goes on where it was afterwards.
- **NuTube**, YouTube inside the app, off until you turn it on in Settings: sign in with your YouTube account by scanning a code, for your own home page, subscriptions, history and playlists. You can like videos, subscribe, and save to playlists. Without an account there are pages for Live, Music, Gaming, News and Sports.
  - While watching, Up opens the options: subtitles, audio, quality, chapters, description, comments and more. Down shows related videos.
  - Each profile has its own YouTube account, which stays on that Roku.
  - Fixed: videos stopped loading ("no valid bitrates") in homes with both IPv4 and IPv6, because YouTube refused the Roku's player.
  - The sound is now always YouTube's better version. Before, the Roku stayed with the poorer one.
- **Chinese text** shows in titles, descriptions, episodes, channels and NuTube. Not in Lite.
- **Sync now** in Settings no longer covers the screen while it works.
- **On Demand** is in the menu as soon as the app opens, so the menu no longer moves while channels load.
- Your **Library** shows all its titles. Before, it stopped at 40.
- Lite: a title with only Chinese letters no longer shows as an empty name.
- Fixed: a title added to or removed from the library while the last change was being saved could be undone.
- Fixed: a channel whose preview failed opened as a blank screen. It's now tried again, with its backups, and says what's wrong.
- Fixed: numbers above 2 billion from a web service were garbled on a real Roku.
  - Fixed: an add-on's copy could be chosen instead of the subtitles you prefer, and some names showed as codes or empty boxes.
  - The file's own subtitles use a readable font and no longer sit on top of the player's buttons.
  - Continue Watching keeps your last source even when the Roku clears files to free up space.
- **Guide**: programs are matched to channels by name when the provider's numbers don't match, as on Android TV, and a large guide loads in seconds instead of stopping partway.
- **Sports** now looks and works much more like Android TV: cards in both teams' colors, a large card for the next or live game, league pages, tables, League Networks with what's on now, and a row for each team you follow with its last result. Hold OK on a game to watch it at once. Channels for each game show up in seconds, and follows come from your account with Setup Sync on.
- On Demand loads its titles again if the Roku removed them to free up space.
- The information line on Home and title pages no longer starts too far right when there's no IMDb rating.
- Languages written in small capitals show up in source lists.
- Emoji and Vietnamese letters no longer show as empty boxes.
- Xtream channels with a number above 10 million play, and no longer get mixed up with each other. Favorites and other settings saved for those channels have to be set again.
- Sports keeps looking when it opens before your channels have loaded, and no longer lists channels named after another game or headings in the channel list.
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
- **Fix channel**: choose the right channel for a game when the app picked the wrong one.
- **More in Sports**: ESPN's game videos, replays from catch-up, boxing, wrestling, international cricket and minor league baseball, and an optional check of whether channels work.
- **Calendar**: upcoming episodes and movies from your library and the shows you watch.
- **Original-language titles**, for all languages or the ones you pick. Off until you turn it on. Languages the Roku can't draw keep their titles in your own language.
- **Speak to search** with the Roku remote's microphone. Roku decides the language.
- **Fixed:** playlist changes made at the same time from the phone page, the TV and playlist sync no longer overwrite each other.
- **Fixed:** changing playlists twice in a row no longer makes an M3U playlist fail to load.
