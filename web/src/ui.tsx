import { useEffect, useState, type ReactNode } from 'react'
import { createPortal } from 'react-dom'
import { Icons } from './icons'

export const fmt = (n: number, digits = 1) =>
  Number.isFinite(n) ? n.toLocaleString(undefined, { minimumFractionDigits: digits, maximumFractionDigits: digits }) : '—'

export function Card({ children, className = '' }: { children: ReactNode; className?: string }) {
  return <section className={`card ${className}`}>{children}</section>
}

export function Stat({ label, value, detail }: { label: string; value: ReactNode; detail?: ReactNode }) {
  return (
    <div className="stat">
      <div className="label">{label}</div>
      <div className="value">{value}</div>
      {detail != null && <div className="detail">{detail}</div>}
    </div>
  )
}

/** Numeric input that edits as text and commits a valid number on blur/Enter. */
export function NumberInput({ value, onChange, digits = 3, placeholder, className, allowEmpty, ariaLabel }: {
  value: number | null; onChange: (v: number | null) => void; digits?: number; placeholder?: string
  className?: string; allowEmpty?: boolean; ariaLabel?: string
}) {
  const shown = value == null ? '' : String(Number(value.toFixed(digits)))
  const [text, setText] = useState(shown)
  const [editing, setEditing] = useState(false)
  useEffect(() => { if (!editing) setText(shown) }, [shown, editing])
  const commit = () => {
    setEditing(false)
    const t = text.trim()
    if (t === '' && allowEmpty) return onChange(null)
    const n = parseFloat(t.replace(',', '.'))
    if (Number.isFinite(n)) onChange(n)
    else setText(shown)
  }
  return (
    <input
      aria-label={ariaLabel}
      className={className}
      inputMode="decimal"
      enterKeyHint="done"
      placeholder={placeholder}
      value={editing ? text : shown}
      onFocus={(e) => { setEditing(true); setText(shown); requestAnimationFrame(() => e.target.select()) }}
      onChange={(e) => setText(e.target.value.replace(/[^0-9.,-]/g, ''))}
      onBlur={commit}
      onKeyDown={(e) => { if (e.key === 'Enter') (e.target as HTMLInputElement).blur() }}
    />
  )
}

export function NumField({ label, value, onChange, unit, digits = 3, placeholder, allowEmpty }: {
  label: string; value: number | null; onChange: (v: number | null) => void; unit?: string; digits?: number; placeholder?: string; allowEmpty?: boolean
}) {
  return (
    <div className="field">
      <label>{label}</label>
      <NumberInput ariaLabel={label} value={value} onChange={onChange} digits={digits} placeholder={placeholder} allowEmpty={allowEmpty} />
      {unit && <span className="unit">{unit}</span>}
    </div>
  )
}

export function TextField({ label, value, onChange, placeholder }: { label?: string; value: string; onChange: (v: string) => void; placeholder?: string }) {
  return (
    <div className="field">
      {label && <label>{label}</label>}
      <input type="text" className={label ? undefined : 'full'} value={value} placeholder={placeholder ?? label} onChange={(e) => onChange(e.target.value)} />
    </div>
  )
}

export function Segmented<T extends string | number | boolean>({ options, value, onChange }: {
  options: { value: T; label: string }[]; value: T; onChange: (v: T) => void
}) {
  return (
    <div className="seg" role="tablist">
      {options.map((o) => (
        <button key={String(o.value)} className={o.value === value ? 'on' : ''} onClick={() => onChange(o.value)} role="tab" aria-selected={o.value === value}>
          {o.label}
        </button>
      ))}
    </div>
  )
}

export function Sheet({ title, onClose, left, right, children }: {
  title: string; onClose: () => void; left?: ReactNode; right?: ReactNode; children: ReactNode
}) {
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && onClose()
    window.addEventListener('keydown', onKey)
    const prev = document.body.style.overflow
    document.body.style.overflow = 'hidden'
    return () => { window.removeEventListener('keydown', onKey); document.body.style.overflow = prev }
  }, [onClose])
  return createPortal(
    <div className="sheet-backdrop" onClick={onClose}>
      <div className="sheet" role="dialog" aria-label={title} onClick={(e) => e.stopPropagation()}>
        <div className="sheet-head">
          <div className="left">{left ?? <button className="btn plain" onClick={onClose}>Cancel</button>}</div>
          <h2>{title}</h2>
          <div className="right">{right}</div>
        </div>
        <div className="sheet-body">{children}</div>
      </div>
    </div>,
    document.body,
  )
}

export const Icon = {
  scope: Icons.scope(), stack: Icons.stack(), tools: Icons.tools(), gear: Icons.gear(),
  table: Icons.table(22), share: Icons.share(20), plus: Icons.plus(20), refresh: Icons.refresh(20),
  sliders: Icons.sliders(20), chevron: Icons.chevron(), updown: Icons.updown(18),
}
