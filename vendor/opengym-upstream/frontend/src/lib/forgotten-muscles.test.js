import { describe, expect, it } from 'vitest'
import { forgottenMuscles, MAIN_MUSCLES } from './forgotten-muscles.js'
import { EXIDX } from './exercises.js'
import { musclesOf } from './muscles.js'

const done = (id, extra) => ({ id, sets: [{ w: 20, r: 8, done: true, ...extra }] })
const today = '2026-12-20'

describe('forgottenMuscles', () => {
  it('offers only exercises that exist and train the muscle', () => {
    for (const [m, ids] of Object.entries(MAIN_MUSCLES)) for (const id of ids) {
      expect(EXIDX[id], id).toBeTruthy()
      expect(musclesOf(EXIDX[id])[m], `${id} ${m}`).toBeGreaterThanOrEqual(0.5)
    }
  })
  it('puts never trained muscles first and works without a history', () => {
    const list = forgottenMuscles({}, today)
    expect(list).toHaveLength(4)
    expect(list.every(x => x.days === null)).toBe(true)
    expect(new Set(list.map(x => x.id)).size).toBe(4)
  })
  it('orders by days since the last done set and leaves out fresh muscles', () => {
    const S = { workouts: [
      { d: '2026-12-01', entries: ['0025', '0027', '0426', '1760'].map(id => done(id)) },
      { d: '2026-12-10', entries: ['0085', '1409', '0294', '0201', '0274', '3018'].map(id => done(id)) },
      { d: '2026-12-19', entries: [done('0025')] },
    ] }
    const list = forgottenMuscles(S, today, 10)
    expect(list.some(x => x.muscle === 'chest')).toBe(false)
    const days = list.map(x => x.days)
    expect(days.every(d => d !== null)).toBe(true)
    expect(days).toEqual([...days].sort((a, b) => b - a))
  })
  it('ignores warm-ups, open sets and future days, and prefers the exercise the user does', () => {
    const S = { workouts: [
      { d: '2026-12-02', entries: [done('0662')] },
      { d: '2026-12-18', entries: [done('0025', { warmup: true }), { id: '0025', sets: [{ done: false }] }] },
      { d: '2027-01-01', entries: [done('0025')] },
    ] }
    const chest = forgottenMuscles(S, today, 10).find(x => x.muscle === 'chest')
    expect(chest).toEqual({ muscle: 'chest', days: 18, id: '0662' })
  })
})
