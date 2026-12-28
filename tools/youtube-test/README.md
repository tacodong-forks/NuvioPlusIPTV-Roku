# YouTube playback test

A throwaway Roku app that answers one question: does Roku's own player handle YouTube's streams well enough for NuTube? It isn't part of the Nuvio + IPTV app.

It plays four things in turn: a 1080p video, a 4K video at any quality, the same video at 4K only, and a live channel. In the videos it also skips ahead and back. A test that fails is tried again with H.264 only, except the 4K one. The last screen shows the results, which are also printed to the debug console on port 8085 (lines starting with `YTTEST`).

Make the zip, from this folder:

    (cd app && zip -qr ../../../dist/YouTube-Test-Roku.zip .)

A Roku holds one sideloaded app at a time, so installing this replaces a sideloaded Nuvio + IPTV.
