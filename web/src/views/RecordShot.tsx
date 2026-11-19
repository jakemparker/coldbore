import { useState } from 'react'
import { distance, bearing as bearingTo, METERS_PER_YARD, type GeoPoint } from '../geodesy'
import {
  currentHunt, draftSearchRadiusM, draftTarget, groundDistanceM, huntShots, OUTCOMES, recordShot, type ShotDraft, type ShotOutcome,
} from '../shotlog'
import { compassPoint, norm, useSession } from '../session'
import { rangeUnitAbbr, toDisplay, uid, useStore, type Settings } from '../store'
import { Card, fmt, Segmented, Sheet } from '../ui'

/** Shoot-view card: one tap captures position, bearing and range for a shot pin. */
export function RecordShotCard({ profileName, onOpenLog }: { profileName: string; onOpenLog: () => void }) {
  const { data } = useStore()
  const s = useSession()
  const [draft, setDraft] = useState<ShotDraft | null>(null)
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const hunt = currentHunt(data)
  const count = hunt ? huntShots(data, hunt.id).length : 0
  const bearing = s.conditions.shotAzimuthDeg

  const record = async () => {
    setBusy(true); setError(null)
    try { setDraft(await s.captureShot(profileName)) } catch (e) { setError((e as Error).message) } finally { setBusy(false) }
  }

  return (
    <Card>
      <div className="row between">
        <span className="eyebrow">Shot log</span>
        {count > 0 && <button className="btn plain small" style={{ fontWeight: 650 }} onClick={onOpenLog}>{count} shot{count === 1 ? '' : 's'} this hunt</button>}
      </div>
      <button className="btn accent-fill block" disabled={s.recordShotBlocker != null || busy} onClick={record}>
        <span style={{ width: 22, height: 22, display: 'flex' }}>{PinIcon}</span>
        {busy ? 'Getting GPS fix…' : 'Record shot'}
      </button>
      <div className={`small ${s.recordShotBlocker || error ? 'accent' : 'muted'}`}>
        {s.recordShotBlocker ?? error
          ?? `Drops a pin ${fmt(toDisplay(data.settings, s.targetRangeYd), 0)} ${rangeUnitAbbr(data.settings)} away at ${Math.round(norm(bearing)) % 360}° ${compassPoint(bearing)} from where you're standing.`}
      </div>
      {draft && <RecordShotSheet draft={draft} onClose={() => setDraft(null)} onSaved={() => { setDraft(null); onOpenLog() }} />}
    </Card>
  )
}

/** Confirms a shot before saving: pin preview, outcome and notes. */
function RecordShotSheet({ draft, onClose, onSaved }: { draft: ShotDraft; onClose: () => void; onSaved: () => void }) {
  const { data, update } = useStore()
  const [outcome, setOutcome] = useState<ShotOutcome>('unsure')
  const [notes, setNotes] = useState('')
  const target = draftTarget(draft), radius = draftSearchRadiusM(draft)

  const save = () => {
    update((d) => recordShot(d, draft, outcome, notes.trim(), uid).log)
    onSaved()
  }

  return (
    <Sheet title="Record shot" onClose={onClose} right={<button className="btn plain" style={{ fontWeight: 700 }} onClick={save}>Save</button>}>
      <ShotDiagram shooter={draft.shooter} target={target} radiusM={radius} />
      <div className="list">
        <div className="field"><label>Distance</label><span className="muted num">{distanceText(data.settings, draft.rangeYd, draft.lookAngleDeg)}</span></div>
        <div className="field"><label>Bearing</label><span className="muted num">{Math.round(norm(draft.bearingDeg)) % 360}° {compassPoint(draft.bearingDeg)}</span></div>
        <div className="field"><label>Search radius</label><span className="muted num">about {metersText(data.settings, radius)}</span></div>
        <div className="field"><label>GPS accuracy</label><span className="muted num">±{metersText(data.settings, draft.gpsAccuracyM)}</span></div>
      </div>
      {!draft.bearingIsTrue && (
        <div className="warn">⚠︎ Compass is on magnetic north, so the pin may be off by your area's declination.</div>
      )}
      <div>
        <div className="list-head">Result</div>
        <div className="list">
          <div className="field"><Segmented options={OUTCOMES.filter((o) => o.value !== 'recovered')} value={outcome} onChange={setOutcome} /></div>
          <div className="field">
            <textarea aria-label="Notes" placeholder="Notes (e.g. buck quartering away, hair at the stand)" value={notes} onChange={(e) => setNotes(e.target.value)} />
          </div>
        </div>
      </div>
    </Sheet>
  )
}

export function distanceText(settings: Settings, rangeYd: number, lookAngleDeg: number) {
  const unit = rangeUnitAbbr(settings)
  const los = `${fmt(toDisplay(settings, rangeYd), 0)} ${unit}`
  if (Math.abs(lookAngleDeg) < 1) return los
  const ground = fmt(toDisplay(settings, groundDistanceM({ rangeYd, lookAngleDeg }) / METERS_PER_YARD), 0)
  return `${los} (${ground} on the ground, ${Math.round(Math.abs(lookAngleDeg))}° ${lookAngleDeg > 0 ? 'uphill' : 'downhill'})`
}

export const metersText = (settings: Settings, m: number) =>
  `${fmt(toDisplay(settings, m / METERS_PER_YARD), 0)} ${rangeUnitAbbr(settings)}`

/** Top-down sketch of one shot: shooter dot, line of fire, search circle and pin. North is up. */
export function ShotDiagram({ shooter, target, radiusM }: { shooter: GeoPoint; target: GeoPoint; radiusM: number }) {
  const w = 320, h = 180, pad = 22
  const d = distance(shooter, target), b = (bearingTo(shooter, target) * Math.PI) / 180
  const east = d * Math.sin(b), north = d * Math.cos(b)
  const minX = Math.min(0, east - radiusM), maxX = Math.max(0, east + radiusM)
  const minY = Math.min(0, north - radiusM), maxY = Math.max(0, north + radiusM)
  const k = Math.min((w - 2 * pad) / Math.max(maxX - minX, 1), (h - 2 * pad) / Math.max(maxY - minY, 1))
  const ox = (w - (maxX - minX) * k) / 2 - minX * k, oy = (h + (maxY - minY) * k) / 2 + minY * k
  const P = (x: number, y: number) => [ox + x * k, oy - y * k]
  const [sx, sy] = P(0, 0), [tx, ty] = P(east, north)
  return (
    <svg viewBox={`0 0 ${w} ${h}`} width="100%" role="img" aria-label="Shot diagram: shooter, line of fire and search circle"
      style={{ background: 'var(--card-2)', border: '1px solid var(--line)', borderRadius: 'var(--radius)' }}>
      <text x={w - 12} y={20} textAnchor="end" fontSize="11" fontWeight="700" fill="var(--text-2)">N ↑</text>
      <line x1={sx} y1={sy} x2={tx} y2={ty} stroke="var(--accent)" strokeWidth="2" strokeDasharray="6 4" />
      <circle cx={tx} cy={ty} r={Math.max(radiusM * k, 3)} fill="var(--accent-soft)" stroke="var(--accent)" strokeWidth="1.5" />
      <circle cx={sx} cy={sy} r={6} fill="var(--card)" stroke="var(--ink)" strokeWidth="3" />
      <circle cx={tx} cy={ty} r={7} fill="var(--accent)" stroke="#fff" strokeWidth="2" />
      <path d={`M${tx - 3.5} ${ty}h7M${tx} ${ty - 3.5}v7`} stroke="#fff" strokeWidth="1.6" />
    </svg>
  )
}

export const PinIcon = (
  <svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true" fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round">
    <path d="M12 21s-6.5-6-6.5-11a6.5 6.5 0 0 1 13 0c0 5-6.5 11-6.5 11Z" /><circle cx="12" cy="10" r="2.4" />
  </svg>
)
