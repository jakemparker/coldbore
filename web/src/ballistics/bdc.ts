// Port of BDCReticle.swift — Vortex Dead-Hold BDC (MOA), second focal plane.

export type BDCReticle = '' | 'deadHoldBDC'
export interface Mark { name: string; moa: number }

export const BDC_NAMES: Record<BDCReticle, string> = {
  '': 'None (dial only)',
  deadHoldBDC: 'Vortex Dead-Hold BDC (MOA)',
}

export function elevationMarks(r: BDCReticle): Mark[] {
  return r === 'deadHoldBDC'
    ? [
        { name: 'Crosshair', moa: 0 },
        { name: '1st hashmark', moa: 1.5 },
        { name: '2nd hashmark', moa: 4.5 },
        { name: '3rd hashmark', moa: 7.5 },
        { name: 'Top of bottom post', moa: 11 },
      ]
    : []
}

export function windageMarks(r: BDCReticle): Mark[] {
  return r === 'deadHoldBDC'
    ? [
        { name: 'Crosshair', moa: 0 },
        { name: '1st hash', moa: 2 },
        { name: '2nd hash', moa: 4 },
        { name: '3rd hash', moa: 6 },
        { name: 'Heavy bar edge', moa: 8 },
      ]
    : []
}

export interface BDCHold {
  markName: string
  reticlePosition: number
  missInches: number
  beyondReticle: boolean
}

/** scale = calibrated power ÷ current power. */
export function computeHold(correctionMOA: number, marks: Mark[], scale: number, rangeYd: number): BDCHold | null {
  const last = marks[marks.length - 1]
  if (!last) return null
  const inchesPerMOA = (1.047 * rangeYd) / 100
  const needed = Math.max(correctionMOA, 0)
  const position = needed / scale
  if (position > last.moa + 1.5) {
    return { markName: last.name, reticlePosition: position, missInches: (last.moa * scale - needed) * inchesPerMOA, beyondReticle: true }
  }
  const nearest = Math.abs(correctionMOA) * inchesPerMOA <= 1.5
    ? marks[0]
    : marks.reduce((a, b) => (Math.abs(b.moa - position) < Math.abs(a.moa - position) ? b : a))
  return { markName: nearest.name, reticlePosition: position, missInches: (nearest.moa * scale - correctionMOA) * inchesPerMOA, beyondReticle: false }
}

export function parseMagnification(text: string): { min: number; max: number } | null {
  const power = text.toLowerCase().split('x')[0] ?? ''
  const parts = power.split('-').map((s) => parseFloat(s.trim())).filter((n) => !Number.isNaN(n))
  if (!parts.length) return null
  return { min: parts[0], max: parts[parts.length - 1] }
}
