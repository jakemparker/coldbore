# Elite Ballistics — notes for Claude

One product, three apps, one version number:
- iOS (SwiftUI + SwiftData): `BallisticsCalculator/`, Xcode project `BallisticsCalculator.xcodeproj`
- Apple Watch: `BallisticsWatch/`; shared code in `Shared/`
- Web (React + Vite + TS, PWA): `web/`, deployed to elite-ballistics.vercel.app on merge to `main`

## Commands
- iOS: build/run in the simulator; tests in `BallisticsCalculatorTests/` check against published ballistics data.
- Web: `cd web && npm run dev`; `npm test` (vitest) checks the TS solver against reference trajectories from the
  Swift solver; `npm run build` must pass before a PR.

## Rules
- The solver (`BallisticsCalculator/Ballistics/`) and its TypeScript port in `web/` are line-for-line twins.
  Any solver change is made in both, and both test suites must pass.
- The equipment library `web/src/data/library.json` is exported from the iOS catalog; change the catalog, then
  re-export. Don't hand-edit the JSON.
- Don't commit build output (`build/`, `build-lab/` output).
- App icon is drawn by `design/AppIcon.swift`; regenerate rather than editing the PNG.
- Branches `feature/…`, `fix/…`, `release/x.y.z`; PR into `main`; bump the shared version + CHANGELOG on release.
