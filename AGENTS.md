# Agent guide: Nuvio + IPTV for Roku

This file belongs to the fork: leave it out of pull requests to upstream.

- `origin` is `tacodong-forks/NuvioPlusIPTV-Roku`, a real GitHub fork. `upstream` is `Esmequiinn/NuvioTVSmart-Roku`. Never run `gh repo fork` on it: `tacodong/NuvioWeb` is in the same fork network and `gh` may rename it.
- Read [fork/ROADMAP.md](fork/ROADMAP.md) before starting a feature.
- Run `npm run check` before every pull request. Say what was only tried in the simulator. Playback, speed and memory need a real Roku.

## Keep merges from upstream easy

- Our name, version, images, changelog and roadmap live in `fork/`. `tools/build.mjs` puts them into the zip. Don't edit upstream's `manifest`, `images/`, `README.md` or `CHANGELOG*.md`.
- Put new features in new files and call them from upstream's files in as few lines as possible.
- After merging upstream, run `npm run lint`. If the problems it lists come from upstream, record them with `npm run lint -- --update`.

## Send fixes upstream

Fixes and speed or memory improvements to code that upstream has go to upstream, one topic per pull request:

1. Branch from `upstream/main`, not from our `main`. Only change upstream's files, without anything from `fork/`, `tools/` or `tests/`.
2. Give before and after numbers for speed or memory, with the Roku model. Say what wasn't tested.
3. Ask the user before opening a pull request or issue there, or commenting.
4. Merge the same commit here, so the next merge from upstream has no conflict.

Prefer improvements that work by themselves over new settings.

## The code

- BrightScript and SceneGraph, nothing to compile. Interface text is written in Spanish with `L("...")` and translated in `locale/*.json`. Add every new text to all 11 files.
- Network and file work belongs in a Task (`components/tasks/`). Doing it in a screen freezes the app.
- A function exists only in components whose XML loads its file. `npm run lint` finds a missing one.
- `App_Edition()` and `App_Lite()` read the `edition` and `lite` lines of the manifest.
- Never commit `local.properties` or app keys, and never copy keys out of upstream's zips.
- Features shared with our other forks are described in [tacodong/nuvio-fork-features](https://github.com/tacodong/nuvio-fork-features). Read the spec before changing one here.
