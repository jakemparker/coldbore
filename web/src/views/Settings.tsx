import { clampMaxRange, MAX_RANGE_PRESETS, useStore } from '../store'
import { NumField } from '../ui'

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
      <div><div className="list-head">Compass</div><div className="list">
        <NumField label="Magnetic declination" value={s.declinationDeg} onChange={(v) => set({ declinationDeg: Math.min(Math.max(v ?? 0, -30), 30) })} unit="° E" digits={1} />
      </div><div className="list-foot">Phone compasses in a browser read magnetic north. Enter your local declination (east positive) so wind angles line up with true-north weather. Montana ≈ 12°E, Pennsylvania ≈ −11° (W). Look yours up at ngdc.noaa.gov/geomag.</div></div>
      <div><div className="list-head">About</div><div className="list">
        <div className="field"><label>App</label><span className="muted">Elite Ballistics (web)</span></div>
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
