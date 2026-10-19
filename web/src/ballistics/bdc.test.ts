import { expect, it } from 'vitest'
import { computeHold, elevationMarks, parseMagnification } from './bdc'

const marks = elevationMarks('deadHoldBDC')
it('picks nearest hashmark', () => {
  const h = computeHold(4.3, marks, 1, 300)!
  expect(h.markName).toBe('2nd hashmark')
  expect(h.missInches).toBeGreaterThan(0)
})
it('flags beyond bottom post', () => expect(computeHold(14, marks, 1, 600)!.beyondReticle).toBe(true))
it('rescales for lower power', () => {
  const h = computeHold(3, marks, 2, 300)!
  expect(h.markName).toBe('1st hashmark')
  expect(Math.abs(h.missInches)).toBeLessThan(0.1)
})
it('holds center for small corrections', () => expect(computeHold(0.82, marks, 1, 100)!.markName).toBe('Crosshair'))
it('parses magnification', () => {
  expect(parseMagnification('4-12x40')).toEqual({ min: 4, max: 12 })
  expect(parseMagnification('10x42')).toEqual({ min: 10, max: 10 })
})
