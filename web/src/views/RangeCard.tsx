import { useMemo, useState } from 'react'
import { densityAltitudeFt, elevation, unitLabel, windage, type AngularUnit, type TrajectoryPoint } from '../ballistics/solver'
import {
  cartridgeSummary, clampMaxRange, clickStep, displayCartridge, displayRifle, displayScope, profileName, profileParts,
  rangeUnitAbbr, rifleSummary, scopeSummary, toDisplay, toYards, useStore, type Data, type Profile,
} from '../store'
import { clockPosition, compassPoint, norm, solveProfile, useSession, windRelative, type Conditions } from '../session'
import { fmt, Icon, Segmented, Sheet } from '../ui'

interface CardData {
  data: Data; profile: Profile; conditions: Conditions; points: TrajectoryPoint[]
  unit: AngularUnit; click: number; digits: number; createdAt: Date
}

const clicks = (c: CardData, v: number) => Math.round(Math.abs(v) / c.click)
const plural = (n: number) => `${n} click${n === 1 ? '' : 's'}`
const elevClicks = (c: CardData, v: number) => { const n = clicks(c, v); return n === 0 ? '0 clicks' : `${plural(n)} ${v >= 0 ? '↑' : '↓'}` }

function summary(c: CardData) {
  const a = c.conditions.atmosphere
  return `${profileName(c.data, c.profile)} · ${fmt(a.temperatureF, 0)}°F · DA ${fmt(densityAltitudeFt(a), 0)} ft · wind ${fmt(c.conditions.windSpeedMph, 0)} mph from ${clockPosition(windRelative(c.conditions))}`
}

export function RangeCard({ profile, onClose }: { profile: Profile; onClose: () => void }) {
  const { data } = useStore()
  const session = useSession()
  const [step, setStep] = useState(50)
  const [menu, setMenu] = useState(false)
  const [toast, setToast] = useState<string | null>(null)
  const scope = profileParts(data, profile).scope!

  const card = useMemo<CardData>(() => {
    const max = toDisplay(data.settings, clampMaxRange(data.settings.maxRangeYd))
    const ranges: number[] = []
    for (let r = step; r <= max + 1e-6; r += step) ranges.push(toYards(data.settings, r))
    return {
      data, profile, conditions: session.conditions,
      points: solveProfile(data, profile, session.conditions, ranges)?.points ?? [],
      unit: scope.unit, click: clickStep(scope), digits: scope.unit === 'MRAD' ? 1 : 2, createdAt: new Date(),
    }
  }, [data, profile, session.conditions, step, scope])

  const flash = (t: string) => { setToast(t); setTimeout(() => setToast(null), 2200) }

  const share = async (kind: 'image' | 'text' | 'print') => {
    setMenu(false)
    if (kind === 'print') {
      document.body.classList.add('printing')
      setTimeout(() => { window.print(); document.body.classList.remove('printing') }, 50)
      return
    }
    const name = `Range Card - ${profileName(data, profile)} - ${card.createdAt.toISOString().slice(0, 10)}`.replace(/[\/"″]/g, '-')
    try {
      if (kind === 'text') {
        const text = asText(card)
        if (navigator.share) await navigator.share({ title: name, text })
        else { await navigator.clipboard.writeText(text); flash('Copied to clipboard') }
        return
      }
      const blob = await asImage(card)
      const file = new File([blob], `${name}.png`, { type: 'image/png' })
      if (navigator.canShare?.({ files: [file] })) await navigator.share({ files: [file], title: name })
      else {
        const a = document.createElement('a')
        a.href = URL.createObjectURL(blob); a.download = file.name; a.click()
        setTimeout(() => URL.revokeObjectURL(a.href), 5000)
        flash('Image downloaded')
      }
    } catch (e) {
      if ((e as Error).name !== 'AbortError') flash('Couldn’t share — try another option')
    }
  }

  const u = unitLabel(card.unit)
  return (
    <Sheet title="Range Card" onClose={onClose}
      left={
        <div style={{ position: 'relative' }}>
          <button className="icon-btn" aria-label="Share range card" disabled={!card.points.length} onClick={() => setMenu(!menu)}>
            <span style={{ width: 20, height: 20, display: 'flex' }}>{Icon.share}</span>
          </button>
          {menu && (
            <div className="menu" style={{ top: 46, left: 0 }}>
              <button onClick={() => share('image')}>🖼 Share as image</button>
              <button onClick={() => share('text')}>☰ Share as text</button>
              <button onClick={() => share('print')}>🖨 Print / save PDF</button>
            </div>
          )}
        </div>
      }
      right={<button className="btn plain" style={{ fontWeight: 700 }} onClick={onClose}>Done</button>}>
      <div className="no-print" style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
        <Segmented options={[25, 50, 100].map((v) => ({ value: v, label: String(v) }))} value={step} onChange={setStep} />
        <div className="muted tiny">{summary(card)}</div>
      </div>
      <div className="print-only" style={{ display: 'none' }}><PrintHeader card={card} /></div>
      <div className="rc-table">
        <div className="rc-row rc-head">
          <span>{rangeUnitAbbr(data.settings)}</span><span>Elev {u}</span><span>Wind {u}</span><span>fps</span><span>ft·lb</span>
        </div>
        {card.points.map((pt) => {
          const e = elevation(pt, card.unit), w = windage(pt, card.unit)
          return (
            <div key={pt.rangeYd} className="rc-row rc-data">
              <strong>{fmt(toDisplay(data.settings, pt.rangeYd), 0)}</strong>
              <span>{fmt(e, card.digits)}<span className="rc-sub">{elevClicks(card, e)}</span></span>
              <span>{w >= 0 ? 'R' : 'L'} {fmt(Math.abs(w), card.digits)}<span className="rc-sub">{plural(clicks(card, w))}</span></span>
              <span style={{ color: pt.mach < 1.1 ? 'var(--accent)' : undefined }}>{fmt(pt.velocityFps, 0)}</span>
              <span>{fmt(pt.energyFtLb, 0)}</span>
            </div>
          )
        })}
      </div>
      <div className="muted tiny">Clicks at {card.click} {u} per click. ↑/↓ is the elevation dial direction; L/R is the windage dial direction. Verify on paper before shooting game.</div>
      {toast && <div className="toast">{toast}</div>}
    </Sheet>
  )
}

function gearLines(c: CardData) {
  const { rifle, scope, cartridge } = profileParts(c.data, c.profile)
  const s = c.data.settings
  return [
    rifle && `Rifle: ${displayRifle(rifle)} — ${rifleSummary(rifle)}`,
    scope && `Scope: ${displayScope(scope)} — ${scopeSummary(scope)}`,
    cartridge && `Ammo: ${displayCartridge(cartridge)} — ${cartridgeSummary(cartridge)}`,
    `Zero: ${fmt(toDisplay(s, c.profile.zeroRangeYd), 0)} ${rangeUnitAbbr(s)}${c.profile.measuredMvFps ? ` · measured MV ${fmt(c.profile.measuredMvFps, 0)} fps` : ''}`,
  ].filter(Boolean) as string[]
}

function conditionLines(c: CardData) {
  const k = c.conditions, a = k.atmosphere
  return [
    `${fmt(a.temperatureF, 0)}°F · ${fmt(a.stationPressureInHg, 2)} inHg station · ${fmt(a.humidityPercent, 0)}% RH · DA ${fmt(densityAltitudeFt(a), 0)} ft`,
    `Wind ${fmt(k.windSpeedMph)} mph from ${Math.round(norm(k.windFromDeg)) % 360}° (${clockPosition(windRelative(k))} o'clock) · shot bearing ${Math.round(norm(k.shotAzimuthDeg)) % 360}° ${compassPoint(k.shotAzimuthDeg)}${Math.abs(k.lookAngleDeg) > 0.5 ? ` · incline ${fmt(k.lookAngleDeg, 0)}°` : ''}`,
    c.createdAt.toLocaleString([], { dateStyle: 'medium', timeStyle: 'short' }),
  ]
}

function PrintHeader({ card }: { card: CardData }) {
  return (
    <div style={{ marginBottom: 12 }}>
      <h1 style={{ margin: 0 }}>Range Card <span style={{ color: '#ff9500', fontSize: 14 }}>Elite Ballistics</span></h1>
      <h3 style={{ margin: '6px 0' }}>{profileName(card.data, card.profile)}</h3>
      {[...gearLines(card), ...conditionLines(card)].map((l) => <div key={l} style={{ fontSize: 12 }}>{l}</div>)}
    </div>
  )
}

function asText(c: CardData) {
  const u = unitLabel(c.unit), s = c.data.settings
  const pad = (t: string, n: number) => t.padStart(n)
  const lines = [`RANGE CARD — ${profileName(c.data, c.profile)}`, ...gearLines(c), summary(c), c.createdAt.toLocaleString(), '',
    pad(rangeUnitAbbr(s), 5) + pad(`Elev ${u}`, 22) + pad(`Wind ${u}`, 20) + pad('fps', 7) + pad('ft·lb', 7)]
  for (const pt of c.points) {
    const e = elevation(pt, c.unit), w = windage(pt, c.unit)
    lines.push(pad(fmt(toDisplay(s, pt.rangeYd), 0), 5) + pad(`${fmt(e, c.digits)} (${elevClicks(c, e)})`, 22)
      + pad(`${w >= 0 ? 'R' : 'L'} ${fmt(Math.abs(w), c.digits)} (${plural(clicks(c, w))})`, 20)
      + pad(fmt(pt.velocityFps, 0), 7) + pad(fmt(pt.energyFtLb, 0), 7))
  }
  lines.push('', 'Sent from Elite Ballistics')
  return lines.join('\n')
}

/** Light-mode PNG of the card, drawn directly to canvas. */
function asImage(c: CardData): Promise<Blob> {
  const W = 612, S = 3, pad = 28, rowH = 34, font = '-apple-system, BlinkMacSystemFont, Segoe UI, Roboto, sans-serif'
  const info = [...gearLines(c)]
  const cond = conditionLines(c)
  const headerH = 40 + 26 + info.length * 17 + 14 + 16 + cond.length * 16 + 18
  const H = headerH + 30 + c.points.length * rowH + 60
  const canvas = document.createElement('canvas')
  canvas.width = W * S; canvas.height = H * S
  const g = canvas.getContext('2d')!
  g.scale(S, S)
  g.fillStyle = '#fff'; g.fillRect(0, 0, W, H)
  const text = (t: string, x: number, y: number, size: number, weight = 400, color = '#111', align: CanvasTextAlign = 'left') => {
    g.font = `${weight} ${size}px ${font}`; g.fillStyle = color; g.textAlign = align; g.fillText(t, x, y)
  }
  let y = pad + 24
  text('Range Card', pad, y, 28, 800)
  text('Elite Ballistics', W - pad, y - 4, 14, 650, '#ff9500', 'right')
  y += 26; text(profileName(c.data, c.profile), pad, y, 16, 700)
  for (const l of info) { y += 17; text(l, pad, y, 11.5) }
  y += 22; text('Conditions', pad, y, 11.5, 650, '#6c6c72')
  for (const l of cond) { y += 16; text(l, pad, y, 11.5, 400, '#6c6c72') }
  y += 18

  const cols = [pad + 10, pad + 230, pad + 360, pad + 455, W - pad - 10]
  const u = unitLabel(c.unit)
  g.fillStyle = '#e6e6ea'; g.beginPath(); g.roundRect(pad, y, W - 2 * pad, 28, [6, 6, 0, 0]); g.fill()
  ;[rangeUnitAbbr(c.data.settings), `Elev ${u}`, `Wind ${u}`, 'fps', 'ft·lb'].forEach((h, i) =>
    text(h, cols[i], y + 18, 11, 650, '#6c6c72', i === 0 ? 'left' : 'right'))
  y += 28
  c.points.forEach((pt, i) => {
    if (i % 2) { g.fillStyle = '#f5f5f7'; g.fillRect(pad, y, W - 2 * pad, rowH) }
    const e = elevation(pt, c.unit), w = windage(pt, c.unit)
    text(fmt(toDisplay(c.data.settings, pt.rangeYd), 0), cols[0], y + 21, 13, 700)
    text(fmt(e, c.digits), cols[1], y + 15, 13, 400, '#111', 'right')
    text(elevClicks(c, e), cols[1], y + 28, 9.5, 400, '#6c6c72', 'right')
    text(`${w >= 0 ? 'R' : 'L'} ${fmt(Math.abs(w), c.digits)}`, cols[2], y + 15, 13, 400, '#111', 'right')
    text(plural(clicks(c, w)), cols[2], y + 28, 9.5, 400, '#6c6c72', 'right')
    text(fmt(pt.velocityFps, 0), cols[3], y + 21, 13, 400, pt.mach < 1.1 ? '#ff9500' : '#111', 'right')
    text(fmt(pt.energyFtLb, 0), cols[4], y + 21, 13, 400, '#111', 'right')
    y += rowH
  })
  g.strokeStyle = '#d0d0d6'; g.lineWidth = 1; g.beginPath(); g.roundRect(pad, headerH, W - 2 * pad, y - headerH, 6); g.stroke()
  y += 22
  text(`Clicks at ${c.click} ${u} per click. ↑/↓ is the elevation dial direction; L/R is windage. Verify on paper before shooting game.`, pad, y, 9.5, 400, '#6c6c72')
  return new Promise((res, rej) => canvas.toBlob((b) => (b ? res(b) : rej(new Error('render failed'))), 'image/png'))
}
