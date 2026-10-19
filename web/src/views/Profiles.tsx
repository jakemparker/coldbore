import { useState } from 'react'
import type { CartridgePreset, RiflePreset, ScopePreset } from '../data/library'
import {
  displayCartridge, displayRifle, displayScope, newCartridge, newProfile, newRifle, newScope, profileName, profileParts,
  rangeUnitAbbr, toDisplay, toYards, useStore,
} from '../store'
import { fmt, Icon, NumField, Sheet, TextField } from '../ui'
import { LibrarySheet, type LibraryKind } from './Library'

export function Profiles() {
  const { data, update } = useStore()
  const [editing, setEditing] = useState<string | null>(null)
  const add = () => {
    const p = newProfile()
    update((d) => ({ ...d, profiles: [...d.profiles, p] }))
    setEditing(p.id)
  }
  return (
    <div className="page">
      <div className="page-head">
        <h1 className="page-title">Profiles</h1>
        <button className="icon-btn" aria-label="Add profile" onClick={add}><span style={{ width: 20, height: 20, display: 'flex' }}>{Icon.plus}</span></button>
      </div>
      {data.profiles.length ? (
        <div className="list">
          {data.profiles.map((p) => {
            const { rifle, scope, cartridge } = profileParts(data, p)
            return (
              <button key={p.id} className="item" onClick={() => setEditing(p.id)}>
                <span className="grow" style={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
                  <span className="title">{profileName(data, p)}</span>
                  <span className="muted small">{[rifle && displayRifle(rifle), scope && displayScope(scope), cartridge && displayCartridge(cartridge)].map((x) => x ?? '—').join(' · ')}</span>
                  <span className="muted tiny">Zero {fmt(toDisplay(data.settings, p.zeroRangeYd), 0)} {rangeUnitAbbr(data.settings)}</span>
                </span>
                {p.id === data.activeProfileId && <span className="accent" style={{ fontSize: 20 }}>✓</span>}
              </button>
            )
          })}
        </div>
      ) : <p className="muted small" style={{ textAlign: 'center' }}>A profile combines a rifle, scope and cartridge with your zero.</p>}
      {editing && <ProfileEditor id={editing} onClose={() => setEditing(null)} />}
    </div>
  )
}

function ProfileEditor({ id, onClose }: { id: string; onClose: () => void }) {
  const { data, update } = useStore()
  const [library, setLibrary] = useState<LibraryKind | null>(null)
  const p = data.profiles.find((x) => x.id === id)
  if (!p) return null
  const patch = (x: object) => update((d) => ({ ...d, profiles: d.profiles.map((q) => (q.id === id ? { ...q, ...x } : q)) }))
  const { rifle } = profileParts(data, p)
  const s = data.settings

  const pick = (kind: LibraryKind, preset: unknown) => {
    if (kind === 'rifle') { const r = newRifle((preset as RiflePreset) ?? undefined); update((d) => ({ ...d, rifles: [...d.rifles, r], profiles: d.profiles.map((q) => q.id === id ? { ...q, rifleId: r.id } : q) })) }
    if (kind === 'scope') { const sc = newScope((preset as ScopePreset) ?? undefined); update((d) => ({ ...d, scopes: [...d.scopes, sc], profiles: d.profiles.map((q) => q.id === id ? { ...q, scopeId: sc.id } : q) })) }
    if (kind === 'cartridge') { const c = newCartridge((preset as CartridgePreset) ?? undefined); update((d) => ({ ...d, cartridges: [...d.cartridges, c], profiles: d.profiles.map((q) => q.id === id ? { ...q, cartridgeId: c.id } : q) })) }
    setLibrary(null)
  }
  const remove = () => {
    if (!confirm('Delete this profile? Its equipment stays in Equipment.')) return
    update((d) => {
      const profiles = d.profiles.filter((q) => q.id !== id)
      return { ...d, profiles, activeProfileId: d.activeProfileId === id ? profiles[0]?.id ?? null : d.activeProfileId }
    })
    onClose()
  }
  const select = (label: string, value: string | null, options: { id: string; name: string }[], key: string) => (
    <div className="field"><label>{label}</label>
      <select value={value ?? ''} onChange={(e) => patch({ [key]: e.target.value || null })}>
        <option value="">None</option>
        {options.map((o) => <option key={o.id} value={o.id}>{o.name}</option>)}
      </select>
    </div>
  )

  return (
    <Sheet title={p.name || 'New Profile'} onClose={onClose}
      left={<button className="btn plain" style={{ color: 'var(--danger)' }} onClick={remove}>Delete</button>}
      right={<button className="btn plain" style={{ fontWeight: 700 }} onClick={onClose}>Done</button>}>
      <div className="list"><TextField value={p.name} onChange={(v) => patch({ name: v })} placeholder="Profile name (e.g. 6.5 CM Elk)" /></div>
      <div><div className="list-head">Setup</div><div className="list">
        {select('Rifle', p.rifleId, data.rifles.map((r) => ({ id: r.id, name: displayRifle(r) })), 'rifleId')}
        {select('Scope', p.scopeId, data.scopes.map((x) => ({ id: x.id, name: displayScope(x) })), 'scopeId')}
        {select('Cartridge', p.cartridgeId, data.cartridges.map((c) => ({ id: c.id, name: displayCartridge(c) })), 'cartridgeId')}
      </div></div>
      <div><div className="list">
        <button className="item accent" onClick={() => setLibrary('rifle')}>＋ Add rifle from library</button>
        <button className="item accent" onClick={() => setLibrary('scope')}>＋ Add scope from library</button>
        <button className="item accent" onClick={() => setLibrary('cartridge')}>＋ Add ammo from library</button>
      </div><div className="list-foot">Pick a factory model to fill in its specs automatically, or enter your own.</div></div>
      <div><div className="list-head">Zero</div><div className="list">
        <NumField label="Zero range" value={Math.round(toDisplay(s, p.zeroRangeYd))} onChange={(v) => patch({ zeroRangeYd: Math.max(toYards(s, v ?? 100), 10) })} unit={rangeUnitAbbr(s)} digits={0} />
        <NumField label="Zero temperature" value={p.zeroTempF} onChange={(v) => patch({ zeroTempF: v ?? 59 })} unit="°F" digits={0} />
        <NumField label="Zero pressure" value={p.zeroPressureInHg} onChange={(v) => patch({ zeroPressureInHg: Math.max(v ?? 29.92, 10) })} unit="inHg" digits={2} />
        <NumField label="Zero humidity" value={p.zeroHumidityPercent} onChange={(v) => patch({ zeroHumidityPercent: Math.min(Math.max(v ?? 0, 0), 100) })} unit="%" digits={0} />
      </div><div className="list-foot">Conditions when you confirmed your zero. Defaults are standard atmosphere.</div></div>
      <div><div className="list-head">Muzzle velocity</div><div className="list">
        <NumField label="Measured MV" value={p.measuredMvFps} allowEmpty
          placeholder={profileParts(data, p).cartridge ? String(profileParts(data, p).cartridge!.muzzleVelocityFps) : '—'}
          onChange={(v) => patch({ measuredMvFps: v && v > 0 ? v : null })} unit="fps" digits={0} />
      </div><div className="list-foot">Chronograph velocity from this rifle. Leave blank to use the cartridge's listed velocity.</div></div>
      <div className="list"><button className="item accent" style={{ justifyContent: 'center', fontWeight: 650 }}
        onClick={() => { update((d) => ({ ...d, activeProfileId: id })); onClose() }}>Use this profile</button></div>
      {library && <LibrarySheet kind={library} preferredCaliber={library === 'cartridge' ? rifle?.caliber : undefined}
        onPick={(it) => pick(library, it)} onClose={() => setLibrary(null)} />}
    </Sheet>
  )
}
