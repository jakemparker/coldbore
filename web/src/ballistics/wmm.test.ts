import { describe, expect, it } from 'vitest'
import { declinationAt, magneticField } from './wmm'
import raw from './wmm-testvalues.txt?raw'

// NOAA's official WMM2025 test values (WMM2025_TestValues.txt, shipped with the coefficients).
const rows = raw.trim().split('\n').map((l) => l.trim().split(/\s+/).map(Number))

describe('WMM2025 matches NOAA test values', () => {
  it.each(rows.map((r) => [r[0], r[1], r[2], r[3], r]))('%s alt %skm lat %s lon %s', (_y, _a, _la, _lo, r) => {
    const [year, alt, lat, lon, D, I, H, X, Y, Z, F] = r as number[]
    const f = magneticField(lat, lon, alt, year)
    expect(Math.abs(f.declination - D)).toBeLessThan(0.01)
    expect(Math.abs(f.inclination - I)).toBeLessThan(0.01)
    expect(Math.abs(f.x - X)).toBeLessThan(0.1)
    expect(Math.abs(f.y - Y)).toBeLessThan(0.1)
    expect(Math.abs(f.z - Z)).toBeLessThan(0.1)
    expect(Math.abs(f.h - H)).toBeLessThan(0.1)
    expect(Math.abs(f.f - F)).toBeLessThan(0.1)
  })

  it('PDF table: 2025.0, 80N 0E → D 1.28°', () => {
    expect(magneticField(80, 0, 0, 2025.0).declination).toBeCloseTo(1.28, 2)
  })

  it('gives sensible US values', () => {
    const bozeman = declinationAt(45.68, -111.04, 1.5, new Date('2026-10-19'))!
    const harrisburg = declinationAt(40.27, -76.88, 0.1, new Date('2026-10-19'))!
    expect(bozeman).toBeGreaterThan(10); expect(bozeman).toBeLessThan(14)
    expect(harrisburg).toBeLessThan(-9); expect(harrisburg).toBeGreaterThan(-13)
  })

  it('returns null outside the valid period', () => {
    expect(declinationAt(45, -111, 0, new Date('2031-01-01'))).toBeNull()
  })
})
