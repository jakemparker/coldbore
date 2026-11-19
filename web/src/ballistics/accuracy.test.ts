import { describe, expect, it } from 'vitest'
import { solve, type ShotParameters } from './solver'
import accuracy from '../../../fixtures/solver-accuracy.json'

// Expected values from named, published sources (each case cites its source in the fixture).
// Shared with the Swift tests (BallisticsCalculatorTests/AccuracyFixtureTests.swift).
// Spin drift and aerodynamic jump are off (bullet length 0) because the sources don't model them the same way.
describe('matches published references', () => {
  for (const c of (accuracy as any).cases) {
    it(c.name, () => {
      const q = c.params
      const p: ShotParameters = {
        muzzleVelocityFps: q.mv, ballisticCoefficient: q.bc, dragModel: q.drag, bulletWeightGr: q.wt,
        bulletDiameterIn: q.dia, bulletLengthIn: 0, twistRateIn: 0, twistRightHand: true,
        sightHeightIn: q.sh, zeroRangeYd: q.zero,
        zeroAtmosphere: { temperatureF: q.zeroTemp, stationPressureInHg: q.zeroPress, humidityPercent: 0 },
        atmosphere: { temperatureF: q.temp, stationPressureInHg: q.press, humidityPercent: q.rhum },
        windSpeedMph: q.wind, windFromRelativeDeg: q.windRel, lookAngleDeg: q.look, latitudeDeg: null, azimuthDeg: null,
      }
      const t = c.tolerance
      const s = solve(p, c.points.map((x: any) => x.r))
      expect(s.points.length).toBe(c.points.length)
      c.points.forEach((ref: any, i: number) => {
        const pt = s.points[i]
        const at = `${ref.r} yd`
        expect(Math.abs(pt.dropIn - ref.drop), `${at} drop`).toBeLessThanOrEqual(t.dropIn)
        expect(Math.abs(pt.velocityFps - ref.v), `${at} velocity`).toBeLessThanOrEqual(t.velocityFps)
        if (ref.wind != null) expect(Math.abs(pt.windageIn - ref.wind), `${at} wind`).toBeLessThanOrEqual(t.windIn)
        if (ref.tof != null) expect(Math.abs(pt.timeOfFlight - ref.tof), `${at} time`).toBeLessThanOrEqual(t.timeOfFlightS)
      })
    })
  }
})
