// Port of the iOS BallisticSolver (point-mass 3-DOF, RK4). Keep in sync with
// BallisticsCalculator/Ballistics/*.swift — reference.json pins the numbers.

export type DragModel = 'G1' | 'G7'
export type AngularUnit = 'MOA' | 'MRAD'

export const unitLabel = (u: AngularUnit) => (u === 'MOA' ? 'MOA' : 'mil')
export const fromRadians = (u: AngularUnit, rad: number) => (u === 'MOA' ? (rad * 10800) / Math.PI : rad * 1000)

// ---------- Drag tables ----------
type Pt = [number, number]
const G1: Pt[] = [
  [0, 0.2629], [0.05, 0.2558], [0.1, 0.2487], [0.15, 0.2413], [0.2, 0.2344], [0.25, 0.2278], [0.3, 0.2214], [0.35, 0.2155],
  [0.4, 0.2104], [0.45, 0.2061], [0.5, 0.2032], [0.55, 0.202], [0.6, 0.2034], [0.7, 0.2165], [0.725, 0.223], [0.75, 0.2313],
  [0.775, 0.2417], [0.8, 0.2546], [0.825, 0.2706], [0.85, 0.2901], [0.875, 0.3136], [0.9, 0.3415], [0.925, 0.3734], [0.95, 0.4084],
  [0.975, 0.4448], [1, 0.4805], [1.025, 0.5136], [1.05, 0.5427], [1.075, 0.5677], [1.1, 0.5883], [1.125, 0.6053], [1.15, 0.6191],
  [1.2, 0.6393], [1.25, 0.6518], [1.3, 0.6589], [1.35, 0.6621], [1.4, 0.6625], [1.45, 0.6607], [1.5, 0.6573], [1.55, 0.6528],
  [1.6, 0.6474], [1.65, 0.6413], [1.7, 0.6347], [1.75, 0.628], [1.8, 0.621], [1.85, 0.6141], [1.9, 0.6072], [1.95, 0.6003],
  [2, 0.5934], [2.05, 0.5867], [2.1, 0.5804], [2.15, 0.5743], [2.2, 0.5685], [2.25, 0.563], [2.3, 0.5577], [2.35, 0.5527],
  [2.4, 0.5481], [2.45, 0.5438], [2.5, 0.5397], [2.6, 0.5325], [2.7, 0.5264], [2.8, 0.5211], [2.9, 0.5168], [3, 0.5133],
  [3.1, 0.5105], [3.2, 0.5084], [3.3, 0.5067], [3.4, 0.5054], [3.5, 0.504], [3.6, 0.503], [3.7, 0.5022], [3.8, 0.5016],
  [3.9, 0.501], [4, 0.5006], [4.2, 0.4998], [4.4, 0.4995], [4.6, 0.4992], [4.8, 0.499], [5, 0.4988],
]
const G7: Pt[] = [
  [0, 0.1198], [0.05, 0.1197], [0.1, 0.1196], [0.15, 0.1194], [0.2, 0.1193], [0.25, 0.1194], [0.3, 0.1194], [0.35, 0.1194],
  [0.4, 0.1193], [0.45, 0.1193], [0.5, 0.1194], [0.55, 0.1193], [0.6, 0.1194], [0.65, 0.1197], [0.7, 0.1202], [0.725, 0.1207],
  [0.75, 0.1215], [0.775, 0.1226], [0.8, 0.1242], [0.825, 0.1266], [0.85, 0.1306], [0.875, 0.1368], [0.9, 0.1464], [0.925, 0.166],
  [0.95, 0.2054], [0.975, 0.2993], [1, 0.3803], [1.025, 0.4015], [1.05, 0.4043], [1.075, 0.4034], [1.1, 0.4014], [1.125, 0.3987],
  [1.15, 0.3955], [1.2, 0.3884], [1.25, 0.381], [1.3, 0.3732], [1.35, 0.3657], [1.4, 0.358], [1.5, 0.344], [1.55, 0.3376],
  [1.6, 0.3315], [1.65, 0.326], [1.7, 0.3209], [1.75, 0.316], [1.8, 0.3117], [1.85, 0.3078], [1.9, 0.3042], [1.95, 0.301],
  [2, 0.298], [2.05, 0.2951], [2.1, 0.2922], [2.15, 0.2892], [2.2, 0.2864], [2.25, 0.2835], [2.3, 0.2807], [2.35, 0.2779],
  [2.4, 0.2752], [2.45, 0.2725], [2.5, 0.2697], [2.55, 0.267], [2.6, 0.2643], [2.65, 0.2615], [2.7, 0.2588], [2.75, 0.2561],
  [2.8, 0.2533], [2.85, 0.2506], [2.9, 0.2479], [2.95, 0.2451], [3, 0.2424], [3.1, 0.2368], [3.2, 0.2313], [3.3, 0.2258],
  [3.4, 0.2205], [3.5, 0.2154], [3.6, 0.2106], [3.7, 0.206], [3.8, 0.2017], [3.9, 0.1975], [4, 0.1935], [4.2, 0.1861],
  [4.4, 0.1793], [4.6, 0.173], [4.8, 0.1672], [5, 0.1618],
]

export function dragCoefficient(model: DragModel, mach: number): number {
  const t = model === 'G1' ? G1 : G7
  if (mach <= t[0][0]) return t[0][1]
  if (mach >= t[t.length - 1][0]) return t[t.length - 1][1]
  let lo = 0, hi = t.length - 1
  while (hi - lo > 1) {
    const mid = (lo + hi) >> 1
    if (t[mid][0] <= mach) lo = mid; else hi = mid
  }
  const [m0, c0] = t[lo], [m1, c1] = t[hi]
  return c0 + ((mach - m0) / (m1 - m0)) * (c1 - c0)
}

// ---------- Atmosphere ----------
export interface Atmosphere { temperatureF: number; stationPressureInHg: number; humidityPercent: number }
export const STANDARD: Atmosphere = { temperatureF: 59, stationPressureInHg: 29.92, humidityPercent: 0 }

const tempK = (a: Atmosphere) => ((a.temperatureF - 32) * 5) / 9 + 273.15

export function airDensity(a: Atmosphere): number {
  const tk = tempK(a), tc = tk - 273.15
  const pPa = a.stationPressureInHg * 3386.389
  const sat = 611.21 * Math.exp((18.678 - tc / 234.5) * (tc / (257.14 + tc)))
  const vapor = (Math.min(Math.max(a.humidityPercent, 0), 100) / 100) * sat
  return (pPa - vapor) / (287.058 * tk) + vapor / (461.495 * tk)
}
export const speedOfSound = (a: Atmosphere) => Math.sqrt(1.4 * 287.058 * tempK(a))
export const densityAltitudeFt = (a: Atmosphere) => 145442.16 * (1 - Math.pow(airDensity(a) / airDensity(STANDARD), 0.234969))

// ---------- Solver ----------
export interface ShotParameters {
  muzzleVelocityFps: number
  ballisticCoefficient: number
  dragModel: DragModel
  bulletWeightGr: number
  bulletDiameterIn: number
  bulletLengthIn: number
  twistRateIn: number
  twistRightHand: boolean
  sightHeightIn: number
  zeroRangeYd: number
  zeroAtmosphere?: Atmosphere
  atmosphere?: Atmosphere
  windSpeedMph?: number
  /** 0 = headwind, 90 = from the right, 180 = tailwind, 270 = from the left */
  windFromRelativeDeg?: number
  lookAngleDeg?: number
  latitudeDeg?: number | null
  azimuthDeg?: number | null
}

export interface TrajectoryPoint {
  rangeYd: number
  timeOfFlight: number
  velocityFps: number
  energyFtLb: number
  dropIn: number
  windageIn: number
  mach: number
}

/** Dial correction; positive elevation = UP, positive windage = RIGHT. */
export const elevation = (p: TrajectoryPoint, u: AngularUnit) => fromRadians(u, Math.atan2(-p.dropIn, p.rangeYd * 36))
export const windage = (p: TrajectoryPoint, u: AngularUnit) => fromRadians(u, Math.atan2(-p.windageIn, p.rangeYd * 36))

export interface BallisticSolution {
  points: TrajectoryPoint[]
  stabilityFactor: number | null
  crosswindMph: number
  headwindMph: number
}

type V3 = [number, number, number]
const add = (a: V3, b: V3): V3 => [a[0] + b[0], a[1] + b[1], a[2] + b[2]]
const sub = (a: V3, b: V3): V3 => [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
const mul = (k: number, a: V3): V3 => [k * a[0], k * a[1], k * a[2]]
const cross = (a: V3, b: V3): V3 => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]

const G = 9.80665, OMEGA = 7.292115e-5, YD = 0.9144, FT = 0.3048, IN = 0.0254, MPH = 0.44704, BC_SI = 703.06958

export function stabilityFactor(p: ShotParameters): number | null {
  if (!(p.bulletLengthIn > 0 && p.bulletDiameterIn > 0 && p.twistRateIn > 0)) return null
  const d = p.bulletDiameterIn, t = p.twistRateIn / d, l = p.bulletLengthIn / d
  const base = (30 * p.bulletWeightGr) / (t * t * d ** 3 * l * (1 + l * l))
  const atm = p.atmosphere ?? STANDARD
  const velocity = Math.pow(p.muzzleVelocityFps / 2800, 1 / 3)
  const air = ((atm.temperatureF + 460) / 519) * (29.92 / atm.stationPressureInHg)
  return base * velocity * air
}

function coriolisVector(p: ShotParameters): V3 {
  if (p.latitudeDeg == null || p.azimuthDeg == null) return [0, 0, 0]
  const phi = (p.latitudeDeg * Math.PI) / 180, a = (p.azimuthDeg * Math.PI) / 180
  return [OMEGA * Math.cos(phi) * Math.cos(a), OMEGA * Math.sin(phi), -OMEGA * Math.cos(phi) * Math.sin(a)]
}

function integrate(p: ShotParameters, launch: number, atm: Atmosphere, wind: V3, lookDeg: number, omega: V3, ranges: number[]): TrajectoryPoint[] {
  if (!ranges.length || !(p.ballisticCoefficient > 0) || !(p.muzzleVelocityFps > 0)) return []
  const rho = airDensity(atm), sos = speedOfSound(atm)
  const dragK = (Math.PI * rho) / (8 * p.ballisticCoefficient * BC_SI)
  const look = (lookDeg * Math.PI) / 180
  const g: V3 = [-G * Math.sin(look), -G * Math.cos(look), 0]

  const accel = (v: V3): V3 => {
    const vr = sub(v, wind)
    const speed = Math.hypot(vr[0], vr[1], vr[2])
    const cd = dragCoefficient(p.dragModel, speed / sos)
    return add(add(mul(-dragK * cd * speed, vr), g), mul(-2, cross(omega, v)))
  }

  const v0 = p.muzzleVelocityFps * FT
  let pos: V3 = [0, -p.sightHeightIn * IN, 0]
  let vel: V3 = [v0 * Math.cos(launch), v0 * Math.sin(launch), 0]
  let time = 0
  const dt = 0.0005
  const out: TrajectoryPoint[] = []
  let i = 0

  while (i < ranges.length && time < 10) {
    const pp = pos, pv = vel, pt = time
    const k1v = accel(vel), k1x = vel
    const k2v = accel(add(vel, mul(0.5 * dt, k1v))), k2x = add(vel, mul(0.5 * dt, k1v))
    const k3v = accel(add(vel, mul(0.5 * dt, k2v))), k3x = add(vel, mul(0.5 * dt, k2v))
    const k4v = accel(add(vel, mul(dt, k3v))), k4x = add(vel, mul(dt, k3v))
    vel = add(vel, mul(dt / 6, add(add(k1v, mul(2, k2v)), add(mul(2, k3v), k4v))))
    pos = add(pos, mul(dt / 6, add(add(k1x, mul(2, k2x)), add(mul(2, k3x), k4x))))
    time += dt
    if (vel[0] <= 0) break

    while (i < ranges.length && pos[0] >= ranges[i] * YD) {
      const target = ranges[i] * YD
      const f = (target - pp[0]) / (pos[0] - pp[0])
      const ip = add(pp, mul(f, sub(pos, pp)))
      const iv = add(pv, mul(f, sub(vel, pv)))
      const speed = Math.hypot(iv[0], iv[1], iv[2])
      const fps = speed / FT
      out.push({
        rangeYd: ranges[i],
        timeOfFlight: pt + f * dt,
        velocityFps: fps,
        energyFtLb: (p.bulletWeightGr * fps * fps) / 450240,
        dropIn: ip[1] / IN,
        windageIn: ip[2] / IN,
        mach: speed / sos,
      })
      i++
    }
  }
  return out
}

export function zeroAngle(p: ShotParameters): number {
  const zeroM = p.zeroRangeYd * YD
  let angle = 0
  for (let n = 0; n < 25; n++) {
    const hit = integrate(p, angle, p.zeroAtmosphere ?? STANDARD, [0, 0, 0], 0, [0, 0, 0], [p.zeroRangeYd])[0]
    if (!hit) break
    const err = hit.dropIn * IN
    if (Math.abs(err) < 1e-6) break
    angle -= err / zeroM
  }
  return angle
}

export function solve(p: ShotParameters, ranges: number[]): BallisticSolution {
  const rel = ((p.windFromRelativeDeg ?? 0) * Math.PI) / 180
  const windMs = (p.windSpeedMph ?? 0) * MPH
  const wind: V3 = [-windMs * Math.cos(rel), 0, -windMs * Math.sin(rel)]
  const sorted = ranges.filter((r) => r > 0).sort((a, b) => a - b)
  const sg = stabilityFactor(p)
  let points = integrate(p, zeroAngle(p), p.atmosphere ?? STANDARD, wind, p.lookAngleDeg ?? 0, coriolisVector(p), sorted)

  if (sg != null) {
    const dir = p.twistRightHand ? 1 : -1
    const calibers = p.bulletLengthIn / p.bulletDiameterIn
    const crossFromRight = (p.windSpeedMph ?? 0) * Math.sin(rel)
    const jumpPerMph = 0.01 * sg - 0.0024 * calibers + 0.032
    const jumpRad = (-dir * jumpPerMph * crossFromRight * Math.PI) / 10800
    points = points.map((pt) => ({
      ...pt,
      dropIn: pt.dropIn + Math.tan(jumpRad) * pt.rangeYd * 36,
      windageIn: pt.windageIn + dir * 1.25 * (sg + 1.2) * Math.pow(pt.timeOfFlight, 1.83),
    }))
  }

  return {
    points,
    stabilityFactor: sg,
    crosswindMph: (p.windSpeedMph ?? 0) * Math.sin(rel),
    headwindMph: (p.windSpeedMph ?? 0) * Math.cos(rel),
  }
}
