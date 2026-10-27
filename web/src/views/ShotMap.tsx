// Leaflet + OpenStreetMap (no API key). Loaded lazily so the Shoot view doesn't pay for it.
import { useEffect, useRef } from 'react'
import L from 'leaflet'
import 'leaflet/dist/leaflet.css'
import { outcomeLabel, type RecordedShot } from '../shotlog'

const ACCENT = '#ff6b1a'

/** Shooter dots, lines of fire, search circles and pins. `highlight` shots are drawn bold and framed. */
export default function ShotMap({ shots, highlight, onSelect, height = 300 }: {
  shots: RecordedShot[]; highlight: string[]; onSelect?: (id: string) => void; height?: number
}) {
  const el = useRef<HTMLDivElement>(null)
  const map = useRef<L.Map | null>(null)
  const layer = useRef<L.LayerGroup | null>(null)
  const select = useRef(onSelect)
  select.current = onSelect

  useEffect(() => {
    const m = L.map(el.current!, { zoomControl: true, attributionControl: true })
    L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {
      maxZoom: 19, attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
    }).addTo(m)
    layer.current = L.layerGroup().addTo(m)
    map.current = m
    return () => { m.remove(); map.current = null }
  }, [])

  const key = shots.map((s) => `${s.id}:${s.outcome}`).join() + '|' + highlight.join()
  useEffect(() => {
    const m = map.current, g = layer.current
    if (!m || !g) return
    g.clearLayers()
    const on = new Set(highlight)
    const framed: L.LatLngExpression[] = []
    // Dim shots first so highlighted ones draw on top.
    for (const s of [...shots].sort((a, b) => Number(on.has(a.id)) - Number(on.has(b.id)))) {
      const hi = on.has(s.id)
      const from: L.LatLngTuple = [s.shooterLatitude, s.shooterLongitude], to: L.LatLngTuple = [s.targetLatitude, s.targetLongitude]
      const color = hi ? ACCENT : '#8a8a8f'
      L.polyline([from, to], { color, weight: hi ? 2.5 : 1.5, opacity: hi ? 0.9 : 0.6, dashArray: '6 4', interactive: false }).addTo(g)
      L.circle(to, { radius: s.searchRadiusM, color, weight: 1.5, opacity: hi ? 0.9 : 0.5, fillColor: color, fillOpacity: hi ? 0.22 : 0.1, interactive: false }).addTo(g)
      L.circleMarker(from, { radius: 5, color: '#1e1e1e', weight: 3, fillColor: '#fff', fillOpacity: 1, interactive: false }).addTo(g)
      // Centered crosshair rather than a balloon marker, so the exact spot stays visible.
      const size = hi ? 22 : 16
      const pin = L.marker(to, {
        icon: L.divIcon({ className: '', iconSize: [size, size], iconAnchor: [size / 2, size / 2],
          html: `<div class="map-pin${hi ? ' on' : ''}" style="width:${size}px;height:${size}px"></div>` }),
        title: `${Math.round(s.rangeYd)} yd · ${outcomeLabel(s.outcome)}`, keyboard: true,
      }).addTo(g)
      pin.on('click', () => select.current?.(s.id))
      if (hi) framed.push(from, to)
    }
    const pts = framed.length ? framed : shots.flatMap((s): L.LatLngTuple[] => [[s.shooterLatitude, s.shooterLongitude], [s.targetLatitude, s.targetLongitude]])
    if (pts.length) m.fitBounds(L.latLngBounds(pts).pad(0.35), { maxZoom: 18, animate: false })
    else m.setView([39.5, -98.35], 3)
  }, [key]) // eslint-disable-line react-hooks/exhaustive-deps

  return <div ref={el} className="shot-map" style={{ height }} role="region" aria-label="Shot map" />
}
