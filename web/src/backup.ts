import { isKnownReticle } from './ballistics/bdc'
import { clampMaxRange, uid, type Cartridge, type Data, type Profile, type Rifle, type Scope } from './store'

export interface BackupFile {
  app: 'coldbore'
  version: 1
  exportedAt: string
  data: Data
}

export function makeBackup(data: Data, now = new Date()): BackupFile {
  return { app: 'coldbore', version: 1, exportedAt: now.toISOString(), data }
}

export function backupFileName(now = new Date()) {
  return `ColdBore backup ${now.toISOString().slice(0, 10)}.json`
}

const isObj = (v: unknown): v is Record<string, unknown> => typeof v === 'object' && v !== null && !Array.isArray(v)
const str = (v: unknown, d = '') => (typeof v === 'string' ? v : d)
const num = (v: unknown, d: number) => (typeof v === 'number' && Number.isFinite(v) ? v : d)
const arr = (v: unknown) => (Array.isArray(v) ? v.filter(isObj) : [])

// Backups made before the app was renamed carry the old name; they must keep importing.
const APP_IDS: unknown[] = ['coldbore', 'elite-ballistics']

/** Validates and normalizes an imported file; throws a readable error if it isn't a backup. */
export function parseBackup(text: string): Data {
  let raw: unknown
  try { raw = JSON.parse(text) } catch { throw new Error('That file isn’t a ColdBore backup.') }
  if (!isObj(raw) || !APP_IDS.includes(raw.app) || !isObj(raw.data)) throw new Error('That file isn’t a ColdBore backup.')
  if (num(raw.version, 0) > 1) throw new Error('This backup is from a newer version of the app. Reload the page and try again.')
  const d = raw.data

  const rifles: Rifle[] = arr(d.rifles).map((r) => ({
    id: str(r.id, uid()), name: str(r.name), manufacturer: str(r.manufacturer), model: str(r.model), caliber: str(r.caliber),
    barrelLengthIn: num(r.barrelLengthIn, 24), twistRateIn: Math.max(num(r.twistRateIn, 10), 1),
    twistRightHand: r.twistRightHand !== false, notes: str(r.notes),
  }))
  const scopes: Scope[] = arr(d.scopes).map((s) => ({
    id: str(s.id, uid()), name: str(s.name), manufacturer: str(s.manufacturer), model: str(s.model), magnification: str(s.magnification),
    unit: s.unit === 'MRAD' ? 'MRAD' : 'MOA', clickValue: num(s.clickValue, s.unit === 'MRAD' ? 0.1 : 0.25),
    sightHeightIn: num(s.sightHeightIn, 1.5), maxElevation: num(s.maxElevation, 0), reticle: str(s.reticle),
    bdc: isKnownReticle(s.bdc) ? s.bdc : '', bdcCalibratedMagnification: num(s.bdcCalibratedMagnification, 0), notes: str(s.notes),
  }))
  const cartridges: Cartridge[] = arr(d.cartridges).map((c) => ({
    id: str(c.id, uid()), name: str(c.name), manufacturer: str(c.manufacturer), caliber: str(c.caliber), bulletName: str(c.bulletName),
    bulletWeightGr: num(c.bulletWeightGr, 150), bulletDiameterIn: num(c.bulletDiameterIn, 0.308), bulletLengthIn: num(c.bulletLengthIn, 0),
    bc: num(c.bc, 0.4) > 0 ? num(c.bc, 0.4) : 0.4, dragModel: c.dragModel === 'G7' ? 'G7' : 'G1',
    muzzleVelocityFps: num(c.muzzleVelocityFps, 2700), mvReferenceTempF: num(c.mvReferenceTempF, 59),
    mvTempSensitivity: num(c.mvTempSensitivity, 0), notes: str(c.notes),
  }))
  const ids = (list: { id: string }[]) => new Set(list.map((x) => x.id))
  const [ri, si, ci] = [ids(rifles), ids(scopes), ids(cartridges)]
  const ref = (v: unknown, set: Set<string>) => (typeof v === 'string' && set.has(v) ? v : null)
  const profiles: Profile[] = arr(d.profiles).map((p) => ({
    id: str(p.id, uid()), name: str(p.name), rifleId: ref(p.rifleId, ri), scopeId: ref(p.scopeId, si), cartridgeId: ref(p.cartridgeId, ci),
    zeroRangeYd: Math.max(num(p.zeroRangeYd, 100), 10), zeroTempF: num(p.zeroTempF, 59), zeroPressureInHg: num(p.zeroPressureInHg, 29.92),
    zeroHumidityPercent: num(p.zeroHumidityPercent, 0),
    measuredMvFps: typeof p.measuredMvFps === 'number' && p.measuredMvFps > 0 ? p.measuredMvFps : null, notes: str(p.notes),
  }))
  if (!profiles.length && !rifles.length && !scopes.length && !cartridges.length) throw new Error('This backup is empty.')

  const s = isObj(d.settings) ? d.settings : {}
  return {
    rifles, scopes, cartridges, profiles,
    activeProfileId: ref(d.activeProfileId, ids(profiles)) ?? profiles[0]?.id ?? null,
    settings: {
      rangeUnit: s.rangeUnit === 'meters' ? 'meters' : 'yards',
      maxRangeYd: clampMaxRange(num(s.maxRangeYd, 1000)),
      declinationDeg: Math.min(Math.max(num(s.declinationDeg, 0), -30), 30),
      autoDeclination: s.autoDeclination !== false,
    },
  }
}

/** Adds imported items alongside existing ones. New IDs avoid collisions; your settings are kept. */
export function mergeData(current: Data, incoming: Data): Data {
  const remap = new Map<string, string>()
  const fresh = <T extends { id: string }>(list: T[]) => list.map((x) => { const id = uid(); remap.set(x.id, id); return { ...x, id } })
  const rifles = fresh(incoming.rifles), scopes = fresh(incoming.scopes), cartridges = fresh(incoming.cartridges)
  const map = (id: string | null) => (id ? remap.get(id) ?? null : null)
  const profiles = incoming.profiles.map((p) => ({
    ...p, id: uid(), rifleId: map(p.rifleId), scopeId: map(p.scopeId), cartridgeId: map(p.cartridgeId),
  }))
  return {
    ...current,
    rifles: [...current.rifles, ...rifles],
    scopes: [...current.scopes, ...scopes],
    cartridges: [...current.cartridges, ...cartridges],
    profiles: [...current.profiles, ...profiles],
    activeProfileId: current.activeProfileId ?? profiles[0]?.id ?? null,
  }
}

export const summarize = (d: Data) =>
  `${d.profiles.length} profile${d.profiles.length === 1 ? '' : 's'}, ${d.rifles.length} rifle${d.rifles.length === 1 ? '' : 's'}, `
  + `${d.scopes.length} scope${d.scopes.length === 1 ? '' : 's'}, ${d.cartridges.length} load${d.cartridges.length === 1 ? '' : 's'}`
