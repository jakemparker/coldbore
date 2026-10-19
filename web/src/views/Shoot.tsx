import { useState, type ReactNode } from 'react'
import { densityAltitudeFt, elevation, fromRadians, unitLabel, windage, type TrajectoryPoint } from '../ballistics/solver'
import { computeHold, drawingExtent, parseMagnification, reticle as reticleSpec, type ReticleSpec } from '../ballistics/bdc'
import {
  bdcCalibratedPower, cartridgeSummary, clickStep, displayCartridge, displayRifle, displayScope, profileName, profileParts,
  rangeUnitAbbr, rifleSummary, scopeSummary, toDisplay, toYards, useStore, clampMaxRange, type Scope,
} from '../store'
import { clockPosition, compassPoint, norm, solveProfile, useSession, windRelative, type Conditions } from '../session'
import { Icons } from '../icons'
import { Card, fmt, Icon, NumberInput, NumField, Segmented, Sheet, Stat } from '../ui'
import { RangeCard } from './RangeCard'

export function Shoot() {
  const { data, update } = useStore()
  const [showRangeCard, setShowRangeCard] = useState(false)
  const profile = data.profiles.find((p) => p.id === data.activeProfileId) ?? data.profiles[0]
  const parts = profileParts(data, profile)
  const complete = !!(parts.rifle && parts.scope && parts.cartridge)

  return (
    <div className="page">
      <div className="page-head">
        <h1 className="page-title">Shoot</h1>
        {complete && (
          <button className="icon-btn" aria-label="Range card" onClick={() => setShowRangeCard(true)}>
            <span style={{ width: 22, height: 22, display: 'flex' }}>{Icon.table}</span>
          </button>
        )}
      </div>

      <Card className={data.profiles.length ? 'hero' : ''}>
        {data.profiles.length === 0 ? (
          <p className="muted small">No profiles yet. Add a rifle, scope and ammo in Equipment, then combine them in Profiles.</p>
        ) : (
          <>
            <label className="row between" style={{ cursor: 'pointer', position: 'relative' }}>
              <div>
                <div className="eyebrow accent">Active profile</div>
                <div className="display" style={{ fontSize: 32, color: '#fff' }}>{profileName(data, profile!)}</div>
              </div>
              <span style={{ color: 'rgba(255,255,255,.55)' }}>{Icon.updown}</span>
              <select
                aria-label="Active profile"
                value={profile?.id}
                onChange={(e) => update((d) => ({ ...d, activeProfileId: e.target.value }))}
                style={{ position: 'absolute', inset: 0, opacity: 0, cursor: 'pointer' }}
              >
                {data.profiles.map((p) => <option key={p.id} value={p.id}>{profileName(data, p)}</option>)}
              </select>
            </label>
            <div style={{ height: 1, background: 'rgba(255,255,255,.12)' }} />
            <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
              <Gear icon={GearIcon.rifle} name={parts.rifle && displayRifle(parts.rifle)} detail={parts.rifle && rifleSummary(parts.rifle)} />
              <Gear icon={GearIcon.scope} name={parts.scope && displayScope(parts.scope)} detail={parts.scope && scopeSummary(parts.scope)} />
              <Gear icon={GearIcon.ammo} name={parts.cartridge && displayCartridge(parts.cartridge)} detail={parts.cartridge && cartridgeSummary(parts.cartridge)} />
              <span className="chip">Zero {fmt(toDisplay(data.settings, profile!.zeroRangeYd), 0)} {rangeUnitAbbr(data.settings)}</span>
            </div>
            {!complete && <div className="warn">⚠︎ This profile is missing a rifle, scope or cartridge.</div>}
          </>
        )}
      </Card>

      {complete && <Solution />}
      {complete && <RangeSelector />}
      <CompassCard />
      <ConditionsCard />

      {showRangeCard && profile && <RangeCard profile={profile} onClose={() => setShowRangeCard(false)} />}
    </div>
  )
}

const GearIcon = { rifle: Icons.hunter(20), scope: Icons.scope(20), ammo: Icons.rings(20) }


function Gear({ icon, name, detail }: { icon: ReactNode; name?: string; detail?: string }) {
  return (
    <div className="row" style={{ alignItems: 'flex-start', gap: 10 }}>
      <span style={{ width: 20, display: 'flex', color: 'var(--accent)', marginTop: 1 }}>{icon}</span>
      <div className="grow">
        <div style={{ fontSize: 15, fontWeight: 500 }}>{name ?? 'Not set'}</div>
        {detail && <div className="muted mono" style={{ fontSize: 11 }}>{detail}</div>}
      </div>
    </div>
  )
}

// ---------- Solution ----------

function Solution() {
  const { data } = useStore()
  const session = useSession()
  const profile = data.profiles.find((p) => p.id === data.activeProfileId) ?? data.profiles[0]
  const { scope } = profileParts(data, profile)
  const sol = solveProfile(data, profile, session.conditions, [session.targetRangeYd])
  const pt = sol?.points[0]
  if (!scope) return null
  if (!pt) return <Card><p className="muted">Beyond the computed trajectory for this load.</p></Card>

  const unit = scope.unit
  const click = clickStep(scope)
  const elev = elevation(pt, unit)
  const wind = windage(pt, unit)
  const digits = unit === 'MRAD' ? 1 : 2
  const tiny = fromRadians(unit, 0.00005)

  return (
    <Card>
      <div className="row" style={{ alignItems: 'stretch' }}>
        <Correction title="Elevation" value={Math.abs(elev)} digits={digits} unit={unitLabel(unit)}
          direction={elev >= 0 ? 'UP' : 'DOWN'} clicks={Math.round(Math.abs(elev) / click)} />
        <div className="vsep" />
        <Correction title="Windage" value={Math.abs(wind)} digits={digits} unit={unitLabel(unit)}
          direction={Math.abs(wind) < tiny ? '' : wind >= 0 ? 'RIGHT' : 'LEFT'} clicks={Math.round(Math.abs(wind) / click)} />
      </div>

      {scope.bdc && <><div className="divider" /><BDCHoldSection scope={scope} point={pt} /></>}

      <div className="divider" />
      <div className="stat-row">
        <Stat label="Drop" value={`${fmt(pt.dropIn)}"`} />
        <Stat label="Drift" value={`${fmt(pt.windageIn)}"`} />
        <Stat label="Velocity" value={fmt(pt.velocityFps, 0)} detail="fps" />
        <Stat label="Energy" value={fmt(pt.energyFtLb, 0)} detail="ft·lb" />
        <Stat label="TOF" value={`${fmt(pt.timeOfFlight, 2)}s`} />
      </div>

      {pt.mach < 1.2 && <div className="warn">〰︎ {pt.mach < 1 ? 'Subsonic — accuracy may degrade' : `Approaching transonic (Mach ${fmt(pt.mach, 2)})`}</div>}
      {scope.maxElevation > 0 && elev > scope.maxElevation && (
        <div className="warn">⚠︎ Exceeds scope elevation travel ({fmt(scope.maxElevation)} {unitLabel(unit)})</div>
      )}
      {sol.stabilityFactor != null && sol.stabilityFactor < 1.4 && <div className="warn">⚠︎ Marginal stability (Sg {fmt(sol.stabilityFactor, 2)})</div>}
    </Card>
  )
}

function Correction({ title, value, digits, unit, direction, clicks }: {
  title: string; value: number; digits: number; unit: string; direction: string; clicks: number
}) {
  return (
    <div className="correction">
      <div className="eyebrow">{title}</div>
      <div className="row" style={{ gap: 6, alignItems: 'baseline' }}>
        <span className="big">{fmt(value, digits)}</span>
        <span className="unit">{unit}</span>
      </div>
      <div className="readout" style={{ marginTop: 6 }}>{direction ? `${direction} · ${clicks} click${clicks === 1 ? '' : 's'}` : 'No hold'}</div>
    </div>
  )
}

function BDCHoldSection({ scope, point }: { scope: Scope; point: TrajectoryPoint }) {
  const session = useSession()
  const range = parseMagnification(scope.magnification) ?? { min: bdcCalibratedPower(scope), max: bdcCalibratedPower(scope) }
  const calibrated = bdcCalibratedPower(scope)
  const power = Math.min(Math.max(session.bdcMagnification ?? calibrated, range.min), range.max)
  const spec = reticleSpec(scope.bdc)
  const scale = spec.ffp ? 1 : calibrated / power
  const elevMOA = elevation(point, spec.unit)
  const windMOA = windage(point, spec.unit)
  const elev = computeHold(elevMOA, spec.unit, spec.elevationMarks, scale, point.rangeYd)!
  const w = computeHold(Math.abs(windMOA), spec.unit, spec.windageMarks, scale, point.rangeYd)
  const hasWindMarks = spec.windageMarks.length > 1
  const windHold = hasWindMarks && w && w.markName !== 'Crosshair' ? w : null
  const windInches = Math.abs(point.windageIn)
  const side = windMOA >= 0 ? 'right' : 'left'
  const dialClicks = Math.round(elevation(point, scope.unit) / clickStep(scope))
  const miss = (inches: number, hi: string, lo: string) =>
    Math.abs(inches) < 0.5 ? 'On the mark' : `Impact ≈ ${fmt(Math.abs(inches))}″ ${inches > 0 ? hi : lo}`

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
      <div className="row between"><span className="eyebrow">BDC hold</span><span className="muted tiny" style={{ maxWidth: '60%', textAlign: 'right' }}>{spec.name}</span></div>
      <div className="row" style={{ alignItems: 'flex-start', gap: 16 }}>
        <Reticle spec={spec} elevation={elev.reticlePosition} windage={windHold ? (windMOA >= 0 ? 1 : -1) * windHold.reticlePosition : 0} />
        <div className="grow" style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
          <div>
            <div className="eyebrow">Elevation</div>
            {elev.beyondReticle ? (
              <><div className="display" style={{ fontSize: 22, fontWeight: 600, textTransform: 'none' }}>Past bottom post</div><div className="accent small">Dial {dialClicks} clicks up, then hold center</div></>
            ) : (
              <>
                <div className="display" style={{ fontSize: 22, fontWeight: 600, textTransform: 'none' }}>{elev.markName}</div>
                <div className={`small ${Math.abs(elev.missInches) > 4 ? 'accent' : 'muted'}`}>{miss(elev.missInches, 'high', 'low')}</div>
                {Math.abs(elev.missInches) > 4 && <div className="accent small">or dial {dialClicks} clicks up</div>}
              </>
            )}
          </div>
          <div>
            <div className="eyebrow">Wind</div>
            {windHold ? (
              <>
                <div className="display" style={{ fontSize: 22, fontWeight: 600, textTransform: 'none' }}>{windHold.beyondReticle ? `Past heavy bar ${side}` : `${windHold.markName} ${side}`}</div>
                <div className={`small ${windHold.beyondReticle ? 'accent' : 'muted'}`}>
                  {windHold.beyondReticle ? `Hold ${fmt(Math.abs(windMOA))} ${spec.unit === 'MOA' ? 'MOA' : 'mil'} ${side}` : miss(windHold.missInches, side, side === 'right' ? 'left' : 'right')}
                </div>
              </>
            ) : !hasWindMarks && windInches > 1.5 ? (
              <>
                <div className="display" style={{ fontSize: 22, fontWeight: 600, textTransform: 'none' }}>Hold {fmt(Math.abs(windMOA))} {spec.unit === 'MOA' ? 'MOA' : 'mil'} {side}</div>
                <div className="muted small">≈ {fmt(windInches)}″ — no wind marks on this reticle</div>
              </>
            ) : (<><div className="display" style={{ fontSize: 22, fontWeight: 600, textTransform: 'none' }}>No hold</div><div className="muted small">1.5″ or less drift</div></>)}
          </div>
        </div>
      </div>
      {!spec.ffp && (
      <div className="row between">
        <span>Scope power</span>
        <div className="row" style={{ gap: 8 }}>
          <button className="btn" aria-label="Lower power" disabled={power <= range.min} onClick={() => session.setBdcMagnification(Math.max(range.min, power - 1))}>−</button>
          <span className="num" style={{ fontWeight: 700, minWidth: 36, textAlign: 'center' }}>{fmt(power, 0)}x</span>
          <button className="btn" aria-label="Higher power" disabled={power >= range.max} onClick={() => session.setBdcMagnification(Math.min(range.max, power + 1))}>+</button>
        </div>
      </div>
      )}
      {!spec.ffp && Math.abs(power - calibrated) > 0.01 && (
        <div className="muted small">ⓘ Marks are true at {fmt(calibrated, 0)}x — holds above are rescaled for {fmt(power, 0)}x.</div>
      )}
    </div>
  )
}

function Reticle({ spec, elevation: e, windage: w }: { spec: ReticleSpec; elevation: number; windage: number }) {
  const r = 64, field = drawingExtent(spec), k = r / field
  const P = (x: number, y: number) => [r + x * k, r + y * k]
  const parts: React.ReactNode[] = []
  const line = (x1: number, y1: number, x2: number, y2: number, sw: number) => {
    const [a, b] = P(x1, y1), [c, d] = P(x2, y2)
    parts.push(<line key={parts.length} x1={a} y1={b} x2={c} y2={d} stroke="currentColor" strokeWidth={sw} />)
  }
  const side = spec.sidePost ?? field, top = spec.topPost ?? field, bottom = spec.bottomPost ?? field
  line(-side, 0, side, 0, 1); line(0, -top, 0, bottom, 1)
  if (spec.sidePost != null) { line(-field, 0, -spec.sidePost, 0, 4); line(spec.sidePost, 0, field, 0, 4) }
  if (spec.topPost != null) line(0, -field, 0, -spec.topPost, 4)
  if (spec.bottomPost != null) line(0, spec.bottomPost, 0, field, 4)
  const mark = (m: ReticleSpec['elevationMarks'][number], x: number, y: number, horizontal: boolean) => {
    const [cx, cy] = P(x, y), s = m.size * k
    if (m.style === 'hash') horizontal ? line(x - m.size, y, x + m.size, y, 1.5) : line(x, y - m.size, x, y + m.size, 1.2)
    else if (m.style === 'dot') parts.push(<circle key={parts.length} cx={cx} cy={cy} r={Math.max(s, 1.5)} fill="currentColor" />)
    else parts.push(<circle key={parts.length} cx={cx} cy={cy} r={s} fill="none" stroke="currentColor" strokeWidth={1} />)
  }
  for (const m of spec.windageMarks) if (m.value > 0 && m.value < side) { mark(m, m.value, 0, false); mark(m, -m.value, 0, false) }
  for (const m of spec.elevationMarks) if (m.value > 0 && m.value < bottom) mark(m, 0, m.value, true)
  const [hx, hy] = P(Math.max(Math.min(w, field - 1), -(field - 1)), Math.min(e, field - 1))
  return (
    <svg width={2 * r} height={2 * r} viewBox={`0 0 ${2 * r} ${2 * r}`} aria-label="Reticle hold diagram" style={{ flexShrink: 0 }}>
      <defs><clipPath id="lens"><circle cx={r} cy={r} r={r - 1} /></clipPath></defs>
      <circle cx={r} cy={r} r={r - 1} fill="none" stroke="var(--line)" strokeWidth="1.5" />
      <g clipPath="url(#lens)">
        {parts}
        <circle cx={hx} cy={hy} r={8} fill="none" stroke="var(--accent)" strokeOpacity={0.5} strokeWidth={1.5} />
        <circle cx={hx} cy={hy} r={5} fill="var(--accent)" />
      </g>
    </svg>
  )
}

// ---------- Range ----------

function RangeSelector() {
  const { data } = useStore()
  const s = useSession()
  const settings = data.settings
  const step = 25
  const display = Math.round(toDisplay(settings, s.targetRangeYd))
  const upper = Math.max(Math.round(toDisplay(settings, clampMaxRange(settings.maxRangeYd))), step * 2)
  const set = (v: number) => s.setTargetRangeYd(toYards(settings, Math.max(step, v)))
  const [typed, setTyped] = useState<string | null>(null)

  return (
    <Card>
      <span className="eyebrow">Target range</span>
      <div className="row between">
        <button className="round" aria-label="Decrease range" onClick={() => set(display - step)}>−</button>
        <div className="row" style={{ gap: 4, alignItems: 'baseline' }}>
          {/* Starts blank on focus so typed digits don't merge with the old value. */}
          <input
            className="range-input"
            aria-label="Target range"
            inputMode="numeric"
            enterKeyHint="done"
            placeholder={String(display)}
            value={typed ?? String(display)}
            onFocus={() => setTyped('')}
            onChange={(e) => setTyped(e.target.value.replace(/\D/g, '').slice(0, 4))}
            onBlur={() => { const n = Number(typed); if (typed && n > 0) set(n); setTyped(null) }}
            onKeyDown={(e) => { if (e.key === 'Enter') (e.target as HTMLInputElement).blur() }}
          />
          <span className="unit">{rangeUnitAbbr(settings)}</span>
        </div>
        <button className="round" aria-label="Increase range" onClick={() => set(display + step)}>+</button>
      </div>
      <input type="range" aria-label="Range slider" min={step} max={upper} step={step}
        value={Math.min(display, upper)} onChange={(e) => set(Number(e.target.value))} />
    </Card>
  )
}

// ---------- Compass ----------

function Rose({ azimuth, windRel, windSpeed, live }: { azimuth: number; windRel: number; windSpeed: number; live?: number | null }) {
  const size = 150, r = size / 2
  const ticks = Array.from({ length: 72 }, (_, i) => i)
  return (
    <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`} style={{ flexShrink: 0 }} aria-label="Compass">
      <circle cx={r} cy={r} r={r - 1} fill="var(--card-2)" stroke="var(--line)" />
      <g transform={`rotate(${-azimuth} ${r} ${r})`} style={{ transition: 'transform .2s ease-out' }}>
        {ticks.map((i) => (
          <line key={i} x1={r} y1={2} x2={r} y2={i % 6 === 0 ? 10 : 6} stroke="var(--text-2)" strokeOpacity={i % 18 === 0 ? 0.9 : 0.45}
            transform={`rotate(${i * 5} ${r} ${r})`} />
        ))}
        {['N', 'E', 'S', 'W'].map((l, i) => (
          <text key={l} x={r} y={24} textAnchor="middle" fontSize="11" fontWeight="700" fill={l === 'N' ? '#e5484d' : 'var(--text-2)'}
            transform={`rotate(${i * 90} ${r} ${r}) rotate(${azimuth - i * 90} ${r} 20)`}>{l}</text>
        ))}
      </g>
      {live != null && <line x1={r} y1={3} x2={r} y2={14} stroke="var(--green)" strokeWidth="3" strokeLinecap="round" transform={`rotate(${live - azimuth} ${r} ${r})`} />}
      <line x1={r} y1={r} x2={r} y2={r * 0.42} stroke="var(--accent)" strokeWidth="2.5" />
      <path d={`M ${r - 6} ${r * 0.45} L ${r} ${r * 0.3} L ${r + 6} ${r * 0.45} Z`} fill="var(--accent)" />
      <circle cx={r} cy={r} r={4} fill="var(--accent)" />
      {windSpeed > 0.1 && (
        <g transform={`rotate(${windRel} ${r} ${r})`}>
          <path d={`M ${r} ${r * 0.18} L ${r} ${r * 0.72} M ${r - 6} ${r * 0.6} L ${r} ${r * 0.72} L ${r + 6} ${r * 0.6}`}
            stroke="var(--cyan)" strokeWidth="3" fill="none" strokeLinecap="round" strokeLinejoin="round" />
        </g>
      )}
    </svg>
  )
}

function CompassCard() {
  const s = useSession()
  const c = s.conditions
  const rel = windRelative(c)
  const cross = c.windSpeedMph * Math.sin((rel * Math.PI) / 180)
  const head = c.windSpeedMph * Math.cos((rel * Math.PI) / 180)
  const [manual, setManual] = useState(false)
  const st = s.compass.status
  const live = st === 'active'

  return (
    <Card>
      <div className="row between">
        <span className="eyebrow">Shot direction</span>
        {s.directionLocked ? <span className="accent tiny" style={{ fontWeight: 700 }}>🔒 Locked</span>
          : live ? <span className="tiny" style={{ fontWeight: 700, color: 'var(--green)' }}>● Live</span> : null}
      </div>
      <div className="row" style={{ gap: 18 }}>
        <Rose azimuth={c.shotAzimuthDeg} windRel={rel} windSpeed={c.windSpeedMph} live={s.directionLocked ? s.compass.heading : null} />
        <div className="grow" style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
          <div>
            <div className="num display" style={{ fontSize: 34 }}>{Math.round(norm(c.shotAzimuthDeg)) % 360}° {compassPoint(c.shotAzimuthDeg)}</div>
            <div className="muted tiny">{live && !s.compass.isTrueNorth ? 'magnetic bearing' : 'true bearing'}</div>
          </div>
          <div className="small">
            <div style={{ fontWeight: 650 }}>Wind from {clockPosition(rel)} o'clock</div>
            <div>{fmt(Math.abs(cross))} mph {cross >= 0 ? 'from right' : 'from left'}</div>
            <div>{fmt(Math.abs(head))} mph {head >= 0 ? 'headwind' : 'tailwind'}</div>
          </div>
        </div>
      </div>
      <div className="row">
        {st === 'needs-permission' && (
          <button className="btn primary grow" onClick={s.compass.requestPermission}>Enable compass</button>
        )}
        {live && (
          <button className="btn primary grow" onClick={() => s.setDirectionLocked(!s.directionLocked)}>
            {s.directionLocked ? 'Unlock' : 'Lock to compass'}
          </button>
        )}
        <button className="btn grow" onClick={() => setManual(true)}>Enter bearing</button>
      </div>
      <div className="muted tiny">
        {st === 'unsupported' || st === 'idle' ? 'No compass on this device — enter the bearing manually.'
          : st === 'denied' ? 'Compass access was denied. Enter the bearing manually.'
          : st === 'waiting' ? 'Waiting for compass…'
          : live && !s.directionLocked ? 'Point the top of your phone at the target, then tap Lock.' : null}
      </div>
      {manual && <BearingSheet onClose={() => setManual(false)} />}
    </Card>
  )
}

function BearingSheet({ onClose }: { onClose: () => void }) {
  const s = useSession()
  const [bearing, setBearing] = useState(Math.round(s.conditions.shotAzimuthDeg))
  const quick = [0, 45, 90, 135, 180, 225, 270, 315]
  return (
    <Sheet title="Shot Direction" onClose={onClose} right={
      <button className="btn plain" style={{ fontWeight: 700 }} onClick={() => {
        s.setConditions({ ...s.conditions, shotAzimuthDeg: norm(bearing) }); s.setDirectionLocked(true); onClose()
      }}>Set</button>}>
      <div style={{ display: 'flex', justifyContent: 'center', padding: 12 }}>
        <Rose azimuth={bearing} windRel={norm(s.conditions.windFromDeg - bearing)} windSpeed={s.conditions.windSpeedMph} />
      </div>
      <div className="list-head">Bearing to target (true)</div>
      <div className="list">
        <NumField label="Bearing" value={bearing} onChange={(v) => setBearing(norm(v ?? 0))} unit="°" digits={0} />
        <div className="field"><input type="range" min={0} max={359} value={bearing} onChange={(e) => setBearing(Number(e.target.value))} /></div>
        <div className="field">
          <Segmented options={quick.map((d) => ({ value: d, label: compassPoint(d) }))} value={quick.includes(bearing) ? bearing : -1} onChange={setBearing} />
        </div>
      </div>
    </Sheet>
  )
}

// ---------- Conditions ----------

function ConditionsCard() {
  const s = useSession()
  const c = s.conditions, a = c.atmosphere
  const [edit, setEdit] = useState(false)
  return (
    <Card>
      <div className="row between">
        <span className="eyebrow">Conditions</span>
        <div className="row" style={{ gap: 4 }}>
          <button className="btn plain" aria-label="Refresh weather" onClick={s.refreshWeather} disabled={s.loadingWeather}>
            <span style={{ width: 20, height: 20, display: 'flex' }}>{Icon.refresh}</span>
          </button>
          <button className="btn plain" aria-label="Edit conditions" onClick={() => setEdit(true)}>
            <span style={{ width: 20, height: 20, display: 'flex' }}>{Icon.sliders}</span>
          </button>
        </div>
      </div>
      <div className="stat-grid">
        <Stat label="Temp" value={`${fmt(a.temperatureF, 0)}°F`} />
        <Stat label="Pressure" value={fmt(a.stationPressureInHg, 2)} detail="inHg station" />
        <Stat label="Humidity" value={`${fmt(a.humidityPercent, 0)}%`} />
        <Stat label="Wind" value={`${fmt(c.windSpeedMph)} mph`} detail={s.weather ? `gust ${fmt(s.weather.windGustMph, 0)}` : undefined} />
        <Stat label="From" value={`${Math.round(norm(c.windFromDeg)) % 360}° ${compassPoint(c.windFromDeg)}`} />
        <Stat label="Density alt" value={`${fmt(densityAltitudeFt(a), 0)} ft`} />
        <Stat label="Incline" value={`${fmt(c.lookAngleDeg, 0)}°`} />
        <Stat label="Coriolis" value={c.applyCoriolis && c.latitude != null ? 'On' : 'Off'} detail={c.latitude != null ? `lat ${fmt(c.latitude, 2)}°` : undefined} />
      </div>
      <div className="small" style={{ color: s.weatherError ? 'var(--accent)' : 'var(--text-2)' }}>
        {s.loadingWeather ? 'Loading weather…'
          : s.weatherError ? `⚠︎ ${s.weatherError}`
          : s.conditionsEdited ? '✋ Manual conditions'
          : s.weather ? `☁︎ Live weather · ${s.weather.fetchedAt.toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' })}`
          : 'Standard atmosphere — waiting for location'}
      </div>
      {edit && <ConditionsEditor onClose={() => setEdit(false)} />}
    </Card>
  )
}

function ConditionsEditor({ onClose }: { onClose: () => void }) {
  const s = useSession()
  const [d, setD] = useState<Conditions>(s.conditions)
  const set = (patch: Partial<Conditions>) => setD((x) => ({ ...x, ...patch }))
  const setAtm = (patch: Partial<Conditions['atmosphere']>) => setD((x) => ({ ...x, atmosphere: { ...x.atmosphere, ...patch } }))
  return (
    <Sheet title="Conditions" onClose={onClose} right={
      <button className="btn plain" style={{ fontWeight: 700 }} onClick={() => {
        s.setConditions({ ...d, shotAzimuthDeg: s.conditions.shotAzimuthDeg }); s.setConditionsEdited(true); onClose()
      }}>Apply</button>}>
      <div>
        <div className="list-head">Atmosphere</div>
        <div className="list">
          <NumField label="Temperature" value={d.atmosphere.temperatureF} onChange={(v) => setAtm({ temperatureF: v ?? 59 })} unit="°F" digits={1} />
          <NumField label="Station pressure" value={d.atmosphere.stationPressureInHg} onChange={(v) => setAtm({ stationPressureInHg: Math.max(v ?? 29.92, 10) })} unit="inHg" digits={2} />
          <NumField label="Humidity" value={d.atmosphere.humidityPercent} onChange={(v) => setAtm({ humidityPercent: Math.min(Math.max(v ?? 0, 0), 100) })} unit="%" digits={0} />
          <div className="field"><label>Density altitude</label><span className="muted num">{fmt(densityAltitudeFt(d.atmosphere), 0)} ft</span></div>
        </div>
      </div>
      <div>
        <div className="list-head">Wind</div>
        <div className="list">
          <NumField label="Wind speed" value={d.windSpeedMph} onChange={(v) => set({ windSpeedMph: Math.max(v ?? 0, 0) })} unit="mph" digits={1} />
          <NumField label="Wind from (true)" value={d.windFromDeg} onChange={(v) => set({ windFromDeg: norm(v ?? 0) })} unit="°" digits={0} />
          <div className="field"><input type="range" min={0} max={355} step={5} value={d.windFromDeg} onChange={(e) => set({ windFromDeg: Number(e.target.value) })} /></div>
          <div className="field"><label>Relative to shot</label><span className="muted">{clockPosition(windRelative(d))} o'clock</span></div>
        </div>
        <div className="list-foot">Forecast wind is measured 10 m above ground. Wind at your position and along the bullet's path is often lighter — adjust to what you observe.</div>
      </div>
      <div>
        <div className="list-head">Shot</div>
        <div className="list">
          <NumField label="Incline angle" value={d.lookAngleDeg} onChange={(v) => set({ lookAngleDeg: Math.min(Math.max(v ?? 0, -60), 60) })} unit="°" digits={0} />
          <div className="field"><label>Apply Coriolis effect</label><input type="checkbox" checked={d.applyCoriolis} onChange={(e) => set({ applyCoriolis: e.target.checked })} style={{ accentColor: 'var(--accent)', width: 22, height: 22 }} /></div>
          <NumField label="Latitude" value={d.latitude} onChange={(v) => set({ latitude: v == null ? null : Math.min(Math.max(v, -90), 90) })} unit="°" digits={2} placeholder="—" allowEmpty />
        </div>
        <div className="list-foot">Incline: positive for uphill, negative for downhill. Coriolis uses your latitude and the shot bearing.</div>
      </div>
      {s.weather && (
        <div className="list">
          <button className="item accent" onClick={() => { s.applyWeather(s.weather!); setD({ ...s.conditions, ...{
            atmosphere: { temperatureF: s.weather!.temperatureF, stationPressureInHg: s.weather!.stationPressureInHg, humidityPercent: s.weather!.humidityPercent },
            windSpeedMph: s.weather!.windSpeedMph, windFromDeg: s.weather!.windFromDeg } }) }}>Reset to live weather</button>
        </div>
      )}
    </Sheet>
  )
}
