// Original line/fill icons drawn to match the iOS app's look (SF Symbols
// themselves are licensed for Apple platforms only, so they're not copied).

const svg = (children: React.ReactNode, size = 24) => (
  <svg viewBox="0 0 24 24" width={size} height={size} aria-hidden="true">{children}</svg>
)

/** 8-tooth gear with a center hole, built from polar points. */
function gearPath() {
  const teeth = 8, outer = 10.6, root = 8.3, hole = 3.4, c = 12
  const pts: string[] = []
  for (let i = 0; i < teeth; i++) {
    const a = (i / teeth) * Math.PI * 2
    const w = (Math.PI * 2) / teeth
    const steps: [number, number][] = [[-0.36, root], [-0.2, outer], [0.2, outer], [0.36, root]]
    for (const [f, r] of steps) {
      const t = a + f * w
      pts.push(`${(c + r * Math.sin(t)).toFixed(2)} ${(c - r * Math.cos(t)).toFixed(2)}`)
    }
  }
  return `M${pts.join(' L')} Z M${c + hole} ${c} A${hole} ${hole} 0 1 0 ${c - hole} ${c} A${hole} ${hole} 0 1 0 ${c + hole} ${c} Z`
}
const GEAR = gearPath()

const stroke = { fill: 'none', stroke: 'currentColor', strokeWidth: 1.9, strokeLinecap: 'round' as const, strokeLinejoin: 'round' as const }

export const Icons = {
  /** scope */
  scope: (size?: number) => svg(<g {...stroke}>
    <circle cx="12" cy="12" r="7.6" />
    <path d="M12 1.6v6M12 16.4v6M1.6 12h6M16.4 12h6" />
  </g>, size),

  /** rectangle.stack (filled) */
  stack: (size?: number) => svg(<g fill="currentColor">
    <rect x="2.8" y="8.6" width="18.4" height="13" rx="3.2" />
    <rect x="4.6" y="5.4" width="14.8" height="1.9" rx=".95" />
    <rect x="6.6" y="2.5" width="10.8" height="1.7" rx=".85" />
  </g>, size),

  /** wrench.and.screwdriver */
  tools: (size?: number) => svg(<g {...stroke} strokeWidth={1.7}>
    {/* screwdriver: tip top-left, handle bottom-right */}
    <g transform="rotate(-45 12 12)">
      <path d="M12 1.8v10.4" />
      <path d="M11 1.8h2" />
      <rect x="9.6" y="12.6" width="4.8" height="9.6" rx="2" />
    </g>
    {/* wrench: jaw top-right, handle bottom-left */}
    <g transform="rotate(45 12 12)">
      <path d="M10.4 1.66V4.3h3.2V1.66A4 4 0 1 1 10.4 1.66Z" />
      <rect x="10.5" y="9.4" width="3" height="12.8" rx="1.5" />
    </g>
  </g>, size),

  /** gearshape (filled) */
  gear: (size?: number) => svg(<path d={GEAR} fill="currentColor" fillRule="evenodd" />, size),

  /** figure.hunting — kneeling shooter aiming a rifle */
  hunter: (size?: number) => svg(<g fill="currentColor">
    <circle cx="9.3" cy="6.3" r="1.9" />
    <path d="M7.3 9.3c.5-.6 1.3-.9 2.1-.7l2.3.6 5.3-3.2c.5-.3 1 .5.5.9l-5 3.5-1.2 3.4 2.3 1.2c.6.3.9 1 .7 1.6l-.9 3.2h-1.9l.7-2.9-3.2-1.5-2.7 1.8H4.2l2.5-2.9c.2-.3.3-.6.3-.9z" />
    <path d="M10.2 9.6 21.4 2.3" stroke="currentColor" strokeWidth="1.3" strokeLinecap="round" />
    <path d="M2.2 21.6c1.3-1.2 2.6-1.2 3.9 0s2.6 1.2 3.9 0 2.6-1.2 3.9 0" fill="none" stroke="currentColor" strokeWidth="1.4" strokeLinecap="round" />
  </g>, size),

  /** circle.circle */
  rings: (size?: number) => svg(<g {...stroke}>
    <circle cx="12" cy="12" r="9" /><circle cx="12" cy="12" r="4.6" />
  </g>, size),

  /** tablecells */
  table: (size?: number) => svg(<g {...stroke} strokeWidth={1.8}>
    <rect x="2.6" y="4.4" width="18.8" height="15.2" rx="2.6" />
    <path d="M2.6 9.5h18.8M2.6 14.5h18.8M12 4.4v15.2" />
  </g>, size),

  /** chevron.up.chevron.down */
  updown: (size?: number) => svg(<path d="m7.5 9 4.5-4.5L16.5 9M7.5 15l4.5 4.5 4.5-4.5" {...stroke} strokeWidth={1.8} />, size),

  /** square.and.arrow.up */
  share: (size?: number) => svg(<g {...stroke} strokeWidth={1.8}>
    <path d="M12 14.5V2.8M8 6.6l4-3.8 4 3.8" />
    <path d="M8.5 9.5H6.8a2 2 0 0 0-2 2v8.2a2 2 0 0 0 2 2h10.4a2 2 0 0 0 2-2v-8.2a2 2 0 0 0-2-2h-1.7" />
  </g>, size),

  /** arrow.clockwise */
  refresh: (size?: number) => svg(<g {...stroke} strokeWidth={1.9}>
    <path d="M19.2 12.6a7.3 7.3 0 1 1-2.4-6.2" /><path d="M17.6 2.6v4.4h-4.4" />
  </g>, size),

  /** slider.horizontal.3 */
  sliders: (size?: number) => svg(<g {...stroke} strokeWidth={1.8}>
    <path d="M3 6h10M17 6h4M3 12h4M11 12h10M3 18h12M19 18h2" />
    <circle cx="15" cy="6" r="2" /><circle cx="9" cy="12" r="2" /><circle cx="17" cy="18" r="2" />
  </g>, size),

  /** plus */
  plus: (size?: number) => svg(<path d="M12 4.5v15M4.5 12h15" {...stroke} strokeWidth={2.1} />, size),

  /** chevron.right */
  chevron: (size = 16) => svg(<path d="m9 5 7 7-7 7" {...stroke} strokeWidth={2.2} />, size),
}
