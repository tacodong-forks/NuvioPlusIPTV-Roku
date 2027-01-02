# Nuvio + IPTV for Roku

> **A beta, and not an official Nuvio app.** This is a community build that adds [Nuvio + IPTV](https://github.com/homelessbrian/NuvioPlusIPTV) Live TV features to Roku.
>
> **Built on [Nuvio TV for Roku](https://github.com/Esmequiinn/NuvioTVSmart-Roku)** by Esmequiinn and its contributors. Nearly everything here is their work, including the IPTV edition this starts from. Thank you.
>
> **Please [report problems in this build here](https://github.com/tacodong-forks/NuvioPlusIPTV-Roku/issues/new/choose), not to them.** If the same problem happens in their app, report it there.

Upstream's own README is [here](../README.md). Its store and download links are for their app, not this one.

## Install

1. Download a zip from [Releases](../../../releases) and don't unzip it. Take `NuvioPlusIPTV-Roku-<version>.zip`. If your Roku freezes or closes the app with a very big playlist, take the one ending in `-Lite` instead.
2. Turn on Developer Mode with your Roku remote: `Home` three times, `Up` twice, then `Right`, `Left`, `Right`, `Left`, `Right`. Accept, choose a password, let the Roku restart, and write down the address it shows.
3. On a computer or phone on the same Wi-Fi, open `http://` and that address in a browser. Sign in as `rokudev` with your password.
4. Click **Upload**, pick the zip, then **Install with zip**.

A Roku holds one app installed this way at a time, so this replaces any other one, including upstream's IPTV edition. To update, repeat steps 3 and 4; your settings stay. The app tells you when there's a new version.

## What to expect from the beta

It was tried on one Roku Ultra LT. Live TV, movies and shows, Search, Library, Calendar, Sports, NuTube, Music and trailers work there.

Not tried on a real Roku yet:

- Playing past programs (catch-up), Stalker portals and backup servers
- Sports alerts and replays
- Making a new playlist from Music, and trailers that start by themselves
- Trakt, Simkl and MDBList: the sign-in codes appear, but finishing the sign-in, syncing and logging what you watch haven't been tried
- Setup Sync, profile PINs and editing collections on the TV
- Shorts, silent previews and DeArrow titles in NuTube, and sleep timer, daily mixes and radio in Music
- Most of the new On Demand options: sorting, hiding and the adult lock
- Trailers and the new list of sources in Lite, and cheaper, slower Rokus

Known limits:

- Channels with a kind of sound the Roku can't decode don't play. The app says so.
- Korean and Japanese text doesn't show, and in Lite neither does Chinese.
- Trakt, Simkl and MDBList need app keys at build time. A zip built without them shows those services as unavailable in Settings > Tracking.
- Roku doesn't offer apps installed this way for its Quick Access row.

- [What we plan to add](../fork/ROADMAP.md)
- [What has changed](../fork/CHANGELOG.md)

## Build

You need Node.js 22 or newer and `zip`.

```bash
npm ci
npm run build
```

The zips are in `dist/`. Install one as described above.

Nuvio sign-in, Trakt, Simkl and MDBList need app keys, which aren't in the source. Copy `local.example.properties` to `local.properties` and add the ones you have. Without them those features stay off; add-ons, playlists and the guide don't need them.

## Checks

`npm run check` looks for mistakes in the code, runs the tests, builds the zips and starts each one in a [simulator](https://github.com/lvcabral/brs-engine). The simulator can't show how fast the app is or whether video plays on a real Roku.

## License

GPL-3.0, like upstream. This is a modified version; changes since the fork on 28 December 2026 are in this repository's history.
