import { useState } from 'react'
import { parseMagnification, reticle, RETICLES } from '../ballistics/bdc'
import type { CartridgePreset, RiflePreset, ScopePreset } from '../data/library'
import {
  cartridgeSummary, displayCartridge, displayRifle, displayScope, newCartridge, newRifle, newScope, rifleSummary, scopeSummary,
  useStore, type Cartridge, type Data, type Rifle, type Scope,
} from '../store'
import { Icon, NumField, Segmented, Sheet, TextField } from '../ui'
import { LibrarySheet, type LibraryKind } from './Library'

type Kind = 'rifles' | 'scopes' | 'cartridges'
const kindToLib: Record<Kind, LibraryKind> = { rifles: 'rifle', scopes: 'scope', cartridges: 'cartridge' }

export function Equipment() {
  const { data, update } = useStore()
  const [kind, setKind] = useState<Kind>('rifles')
  const [library, setLibrary] = useState(false)
  const [editing, setEditing] = useState<{ kind: Kind; id: string } | null>(null)

  const items: { id: string; title: string; detail: string }[] =
    kind === 'rifles' ? data.rifles.map((r) => ({ id: r.id, title: displayRifle(r), detail: rifleSummary(r) }))
      : kind === 'scopes' ? data.scopes.map((s) => ({ id: s.id, title: displayScope(s), detail: scopeSummary(s) }))
      : data.cartridges.map((c) => ({ id: c.id, title: displayCartridge(c), detail: cartridgeSummary(c) }))

  const add = (preset: unknown) => {
    const item = kind === 'rifles' ? newRifle((preset as RiflePreset) ?? undefined)
      : kind === 'scopes' ? newScope((preset as ScopePreset) ?? undefined)
      : newCartridge((preset as CartridgePreset) ?? undefined)
    update((d) => ({ ...d, [kind]: [...d[kind], item] }))
    setLibrary(false)
    setEditing({ kind, id: item.id })
  }

  return (
    <div className="page">
      <div className="page-head">
        <h1 className="page-title">Equipment</h1>
        <button className="icon-btn" aria-label="Add" onClick={() => setLibrary(true)}><span style={{ width: 20, height: 20, display: 'flex' }}>{Icon.plus}</span></button>
      </div>
      <Segmented options={[{ value: 'rifles', label: 'Rifles' }, { value: 'scopes', label: 'Scopes' }, { value: 'cartridges', label: 'Cartridges' }]} value={kind} onChange={setKind} />
      {items.length ? (
        <div className="list">
          {items.map((i) => (
            <button key={i.id} className="item" onClick={() => setEditing({ kind, id: i.id })}>
              <span className="grow" style={{ display: 'flex', flexDirection: 'column' }}>
                <span className="title">{i.title}</span><span className="muted small">{i.detail}</span>
              </span>
              <span className="chev">{Icon.chevron}</span>
            </button>
          ))}
        </div>
      ) : <p className="muted small" style={{ textAlign: 'center' }}>Nothing here yet — tap + to add from the library.</p>}

      {library && <LibrarySheet kind={kindToLib[kind]} onPick={add} onClose={() => setLibrary(false)} />}
      {editing && <EquipmentEditor kind={editing.kind} id={editing.id} onClose={() => setEditing(null)} />}
    </div>
  )
}

function usageCount(d: Data, kind: Kind, id: string) {
  const key = kind === 'rifles' ? 'rifleId' : kind === 'scopes' ? 'scopeId' : 'cartridgeId'
  return d.profiles.filter((p) => p[key] === id).length
}

export function EquipmentEditor({ kind, id, onClose }: { kind: Kind; id: string; onClose: () => void }) {
  const { data, update } = useStore()
  const item = (data[kind] as { id: string }[]).find((x) => x.id === id)
  if (!item) return null
  const patch = (p: object) => update((d) => ({ ...d, [kind]: (d[kind] as { id: string }[]).map((x) => (x.id === id ? { ...x, ...p } : x)) }))
  const remove = () => {
    const used = usageCount(data, kind, id)
    if (!confirm(used ? `Used by ${used} profile${used === 1 ? '' : 's'}. Delete anyway?` : 'Delete this item?')) return
    const key = kind === 'rifles' ? 'rifleId' : kind === 'scopes' ? 'scopeId' : 'cartridgeId'
    update((d) => ({
      ...d,
      [kind]: (d[kind] as { id: string }[]).filter((x) => x.id !== id),
      profiles: d.profiles.map((p) => (p[key] === id ? { ...p, [key]: null } : p)),
    }))
    onClose()
  }
  const done = <button className="btn plain" style={{ fontWeight: 700 }} onClick={onClose}>Done</button>
  const left = <button className="btn plain" style={{ color: 'var(--danger)' }} onClick={remove}>Delete</button>

  if (kind === 'rifles') {
    const r = item as Rifle
    return (
      <Sheet title={displayRifle(r)} onClose={onClose} left={left} right={done}>
        <div><div className="list-head">Rifle</div><div className="list">
          <TextField label="Name" value={r.name} onChange={(v) => patch({ name: v })} placeholder="Optional" />
          <TextField label="Manufacturer" value={r.manufacturer} onChange={(v) => patch({ manufacturer: v })} />
          <TextField label="Model" value={r.model} onChange={(v) => patch({ model: v })} />
          <TextField label="Caliber" value={r.caliber} onChange={(v) => patch({ caliber: v })} />
        </div></div>
        <div><div className="list-head">Barrel</div><div className="list">
          <NumField label="Barrel length" value={r.barrelLengthIn} onChange={(v) => patch({ barrelLengthIn: Math.max(v ?? 24, 1) })} unit="in" digits={1} />
          <NumField label="Twist rate 1:" value={r.twistRateIn} onChange={(v) => patch({ twistRateIn: Math.max(v ?? 10, 1) })} unit="in" digits={2} />
          <div className="field"><label>Twist direction</label>
            <div style={{ width: 160 }}><Segmented options={[{ value: true, label: 'Right' }, { value: false, label: 'Left' }]} value={r.twistRightHand} onChange={(v) => patch({ twistRightHand: v })} /></div>
          </div>
        </div><div className="list-foot">Twist rate and direction drive spin drift and stability.</div></div>
        <Notes value={r.notes} onChange={(v) => patch({ notes: v })} />
      </Sheet>
    )
  }

  if (kind === 'scopes') {
    const s = item as Scope
    const top = parseMagnification(s.magnification)?.max
    const ul = s.unit === 'MOA' ? 'MOA' : 'mil'
    return (
      <Sheet title={displayScope(s)} onClose={onClose} left={left} right={done}>
        <div><div className="list-head">Scope</div><div className="list">
          <TextField label="Name" value={s.name} onChange={(v) => patch({ name: v })} placeholder="Optional" />
          <TextField label="Manufacturer" value={s.manufacturer} onChange={(v) => patch({ manufacturer: v })} />
          <TextField label="Model" value={s.model} onChange={(v) => patch({ model: v })} />
          <TextField label="Magnification" value={s.magnification} onChange={(v) => patch({ magnification: v })} placeholder="e.g. 4-12x40" />
          <TextField label="Reticle" value={s.reticle} onChange={(v) => patch({ reticle: v })} />
        </div></div>
        <div><div className="list-head">Turrets</div><div className="list">
          <div className="field"><label>Turret units</label>
            <div style={{ width: 160 }}><Segmented options={[{ value: 'MOA' as const, label: 'MOA' }, { value: 'MRAD' as const, label: 'MRAD' }]} value={s.unit}
              onChange={(u) => patch({ unit: u, clickValue: u === 'MRAD' ? 0.1 : 0.25 })} /></div>
          </div>
          <NumField label="Click value" value={s.clickValue} onChange={(v) => patch({ clickValue: v && v > 0 ? v : s.clickValue })} unit={ul} digits={3} />
          <NumField label="Max elevation" value={s.maxElevation} onChange={(v) => patch({ maxElevation: Math.max(v ?? 0, 0) })} unit={ul} digits={1} />
        </div><div className="list-foot">Max elevation is usable travel above your zero. Leave 0 if unknown.</div></div>
        <div><div className="list-head">BDC reticle</div><div className="list">
          <div className="field"><label>Holdover reticle</label>
            <select value={s.bdc} onChange={(e) => patch({ bdc: e.target.value })}>
              {RETICLES.map((r) => <option key={r.id} value={r.id}>{r.name}</option>)}
            </select>
          </div>
          {s.bdc && !reticle(s.bdc).ffp && <NumField label="Marks true at" value={s.bdcCalibratedMagnification} onChange={(v) => patch({ bdcCalibratedMagnification: Math.max(v ?? 0, 0) })} unit="x" digits={1} />}
        </div><div className="list-foot">Second focal plane marks are only true at one power, usually the highest. 0 uses the top of the magnification range{top ? ` (${top}x)` : ''}.{s.bdc && reticle(s.bdc).ffp ? ' This reticle is first focal plane, so its marks are true at every power.' : ''}</div></div>
        <div><div className="list">
          <NumField label="Sight height" value={s.sightHeightIn} onChange={(v) => patch({ sightHeightIn: Math.max(v ?? 1.5, 0) })} unit="in" digits={2} />
        </div><div className="list-foot">Center of bore to center of scope, as mounted.</div></div>
        <Notes value={s.notes} onChange={(v) => patch({ notes: v })} />
      </Sheet>
    )
  }

  const c = item as Cartridge
  return (
    <Sheet title={displayCartridge(c)} onClose={onClose} left={left} right={done}>
      <div><div className="list-head">Cartridge</div><div className="list">
        <TextField label="Name" value={c.name} onChange={(v) => patch({ name: v })} placeholder="Optional" />
        <TextField label="Manufacturer" value={c.manufacturer} onChange={(v) => patch({ manufacturer: v })} />
        <TextField label="Caliber" value={c.caliber} onChange={(v) => patch({ caliber: v })} placeholder="e.g. .308 Win" />
        <TextField label="Bullet" value={c.bulletName} onChange={(v) => patch({ bulletName: v })} placeholder="e.g. ELD-X" />
      </div></div>
      <div><div className="list-head">Bullet</div><div className="list">
        <NumField label="Weight" value={c.bulletWeightGr} onChange={(v) => patch({ bulletWeightGr: Math.max(v ?? 150, 1) })} unit="gr" digits={1} />
        <NumField label="Diameter" value={c.bulletDiameterIn} onChange={(v) => patch({ bulletDiameterIn: Math.max(v ?? 0.308, 0.1) })} unit="in" digits={3} />
        <NumField label="Length" value={c.bulletLengthIn} onChange={(v) => patch({ bulletLengthIn: Math.max(v ?? 0, 0) })} unit="in" digits={3} />
      </div><div className="list-foot">Bullet length enables spin drift and stability. Leave 0 to skip.</div></div>
      <div><div className="list-head">Ballistic coefficient</div><div className="list">
        <div className="field"><label>Drag model</label>
          <div style={{ width: 140 }}><Segmented options={[{ value: 'G1' as const, label: 'G1' }, { value: 'G7' as const, label: 'G7' }]} value={c.dragModel} onChange={(v) => patch({ dragModel: v })} /></div>
        </div>
        <NumField label="Ballistic coefficient" value={c.bc} onChange={(v) => patch({ bc: v && v > 0 ? v : c.bc })} digits={3} />
      </div><div className="list-foot">G7 is more accurate for long-range boat-tail bullets; use G1 if that's all the manufacturer publishes.</div></div>
      <div><div className="list-head">Velocity</div><div className="list">
        <NumField label="Muzzle velocity" value={c.muzzleVelocityFps} onChange={(v) => patch({ muzzleVelocityFps: v && v > 0 ? v : c.muzzleVelocityFps })} unit="fps" digits={0} />
        <NumField label="At temperature" value={c.mvReferenceTempF} onChange={(v) => patch({ mvReferenceTempF: v ?? 59 })} unit="°F" digits={0} />
        <NumField label="Temp sensitivity" value={c.mvTempSensitivity} onChange={(v) => patch({ mvTempSensitivity: v ?? 0 })} unit="fps/°F" digits={2} />
      </div><div className="list-foot">Velocity changes with powder temperature. Typical values are 0.5–1.5 fps per °F; 0 disables the correction.</div></div>
      <Notes value={c.notes} onChange={(v) => patch({ notes: v })} />
    </Sheet>
  )
}

function Notes({ value, onChange }: { value: string; onChange: (v: string) => void }) {
  return (
    <div><div className="list-head">Notes</div><div className="list">
      <div className="field"><textarea aria-label="Notes" value={value} onChange={(e) => onChange(e.target.value)} /></div>
    </div></div>
  )
}
