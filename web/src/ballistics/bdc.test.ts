import { expect, it } from 'vitest'
import { computeHold, parseMagnification, reticle, RETICLES } from './bdc'

const dh = reticle('deadHoldBDC')
const marks = dh.elevationMarks
it('catalog has none + Dead-Hold', () => {
  expect(RETICLES[0].id).toBe('')
  expect(dh.unit).toBe('MOA')
})
it('picks nearest hashmark', () => {
  const h = computeHold(4.3, 'MOA', marks, 1, 300)!
  expect(h.markName).toBe('2nd hashmark')
  expect(h.missInches).toBeGreaterThan(0)
})
it('flags beyond bottom post', () => expect(computeHold(14, 'MOA', marks, 1, 600)!.beyondReticle).toBe(true))
it('rescales for lower power', () => {
  const h = computeHold(3, 'MOA', marks, 2, 300)!
  expect(h.markName).toBe('1st hashmark')
  expect(Math.abs(h.missInches)).toBeLessThan(0.1)
})
it('holds center for small corrections', () => expect(computeHold(0.82, 'MOA', marks, 1, 100)!.markName).toBe('Crosshair'))
it('parses magnification', () => {
  expect(parseMagnification('4-12x40')).toEqual({ min: 4, max: 12 })
  expect(parseMagnification('10x42')).toEqual({ min: 10, max: 10 })
})

it('catalog matches iOS export and is well formed', () => {
  expect(RETICLES.length).toBeGreaterThan(10)
  expect(new Set(RETICLES.map((r) => r.id)).size).toBe(RETICLES.length)
  for (const r of RETICLES.slice(1)) {
    expect(r.elevationMarks[0].value).toBe(0)
    r.elevationMarks.slice(1).forEach((m, i) => expect(m.value).toBeGreaterThan(r.elevationMarks[i].value))
  }
  expect(reticle('bushnellDOAQBR').calibratedPower).toBe(9)
  expect(reticle('vortexEBR2CMRAD').unit).toBe('MRAD')
})

it('mil reticle holds land on mil marks', () => {
  const h = computeHold(3, 'MRAD', reticle('vortexEBR2CMRAD').elevationMarks, 1, 500)!
  expect(h.markName).toBe('3 mil mark')
  expect(Math.abs(h.missInches)).toBeLessThan(0.01)
})
