import { lazy, Suspense, useState } from 'react'
import { huntDisplayName, huntShots, OUTCOMES, outcomeLabel, shooterOf, targetOf, type Hunt, type RecordedShot } from '../shotlog'
import { compassPoint, norm } from '../session'
import { useStore } from '../store'
import { Card, Icon, Segmented, Sheet } from '../ui'
import { distanceText, metersText, PinIcon, ShotDiagram } from './RecordShot'

const ShotMap = lazy(() => import('./ShotMap'))

const time = (iso: string) => new Date(iso).toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' })
const coords = (lat: number, lon: number) => `${lat.toFixed(5)}, ${lon.toFixed(5)}`

/** Hunts, newest first, each with its shots. */
export function ShotLog() {
  const { data } = useStore()
  const [openShot, setOpenShot] = useState<string | null>(null)
  const [renaming, setRenaming] = useState<Hunt | null>(null)
  const hunts = [...data.hunts].sort((a, b) => b.startedAt.localeCompare(a.startedAt))
  const [focusId, setFocusId] = useState<string | null>(null)
  const focused = hunts.find((h) => h.id === focusId) ?? hunts[0]
  const shot = data.shots.find((s) => s.id === openShot)

  return (
    <div className="page">
      <div className="page-head"><h1 className="page-title">Shots</h1></div>
      {hunts.length === 0 && (
        <Card>
          <div className="row" style={{ gap: 10 }}><span className="accent" style={{ display: 'flex' }}>{PinIcon}</span><span className="display" style={{ fontSize: 22 }}>No shots yet</span></div>
          <p className="muted small" style={{ margin: 0 }}>
            Tap Record shot on the Shoot tab right after you fire. It saves where you stood, the bearing and range, and drops a pin where the animal was.
          </p>
        </Card>
      )}
      {focused && (
        <div>
          <Suspense fallback={<div className="shot-map" style={{ height: 300 }} />}>
            <ShotMap shots={data.shots} highlight={huntShots(data, focused.id).map((s) => s.id)} onSelect={setOpenShot} />
          </Suspense>
          <div className="list-foot">Showing {huntDisplayName(focused)}. Tap a pin for details.</div>
        </div>
      )}
      {hunts.map((h) => {
        const shots = huntShots(data, h.id)
        return (
          <div key={h.id}>
            <div className="row between" style={{ margin: '8px 4px 6px' }}>
              <button className="list-head plain-head" onClick={() => setRenaming(h)} aria-label={`Rename ${huntDisplayName(h)}`}>
                {huntDisplayName(h)}
              </button>
              <button className={`btn plain tiny${h.id === focused?.id ? '' : ' dim'}`} style={{ padding: '2px 4px' }}
                onClick={() => { setFocusId(h.id); window.scrollTo({ top: 0, behavior: 'smooth' }) }} aria-pressed={h.id === focused?.id}>
                {shots.length} shot{shots.length === 1 ? '' : 's'}{h.id === focused?.id ? ' · on map' : ' · show on map'}
              </button>
            </div>
            <div className="list">
              {shots.map((s) => (
                <button key={s.id} className="item" onClick={() => setOpenShot(s.id)}>
                  <div className="grow">
                    <div style={{ fontWeight: 600 }}>{metersText(data.settings, s.rangeYd * 0.9144)} at {Math.round(norm(s.bearingDeg)) % 360}° {compassPoint(s.bearingDeg)}</div>
                    <div className="muted small">{time(s.takenAt)}{s.profileName ? ` · ${s.profileName}` : ''}{s.notes ? ` · ${s.notes}` : ''}</div>
                  </div>
                  <span className={`outcome ${s.outcome}`}>{outcomeLabel(s.outcome)}</span>
                  <span className="chev">{Icon.chevron}</span>
                </button>
              ))}
            </div>
          </div>
        )
      })}
      {hunts.length > 0 && (
        <div className="list-foot">Shots taken within 12 hours of the last one join the same hunt. Tap a hunt's name to rename it. Shots are saved only on this device; they're included in backups.</div>
      )}
      {shot && <ShotSheet shot={shot} onClose={() => setOpenShot(null)} />}
      {renaming && <HuntSheet hunt={renaming} onClose={() => setRenaming(null)} />}
    </div>
  )
}

function ShotSheet({ shot, onClose }: { shot: RecordedShot; onClose: () => void }) {
  const { data, update } = useStore()
  const [notes, setNotes] = useState(shot.notes)
  const patch = (p: Partial<RecordedShot>) => update((d) => ({ ...d, shots: d.shots.map((s) => (s.id === shot.id ? { ...s, ...p } : s)) }))
  const close = () => { if (notes.trim() !== shot.notes) patch({ notes: notes.trim() }); onClose() }
  const remove = () => {
    if (!confirm('Delete this shot?')) return
    update((d) => {
      const shots = d.shots.filter((s) => s.id !== shot.id)
      return { ...d, shots, hunts: d.hunts.filter((h) => shots.some((s) => s.huntId === h.id)) }
    })
    onClose()
  }
  const t = targetOf(shot)
  const dest = `${t.latitude.toFixed(6)},${t.longitude.toFixed(6)}`
  const taken = new Date(shot.takenAt)

  return (
    <Sheet title="Shot" onClose={close} left={<span />} right={<button className="btn plain" style={{ fontWeight: 700 }} onClick={close}>Done</button>}>
      <Suspense fallback={<ShotDiagram shooter={shooterOf(shot)} target={t} radiusM={shot.searchRadiusM} />}>
        <ShotMap shots={data.shots.filter((s) => s.huntId === shot.huntId)} highlight={[shot.id]} height={240} />
      </Suspense>
      <div className="row">
        <a className="btn accent-fill grow" href={`https://www.google.com/maps/dir/?api=1&destination=${dest}&travelmode=walking`} target="_blank" rel="noreferrer">Walk to pin</a>
        <button className="btn grow" onClick={() => navigator.clipboard?.writeText(dest)}>Copy coordinates</button>
      </div>
      <div className="list">
        <div className="field"><label>Taken</label><span className="muted">{taken.toLocaleDateString([], { month: 'short', day: 'numeric' })} · {time(shot.takenAt)}</span></div>
        <div className="field"><label>Distance</label><span className="muted num" style={{ textAlign: 'right' }}>{distanceText(data.settings, shot.rangeYd, shot.lookAngleDeg)}</span></div>
        <div className="field"><label>Bearing</label><span className="muted num">{Math.round(norm(shot.bearingDeg)) % 360}° {compassPoint(shot.bearingDeg)}{shot.headingAccuracyDeg == null ? ' (typed)' : ''}</span></div>
        <div className="field"><label>Search radius</label><span className="muted num">about {metersText(data.settings, shot.searchRadiusM)}</span></div>
        <div className="field"><label>Pin</label><span className="muted num small">{coords(t.latitude, t.longitude)}</span></div>
        <div className="field"><label>Shooter</label><span className="muted num small">{coords(shot.shooterLatitude, shot.shooterLongitude)}</span></div>
        {shot.profileName && <div className="field"><label>Profile</label><span className="muted">{shot.profileName}</span></div>}
      </div>
      {!shot.bearingIsTrue && <div className="warn">⚠︎ Recorded on magnetic north, so the pin may be off by your area's declination.</div>}
      <div>
        <div className="list-head">Result</div>
        <div className="list">
          <div className="field"><Segmented options={OUTCOMES} value={shot.outcome} onChange={(outcome) => patch({ outcome })} /></div>
          <div className="field"><textarea aria-label="Notes" placeholder="Notes" value={notes} onChange={(e) => setNotes(e.target.value)} onBlur={() => patch({ notes: notes.trim() })} /></div>
        </div>
      </div>
      <div className="list"><button className="item" style={{ color: 'var(--danger)' }} onClick={remove}>Delete shot</button></div>
    </Sheet>
  )
}

function HuntSheet({ hunt, onClose }: { hunt: Hunt; onClose: () => void }) {
  const { update } = useStore()
  const [name, setName] = useState(hunt.name)
  const save = () => { update((d) => ({ ...d, hunts: d.hunts.map((h) => (h.id === hunt.id ? { ...h, name: name.trim() } : h)) })); onClose() }
  const remove = () => {
    if (!confirm(`Delete “${huntDisplayName(hunt)}” and all its shots?`)) return
    update((d) => ({ ...d, hunts: d.hunts.filter((h) => h.id !== hunt.id), shots: d.shots.filter((s) => s.huntId !== hunt.id) }))
    onClose()
  }
  return (
    <Sheet title="Hunt" onClose={onClose} right={<button className="btn plain" style={{ fontWeight: 700 }} onClick={save}>Save</button>}>
      <div className="list">
        <div className="field">
          <input type="text" className="full" aria-label="Hunt name" placeholder={huntDisplayName({ ...hunt, name: '' })} value={name} onChange={(e) => setName(e.target.value)} />
        </div>
      </div>
      <div className="list"><button className="item" style={{ color: 'var(--danger)' }} onClick={remove}>Delete hunt</button></div>
    </Sheet>
  )
}
