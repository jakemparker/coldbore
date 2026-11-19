# Shared test fixtures

Files here are read by **both** the Swift tests (`BallisticsCalculatorTests/`) and the web tests (`web/src/`).
Don't copy them into either project.

## `solver-reference.json` (regression baseline)

Trajectories produced by the Swift solver (`Shared/Ballistics/`). It is **not** a published reference: it
checks that the solver's output hasn't changed by accident and that the web port (`web/src/ballistics/solver.ts`)
gives the same answers.

- Swift: `SharedFixtureTests.swift` must match it to floating-point precision.
- Web: `solver.test.ts` must match it to 0.01 in of drop and wind, 0.1 fps and 0.0001 s.

Each case has `params` (the load, rifle and conditions), `ranges` in yards, and the expected `points`
(drop and wind in inches, velocity in fps, time of flight in seconds) and stability factor `sg`.

### When the solver's output changes on purpose

1. Make the change in both `Shared/Ballistics/` and `web/src/ballistics/`.
2. Regenerate the file from the Swift solver:
   ```bash
   TEST_RUNNER_REGENERATE_REFERENCE=1 xcodebuild test -project BallisticsCalculator.xcodeproj -scheme BallisticsCalculator -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -only-testing:BallisticsCalculatorTests/SharedFixtureTests
   ```
   (Use any available iPhone simulator.)
3. Run `npm test` in `web/` to confirm the web port matches the new numbers.
4. In the PR description, say how much the numbers moved (for example "drop at 1000 yd changed by 0.2 in").

### Adding a case

Append an entry with `name`, `params` and `ranges`, and `"points": []`, then regenerate as above.

## Accuracy fixtures (planned)

Expected values from named, published sources will go in a separate file, with the source cited for every case.
