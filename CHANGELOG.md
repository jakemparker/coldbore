# Changelog

All notable changes to ColdBore. Versions follow [Semantic Versioning](https://semver.org):
**MAJOR** for breaking changes or saved-data format changes, **MINOR** for new features, **PATCH** for bug fixes.
One version number covers the iPhone, Apple Watch, and web apps; each entry notes which apps it touched.

## [Unreleased]

## [1.9.0] — 2026-12-30
### Changed
- **The app is now called ColdBore** (iPhone, Watch, web): the new name shows under the icon, inside the apps, and on
  shared range cards and backups. Saved profiles and equipment carry over, and older backup files still import.
- **New ColdBore app icon** (iPhone, Watch, web): replaces the old scope icon. Android home-screen icons get their own
  version with more background, so the dial isn't cropped. The README has the ColdBore banner.
- **Map card no longer covers the map** (iPhone): the "No shots yet" message and the selected shot's card now
  start as a slim bar at the bottom showing distance and direction to the pin; tap it to open the full card
  (result, notes, walking directions, delete) and tap the chevron to shrink it again.
- **Docs match the code** (docs only): README and CLAUDE.md point to the solver's real location
  (`Shared/Ballistics/`), describe the iOS tests accurately, and the README gains an Architecture section
  (targets, `Shared/`, data sources, web port).
### Fixed
- **Compass follows true north on the watch** (Watch): bearings could stay on magnetic north, off by the local
  declination (10–15° in much of the West), without saying so. The compass page now reads true north once GPS has a fix
  and shows True or Mag.
- **Compass works with the phone held upright** (iPhone): raise the phone and the bearing follows the back camera; hold
  it flat and it follows the top edge, as before. The caption under the bearing says which.
- **Compass accuracy warnings** (iPhone, Watch): both apps now allow the system's calibration prompt and warn when the
  compass is worse than ±15°.
- **Profiles the watch can't get are marked** (iPhone): a profile missing a rifle, scope or cartridge isn't sent to the
  watch, and the Profiles list now says so.
- **Less battery use** (iPhone, Watch): GPS and the compass stop while the app is in the background.
### Added
- **Claude Code pull request review** (CI only): non-draft PRs get an automatic review, `@claude` mentions get a
  reply, and automated back-and-forth with Grok Bot stops after two critique rounds. See `.github/CLAUDE_REVIEW.md`.
- **Phone and web solvers are checked against the same numbers** (tests and CI only): the reference
  trajectories moved to `fixtures/solver-reference.json`, a new Swift test checks the iPhone/Watch solver against
  them as the web tests already did, and GitHub Actions runs both test suites on pull requests. No change to
  any results.
- **Solver checked against outside references** (tests only): a new `fixtures/solver-accuracy.json` holds
  expected trajectories from py-ballisticcalc (G1, G7 and thin-air cases to 1000 yd) and Hornady's published
  table for its 6.5 Creedmoor 140 gr ELD Match. Both the iPhone and web solvers match them within the stated
  tolerances. No change to any results.

## [1.8.3] — 2026-11-16
### Fixed
- **Watch gets profiles after a reinstall** (iPhone, Watch): a freshly installed watch app showed "No profiles yet"
  until a profile changed, because the system skips a phone update identical to the last one. Each update now
  carries its send time, so opening the iPhone app always refills the watch.

## [1.8.2] — 2026-10-28
### Changed
- **Larger BDC hold on the watch** (Watch): the hold pill and the Record shot pin are taller, the hold text is
  larger, and "hashmark" is shortened to "hash" on the watch so more of the hold fits.

## [1.8.1] — 2026-10-28
### Fixed
- **Watch Dope page fits under the profile name again** (Watch): Record shot made the page taller, so the range
  readout overlapped the profile name. With a BDC reticle, Record shot is now a round pin button at the end of
  the BDC hold line; without one it keeps its full-width button.

## [1.8.0] — 2026-10-27
### Added
- **Record shot on the watch** (Watch, iPhone): a Record shot button on the Dope page saves the shot from your wrist
  using the watch's GPS, the bearing locked on the compass page, the dialed range and look angle, and the active
  profile. A haptic and "Shot saved · 400 yd at 342°" confirm it; with no GPS fix or no bearing it says why instead.
  Shots are queued to the iPhone (delivered when it's back in range) and appear on the Map tab and in hunt history.

## [1.7.0] — 2026-10-27
### Added
- **Shot log** (iPhone): Record shot on the Shoot screen saves your GPS position, bearing and range and drops a pin
  where the animal stood (ground distance, so steep shots land correctly), with a search circle sized from GPS and
  compass accuracy. New Map tab shows each hunt's shots on satellite imagery with a walk-to card (live distance and
  an arrow to the pin), walking directions, result (hit, miss, recovered) and notes. Shots group into hunts
  automatically; hunts can be renamed or deleted.

## [1.6.0] — 2026-10-19
### Changed
- **Redesign** (iPhone, Web; Watch accent): technical-outfitter style. Heavy Roboto Condensed headings, numbers and
  labels in sentence case (no all-caps or wide letter-spacing); system text for spec lines; ink-black type and controls on white (neutral dark mode);
  blaze-orange accent (#FF6B1A); tan tags; near-square corners; black and outlined rectangular buttons.
  Roboto Condensed is open-license (SIL OFL) and bundled, so it works offline.
### Fixed
- Readouts say "1 click" (singular).
- iPhone: wind arrow and compass rose no longer spin the long way around when the angle crosses 0°
  (e.g. wind lined up with the line of fire).
- iPhone: Lock to compass / Enter bearing buttons center a larger icon beside the title.
- iPhone: crash when tapping Lock to compass (theme colors resolved off the main thread during the compass animation).
- Watch: profile switcher icon was invisible (orange on the orange toolbar button).

## [1.5.0] — 2026-10-19
### Added
- **Reticle catalog** (iPhone, Watch, Web): BDC holds for 14 published reticles in addition to Dead-Hold BDC:
  Vortex AR-BDC3, AR-BDC2, EBR-2C MOA/MRAD; Leupold Boone & Crockett, Impact-29 MOA; Burris Ballistic Plex E1 and
  original; Nikon BDC (FFP); Bushnell DOA-QBR; SIG BDC1; Trijicon Hunter Holds .308/.223 and MOA Precision Hunter.
- MRAD reticle holds, first-focal-plane support, measured wind holds for reticles without wind marks.
- Version and build number shown in Settings (iPhone, Web) and on the Watch.
- This changelog and a branch-based release workflow (see README).
### Changed
- Strike Eagle AR-BDC3, Diamondback Tactical, and Burris Fullfield E1 library scopes come with their reticles.

## [1.4.0] — 2026-10-19
### Added
- **Apple Watch app** (Series 9 41mm): range on the Digital Crown, dial corrections in clicks, BDC hold, compass
  lock, live weather, profile switcher. Profiles sync from the iPhone and are cached for offline use.
- Watch: tap-to-type range keypad; accelerated Crown (1-yard precision when slow, big jumps when fast).

## [1.3.0] — 2026-10-19
### Added
- **Web app** (installable, works offline) at https://elite-ballistics.vercel.app with the same solver and library.
- Web: backup export/import, icons matching iOS, automatic magnetic declination from GPS (NOAA WMM2025).
- GitHub pushes deploy the web app automatically.

## [1.2.1] — 2026-10-19
### Fixed
- iPhone: crash on launch after typing a partial value in Settings → Max range (now a preset picker).

## [1.2.0] — 2026-10-19
### Added
- iPhone: range card shares as image, PDF, or text; column headers stay pinned while scrolling.
### Changed
- Range card shows "N clicks ↑/↓" instead of "Nc"; per-row BDC lines removed.

## [1.1.0] — 2026-10-18
### Added
- iPhone: popular North American hunting library (49 rifle models, 65 scopes, 116 loads), model → caliber picker,
  caliber-filtered ammo, multi-word search.
- Personal profiles: 6.5 CM and .308 Vanguards, AR-556 (Strike Eagle on Vortex cantilever), .308 22″ Viper.

## [1.0.0] — 2026-10-18
### Added
- iPhone app: rifle/scope/cartridge profiles, point-mass G1/G7 solver, live weather, compass shot direction,
  Vortex Dead-Hold BDC holds, range card, app icon.

[1.9.0]: https://github.com/jakemparker/elite-ballistics/compare/v1.8.3...v1.9.0
[1.8.3]: https://github.com/jakemparker/elite-ballistics/compare/v1.8.2...v1.8.3
[1.8.2]: https://github.com/jakemparker/elite-ballistics/compare/v1.8.1...v1.8.2
[1.8.1]: https://github.com/jakemparker/elite-ballistics/compare/v1.8.0...v1.8.1
[1.8.0]: https://github.com/jakemparker/elite-ballistics/compare/v1.7.0...v1.8.0
[1.7.0]: https://github.com/jakemparker/elite-ballistics/compare/v1.6.0...v1.7.0
[1.6.0]: https://github.com/jakemparker/elite-ballistics/compare/v1.5.0...v1.6.0
[1.5.0]: https://github.com/jakemparker/elite-ballistics/compare/v1.4.0...v1.5.0
[1.4.0]: https://github.com/jakemparker/elite-ballistics/compare/v1.3.0...v1.4.0
[1.3.0]: https://github.com/jakemparker/elite-ballistics/compare/v1.2.1...v1.3.0
[1.2.1]: https://github.com/jakemparker/elite-ballistics/compare/v1.2.0...v1.2.1
[1.2.0]: https://github.com/jakemparker/elite-ballistics/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/jakemparker/elite-ballistics/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/jakemparker/elite-ballistics/releases/tag/v1.0.0
