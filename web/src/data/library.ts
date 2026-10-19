import type { AngularUnit, DragModel } from '../ballistics/solver'
import type { BDCReticle } from '../ballistics/bdc'
import raw from './library.json'

// Exported from the iOS EquipmentLibrary so both apps share one catalog.
export interface RiflePreset { manufacturer: string; model: string; caliber: string; barrelLengthIn: number; twistRateIn: number }
export interface ScopePreset {
  manufacturer: string; model: string; magnification: string; unit: AngularUnit
  clickValue: number; elevationTravel: number; sightHeightIn: number; bdc: BDCReticle
}
export interface CartridgePreset {
  manufacturer: string; line: string; caliber: string; bullet: string; weightGr: number
  diameterIn: number; lengthIn: number; bc: number; dragModel: DragModel; velocityFps: number
}

export const rifles = raw.rifles as RiflePreset[]
export const scopes = raw.scopes as ScopePreset[]
export const cartridges = raw.cartridges as CartridgePreset[]

/** Calibers a chamber can safely fire, so the ammo list isn't needlessly narrow. */
export function compatibleCalibers(caliber: string): string[] {
  if (caliber === '5.56 NATO') return ['5.56 NATO', '.223 Rem']
  if (caliber === '.223 Wylde') return ['.223 Wylde', '5.56 NATO', '.223 Rem']
  return [caliber]
}
