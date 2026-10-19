// Holdover reticles. The catalog (data/reticles.json) is exported from the
// iOS BDCReticle definitions so all three apps share one set of subtensions.
import type { AngularUnit } from './solver'
import raw from '../data/reticles.json'

export type BDCReticle = string
export interface Mark { name: string; value: number; style: 'hash' | 'dot' | 'circle'; size: number }
export interface ReticleSpec {
  id: BDCReticle
  name: string
  unit: AngularUnit
  ffp: boolean
  elevationMarks: Mark[]
  windageMarks: Mark[]
  bottomPost?: number
  sidePost?: number
  topPost?: number
  /** SFP power the marks are true at when it isn't the scope's max (e.g. 9x). */
  calibratedPower?: number
  source: string
}

export const RETICLES = raw as ReticleSpec[]
const NONE = RETICLES.find((r) => r.id === '')!
export const reticle = (id: BDCReticle | undefined): ReticleSpec => RETICLES.find((r) => r.id === id) ?? NONE
export const isKnownReticle = (id: unknown): id is BDCReticle => typeof id === 'string' && RETICLES.some((r) => r.id === id)

export function drawingExtent(r: ReticleSpec) {
  const vals = [r.bottomPost, r.sidePost, r.topPost, ...r.elevationMarks.map((m) => m.value), ...r.windageMarks.map((m) => m.value)]
    .filter((v): v is number => typeof v === 'number')
  return vals.length ? Math.max(...vals) + 2 : 10
}

export interface BDCHold { markName: string; reticlePosition: number; missInches: number; beyondReticle: boolean }

/** correction in `unit`; scale = calibrated power ÷ current power (1 for FFP). */
export function computeHold(correction: number, unit: AngularUnit, marks: Mark[], scale: number, rangeYd: number): BDCHold | null {
  const last = marks[marks.length - 1]
  if (!last) return null
  const inchesPerUnit = ((unit === 'MOA' ? 1.047 : 3.6) * rangeYd) / 100
  const slack = unit === 'MOA' ? 1.5 : 0.45
  const needed = Math.max(correction, 0)
  const position = needed / scale
  if (position > last.value + slack) {
    return { markName: last.name, reticlePosition: position, missInches: (last.value * scale - needed) * inchesPerUnit, beyondReticle: true }
  }
  const nearest = Math.abs(correction) * inchesPerUnit <= 1.5
    ? marks[0]
    : marks.reduce((a, b) => (Math.abs(b.value - position) < Math.abs(a.value - position) ? b : a))
  return { markName: nearest.name, reticlePosition: position, missInches: (nearest.value * scale - correction) * inchesPerUnit, beyondReticle: false }
}

export function parseMagnification(text: string): { min: number; max: number } | null {
  const power = text.toLowerCase().split('x')[0] ?? ''
  const parts = power.split('-').map((s) => parseFloat(s.trim())).filter((n) => !Number.isNaN(n))
  if (!parts.length) return null
  return { min: parts[0], max: parts[parts.length - 1] }
}
