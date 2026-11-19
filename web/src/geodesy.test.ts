import { describe, expect, it } from 'vitest'
import { bearing, destination, distance, horizontalDistance, METERS_PER_YARD, searchRadius } from './geodesy'

// Mirrors BallisticsCalculatorTests/GeodesyTests.swift.
const start = { latitude: 33.75, longitude: -84.39 }

describe('geodesy', () => {
  it('moves only latitude due north', () => {
    const p = destination(start, 0, 1000)
    expect(Math.abs(p.longitude - start.longitude)).toBeLessThan(1e-9)
    // 1 km ≈ 0.008993° of latitude.
    expect(Math.abs(p.latitude - start.latitude - 0.008993)).toBeLessThan(0.00001)
  })

  it('round-trips distance and bearing', () => {
    for (const b of [0, 45, 90, 180, 271, 342]) {
      const d = 400 * METERS_PER_YARD
      const p = destination(start, b, d)
      expect(Math.abs(distance(start, p) - d)).toBeLessThan(0.01)
      const diff = Math.abs(((bearing(start, p) - b + 540) % 360) - 180)
      expect(diff).toBeLessThan(0.01)
    }
  })

  it('wraps across the date line', () => {
    expect(destination({ latitude: 0, longitude: 179.9999 }, 90, 1000).longitude).toBeLessThan(-179.99)
    expect(destination({ latitude: 0, longitude: -179.9999 }, 270, 1000).longitude).toBeGreaterThan(179.99)
  })

  it('puts an uphill shot closer on the map', () => {
    expect(Math.abs(horizontalDistance(400, 20) - 375.88)).toBeLessThan(0.01)
    expect(horizontalDistance(400, 0)).toBe(400)
  })

  it('grows the search radius with compass error', () => {
    const d = 400 * METERS_PER_YARD
    const tight = searchRadius(d, 2, 5)
    const loose = searchRadius(d, 10, 5)
    expect(tight).toBeLessThan(loose)
    expect(tight).toBeGreaterThanOrEqual(13) // √(12.8² + 5²)
    expect(tight).toBeLessThanOrEqual(14)
    expect(searchRadius(10, 0, 0)).toBe(5)
    expect(searchRadius(d, 90, 0)).toBeCloseTo(d * Math.sin(Math.PI / 4), 6) // clamped to 45°
  })
})
