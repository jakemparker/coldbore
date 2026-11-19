import { createContext, useContext, useEffect, useState, type ReactNode } from 'react'
import type { AngularUnit, DragModel } from './ballistics/solver'
import type { BDCReticle } from './ballistics/bdc'
import { cartridges, rifles, scopes, type CartridgePreset, type RiflePreset, type ScopePreset } from './data/library'
import { parseMagnification, reticle } from './ballistics/bdc'
import type { Hunt, RecordedShot } from './shotlog'

export interface Rifle {
  id: string; name: string; manufacturer: string; model: string; caliber: string
  barrelLengthIn: number; twistRateIn: number; twistRightHand: boolean; notes: string
}
export interface Scope {
  id: string; name: string; manufacturer: string; model: string; magnification: string
  unit: AngularUnit; clickValue: number; sightHeightIn: number; maxElevation: number
  reticle: string; bdc: BDCReticle; bdcCalibratedMagnification: number; notes: string
}
export interface Cartridge {
  id: string; name: string; manufacturer: string; caliber: string; bulletName: string
  bulletWeightGr: number; bulletDiameterIn: number; bulletLengthIn: number
  bc: number; dragModel: DragModel; muzzleVelocityFps: number
  mvReferenceTempF: number; mvTempSensitivity: number; notes: string
}
export interface Profile {
  id: string; name: string; rifleId: string | null; scopeId: string | null; cartridgeId: string | null
  zeroRangeYd: number; zeroTempF: number; zeroPressureInHg: number; zeroHumidityPercent: number
  measuredMvFps: number | null; notes: string
}
export interface Settings {
  rangeUnit: 'yards' | 'meters'; maxRangeYd: number
  /** Manual declination (°E), used when auto is off or location is unavailable. */
  declinationDeg: number
  /** Compute declination from GPS with the World Magnetic Model. */
  autoDeclination: boolean
}

export interface Data {
  rifles: Rifle[]; scopes: Scope[]; cartridges: Cartridge[]; profiles: Profile[]
  activeProfileId: string | null; settings: Settings
  /** Shot log, newest last. Missing in data saved before 1.9. */
  hunts: Hunt[]; shots: RecordedShot[]
}

export const uid = () => (crypto.randomUUID ? crypto.randomUUID() : Math.random().toString(36).slice(2))

export const newRifle = (p?: RiflePreset): Rifle => ({
  id: uid(), name: p ? `${p.manufacturer} ${p.model}` : '', manufacturer: p?.manufacturer ?? '', model: p?.model ?? '',
  caliber: p?.caliber ?? '', barrelLengthIn: p?.barrelLengthIn ?? 24, twistRateIn: p?.twistRateIn ?? 10, twistRightHand: true, notes: '',
})
export const newScope = (p?: ScopePreset): Scope => ({
  id: uid(), name: p ? `${p.manufacturer} ${p.model} ${p.magnification}` : '', manufacturer: p?.manufacturer ?? '',
  model: p?.model ?? '', magnification: p?.magnification ?? '', unit: p?.unit ?? 'MOA', clickValue: p?.clickValue ?? 0.25,
  sightHeightIn: p?.sightHeightIn ?? 1.5, maxElevation: p?.elevationTravel ?? 0,
  reticle: p?.bdc ? reticle(p.bdc).name : '', bdc: p?.bdc ?? '', bdcCalibratedMagnification: 0, notes: '',
})
export const newCartridge = (p?: CartridgePreset): Cartridge => ({
  id: uid(), name: p ? `${p.manufacturer} ${p.weightGr} gr ${p.bullet}` : '', manufacturer: p?.manufacturer ?? '',
  caliber: p?.caliber ?? '', bulletName: p?.bullet ?? '', bulletWeightGr: p?.weightGr ?? 150, bulletDiameterIn: p?.diameterIn ?? 0.308,
  bulletLengthIn: p?.lengthIn ?? 0, bc: p?.bc ?? 0.4, dragModel: p?.dragModel ?? 'G1', muzzleVelocityFps: p?.velocityFps ?? 2700,
  mvReferenceTempF: 59, mvTempSensitivity: 0, notes: '',
})
export const newProfile = (): Profile => ({
  id: uid(), name: '', rifleId: null, scopeId: null, cartridgeId: null, zeroRangeYd: 100,
  zeroTempF: 59, zeroPressureInHg: 29.92, zeroHumidityPercent: 0, measuredMvFps: null, notes: '',
})

export const MAX_RANGE_PRESETS = [300, 500, 600, 800, 1000, 1200, 1500, 2000, 2500]
export const clampMaxRange = (y: number) => (Number.isFinite(y) ? Math.min(Math.max(y, 300), 2500) : 1500)

function seed(): Data {
  const r = newRifle(rifles.find((x) => x.model === 'T3x Hunter' && x.caliber === '6.5 Creedmoor'))
  const s = newScope(scopes.find((x) => x.model === 'Diamondback BDC' && x.magnification === '4-12x40'))
  const c = newCartridge(cartridges.find((x) => x.caliber === '6.5 Creedmoor' && x.bullet === 'ELD-X'))
  const p = { ...newProfile(), name: 'Example: 6.5 Creedmoor', rifleId: r.id, scopeId: s.id, cartridgeId: c.id }
  return {
    rifles: [r], scopes: [s], cartridges: [c], profiles: [p], activeProfileId: p.id,
    settings: { rangeUnit: 'yards', maxRangeYd: 1000, declinationDeg: 0, autoDeclination: true },
    hunts: [], shots: [],
  }
}

const KEY = 'elite-ballistics-v1'

function load(): Data {
  try {
    const raw = localStorage.getItem(KEY)
    if (raw) {
      const d = JSON.parse(raw) as Data
      d.settings = { ...seed().settings, ...d.settings, maxRangeYd: clampMaxRange(d.settings?.maxRangeYd) }
      d.hunts ??= []
      d.shots ??= []
      return d
    }
  } catch { /* storage unavailable or corrupt — start fresh */ }
  return seed()
}

type Ctx = { data: Data; update: (fn: (d: Data) => Data) => void }
const StoreContext = createContext<Ctx | null>(null)

export function StoreProvider({ children }: { children: ReactNode }) {
  const [data, setData] = useState<Data>(load)
  useEffect(() => {
    try { localStorage.setItem(KEY, JSON.stringify(data)) } catch { /* private mode etc. */ }
  }, [data])
  return <StoreContext.Provider value={{ data, update: setData }}>{children}</StoreContext.Provider>
}

export function useStore() {
  const ctx = useContext(StoreContext)
  if (!ctx) throw new Error('StoreProvider missing')
  return ctx
}

// ---------- Derived helpers ----------
export const displayRifle = (r: Rifle) => r.name || [r.manufacturer, r.model].filter(Boolean).join(' ') || 'Untitled rifle'
export const displayScope = (s: Scope) => s.name || [s.manufacturer, s.model].filter(Boolean).join(' ') || 'Untitled scope'
export const displayCartridge = (c: Cartridge) => c.name || [c.manufacturer, c.caliber, c.bulletName].filter(Boolean).join(' ') || 'Untitled load'
export const rifleSummary = (r: Rifle) => `${r.caliber ? r.caliber + ' · ' : ''}${r.barrelLengthIn}" · 1:${r.twistRateIn} ${r.twistRightHand ? 'RH' : 'LH'}`
export const scopeSummary = (s: Scope) => `${s.magnification ? s.magnification + ' · ' : ''}${s.clickValue} ${s.unit === 'MOA' ? 'MOA' : 'mil'}/click · ${s.sightHeightIn}" height`
export const cartridgeSummary = (c: Cartridge) => `${c.bulletWeightGr} gr · ${c.dragModel} ${c.bc} · ${c.muzzleVelocityFps.toLocaleString()} fps`

export const clickStep = (s: Scope) => (s.clickValue > 0 ? s.clickValue : s.unit === 'MRAD' ? 0.1 : 0.25)
export const bdcCalibratedPower = (s: Scope) =>
  s.bdcCalibratedMagnification > 0 ? s.bdcCalibratedMagnification
    : (reticle(s.bdc).calibratedPower ?? parseMagnification(s.magnification)?.max ?? 1)

export function profileParts(d: Data, p: Profile | undefined) {
  return {
    rifle: d.rifles.find((x) => x.id === p?.rifleId),
    scope: d.scopes.find((x) => x.id === p?.scopeId),
    cartridge: d.cartridges.find((x) => x.id === p?.cartridgeId),
  }
}

export function profileName(d: Data, p: Profile) {
  if (p.name) return p.name
  const { rifle, cartridge } = profileParts(d, p)
  return [rifle && displayRifle(rifle), cartridge?.caliber].filter(Boolean).join(' · ') || 'Untitled profile'
}

export const rangeUnitAbbr = (s: Settings) => (s.rangeUnit === 'yards' ? 'yd' : 'm')
export const toDisplay = (s: Settings, yd: number) => (s.rangeUnit === 'yards' ? yd : yd * 0.9144)
export const toYards = (s: Settings, v: number) => (s.rangeUnit === 'yards' ? v : v / 0.9144)
