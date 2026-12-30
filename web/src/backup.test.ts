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
}

describe('backup', () => {
  it('round-trips', () => {
    const back = parseBackup(JSON.stringify(makeBackup(sample)))
    expect(back).toEqual(sample)
  })

  it('imports backups made under the old app name', () => {
    const old = { ...makeBackup(sample), app: 'elite-ballistics' }
    expect(parseBackup(JSON.stringify(old))).toEqual(sample)
  })

  it('rejects files that are not backups', () => {
    expect(() => parseBackup('not json')).toThrow(/isn’t a ColdBore backup/)
    expect(() => parseBackup(JSON.stringify({ ...makeBackup(sample), app: 'other' }))).toThrow(/isn’t a ColdBore backup/)
    expect(() => parseBackup(JSON.stringify({ hello: 1 }))).toThrow(/isn’t a ColdBore backup/)
  })

  it('cleans bad values and dangling references', () => {
    const bad = makeBackup({ ...sample, profiles: [{ ...sample.profiles[0], rifleId: 'missing', zeroRangeYd: 0 }], settings: { ...sample.settings, maxRangeYd: 1 } })
    const d = parseBackup(JSON.stringify(bad))
    expect(d.profiles[0].rifleId).toBeNull()
    expect(d.profiles[0].zeroRangeYd).toBe(10)
    expect(d.settings.maxRangeYd).toBe(300)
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
