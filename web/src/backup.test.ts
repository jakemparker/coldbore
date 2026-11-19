import { describe, expect, it, vi } from 'vitest'

vi.stubGlobal('localStorage', { getItem: () => null, setItem: () => {}, clear: () => {} })
const { makeBackup, mergeData, parseBackup } = await import('./backup')

const sample = {
  rifles: [{ id: 'r1', name: 'Vanguard', manufacturer: 'Weatherby', model: 'Vanguard', caliber: '.308 Win', barrelLengthIn: 24, twistRateIn: 10, twistRightHand: true, notes: '' }],
  scopes: [{ id: 's1', name: 'Diamondback', manufacturer: 'Vortex', model: 'Diamondback BDC', magnification: '4-12x40', unit: 'MOA' as const, clickValue: 0.25, sightHeightIn: 1.5, maxElevation: 60, reticle: '', bdc: 'deadHoldBDC' as const, bdcCalibratedMagnification: 0, notes: '' }],
  cartridges: [{ id: 'c1', name: 'Fusion', manufacturer: 'Federal', caliber: '.308 Win', bulletName: 'Fusion SP', bulletWeightGr: 180, bulletDiameterIn: 0.308, bulletLengthIn: 1.21, bc: 0.503, dragModel: 'G1' as const, muzzleVelocityFps: 2600, mvReferenceTempF: 59, mvTempSensitivity: 0, notes: '' }],
  profiles: [{ id: 'p1', name: '.308 Vanguard', rifleId: 'r1', scopeId: 's1', cartridgeId: 'c1', zeroRangeYd: 100, zeroTempF: 59, zeroPressureInHg: 29.92, zeroHumidityPercent: 0, measuredMvFps: null, notes: '' }],
  activeProfileId: 'p1',
  settings: { rangeUnit: 'yards' as const, maxRangeYd: 1000, declinationDeg: 12, autoDeclination: true },
  hunts: [{ id: 'h1', name: 'Opening day', startedAt: '2026-11-07T11:30:00.000Z' }],
  shots: [{
    id: 'x1', huntId: 'h1', takenAt: '2026-11-07T11:42:00.000Z', shooterLatitude: 44.5, shooterLongitude: -110.2, gpsAccuracyM: 6,
    rangeYd: 320, lookAngleDeg: -8, bearingDeg: 342, bearingIsTrue: true, headingAccuracyDeg: null,
    targetLatitude: 44.5026, targetLongitude: -110.2012, searchRadiusM: 18, profileName: '.308 Vanguard', outcome: 'hit' as const, notes: 'Quartering away',
  }],
}

describe('backup', () => {
  it('round-trips', () => {
    const back = parseBackup(JSON.stringify(makeBackup(sample)))
    expect(back).toEqual(sample)
  })

  it('rejects files that are not backups', () => {
    expect(() => parseBackup('not json')).toThrow(/isn’t an Elite Ballistics backup/)
    expect(() => parseBackup(JSON.stringify({ hello: 1 }))).toThrow(/isn’t an Elite Ballistics backup/)
  })

  it('cleans bad values and dangling references', () => {
    const bad = makeBackup({ ...sample, profiles: [{ ...sample.profiles[0], rifleId: 'missing', zeroRangeYd: 0 }], settings: { ...sample.settings, maxRangeYd: 1 } })
    const d = parseBackup(JSON.stringify(bad))
    expect(d.profiles[0].rifleId).toBeNull()
    expect(d.profiles[0].zeroRangeYd).toBe(10)
    expect(d.settings.maxRangeYd).toBe(300)
  })

  it('reads backups made before the shot log', () => {
    const { hunts: _h, shots: _s, ...old } = sample
    const d = parseBackup(JSON.stringify(makeBackup(old as typeof sample)))
    expect(d.hunts).toEqual([])
    expect(d.shots).toEqual([])
  })

  it('drops shots with bad coordinates or no hunt', () => {
    const bad = makeBackup({ ...sample, shots: [
      { ...sample.shots[0], id: 'x2', targetLatitude: 95 },
      { ...sample.shots[0], id: 'x3', huntId: 'missing' },
      { ...sample.shots[0], id: 'x4', outcome: 'bogus' as 'hit' },
    ] })
    const d = parseBackup(JSON.stringify(bad))
    expect(d.shots.map((x) => x.id)).toEqual(['x4'])
    expect(d.shots[0].outcome).toBe('unsure')
  })

  it('does not duplicate shots when the same backup is added twice', () => {
    const merged = mergeData(sample, sample)
    expect(merged.shots).toHaveLength(1)
    expect(merged.hunts).toHaveLength(1)
    const more = mergeData({ ...sample, hunts: [], shots: [] }, sample)
    expect(more.shots).toEqual(sample.shots)
  })

  it('merges with fresh ids and intact links', () => {
    const merged = mergeData(sample, sample)
    expect(merged.profiles).toHaveLength(2)
    const added = merged.profiles[1]
    expect(added.id).not.toBe('p1')
    expect(merged.rifles.find((r) => r.id === added.rifleId)?.name).toBe('Vanguard')
    expect(merged.cartridges.find((c) => c.id === added.cartridgeId)?.bc).toBe(0.503)
    expect(merged.settings.declinationDeg).toBe(12)
  })
})
