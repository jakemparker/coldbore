import { useMemo, useState } from 'react'
import { cartridges, compatibleCalibers, rifles, scopes, type CartridgePreset, type RiflePreset, type ScopePreset } from '../data/library'
import { Icon, Sheet } from '../ui'

export type LibraryKind = 'rifle' | 'scope' | 'cartridge'
type Item = RiflePreset | ScopePreset | CartridgePreset

interface Spec<T> {
  title: string; items: T[]; section: (t: T) => string; name: (t: T) => string; detail: (t: T) => string
  drill?: (t: T) => string; drillName?: (t: T) => string; customLabel: string; onlyPreferred?: boolean
}

const specs = {
  rifle: {
    title: 'Rifle Library', items: rifles, section: (r: RiflePreset) => r.manufacturer, name: (r: RiflePreset) => `${r.model} · ${r.caliber}`,
    detail: (r: RiflePreset) => `${r.barrelLengthIn}" barrel · 1:${r.twistRateIn} twist`, drill: (r: RiflePreset) => r.model,
    drillName: (r: RiflePreset) => r.caliber, customLabel: 'Enter a custom rifle',
  } as Spec<RiflePreset>,
  scope: {
    title: 'Scope Library', items: scopes, section: (s: ScopePreset) => s.manufacturer, name: (s: ScopePreset) => `${s.model} ${s.magnification}`,
    detail: (s: ScopePreset) => `${s.unit} · ${s.clickValue} per click${s.elevationTravel > 0 ? ` · ${s.elevationTravel} ${s.unit === 'MOA' ? 'MOA' : 'mil'} travel` : ''}`,
    customLabel: 'Enter a custom scope',
  } as Spec<ScopePreset>,
  cartridge: {
    title: 'Ammo Library', items: cartridges, section: (c: CartridgePreset) => c.caliber,
    name: (c: CartridgePreset) => `${c.manufacturer} ${c.weightGr} gr ${c.bullet}`,
    detail: (c: CartridgePreset) => `${c.dragModel} ${c.bc} · ${c.velocityFps.toLocaleString()} fps · ${c.line}`,
    customLabel: 'Enter a custom load', onlyPreferred: true,
  } as Spec<CartridgePreset>,
}

/** Searchable presets. `onPick(null)` means "custom". */
export function LibrarySheet({ kind, preferredCaliber, onPick, onClose }: {
  kind: LibraryKind; preferredCaliber?: string; onPick: (item: Item | null) => void; onClose: () => void
}) {
  const spec = specs[kind] as Spec<Item>
  const [search, setSearch] = useState('')
  const [showAll, setShowAll] = useState(false)
  const [drillInto, setDrillInto] = useState<{ title: string; items: Item[] } | null>(null)
  const preferred = preferredCaliber ? compatibleCalibers(preferredCaliber) : []

  const matches = (it: Item) => {
    const hay = `${spec.section(it)} ${spec.name(it)} ${spec.detail(it)}`.toLowerCase().replace(/-/g, '')
    return search.toLowerCase().replace(/-/g, '').split(/\s+/).filter(Boolean).every((w) => hay.includes(w))
  }
  const filtering = !!spec.onlyPreferred && !showAll && !search && spec.items.some((i) => preferred.includes(spec.section(i)))

  const groups = useMemo(() => {
    let list = search ? spec.items.filter(matches) : spec.items
    if (filtering) list = list.filter((i) => preferred.includes(spec.section(i)))
    const map = new Map<string, Item[]>()
    for (const it of list) map.set(spec.section(it), [...(map.get(spec.section(it)) ?? []), it])
    return [...map.entries()].sort(([a], [b]) => {
      const ia = preferred.indexOf(a), ib = preferred.indexOf(b)
      if (ia !== ib) return (ia < 0 ? 1e9 : ia) - (ib < 0 ? 1e9 : ib)
      return a.localeCompare(b, undefined, { numeric: true })
    })
  }, [search, filtering, kind])

  const row = (it: Item, title: string, key: string) => (
    <button key={key} className="item" onClick={() => onPick(it)} style={{ flexDirection: 'column', alignItems: 'flex-start', gap: 2 }}>
      <span>{title}</span><span className="muted small">{spec.detail(it)}</span>
    </button>
  )

  if (drillInto) {
    return (
      <Sheet title={drillInto.title} onClose={onClose} left={<button className="btn plain" onClick={() => setDrillInto(null)}>‹ Back</button>}>
        <div className="list">{drillInto.items.map((it, i) => row(it, spec.drillName!(it), String(i)))}</div>
      </Sheet>
    )
  }

  return (
    <Sheet title={spec.title} onClose={onClose}>
      <input className="search" type="search" placeholder="Search make, model, caliber" value={search} onChange={(e) => setSearch(e.target.value)} />
      {!search && (
        <div>
          <div className="list"><button className="item accent" onClick={() => onPick(null)}>✎ {spec.customLabel}</button></div>
          <div className="list-foot">Presets fill in published specs. Check twist rate, sight height and velocity against your own gear.</div>
        </div>
      )}
      {groups.map(([section, items]) => {
        let body
        if (spec.drill && !search) {
          const sub = new Map<string, Item[]>()
          for (const it of items) sub.set(spec.drill(it), [...(sub.get(spec.drill(it)) ?? []), it])
          body = [...sub.entries()].sort(([a], [b]) => a.localeCompare(b, undefined, { numeric: true })).map(([model, list]) => (
            <button key={model} className="item" onClick={() => setDrillInto({ title: `${section} ${model}`, items: list })}>
              <span className="grow" style={{ display: 'flex', flexDirection: 'column' }}>
                <span>{model}</span><span className="muted small">{list.length} caliber{list.length === 1 ? '' : 's'}</span>
              </span>
              <span className="chev">{Icon.chevron}</span>
            </button>
          ))
        } else body = items.map((it, i) => row(it, spec.name(it), String(i)))
        return (
          <div key={section}>
            <div className="list-head">{preferred.includes(section) ? `${section} · fits your rifle` : section}</div>
            <div className="list">{body}</div>
          </div>
        )
      })}
      {filtering && <div className="list"><button className="item accent" onClick={() => setShowAll(true)}>Show all calibers</button></div>}
      {!groups.length && <p className="muted small" style={{ textAlign: 'center' }}>No matches.</p>}
    </Sheet>
  )
}
