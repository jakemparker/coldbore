import { useRef, useState } from 'react'
import { backupFileName, makeBackup, mergeData, parseBackup, summarize } from '../backup'
import { clampMaxRange, MAX_RANGE_PRESETS, useStore, type Data } from '../store'
import { fmt, NumField, Sheet } from '../ui'
import { useSession } from '../session'
import { APP_BRANCH, APP_COMMIT, APP_VERSION, IS_PREVIEW } from '../version'
import { WMM_MODEL } from '../ballistics/wmm'

const LAST_BACKUP = 'eb-last-backup'
const readLastBackup = () => { try { return localStorage.getItem(LAST_BACKUP) } catch { return null } }

function BackupSection() {
  const { data, update } = useStore()
  const fileInput = useRef<HTMLInputElement>(null)
  const [pending, setPending] = useState<Data | null>(null)
  const [message, setMessage] = useState<string | null>(null)
  const [lastBackup, setLastBackup] = useState(readLastBackup)

  const flash = (m: string) => { setMessage(m); setTimeout(() => setMessage(null), 3000) }

  const exportBackup = async () => {
    const now = new Date()
    const file = new File([JSON.stringify(makeBackup(data, now), null, 2)], backupFileName(now), { type: 'application/json' })
    const saved = () => {
      try { localStorage.setItem(LAST_BACKUP, now.toISOString()) } catch { /* ignore */ }
      setLastBackup(now.toISOString())
    }
    try {
      if (navigator.canShare?.({ files: [file] })) {
        await navigator.share({ files: [file], title: 'Elite Ballistics backup' })
        saved()
      } else {
        const a = document.createElement('a')
        a.href = URL.createObjectURL(file); a.download = file.name; a.click()
        setTimeout(() => URL.revokeObjectURL(a.href), 5000)
        saved(); flash('Backup downloaded')
      }
    } catch (e) {
      if ((e as Error).name !== 'AbortError') flash('Couldn’t export the backup')
    }
  }

  const chooseFile = async (f: File | undefined) => {
    if (!f) return
    try { setPending(parseBackup(await f.text())) } catch (e) { flash((e as Error).message) }
    if (fileInput.current) fileInput.current.value = ''
  }

  const apply = (mode: 'add' | 'replace') => {
    if (!pending) return
    if (mode === 'replace' && !confirm('Replace all profiles, equipment and recorded shots on this device with the backup?')) return
    update((d) => (mode === 'replace' ? pending : mergeData(d, pending)))
    flash(mode === 'replace' ? 'Backup restored' : `Added ${summarize(pending)}`)
    setPending(null)
  }

  return (
    <div>
      <div className="list-head">Backup</div>
      <div className="list">
        <button className="item accent" onClick={exportBackup}>⤴︎ Export backup</button>
        <button className="item accent" onClick={() => fileInput.current?.click()}>⤵︎ Import backup</button>
        <div className="field"><label>Last backup</label>
          <span className="muted small">{lastBackup ? new Date(lastBackup).toLocaleDateString([], { dateStyle: 'medium' }) : 'Never'}</span>
        </div>
      </div>
      <div className="list-foot">
        Your profiles and recorded shots are saved only on this device. Export a backup file and keep it in Files, iCloud Drive, Google Drive, or text it to yourself.
        Importing can restore everything or add a friend's profiles to yours.
      </div>
      <input ref={fileInput} type="file" accept="application/json,.json" hidden onChange={(e) => chooseFile(e.target.files?.[0])} />
      {message && <div className="toast">{message}</div>}
      {pending && (
        <Sheet title="Import Backup" onClose={() => setPending(null)}>
          <div className="list"><div className="field"><label>This backup has</label></div>
            <div className="field"><span className="small">{summarize(pending)}</span></div>
          </div>
          <div className="list">
            {pending.profiles.map((p) => <div key={p.id} className="field"><span className="small">{p.name || 'Untitled profile'}</span></div>)}
          </div>
          <div className="list">
            <button className="item accent" style={{ justifyContent: 'center', fontWeight: 650 }} onClick={() => apply('add')}>Add to my data</button>
            <button className="item" style={{ justifyContent: 'center', color: 'var(--danger)' }} onClick={() => apply('replace')}>Replace all my data</button>
          </div>
          <div className="list-foot">“Add” keeps everything you have and adds these as new copies. “Replace” restores this backup exactly, removing what's on this device now.</div>
        </Sheet>
      )}
    </div>
  )
}

const fmtDecl = (d: number) => `${fmt(Math.abs(d), 1)}° ${d >= 0 ? 'E' : 'W'}`

function DeclinationSection() {
  const { data, update } = useStore()
  const { declination, position, refreshWeather } = useSession()
  const s = data.settings
  const set = (patch: Partial<typeof s>) => update((d) => ({ ...d, settings: { ...d.settings, ...patch } }))
  return (
    <div><div className="list-head">Compass</div><div className="list">
      <div className="field"><label>Auto declination</label>
        <input type="checkbox" aria-label="Auto declination" checked={s.autoDeclination}
          onChange={(e) => set({ autoDeclination: e.target.checked })} style={{ accentColor: 'var(--accent)', width: 22, height: 22 }} />
      </div>
      {s.autoDeclination && declination.source === 'auto' && (
        <div className="field"><label>Magnetic declination</label>
          <span className="num" style={{ fontWeight: 600 }}>{fmtDecl(declination.value)}</span>
        </div>
      )}
      {s.autoDeclination && declination.waitingForLocation && (
        <button className="item accent" onClick={refreshWeather}>Waiting for location — tap to retry</button>
      )}
      {(!s.autoDeclination || declination.source === 'manual') && (
        <NumField label={s.autoDeclination ? 'Fallback declination' : 'Magnetic declination'} value={s.declinationDeg}
          onChange={(v) => set({ declinationDeg: Math.min(Math.max(v ?? 0, -30), 30) })} unit="° E" digits={1} />
      )}
    </div><div className="list-foot">
      {s.autoDeclination
        ? declination.source === 'auto'
          ? `Calculated for your location (${fmt(position!.lat, 2)}°, ${fmt(position!.lon, 2)}°) with NOAA's ${WMM_MODEL} magnetic model, so the compass reads true north to match the weather's wind direction.`
          : 'Turns on automatically once location is allowed. Until then the fallback value is used (east positive, west negative).'
        : 'Phone compasses in a browser read magnetic north. Enter your local declination (east positive, west negative) so wind angles line up with true-north weather.'}
    </div></div>
  )
}

export function Settings() {
  const { data, update } = useStore()
  const s = data.settings
  const set = (patch: Partial<typeof s>) => update((d) => ({ ...d, settings: { ...d.settings, ...patch } }))
  const abbr = s.rangeUnit === 'yards' ? 'yd' : 'm'
  return (
    <div className="page">
      <div className="page-head"><h1 className="page-title">Settings</h1></div>
      <div><div className="list-head">Units</div><div className="list">
        <div className="field"><label>Range</label>
          <select value={s.rangeUnit} onChange={(e) => set({ rangeUnit: e.target.value as 'yards' | 'meters' })}>
            <option value="yards">Yards</option><option value="meters">Meters</option>
          </select>
        </div>
        <div className="field"><label>Max range</label>
          <select value={clampMaxRange(s.maxRangeYd)} onChange={(e) => set({ maxRangeYd: clampMaxRange(Number(e.target.value)) })}>
            {MAX_RANGE_PRESETS.map((y) => <option key={y} value={y}>{Math.round(s.rangeUnit === 'yards' ? y : y * 0.9144).toLocaleString()} {abbr}</option>)}
          </select>
        </div>
      </div></div>
      <DeclinationSection />
      <BackupSection />
      <div><div className="list-head">About</div><div className="list">
        <div className="field"><label>App</label><span className="muted">Elite Ballistics (web)</span></div>
        <div className="field"><label>Version</label><span className="muted num">{APP_VERSION}{APP_COMMIT ? ` · ${APP_COMMIT}` : ''}</span></div>
        {IS_PREVIEW && <div className="field"><label>Preview build</label><span className="accent small">{APP_BRANCH}</span></div>}
        <div className="field"><label>Solver</label><span className="muted">Point-mass, RK4</span></div>
        <div className="field"><label>Drag models</label><span className="muted">G1, G7</span></div>
        <div className="field"><label>Weather</label><span className="muted">Open-Meteo</span></div>
      </div><div className="list-foot">Includes spin drift, aerodynamic jump, Coriolis/Eötvös, incline and powder temperature corrections. Your data is saved only on this device. Always confirm your data on paper before shooting at distance.</div></div>
      <div className="list">
        <button className="item" style={{ color: 'var(--danger)', justifyContent: 'center' }} onClick={() => {
          if (confirm('Erase all profiles and equipment on this device?')) { try { localStorage.clear() } catch { /* ignore */ } location.reload() }
        }}>Reset all data</button>
      </div>
    </div>
  )
}
