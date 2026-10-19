// World Magnetic Model WMM-2025 (NOAA/NCEI, public domain), released 11/13/2024.
// Coefficients copied verbatim from WMM.COF; valid 2025.0–2030.0.
// Implementation follows the WMM technical report (spherical harmonic
// synthesis in geocentric coordinates, rotated to geodetic).

const EPOCH = 2025.0
export const WMM_MODEL = 'WMM-2025'
export const WMM_VALID_UNTIL = 2030.0

// [n, m, g, h, gDot, hDot] in nT and nT/yr
const COF: number[][] = [
  [1,0,-29351.8,0.0,12.0,0.0], [1,1,-1410.8,4545.4,9.7,-21.5], [2,0,-2556.6,0.0,-11.6,0.0], [2,1,2951.1,-3133.6,-5.2,-27.7],
  [2,2,1649.3,-815.1,-8.0,-12.1], [3,0,1361.0,0.0,-1.3,0.0], [3,1,-2404.1,-56.6,-4.2,4.0], [3,2,1243.8,237.5,0.4,-0.3],
  [3,3,453.6,-549.5,-15.6,-4.1], [4,0,895.0,0.0,-1.6,0.0], [4,1,799.5,278.6,-2.4,-1.1], [4,2,55.7,-133.9,-6.0,4.1],
  [4,3,-281.1,212.0,5.6,1.6], [4,4,12.1,-375.6,-7.0,-4.4], [5,0,-233.2,0.0,0.6,0.0], [5,1,368.9,45.4,1.4,-0.5],
  [5,2,187.2,220.2,0.0,2.2], [5,3,-138.7,-122.9,0.6,0.4], [5,4,-142.0,43.0,2.2,1.7], [5,5,20.9,106.1,0.9,1.9],
  [6,0,64.4,0.0,-0.2,0.0], [6,1,63.8,-18.4,-0.4,0.3], [6,2,76.9,16.8,0.9,-1.6], [6,3,-115.7,48.8,1.2,-0.4],
  [6,4,-40.9,-59.8,-0.9,0.9], [6,5,14.9,10.9,0.3,0.7], [6,6,-60.7,72.7,0.9,0.9], [7,0,79.5,0.0,-0.0,0.0],
  [7,1,-77.0,-48.9,-0.1,0.6], [7,2,-8.8,-14.4,-0.1,0.5], [7,3,59.3,-1.0,0.5,-0.8], [7,4,15.8,23.4,-0.1,0.0],
  [7,5,2.5,-7.4,-0.8,-1.0], [7,6,-11.1,-25.1,-0.8,0.6], [7,7,14.2,-2.3,0.8,-0.2], [8,0,23.2,0.0,-0.1,0.0],
  [8,1,10.8,7.1,0.2,-0.2], [8,2,-17.5,-12.6,0.0,0.5], [8,3,2.0,11.4,0.5,-0.4], [8,4,-21.7,-9.7,-0.1,0.4],
  [8,5,16.9,12.7,0.3,-0.5], [8,6,15.0,0.7,0.2,-0.6], [8,7,-16.8,-5.2,-0.0,0.3], [8,8,0.9,3.9,0.2,0.2],
  [9,0,4.6,0.0,-0.0,0.0], [9,1,7.8,-24.8,-0.1,-0.3], [9,2,3.0,12.2,0.1,0.3], [9,3,-0.2,8.3,0.3,-0.3],
  [9,4,-2.5,-3.3,-0.3,0.3], [9,5,-13.1,-5.2,0.0,0.2], [9,6,2.4,7.2,0.3,-0.1], [9,7,8.6,-0.6,-0.1,-0.2],
  [9,8,-8.7,0.8,0.1,0.4], [9,9,-12.9,10.0,-0.1,0.1], [10,0,-1.3,0.0,0.1,0.0], [10,1,-6.4,3.3,0.0,0.0],
  [10,2,0.2,0.0,0.1,-0.0], [10,3,2.0,2.4,0.1,-0.2], [10,4,-1.0,5.3,-0.0,0.1], [10,5,-0.6,-9.1,-0.3,-0.1],
  [10,6,-0.9,0.4,0.0,0.1], [10,7,1.5,-4.2,-0.1,0.0], [10,8,0.9,-3.8,-0.1,-0.1], [10,9,-2.7,0.9,-0.0,0.2],
  [10,10,-3.9,-9.1,-0.0,-0.0], [11,0,2.9,0.0,0.0,0.0], [11,1,-1.5,0.0,-0.0,-0.0], [11,2,-2.5,2.9,0.0,0.1],
  [11,3,2.4,-0.6,0.0,-0.0], [11,4,-0.6,0.2,0.0,0.1], [11,5,-0.1,0.5,-0.1,-0.0], [11,6,-0.6,-0.3,0.0,-0.0],
  [11,7,-0.1,-1.2,-0.0,0.1], [11,8,1.1,-1.7,-0.1,-0.0], [11,9,-1.0,-2.9,-0.1,0.0], [11,10,-0.2,-1.8,-0.1,0.0],
  [11,11,2.6,-2.3,-0.1,0.0], [12,0,-2.0,0.0,0.0,0.0], [12,1,-0.2,-1.3,0.0,-0.0], [12,2,0.3,0.7,-0.0,0.0],
  [12,3,1.2,1.0,-0.0,-0.1], [12,4,-1.3,-1.4,-0.0,0.1], [12,5,0.6,-0.0,-0.0,-0.0], [12,6,0.6,0.6,0.1,-0.0],
  [12,7,0.5,-0.1,-0.0,-0.0], [12,8,-0.1,0.8,0.0,0.0], [12,9,-0.4,0.1,0.0,-0.0], [12,10,-0.2,-1.0,-0.1,-0.0],
  [12,11,-1.3,0.1,-0.0,0.0], [12,12,-0.7,0.2,-0.1,-0.1],
]

const MAX_N = 12
const A_REF = 6371.2 // geomagnetic reference radius, km
const WGS84_A = 6378.137
const WGS84_F = 1 / 298.257223563
const WGS84_E2 = WGS84_F * (2 - WGS84_F)

export interface MagneticField {
  /** declination, degrees east of true north */
  declination: number
  inclination: number
  x: number; y: number; z: number; h: number; f: number
}

/** Decimal year, e.g. 2026.79 for mid-October 2026. */
export function decimalYear(date: Date): number {
  const y = date.getUTCFullYear()
  const start = Date.UTC(y, 0, 1), end = Date.UTC(y + 1, 0, 1)
  return y + (date.getTime() - start) / (end - start)
}

/**
 * Magnetic field at a geodetic position.
 * @param latDeg geodetic latitude, @param lonDeg longitude (east +),
 * @param heightKm height above the WGS-84 ellipsoid, @param year decimal year.
 */
export function magneticField(latDeg: number, lonDeg: number, heightKm: number, year: number): MagneticField {
  const dt = year - EPOCH
  const g: number[][] = Array.from({ length: MAX_N + 1 }, () => Array(MAX_N + 1).fill(0))
  const h: number[][] = Array.from({ length: MAX_N + 1 }, () => Array(MAX_N + 1).fill(0))
  for (const [n, m, gnm, hnm, gd, hd] of COF) {
    g[n][m] = gnm + dt * gd
    h[n][m] = hnm + dt * hd
  }

  // Geodetic -> geocentric spherical.
  const phi = (latDeg * Math.PI) / 180
  const lambda = (lonDeg * Math.PI) / 180
  const sinPhi = Math.sin(phi), cosPhi = Math.cos(phi)
  const rc = WGS84_A / Math.sqrt(1 - WGS84_E2 * sinPhi * sinPhi)
  const p = (rc + heightKm) * cosPhi
  const zc = (rc * (1 - WGS84_E2) + heightKm) * sinPhi
  const r = Math.hypot(p, zc)
  const phiC = Math.asin(zc / r)
  const s = Math.sin(phiC), c = Math.cos(phiC)

  // Schmidt semi-normalized associated Legendre functions of sin(phi')
  // and their derivatives with respect to phi'.
  const P: number[][] = Array.from({ length: MAX_N + 1 }, () => Array(MAX_N + 1).fill(0))
  const dP: number[][] = Array.from({ length: MAX_N + 1 }, () => Array(MAX_N + 1).fill(0))
  P[0][0] = 1
  for (let n = 1; n <= MAX_N; n++) {
    for (let m = 0; m <= n; m++) {
      if (n === m) {
        const k = n === 1 ? 1 : Math.sqrt(1 - 1 / (2 * n))
        P[n][n] = k * c * P[n - 1][n - 1]
        dP[n][n] = k * (c * dP[n - 1][n - 1] - s * P[n - 1][n - 1])
      } else {
        const a1 = (2 * n - 1) / Math.sqrt(n * n - m * m)
        const a2 = n >= 2 && n - 2 >= m ? Math.sqrt(((n - 1) * (n - 1) - m * m) / (n * n - m * m)) : 0
        const p2 = n - 2 >= m ? P[n - 2][m] : 0
        const dp2 = n - 2 >= m ? dP[n - 2][m] : 0
        P[n][m] = a1 * s * P[n - 1][m] - a2 * p2
        dP[n][m] = a1 * (c * P[n - 1][m] + s * dP[n - 1][m]) - a2 * dp2
      }
    }
  }

  // Spherical harmonic synthesis.
  let xs = 0, ys = 0, zs = 0
  for (let n = 1; n <= MAX_N; n++) {
    const ar = Math.pow(A_REF / r, n + 2)
    for (let m = 0; m <= n; m++) {
      const cm = Math.cos(m * lambda), sm = Math.sin(m * lambda)
      const gh = g[n][m] * cm + h[n][m] * sm
      xs -= ar * gh * dP[n][m]
      ys += ar * m * (g[n][m] * sm - h[n][m] * cm) * P[n][m]
      zs -= ar * (n + 1) * gh * P[n][m]
    }
  }
  ys /= c

  // Rotate from geocentric to geodetic frame.
  const psi = phiC - phi
  const x = xs * Math.cos(psi) - zs * Math.sin(psi)
  const y = ys
  const z = xs * Math.sin(psi) + zs * Math.cos(psi)
  const hh = Math.hypot(x, y)
  return {
    declination: (Math.atan2(y, x) * 180) / Math.PI,
    inclination: (Math.atan2(z, hh) * 180) / Math.PI,
    x, y, z, h: hh, f: Math.hypot(hh, z),
  }
}

/** Declination (degrees east) for a position today, or null outside the model's valid range. */
export function declinationAt(latDeg: number, lonDeg: number, heightKm = 0, date = new Date()): number | null {
  const year = decimalYear(date)
  if (year < EPOCH || year > WMM_VALID_UNTIL + 0.5) return null
  if (Math.abs(latDeg) > 89.9) return null // undefined at the geographic poles
  return magneticField(latDeg, lonDeg, heightKm, year).declination
}
