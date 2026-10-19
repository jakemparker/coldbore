import { useEffect, useState, type ReactNode } from 'react'
import { createPortal } from 'react-dom'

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
  scope: <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8"><circle cx="12" cy="12" r="8"/><path d="M12 2v5M12 17v5M2 12h5M17 12h5"/></svg>,
  stack: <svg viewBox="0 0 24 24" fill="currentColor"><rect x="4" y="8" width="16" height="12" rx="3"/><rect x="6" y="5" width="12" height="2" rx="1"/><rect x="8" y="2.5" width="8" height="1.6" rx=".8"/></svg>,
  tools: <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round"><path d="M14.7 6.3a4 4 0 0 0 5 5L12 19a2.1 2.1 0 0 1-3-3z"/><path d="M5 5l4 4M3.5 6.5l3-3 2 2-3 3z"/></svg>,
  gear: <svg viewBox="0 0 24 24" fill="currentColor"><path d="M12 8.5a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7Zm8.6 5-1.8-.6a7 7 0 0 0 0-1.8l1.8-.6-.9-2.3-1.8.6a7 7 0 0 0-1.3-1.3l.6-1.8-2.3-.9-.6 1.8a7 7 0 0 0-1.8 0l-.6-1.8-2.3.9.6 1.8a7 7 0 0 0-1.3 1.3l-1.8-.6-.9 2.3 1.8.6a7 7 0 0 0 0 1.8l-1.8.6.9 2.3 1.8-.6a7 7 0 0 0 1.3 1.3l-.6 1.8 2.3.9.6-1.8a7 7 0 0 0 1.8 0l.6 1.8 2.3-.9-.6-1.8a7 7 0 0 0 1.3-1.3l1.8.6Z"/></svg>,
  table: <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8"><rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3 10h18M3 14.5h18M9 5v14M15 5v14"/></svg>,
  share: <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round"><path d="M12 15V3M7.5 7.5 12 3l4.5 4.5"/><path d="M5 11v8a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-8"/></svg>,
  plus: <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round"><path d="M12 5v14M5 12h14"/></svg>,
  refresh: <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round"><path d="M20 12a8 8 0 1 1-2.3-5.7M20 4v5h-5"/></svg>,
  sliders: <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round"><path d="M4 7h10M18 7h2M4 17h4M12 17h8"/><circle cx="16" cy="7" r="2"/><circle cx="10" cy="17" r="2"/></svg>,
  chevron: <svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round"><path d="m9 6 6 6-6 6"/></svg>,
  updown: <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round"><path d="m8 9 4-4 4 4M8 15l4 4 4-4"/></svg>,
}
