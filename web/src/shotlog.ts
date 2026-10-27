// Shot log, ported from BallisticsCalculator/Models/ShotLog.swift and Shared/Models/ShotDraft.swift.
import { destination, horizontalDistance, METERS_PER_YARD, searchRadius, type GeoPoint } from './geodesy'

/** A group of recorded shots, usually one outing. */
export interface Hunt { id: string; name: string; startedAt: string }

export type ShotOutcome = 'unsure' | 'hit' | 'miss' | 'recovered'
export const OUTCOMES: { value: ShotOutcome; label: string }[] = [
  { value: 'unsure', label: 'Not sure' }, { value: 'hit', label: 'Hit' },
  { value: 'miss', label: 'Miss' }, { value: 'recovered', label: 'Recovered' },
]
export const outcomeLabel = (o: ShotOutcome) => OUTCOMES.find((x) => x.value === o)?.label ?? 'Not sure'

/** One shot. Coordinates are stored rather than recomputed so a later formula
 *  change never moves a pin someone is walking to. */
export interface RecordedShot {
  id: string; huntId: string; takenAt: string
  shooterLatitude: number; shooterLongitude: number
  /** GPS horizontal accuracy in meters at the moment of recording. */
  gpsAccuracyM: number
  rangeYd: number; lookAngleDeg: number; bearingDeg: number
  /** False when only a magnetic heading was available, so the pin may be off by the local declination. */
  bearingIsTrue: boolean
  /** Compass accuracy in degrees; null when the bearing was typed in. */
  headingAccuracyDeg: number | null
  targetLatitude: number; targetLongitude: number; searchRadiusM: number
  profileName: string; outcome: ShotOutcome; notes: string
}

/** Everything needed to place a pin, captured at the moment the shooter taps Record. */
export interface ShotDraft {
  shooter: GeoPoint; gpsAccuracyM: number
  rangeYd: number; lookAngleDeg: number; bearingDeg: number
  bearingIsTrue: boolean; headingAccuracyDeg: number | null
  profileName: string
}

/** Typed-in bearings are assumed good to about 3°. */
export const MANUAL_BEARING_ACCURACY_DEG = 3
/** A gap longer than this starts a new hunt. */
export const HUNT_CONTINUATION_MS = 12 * 60 * 60 * 1000

export const groundDistanceM = (d: Pick<ShotDraft, 'rangeYd' | 'lookAngleDeg'>) =>
  horizontalDistance(d.rangeYd, d.lookAngleDeg) * METERS_PER_YARD
export const draftTarget = (d: ShotDraft) => destination(d.shooter, d.bearingDeg, groundDistanceM(d))
export const draftSearchRadiusM = (d: ShotDraft) =>
  searchRadius(groundDistanceM(d), d.headingAccuracyDeg ?? MANUAL_BEARING_ACCURACY_DEG, d.gpsAccuracyM)

export const shooterOf = (s: RecordedShot): GeoPoint => ({ latitude: s.shooterLatitude, longitude: s.shooterLongitude })
export const targetOf = (s: RecordedShot): GeoPoint => ({ latitude: s.targetLatitude, longitude: s.targetLongitude })

export interface ShotLogData { hunts: Hunt[]; shots: RecordedShot[] }

export const huntShots = (log: ShotLogData, huntId: string) =>
  log.shots.filter((s) => s.huntId === huntId).sort((a, b) => a.takenAt.localeCompare(b.takenAt))

export function lastShotAt(log: ShotLogData, hunt: Hunt) {
  const shots = huntShots(log, hunt.id)
  return new Date(shots.length ? shots[shots.length - 1].takenAt : hunt.startedAt)
}

/** The latest hunt if its last shot was within 12 hours of `now`, else null. */
export function currentHunt(log: ShotLogData, now = new Date()): Hunt | null {
  const latest = [...log.hunts].sort((a, b) => b.startedAt.localeCompare(a.startedAt))[0]
  return latest && now.getTime() - lastShotAt(log, latest).getTime() < HUNT_CONTINUATION_MS ? latest : null
}

/** Adds a shot to the current hunt, or to a new one if the last shot was over 12 hours ago. */
export function recordShot<T extends ShotLogData>(log: T, draft: ShotDraft, outcome: ShotOutcome, notes: string,
  id: () => string, now = new Date()): { log: T; shot: RecordedShot } {
  const existing = currentHunt(log, now)
  const hunt = existing ?? { id: id(), name: '', startedAt: now.toISOString() }
  const target = draftTarget(draft)
  const shot: RecordedShot = {
    id: id(), huntId: hunt.id, takenAt: now.toISOString(),
    shooterLatitude: draft.shooter.latitude, shooterLongitude: draft.shooter.longitude, gpsAccuracyM: draft.gpsAccuracyM,
    rangeYd: draft.rangeYd, lookAngleDeg: draft.lookAngleDeg, bearingDeg: ((draft.bearingDeg % 360) + 360) % 360,
    bearingIsTrue: draft.bearingIsTrue, headingAccuracyDeg: draft.headingAccuracyDeg,
    targetLatitude: target.latitude, targetLongitude: target.longitude, searchRadiusM: draftSearchRadiusM(draft),
    profileName: draft.profileName, outcome, notes,
  }
  return { log: { ...log, hunts: existing ? log.hunts : [...log.hunts, hunt], shots: [...log.shots, shot] }, shot }
}

export const huntDisplayName = (h: Hunt) =>
  h.name || new Date(h.startedAt).toLocaleDateString([], { weekday: 'long', month: 'short', day: 'numeric' })
