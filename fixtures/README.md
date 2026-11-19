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

## `solver-accuracy.json` (published references)

Expected values from named sources outside this project. Every case has a `source` (who produced the numbers, how,
and when) and a `tolerance` with a `why`. Read by `AccuracyFixtureTests.swift` and
`web/src/ballistics/accuracy.test.ts`. Spin drift and aerodynamic jump are off in these tests, because the sources
model them differently or not at all.

| Case | Source | Tolerance |
|---|---|---|
| G7 6.5 Creedmoor 140 gr, standard air, 100–1000 yd | py-ballisticcalc 2.2.2 | ±0.25 in drop and wind, ±1.5 fps, ±1 ms |
| G1 .308 165 gr, standard air, 100–1000 yd | py-ballisticcalc 2.2.2 | same |
| G7 6.5 Creedmoor, thin air (40 °F, 22.22 inHg), 100–1000 yd | py-ballisticcalc 2.2.2 | same |
| Hornady 81500 published table, 100–500 yd | Hornady product page | ±0.3 in drop, ±10 fps |

- **py-ballisticcalc** numbers are reproduced by `sources/py_ballisticcalc_generate.py`. Our solver agrees with it
  to within 0.1 in and 0.6 fps at 1000 yd, well inside the tolerance.
- **Hornady's table** doesn't state its BC or atmosphere. G7 0.315 at standard air reproduces it, within 6 fps and
  0.16 in to 500 yd.
- **Not included yet:**
  - **Incline.** py-ballisticcalc 2.2.2 gives a downhill bullet *less* velocity than a level one (and more uphill),
    which is backwards: gravity speeds a downhill bullet. Our solver gets about +21 fps at 1000 yd downhill, as
    expected, so the py-ballisticcalc incline numbers were left out. JBM will supply this case.
  - **JBM Ballistics.** Its calculator is a manual web form; the inputs to enter are in `sources/jbm-inputs.md`.
    When the output arrives, add one case per JBM run with JBM as the cited source.

Never add a case without a named source, and never type in numbers that weren't produced by that source.
