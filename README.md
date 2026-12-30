![ColdBore: Precision Ballistics Calculator](coldbore-brand/coldbore-banner.jpeg)

# ColdBore

Precision ballistics calculator for iPhone, Apple Watch and the web. Formerly Elite Ballistics.

SwiftUI + SwiftData app that combines a saved **rifle + scope + cartridge** profile with live weather and compass direction to produce a firing solution.

## Open & run
Open `BallisticsCalculator.xcodeproj` in Xcode 26 or later, select an iPhone simulator or device, and Run. To install on your own iPhone, set your Team under *Signing & Capabilities*. The compass needs a real device. In the simulator, use **Enter Bearing** instead.

## How it works
- **Equipment tab**: rifles (twist rate/direction, barrel), scopes (MOA/MRAD, click value, sight height, max elevation), cartridges (weight, diameter, length, G1/G7 BC, muzzle velocity, temp sensitivity).
- **Profiles tab**: combine one of each, plus zero range/conditions and an optional chronographed muzzle velocity.
- **Shoot tab**: pick a profile. Location pulls current weather from Open-Meteo (no API key). Point the phone at the target and tap **Lock to Compass**. Wind is resolved against that bearing, and you get elevation/windage in your scope's units and clicks. The **Range Card** shows the full dope table.

- **Equipment library**: 49 rifle models (274 model and caliber combinations), 65 scopes and 116 factory loads across 24 calibers, focused on popular North American hunting gear. Choose a rifle model, then its caliber. The ammo list shows only loads in your rifle's caliber. Search matches every word you type, so "xbolt 308" works.
- **BDC holdovers**: for Vortex Dead-Hold BDC scopes, the app shows which hashmark to hold, the expected miss at that hold and the wind hash to use, with a reticle diagram. Holds are adjusted for second-focal-plane magnification.

## Solver
Point-mass 3-DOF trajectory with RK4 integration against the standard G1/G7 drag tables, using moist-air density from station pressure, temperature and humidity. Corrections:
- wind (full 3D)
- incline
- powder temperature
- spin drift (Litz)
- aerodynamic jump
- Coriolis/Eötvös, from latitude and shot azimuth
- Miller stability factor

Source files: `Shared/Ballistics/` (used by both the iPhone and Watch apps). Tests in `BallisticsCalculatorTests/` check the solver's behavior (zero, wind direction, thinner air, spin drift, Coriolis) and compare results with approximate published values using wide ranges, for example 30.0–32.5 MOA of drop at 1000 yd for a 6.5 Creedmoor 140 gr load. They aren't yet checked against a cited reference table.

The brand artwork is in `coldbore-brand/`. `design/AppIcon.swift` builds the iPhone, Watch and web icons from `coldbore-icon.jpeg`. To rebuild them, run `swift design/AppIcon.swift` from the repository root.

## Web version
`web/` is a React + Vite port of the app, deployed at **https://elite-ballistics.vercel.app**. It can be installed to a phone's home screen and works offline.

- The solver is a line-for-line TypeScript port. `npm test` in `web/` checks it against reference trajectories exported from the Swift solver.
- The equipment library (`web/src/data/library.json`) is exported from the iOS catalog, so both apps offer the same presets.
- Data is saved on each device in the browser, not synced.
- To run locally: `cd web && npm install && npm run dev`. To deploy: `npx vercel deploy --prod` from `web/`.

## Architecture

**Xcode targets** (`BallisticsCalculator.xcodeproj`)
- `BallisticsCalculator`: the iPhone app (`BallisticsCalculator/`). Equipment, profiles and the shot log are stored with SwiftData.
- `BallisticsWatch`: the Apple Watch app (`BallisticsWatch/`). It gets profiles from the iPhone and keeps them so it works offline. It fetches its own weather and keeps its own conditions.
- `BallisticsCalculatorTests`: unit tests for the solver, BDC holds, geodesy, the shot log and Watch shots.

**`Shared/`** (compiled into both the iPhone and Watch apps)
- `Ballistics/`: the solver (`BallisticSolver.swift`), drag tables (`DragTables.swift`), air density (`Atmosphere.swift`) and BDC reticles (`BDCReticle*.swift`).
- `Models/`: shooting conditions, geodesy, shot drafts, the shared version number and the Digital Crown accelerator.
- `Services/WeatherService.swift`: the Open-Meteo client.
- `Sync/ProfileSnapshot.swift`: what the iPhone sends to the Watch over WatchConnectivity. On the iPhone, `PhoneSync.swift` sends it; on the Watch, `WatchStore.swift` receives it.

**Data sources**
- **Weather (Open-Meteo, no API key):** temperature, humidity, wind and station (surface) pressure for the current location. Pressure is for the weather model's grid point, not your exact elevation. Weather isn't cached, so offline you enter values by hand.
- **Location and compass (Core Location):** GPS position for weather, Coriolis and shot pins. Heading uses true north when iOS provides it and otherwise falls back to magnetic, which the record-shot and map screens flag.
- **Incline:** entered by hand. The motion sensors and barometer aren't used yet.

**Web port (`web/`)**
- `web/src/ballistics/solver.ts` mirrors the Swift solver line for line. Both `solver.test.ts` and the Swift `SharedFixtureTests` check against `fixtures/solver-reference.json`, trajectories produced by the Swift solver. A solver change in one language without the other fails a test. See `fixtures/README.md`.
- `web/src/ballistics/wmm.ts` contains the World Magnetic Model (WMM-2025, valid to 2030), with NOAA test values in `wmm.test.ts`. The web app uses it to convert magnetic headings to true. The iOS app doesn't have this yet.
- **CI (GitHub Actions):** `web.yml` runs the web tests and build when `web/` or `fixtures/` change. `ios.yml` runs the Xcode tests on a macOS runner, only when Swift code, the Xcode project or `fixtures/` change, because macOS minutes cost more. Vercel still builds the preview separately.

## Development workflow

### Branches
`main` always matches what's released. All work happens on a branch and goes into `main` through a pull request.

| Branch | Use for | Example |
|---|---|---|
| `feature/<name>` | New features | `feature/primary-arms-acss` |
| `fix/<name>` | Bug fixes | `fix/watch-crown-snapback` |
| `release/<x.y.z>` | Version bump, changelog, and final checks before a release | `release/1.5.0` |

```bash
git switch main && git pull
git switch -c feature/my-change
# ...commit as you go...
git push -u origin feature/my-change
gh pr create --fill
```

Every pushed branch gets its own **Vercel preview deployment** (linked on the PR), so web changes can be tried before they go live. Merging to `main` deploys https://elite-ballistics.vercel.app.

### Pull request review
Non-draft pull requests are reviewed by Claude Code (`.github/workflows/claude-review.yml`). Mention `@claude` on a pull request to ask a follow-up. Grok Bot may evaluate that review. Automated critique stops after two rounds unless you comment `@claude` yourself. Setup, secrets, and the stopping rule are in [`.github/CLAUDE_REVIEW.md`](.github/CLAUDE_REVIEW.md).

### Versions
One version number covers the iPhone, Watch, and web apps, following [Semantic Versioning](https://semver.org):
- **Patch** (1.5.0 → 1.5.1): bug fixes only.
- **Minor** (1.5 → 1.6): new features that keep existing data and workflows working.
- **Major** (1.x → 2.0): breaking changes, such as a saved-data format older versions can't read.

### Releasing
1. Branch `release/x.y.z` from `main`.
2. Bump the version in three places:
   - Xcode `MARKETING_VERSION` (app and watch targets)
   - `web/package.json`
   - Xcode `CURRENT_PROJECT_VERSION` (the build number). This must increase for every TestFlight or App Store upload.
3. Add the release to `CHANGELOG.md`.
4. Open a PR, check the Vercel preview, run the tests, and merge.
5. Tag the merge commit and push the tag:
   ```bash
   git switch main && git pull
   git tag -a vx.y.z -m "Elite Ballistics x.y.z"
   git push origin vx.y.z
   ```
6. Install the new build on your devices (iPhone and Watch) from `main`.

The version shows in **Settings → About** on the iPhone and web, and on the Watch's conditions page and profile list.
