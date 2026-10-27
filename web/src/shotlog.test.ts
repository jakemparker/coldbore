import { describe, expect, it } from 'vitest'
import { bearing, distance, METERS_PER_YARD } from './geodesy'
import { currentHunt, draftSearchRadiusM, draftTarget, huntShots, recordShot, type ShotDraft, type ShotLogData } from './shotlog'

// Mirrors BallisticsCalculatorTests/ShotLogTests.swift.
const draft = (over: Partial<ShotDraft> = {}): ShotDraft => ({
  shooter: { latitude: 33.75, longitude: -84.39 }, gpsAccuracyM: 5, rangeYd: 400, lookAngleDeg: 0, bearingDeg: 342,
  bearingIsTrue: true, headingAccuracyDeg: 3, profileName: '6.5 CM Vanguard', ...over,
})
let n = 0
const id = () => `id${++n}`
const empty: ShotLogData = { hunts: [], shots: [] }

describe('shot log', () => {
  it('lands the pin at range and bearing', () => {
    const d = draft()
    expect(Math.abs(distance(d.shooter, draftTarget(d)) - 400 * METERS_PER_YARD)).toBeLessThan(0.01)
    expect(Math.abs(bearing(d.shooter, draftTarget(d)) - 342)).toBeLessThan(0.01)
  })

  it('uses ground distance for steep shots', () => {
    const d = draft({ lookAngleDeg: -25 })
    expect(Math.abs(distance(d.shooter, draftTarget(d)) - 400 * Math.cos((25 * Math.PI) / 180) * METERS_PER_YARD)).toBeLessThan(0.01)
  })

  it('assumes 3° for typed bearings', () => {
    expect(draftSearchRadiusM(draft({ headingAccuracyDeg: null }))).toBe(draftSearchRadiusM(draft({ headingAccuracyDeg: 3 })))
    expect(draftSearchRadiusM(draft({ headingAccuracyDeg: 15 }))).toBeGreaterThan(draftSearchRadiusM(draft({ headingAccuracyDeg: null })))
  })

  it('groups shots within 12 hours into one hunt', () => {
    const t0 = new Date(1_800_000_000_000)
    const a = recordShot(empty, draft(), 'unsure', '', id, t0)
    const b = recordShot(a.log, draft(), 'hit', '', id, new Date(t0.getTime() + 11 * 3600_000))
    expect(b.shot.huntId).toBe(a.shot.huntId)
    expect(huntShots(b.log, a.shot.huntId)).toHaveLength(2)
    // 12 hours after the *last* shot, not the first.
    const c = recordShot(b.log, draft(), 'miss', '', id, new Date(t0.getTime() + 22 * 3600_000))
    expect(c.shot.huntId).toBe(a.shot.huntId)
    const d = recordShot(c.log, draft(), 'miss', '', id, new Date(t0.getTime() + 35 * 3600_000))
    expect(d.shot.huntId).not.toBe(a.shot.huntId)
    expect(d.log.hunts).toHaveLength(2)
    expect(currentHunt(d.log, new Date(t0.getTime() + 36 * 3600_000))?.id).toBe(d.shot.huntId)
    expect(currentHunt(d.log, new Date(t0.getTime() + 48 * 3600_000))).toBeNull()
  })

  it('stores the computed pin and normalized bearing', () => {
    const { shot } = recordShot(empty, draft({ bearingDeg: -18 }), 'unsure', 'buck', id)
    const t = draftTarget(draft({ bearingDeg: 342 }))
    expect(shot.bearingDeg).toBeCloseTo(342, 9)
    expect(shot.targetLatitude).toBeCloseTo(t.latitude, 9)
    expect(shot.targetLongitude).toBeCloseTo(t.longitude, 9)
    expect(shot.searchRadiusM).toBeGreaterThanOrEqual(5)
    expect(shot.notes).toBe('buck')
  })
})
