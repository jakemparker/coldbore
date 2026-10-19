import { createContext, useCallback, useContext, useEffect, useRef, useState, type ReactNode } from 'react'
import { STANDARD, solve, type Atmosphere, type BallisticSolution, type ShotParameters } from './ballistics/solver'
import { clickStep, profileParts, type Data, type Profile, type Settings } from './store'
import { declinationAt } from './ballistics/wmm'

export interface Conditions {
  atmosphere: Atmosphere
  windSpeedMph: number
  windFromDeg: number      // true bearing the wind blows from
  shotAzimuthDeg: number   // true bearing of the line of fire
  lookAngleDeg: number
  latitude: number | null
  applyCoriolis: boolean
}

export interface Weather {
  temperatureF: number; humidityPercent: number; stationPressureInHg: number
  windSpeedMph: number; windGustMph: number; windFromDeg: number; fetchedAt: Date
}

export const norm = (d: number) => ((d % 360) + 360) % 360
export const windRelative = (c: Conditions) => norm(c.windFromDeg - c.shotAzimuthDeg)

export function clockPosition(deg: number) {
  const hours = norm(deg) / 30
  let whole = Math.floor(hours)
  const frac = hours - whole
  if (frac >= 0.75) whole += 1
  const h = whole % 12 === 0 ? 12 : whole % 12
  return frac >= 0.25 && frac < 0.75 ? `${h}:30` : `${h}:00`
}

const POINTS = ['N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE', 'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW']
export const compassPoint = (deg: number) => POINTS[Math.round(norm(deg) / 22.5) % 16]

export function muzzleVelocity(d: Data, p: Profile, tempF: number) {
  const { cartridge } = profileParts(d, p)
  if (!cartridge) return 0
  return (p.measuredMvFps ?? cartridge.muzzleVelocityFps) + cartridge.mvTempSensitivity * (tempF - cartridge.mvReferenceTempF)
}

export function shotParameters(d: Data, p: Profile | undefined, c: Conditions): ShotParameters | null {
  if (!p) return null
  const { rifle, scope, cartridge } = profileParts(d, p)
  if (!rifle || !scope || !cartridge) return null
  return {
    muzzleVelocityFps: muzzleVelocity(d, p, c.atmosphere.temperatureF),
    ballisticCoefficient: cartridge.bc,
    dragModel: cartridge.dragModel,
    bulletWeightGr: cartridge.bulletWeightGr,
    bulletDiameterIn: cartridge.bulletDiameterIn,
    bulletLengthIn: cartridge.bulletLengthIn,
    twistRateIn: rifle.twistRateIn,
    twistRightHand: rifle.twistRightHand,
    sightHeightIn: scope.sightHeightIn,
    zeroRangeYd: Math.max(p.zeroRangeYd, 10),
    zeroAtmosphere: { temperatureF: p.zeroTempF, stationPressureInHg: p.zeroPressureInHg, humidityPercent: p.zeroHumidityPercent },
    atmosphere: c.atmosphere,
    windSpeedMph: c.windSpeedMph,
    windFromRelativeDeg: windRelative(c),
    lookAngleDeg: c.lookAngleDeg,
    latitudeDeg: c.applyCoriolis ? c.latitude : null,
    azimuthDeg: c.applyCoriolis ? c.shotAzimuthDeg : null,
  }
}

export function solveProfile(d: Data, p: Profile | undefined, c: Conditions, ranges: number[]): BallisticSolution | null {
  const params = shotParameters(d, p, c)
  return params ? solve(params, ranges) : null
}

export { clickStep }

// ---------- Compass ----------
type CompassStatus = 'idle' | 'needs-permission' | 'waiting' | 'active' | 'unsupported' | 'denied'

function useCompass(declinationDeg: number, declinationKnown: boolean) {
  const [heading, setHeading] = useState<number | null>(null)
  const [status, setStatus] = useState<CompassStatus>('idle')
  const [isTrueNorth, setTrueNorth] = useState(false)
  const smooth = useRef<{ s: number; c: number } | null>(null)
  const lastEmit = useRef(0)
  const declination = useRef(declinationDeg)
  declination.current = declinationDeg
  const known = useRef(declinationKnown)
  known.current = declinationKnown

  const handle = useCallback((e: DeviceOrientationEvent) => {
    const ios = (e as any).webkitCompassHeading as number | undefined
    let raw: number | null = null
    if (typeof ios === 'number' && !Number.isNaN(ios)) raw = ios
    else if (e.absolute && e.alpha != null) raw = 360 - e.alpha
    if (raw == null) return
    const screenAngle = (screen.orientation?.angle ?? 0)
    const magnetic = norm(raw + screenAngle)
    // Circular low-pass to calm jitter.
    const r = (magnetic * Math.PI) / 180
    const prev = smooth.current
    const k = 0.25
    smooth.current = prev ? { s: prev.s + k * (Math.sin(r) - prev.s), c: prev.c + k * (Math.cos(r) - prev.c) } : { s: Math.sin(r), c: Math.cos(r) }
    const now = performance.now()
    if (now - lastEmit.current < 150) return
    lastEmit.current = now
    const smoothed = norm((Math.atan2(smooth.current.s, smooth.current.c) * 180) / Math.PI)
    setHeading(norm(smoothed + declination.current))
    setTrueNorth(known.current)
    setStatus('active')
  }, [])

  const attach = useCallback(() => {
    const absolute = 'ondeviceorientationabsolute' in window
    const evt = absolute ? 'deviceorientationabsolute' : 'deviceorientation'
    window.addEventListener(evt as 'deviceorientation', handle)
    setStatus('waiting')
    setTimeout(() => setStatus((s) => (s === 'waiting' ? 'unsupported' : s)), 2500)
    return () => window.removeEventListener(evt as 'deviceorientation', handle)
  }, [handle])

  useEffect(() => {
    const needsPermission = typeof (DeviceOrientationEvent as any)?.requestPermission === 'function'
    if (typeof DeviceOrientationEvent === 'undefined') { setStatus('unsupported'); return }
    if (needsPermission) { setStatus('needs-permission'); return }
    return attach()
  }, [attach])

  const requestPermission = useCallback(async () => {
    try {
      const result = await (DeviceOrientationEvent as any).requestPermission()
      if (result === 'granted') attach()
      else setStatus('denied')
    } catch { setStatus('denied') }
  }, [attach])

  return { heading, status, isTrueNorth, requestPermission }
}

// ---------- Session ----------
export interface DeclinationInfo {
  value: number
  source: 'auto' | 'manual'
  /** True when auto is on but there's no GPS fix yet (manual value in use). */
  waitingForLocation: boolean
}

interface SessionCtx {
  position: { lat: number; lon: number; altKm: number } | null
  declination: DeclinationInfo
  conditions: Conditions
  setConditions: (c: Conditions) => void
  conditionsEdited: boolean
  setConditionsEdited: (b: boolean) => void
  targetRangeYd: number
  setTargetRangeYd: (y: number) => void
  directionLocked: boolean
  setDirectionLocked: (b: boolean) => void
  bdcMagnification: number | null
  setBdcMagnification: (m: number | null) => void
  compass: ReturnType<typeof useCompass>
  weather: Weather | null
  weatherError: string | null
  loadingWeather: boolean
  refreshWeather: () => void
  applyWeather: (w: Weather) => void
}

const Ctx = createContext<SessionCtx | null>(null)

export function SessionProvider({ settings, children }: { settings: Settings; children: ReactNode }) {
  const [conditions, setConditions] = useState<Conditions>({
    atmosphere: STANDARD, windSpeedMph: 0, windFromDeg: 0, shotAzimuthDeg: 0, lookAngleDeg: 0, latitude: null, applyCoriolis: true,
  })
  const [conditionsEdited, setConditionsEdited] = useState(false)
  const [targetRangeYd, setTargetRangeYd] = useState(() => {
    try { return Number(localStorage.getItem('eb-target')) || 300 } catch { return 300 }
  })
  const [directionLocked, setDirectionLocked] = useState(false)
  const [bdcMagnification, setBdcMagnification] = useState<number | null>(null)
  const [weather, setWeather] = useState<Weather | null>(null)
  const [weatherError, setWeatherError] = useState<string | null>(null)
  const [loadingWeather, setLoading] = useState(false)
  const [position, setPosition] = useState<SessionCtx['position']>(null)

  // Auto declination from the World Magnetic Model; falls back to the manual value.
  const auto = settings.autoDeclination && position ? declinationAt(position.lat, position.lon, position.altKm) : null
  const declination: DeclinationInfo = auto != null
    ? { value: auto, source: 'auto', waitingForLocation: false }
    : { value: settings.declinationDeg, source: 'manual', waitingForLocation: settings.autoDeclination && !position }
  const compass = useCompass(declination.value, declination.source === 'auto' || settings.declinationDeg !== 0)

  useEffect(() => { try { localStorage.setItem('eb-target', String(targetRangeYd)) } catch { /* ignore */ } }, [targetRangeYd])

  // Follow the compass until the user locks a direction.
  useEffect(() => {
    if (!directionLocked && compass.heading != null) {
      setConditions((c) => ({ ...c, shotAzimuthDeg: compass.heading! }))
    }
  }, [compass.heading, directionLocked])

  const applyWeather = useCallback((w: Weather) => {
    setConditions((c) => ({
      ...c,
      atmosphere: { temperatureF: w.temperatureF, stationPressureInHg: w.stationPressureInHg, humidityPercent: w.humidityPercent },
      windSpeedMph: w.windSpeedMph,
      windFromDeg: w.windFromDeg,
    }))
    setConditionsEdited(false)
  }, [])

  const refreshWeather = useCallback(() => {
    if (!('geolocation' in navigator)) { setWeatherError('Location isn’t available in this browser. Enter conditions manually.'); return }
    setLoading(true)
    setWeatherError(null)
    navigator.geolocation.getCurrentPosition(async (pos) => {
      const { latitude, longitude } = pos.coords
      setPosition({ lat: latitude, lon: longitude, altKm: (pos.coords.altitude ?? 0) / 1000 })
      setConditions((c) => ({ ...c, latitude }))
      try {
        const url = new URL('https://api.open-meteo.com/v1/forecast')
        url.searchParams.set('latitude', latitude.toFixed(4))
        url.searchParams.set('longitude', longitude.toFixed(4))
        url.searchParams.set('current', 'temperature_2m,relative_humidity_2m,surface_pressure,wind_speed_10m,wind_direction_10m,wind_gusts_10m')
        url.searchParams.set('temperature_unit', 'fahrenheit')
        url.searchParams.set('wind_speed_unit', 'mph')
        const res = await fetch(url)
        if (!res.ok) throw new Error('Weather service returned an error.')
        const cur = (await res.json()).current
        const w: Weather = {
          temperatureF: cur.temperature_2m,
          humidityPercent: cur.relative_humidity_2m,
          stationPressureInHg: cur.surface_pressure / 33.8639,
          windSpeedMph: cur.wind_speed_10m,
          windGustMph: cur.wind_gusts_10m ?? cur.wind_speed_10m,
          windFromDeg: cur.wind_direction_10m,
          fetchedAt: new Date(),
        }
        setWeather(w)
        applyWeather(w)
        setConditions((c) => ({ ...c, latitude }))
      } catch (e) {
        setWeatherError(e instanceof Error ? e.message : 'Couldn’t load weather.')
      } finally {
        setLoading(false)
      }
    }, (err) => {
      setLoading(false)
      setWeatherError(err.code === err.PERMISSION_DENIED
        ? 'Location access is off. Allow it in your browser settings, or enter conditions manually.'
        : 'Couldn’t get your location. Enter conditions manually.')
    }, { enableHighAccuracy: false, timeout: 15000, maximumAge: 10 * 60 * 1000 })
  }, [applyWeather])

  useEffect(() => { refreshWeather() }, [refreshWeather])

  return (
    <Ctx.Provider value={{
      position, declination, conditions, setConditions, conditionsEdited, setConditionsEdited, targetRangeYd, setTargetRangeYd,
      directionLocked, setDirectionLocked, bdcMagnification, setBdcMagnification, compass,
      weather, weatherError, loadingWeather, refreshWeather, applyWeather,
    }}>
      {children}
    </Ctx.Provider>
  )
}

export function useSession() {
  const c = useContext(Ctx)
  if (!c) throw new Error('SessionProvider missing')
  return c
}
