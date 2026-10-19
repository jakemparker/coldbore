# Elite Ballistics (iOS)

SwiftUI + SwiftData app that combines a saved **rifle + scope + cartridge** profile with live weather and compass direction to produce a firing solution.

## Open & run
Open `BallisticsCalculator.xcodeproj` in Xcode 26 or later, select an iPhone simulator or device, and Run. To install on your own iPhone, set your Team under *Signing & Capabilities*. The compass needs a real device. In the simulator, use **Enter Bearing** instead.

## How it works
- **Equipment tab**: rifles (twist rate/direction, barrel), scopes (MOA/MRAD, click value, sight height, max elevation), cartridges (weight, diameter, length, G1/G7 BC, muzzle velocity, temp sensitivity).
- **Profiles tab**: combine one of each, plus zero range/conditions and an optional chronographed muzzle velocity.
- **Shoot tab**: pick a profile. Location pulls current weather from Open-Meteo (no API key). Point the phone at the target and tap **Lock to Compass**. Wind is resolved against that bearing, and you get elevation/windage in your scope's units and clicks. The **Range Card** shows the full dope table.

- **Equipment library**: about 35 rifles, 26 scopes and 29 factory loads with published specs. Pick one and its specs are filled in, then edit them for your own gear.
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

Source files: `BallisticsCalculator/Ballistics/`. Tests in `BallisticsCalculatorTests/` check results against published 6.5 Creedmoor data.

The app icon is drawn in code by `design/AppIcon.swift`. To redraw it, run `swift design/AppIcon.swift BallisticsCalculator/Assets.xcassets/AppIcon.appiconset/AppIcon.png`.
