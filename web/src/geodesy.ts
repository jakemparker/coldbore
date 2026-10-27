// Great-circle math on a spherical Earth, ported from Shared/Models/Geodesy.swift.
// At hunting distances (under a few miles) the error versus an ellipsoid is a
// few centimeters, far below GPS noise.

export interface GeoPoint { latitude: number; longitude: number }

export const EARTH_RADIUS_M = 6_371_008.8
export const METERS_PER_YARD = 0.9144

const rad = (d: number) => (d * Math.PI) / 180
const deg = (r: number) => (r * 180) / Math.PI
const norm = (d: number) => ((d % 360) + 360) % 360

/** The point `distanceM` meters from `start` along the true bearing `bearingDeg`. */
export function destination(start: GeoPoint, bearingDeg: number, distanceM: number): GeoPoint {
  const φ1 = rad(start.latitude), λ1 = rad(start.longitude), θ = rad(bearingDeg)
  const δ = distanceM / EARTH_RADIUS_M
  const φ2 = Math.asin(Math.sin(φ1) * Math.cos(δ) + Math.cos(φ1) * Math.sin(δ) * Math.cos(θ))
  const λ2 = λ1 + Math.atan2(Math.sin(θ) * Math.sin(δ) * Math.cos(φ1), Math.cos(δ) - Math.sin(φ1) * Math.sin(φ2))
  // Swift's truncatingRemainder keeps the sign like JS %, so the +540 shift matches.
  const lon = ((deg(λ2) + 540) % 360) - 180
  return { latitude: deg(φ2), longitude: lon }
}

/** Distance in meters between two points (haversine). */
export function distance(a: GeoPoint, b: GeoPoint): number {
  const φ1 = rad(a.latitude), φ2 = rad(b.latitude)
  const Δφ = φ2 - φ1, Δλ = rad(b.longitude - a.longitude)
  const h = Math.sin(Δφ / 2) ** 2 + Math.cos(φ1) * Math.cos(φ2) * Math.sin(Δλ / 2) ** 2
  return 2 * EARTH_RADIUS_M * Math.atan2(Math.sqrt(h), Math.sqrt(1 - h))
}

/** Initial true bearing in degrees (0–360) from `a` toward `b`. */
export function bearing(a: GeoPoint, b: GeoPoint): number {
  const φ1 = rad(a.latitude), φ2 = rad(b.latitude), Δλ = rad(b.longitude - a.longitude)
  const y = Math.sin(Δλ) * Math.cos(φ2)
  const x = Math.cos(φ1) * Math.sin(φ2) - Math.sin(φ1) * Math.cos(φ2) * Math.cos(Δλ)
  return norm(deg(Math.atan2(y, x)))
}

/** Ground distance for a shot: a rangefinder reads line of sight, and an
 *  uphill or downhill animal stands closer on the map than that. */
export const horizontalDistance = (lineOfSight: number, lookAngleDeg: number) => lineOfSight * Math.cos(rad(lookAngleDeg))

/** Radius (m) to search around a pin: GPS error combined with the sideways
 *  error a compass inaccuracy produces at that distance. Never below 5 m. */
export function searchRadius(distanceM: number, headingAccuracyDeg: number, gpsAccuracyM: number): number {
  const lateral = distanceM * Math.sin(rad(Math.min(Math.max(headingAccuracyDeg, 0), 45)))
  const gps = Math.max(gpsAccuracyM, 0)
  return Math.max(5, Math.hypot(lateral, gps))
}
