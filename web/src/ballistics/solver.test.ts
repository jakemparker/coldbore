import { describe, expect, it } from 'vitest'
import { solve, type ShotParameters } from './solver'
import reference from '../../../fixtures/solver-reference.json'

// Shared with the Swift tests (BallisticsCalculatorTests/SharedFixtureTests.swift). Every case was
// produced by the Swift solver; the web port must match. See fixtures/README.md to regenerate.
describe('matches iOS solver', () => {
  for (const c of reference as any[]) {
    it(c.name, () => {
      const q = c.params
      const p: ShotParameters = {
        muzzleVelocityFps: q.mv, ballisticCoefficient: q.bc, dragModel: q.drag, bulletWeightGr: q.wt,
        bulletDiameterIn: q.dia, bulletLengthIn: q.len, twistRateIn: q.twist, twistRightHand: q.rh,
        sightHeightIn: q.sh, zeroRangeYd: q.zero,
        atmosphere: { temperatureF: q.temp, stationPressureInHg: q.press, humidityPercent: q.rhum },
        windSpeedMph: q.wind, windFromRelativeDeg: q.windRel, lookAngleDeg: q.look, latitudeDeg: q.lat, azimuthDeg: q.az,
      }
      const s = solve(p, c.ranges)
      expect(s.points.length).toBe(c.points.length)
      if (c.sg != null) expect(s.stabilityFactor!).toBeCloseTo(c.sg, 6)
      c.points.forEach((ref: any, i: number) => {
        const pt = s.points[i]
        expect(Math.abs(pt.dropIn - ref.drop)).toBeLessThan(0.01)
        expect(Math.abs(pt.windageIn - ref.wind)).toBeLessThan(0.01)
        expect(Math.abs(pt.velocityFps - ref.v)).toBeLessThan(0.1)
        expect(Math.abs(pt.timeOfFlight - ref.tof)).toBeLessThan(1e-4)
      })
    })
  }
})
