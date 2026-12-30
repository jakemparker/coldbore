# Elite Ballistics — notes for Claude

One product, three apps, one version number:
- iOS (SwiftUI + SwiftData): `BallisticsCalculator/`, Xcode project `BallisticsCalculator.xcodeproj`
- Apple Watch: `BallisticsWatch/`; shared code in `Shared/`
- Web (React + Vite + TS, PWA): `web/`, deployed to elite-ballistics.vercel.app on merge to `main`

## Commands
- iOS: build/run in the simulator; tests in `BallisticsCalculatorTests/` check solver behavior and approximate
  published values with wide ranges (not yet a cited reference table).
- Web: `cd web && npm run dev`; `npm test` (vitest) checks the TS solver against reference trajectories from the
  Swift solver; `npm run build` must pass before a PR.

## Rules
- The solver (`Shared/Ballistics/`, used by the iPhone and Watch apps) and its TypeScript port in
  `web/src/ballistics/` are line-for-line twins. Any solver change is made in both, and both test suites must pass.
  `fixtures/solver-reference.json` holds trajectories from the Swift solver and is checked by both suites; when
  output changes on purpose, regenerate it (see `fixtures/README.md`) and say in the PR how much the numbers moved.
  GitHub Actions runs both suites on PRs (`.github/workflows/`); still run them locally before opening a PR.
- Accuracy fixtures (expected values from published sources) must cite their source for every case. Never invent
  reference numbers.
- See the Architecture section of `README.md` for targets, the `Shared/` folder and data sources.
- The equipment library `web/src/data/library.json` is exported from the iOS catalog; change the catalog, then
  re-export. Don't hand-edit the JSON.
- Don't commit build output (`build/`, `build-lab/` output).
- App icons (iOS, Watch, web) are built from `coldbore-brand/coldbore-icon.jpeg` by `design/AppIcon.swift`; regenerate
  rather than editing the PNGs.
- Branches `feature/…`, `fix/…`, `release/x.y.z`; PR into `main`; bump the shared version + CHANGELOG on release.
- Pull request reviews follow `.github/CLAUDE_REVIEW.md`: concise critique, one verdict line, no bot mentions,
  and no commits unless `@claude` explicitly asks for a fix.
