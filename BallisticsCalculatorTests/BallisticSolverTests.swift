import Testing
@testable import BallisticsCalculator

struct BallisticSolverTests {
    /// 6.5 Creedmoor, Hornady 140 ELD-M, standard atmosphere, 100 yd zero.
    private var creedmoor: ShotParameters {
        ShotParameters(muzzleVelocityFps: 2710, ballisticCoefficient: 0.315, dragModel: .g7,
                       bulletWeightGr: 140, bulletDiameterIn: 0.264, bulletLengthIn: 0,
                       twistRateIn: 8, twistRightHand: true, sightHeightIn: 1.5, zeroRangeYd: 100)
    }

    @Test func hitsLineOfSightAtZero() {
        let s = BallisticSolver.solve(creedmoor, ranges: [100])
        #expect(abs(s.points[0].dropIn) < 0.05)
    }

    @Test func matchesPublishedDropAt1000() {
        let pt = BallisticSolver.solve(creedmoor, ranges: [1000]).points[0]
        // Published tables: ~31 MOA, ~1,440 fps at 1000 yd.
        #expect((30.0...32.5).contains(pt.elevation(.moa)))
        #expect((1400.0...1490.0).contains(pt.velocityFps))
    }

    @Test func fullValueRightWindPushesLeft() {
        var p = creedmoor
        p.windSpeedMph = 10
        p.windFromRelativeDeg = 90
        let pt = BallisticSolver.solve(p, ranges: [1000]).points[0]
        #expect(pt.windageIn < 0)
        #expect((1.8...2.2).contains(pt.windage(.mrad).magnitude))
    }

    @Test func headwindHasNoLateralEffect() {
        var p = creedmoor
        p.windSpeedMph = 10
        p.windFromRelativeDeg = 0
        let pt = BallisticSolver.solve(p, ranges: [600]).points[0]
        #expect(abs(pt.windageIn) < 0.01)
    }

    @Test func thinnerAirMeansLessDrop() {
        var p = creedmoor
        p.atmosphere = Atmosphere(temperatureF: 80, stationPressureInHg: 24.9, humidityPercent: 20)
        let high = BallisticSolver.solve(p, ranges: [1000]).points[0]
        let sea = BallisticSolver.solve(creedmoor, ranges: [1000]).points[0]
        #expect(high.dropIn > sea.dropIn)
    }

    @Test func rightTwistDriftsRight() {
        var p = creedmoor
        p.bulletLengthIn = 1.41
        let s = BallisticSolver.solve(p, ranges: [1000])
        #expect(s.points[0].windageIn > 3)
        #expect((s.stabilityFactor ?? 0) > 1.4)
    }

    @Test func shootingEastInNorthernHemisphereImpactsHigh() {
        var p = creedmoor
        p.latitudeDeg = 45
        p.azimuthDeg = 90
        let east = BallisticSolver.solve(p, ranges: [1000]).points[0]
        let none = BallisticSolver.solve(creedmoor, ranges: [1000]).points[0]
        #expect(east.dropIn > none.dropIn)
        #expect(east.windageIn > 0)
    }

    @Test func relativeWindAngle() {
        var c = ShootingConditions()
        c.shotAzimuthDeg = 270
        c.windFromDeg = 0
        #expect(c.windFromRelativeDeg == 90)   // north wind on a westward shot comes from the right
        #expect(90.0.clockPosition == "3:00")
    }

    @Test func standardAtmosphereDensity() {
        #expect(abs(Atmosphere.standard.airDensity - 1.225) < 0.001)
        #expect(abs(Atmosphere.standard.densityAltitudeFt) < 5)
    }
}

struct BDCHoldTests {
    private let marks = BDCReticle.deadHoldMOA.elevationMarks

    @Test func picksNearestHashmark() {
        let hold = BDCHold.compute(correctionMOA: 4.3, marks: marks, scale: 1, rangeYd: 300)!
        #expect(hold.markName == "2nd hashmark")
        #expect(hold.missInches > 0)            // 4.5 MOA mark > 4.3 needed → slightly high
        #expect(!hold.beyondReticle)
    }

    @Test func flagsBeyondBottomPost() {
        let hold = BDCHold.compute(correctionMOA: 14, marks: marks, scale: 1, rangeYd: 600)!
        #expect(hold.beyondReticle)
    }

    @Test func lowerPowerMakesMarksSubtendMore() {
        // At 6x on a 12x-calibrated reticle, the 1st hashmark (1.5) covers 3 MOA.
        let hold = BDCHold.compute(correctionMOA: 3, marks: marks, scale: 2, rangeYd: 300)!
        #expect(hold.markName == "1st hashmark")
        #expect(abs(hold.missInches) < 0.1)
    }

    @Test func parsesMagnification() {
        #expect(parseMagnification("4-12x40")! == (4, 12))
        #expect(parseMagnification("10x42")! == (10, 10))
    }
}

struct BDCCenterHoldTests {
    @Test func holdsCenterForSmallCorrections() {
        let hold = BDCHold.compute(correctionMOA: 0.82, marks: BDCReticle.deadHoldMOA.elevationMarks, scale: 1, rangeYd: 100)!
        #expect(hold.markName == "Crosshair")
    }
}

struct EquipmentLibraryTests {
    @Test func everyRifleCaliberHasFactoryAmmo() {
        let ammoCalibers = Set(EquipmentLibrary.cartridges.map(\.caliber))
        let missing = Set(EquipmentLibrary.huntingRifles.map(\.caliber)).subtracting(ammoCalibers)
        #expect(missing.isEmpty, "No ammo for: \(missing.sorted())")
    }

    @Test func presetIDsAreUnique() {
        #expect(Set(EquipmentLibrary.rifles.map(\.id)).count == EquipmentLibrary.rifles.count)
        #expect(Set(EquipmentLibrary.scopes.map(\.id)).count == EquipmentLibrary.scopes.count)
        #expect(Set(EquipmentLibrary.cartridges.map(\.id)).count == EquipmentLibrary.cartridges.count)
    }

    @Test func libraryLoadsProduceSaneTrajectories() {
        for load in EquipmentLibrary.cartridges {
            let p = ShotParameters(muzzleVelocityFps: load.velocityFps, ballisticCoefficient: load.bc, dragModel: load.model,
                                   bulletWeightGr: load.weightGr, bulletDiameterIn: load.diameterIn, bulletLengthIn: load.lengthIn,
                                   twistRateIn: EquipmentLibrary.caliberSpecs[load.caliber]?.twist ?? 10, twistRightHand: true,
                                   sightHeightIn: 1.5, zeroRangeYd: 100)
            let pt = BallisticSolver.solve(p, ranges: [200]).points.first
            #expect(pt != nil && pt!.dropIn < 0 && pt!.dropIn > -40, "\(load.id)")   // slow .45-70 loads drop ~24″
        }
    }
}

struct ARSetupTests {
    @Test func fiveFiveSixRifleSeesTwoTwoThreeAmmo() {
        #expect(EquipmentLibrary.compatibleCalibers("5.56 NATO").contains(".223 Rem"))
        let loads = EquipmentLibrary.cartridges.filter { EquipmentLibrary.compatibleCalibers("5.56 NATO").contains($0.caliber) }
        #expect(loads.contains { $0.weightGr == 60 && $0.bullet.contains("PSP") })
        #expect(loads.contains { $0.bullet == "FMJ (XM193)" })
    }

    @Test func arBDCScopeIsNotTreatedAsDeadHold() {
        let preset = EquipmentLibrary.scopes.first { $0.model == "Strike Eagle AR-BDC3" }!
        #expect(preset.bdc == .arBDC3)
        #expect(preset.bdc != .deadHoldMOA)
        #expect(preset.clickValue == 0.5)
    }
}

struct SettingsSafetyTests {
    @Test func maxRangeIsAlwaysAValidSliderBound() {
        for bad in [0, 1, 24, -50, .nan, .infinity, 99_999] as [Double] {
            let v = MaxRange.clamped(bad)
            #expect(v >= 300 && v <= 2500, "\(bad) → \(v)")
        }
        #expect(MaxRange.clamped(1000) == 1000)
    }
}

struct CrownAcceleratorTests {
    private let range = 10.0...1500.0

    /// Simulates turning `units` of crown over `seconds`, in small ticks.
    private func turn(_ acc: inout CrownAccelerator, units: Double, seconds: Double, from raw: inout Double, t: inout Double) {
        let ticks = 40
        for _ in 0..<ticks {
            raw += units / Double(ticks); t += seconds / Double(ticks)
            acc.update(raw: raw, time: t, wrapSpan: 1000, range: range)
        }
    }

    @Test func slowTurnsMoveOneToOne() {
        var acc = CrownAccelerator(value: 300); var raw = 0.0, t = 0.0
        acc.update(raw: raw, time: t, wrapSpan: 1000, range: range)
        turn(&acc, units: 5, seconds: 2, from: &raw, t: &t)        // 2.5 units/s
        #expect(abs(acc.value - 305) < 0.01)
    }

    @Test func fastSpinsMoveMuchFarther() {
        var acc = CrownAccelerator(value: 300); var raw = 0.0, t = 0.0
        acc.update(raw: raw, time: t, wrapSpan: 1000, range: range)
        turn(&acc, units: 30, seconds: 0.4, from: &raw, t: &t)      // 75 units/s
        #expect(acc.value > 500)
        #expect(acc.value.truncatingRemainder(dividingBy: 25) == 0)  // lands on a round number
    }

    @Test func handlesCrownWrapAndClamps() {
        var acc = CrownAccelerator(value: 20); var t = 0.0
        acc.update(raw: 998, time: t, wrapSpan: 1000, range: range)
        t += 0.5; acc.update(raw: 2, time: t, wrapSpan: 1000, range: range)  // +4 across the wrap
        #expect(abs(acc.value - 24) < 0.01)
        t += 0.5; acc.update(raw: 1, time: t, wrapSpan: 1000, range: range)
        for _ in 0..<50 { t += 0.5; acc.update(raw: 1 - 0.5, time: t, wrapSpan: 1000, range: range) }
        #expect(acc.value >= range.lowerBound)
    }
}

struct ReticleCatalogTests {
    @Test func catalogIsWellFormed() {
        let all = BDCReticle.allCases
        #expect(Set(all.map(\.rawValue)).count == all.count, "duplicate reticle ids")
        for r in all where r != .none {
            #expect(r.elevationMarks.first?.value == 0, "\(r.displayName) elevation must start at center")
            #expect(r.windageMarks.first?.value == 0, "\(r.displayName) windage must start at center")
            #expect(zip(r.elevationMarks, r.elevationMarks.dropFirst()).allSatisfy { $0.value < $1.value }, "\(r.displayName) elevation not ascending")
            #expect(zip(r.windageMarks, r.windageMarks.dropFirst()).allSatisfy { $0.value < $1.value }, "\(r.displayName) windage not ascending")
            #expect(!r.source.isEmpty, "\(r.displayName) needs a source")
            #expect(BDCReticle(rawValue: r.rawValue) == r)
        }
    }

    @Test func milReticleHoldsUseMils() {
        // 3.0 mil needed at 500 yd on a 1-mil-spaced reticle lands exactly on the 3rd mark.
        let marks = (0...5).map { BDCReticle.Mark(name: "\($0) mil", value: Double($0)) }
        let hold = BDCHold.compute(correction: 3.0, unit: .mrad, marks: marks, scale: 1, rangeYd: 500)!
        #expect(hold.markName == "3 mil")
        #expect(abs(hold.missInches) < 0.01)
    }
}
