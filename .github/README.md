# Nuvio + IPTV for Roku

> **Work in progress, not released yet, and not an official Nuvio app.** This is a community build that adds [Nuvio + IPTV](https://github.com/homelessbrian/NuvioPlusIPTV) Live TV features to Roku.
>
> **Built on [Nuvio TV for Roku](https://github.com/Esmequiinn/NuvioTVSmart-Roku)** by Esmequiinn and its contributors. Nearly everything here is their work, including the IPTV edition this starts from. Thank you.
>
> **Please report problems in this build here, not to them.** If the same problem happens in their app, report it there.

Upstream's own README is [here](../README.md). Its store and download links are for their app, not this one.

- [What we plan to add](../fork/ROADMAP.md)
- [What has changed](../fork/CHANGELOG.md)

## Build

You need Node.js 22 or newer and `zip`.

```bash
npm ci
npm run build
```

The zips are in `dist/`. Install one through your Roku's Developer Mode, as [upstream describes](../README.md#sideloading-developer-mode). A Roku holds one sideloaded app at a time, so this replaces any other one, including upstream's IPTV edition.

Nuvio sign-in, Trakt, Simkl and MDBList need app keys, which aren't in the source. Copy `local.example.properties` to `local.properties` and add the ones you have. Without them those features stay off; add-ons, playlists and the guide don't need them.

## Checks

`npm run check` looks for mistakes in the code, runs the tests, builds the zips and starts each one in a [simulator](https://github.com/lvcabral/brs-engine). The simulator can't show how fast the app is or whether video plays on a real Roku.

## License

GPL-3.0, like upstream. This is a modified version; changes since the fork on 28 December 2026 are in this repository's history.
