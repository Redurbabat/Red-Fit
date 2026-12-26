// The muscles trained longest ago, and a short workout for them. Read back from the workouts only;
// nothing here is stored.
import { musclesOf } from './muscles.js'
import { EXIDX } from './exercises.js'

// The big groups a plan should cover, each with a plain exercise for someone who never trained it.
// Two entries where it matters: with weights, and with the body alone.
export const MAIN_MUSCLES = {
  chest: ['0025', '0662'], 'upper-back': ['0027', '0198'], deltoids: ['0426', '0334'],
  quadriceps: ['1760', '1197'], hamstring: ['0085', '0586'], gluteal: ['1409'],
  biceps: ['0294'], triceps: ['0201', '0814'], abs: ['0274', '1163'], calves: ['3018'],
}
// A muscle counts as trained when it carries a real share of the exercise.
const TRAINED_FROM = 0.5
const DAY = 86400000
const dayOf = iso => Date.parse(iso + 'T12:00:00Z')
const isDone = set => !!(set?.done || set?.sides?.L?.done || set?.sides?.R?.done)

/**
 * The `count` muscles that waited longest as of `today`, longest first; never trained comes before
 * everything. Each with `days` since then (null: never in the history) and the exercise offered:
 * the one the user logged most for that muscle, else the plain one. No exercise appears twice.
 */
export function forgottenMuscles(S, today, count = 4) {
  const last = {}, uses = {}
  for (const w of Array.isArray(S?.workouts) ? S.workouts : []) {
    if (!w || typeof w.d !== 'string' || w.d > today) continue
    for (const e of w.entries || []) {
      const ex = EXIDX[e?.id]
      if (!ex || !(e.sets || []).some(s => !s.warmup && isDone(s))) continue
      const weights = musclesOf(ex), top = Math.max(0, ...Object.values(weights))
      for (const m of Object.keys(MAIN_MUSCLES)) {
        if (!(weights[m] >= TRAINED_FROM)) continue
        if (!last[m] || w.d > last[m]) last[m] = w.d
        // Offered only where the muscle is a main mover, not a helper.
        if (weights[m] >= top) { uses[m] ??= {}; uses[m][e.id] = (uses[m][e.id] || 0) + 1 }
      }
    }
  }
  const order = Object.keys(MAIN_MUSCLES)
  const waited = m => last[m] ? Math.round((dayOf(today) - dayOf(last[m])) / DAY) : null
  const taken = new Set(), out = []
  for (const muscle of order.sort((a, b) => (waited(b) ?? Infinity) === (waited(a) ?? Infinity) ? 0 : (waited(b) ?? Infinity) - (waited(a) ?? Infinity))) {
    const days = waited(muscle)
    // Trained today or yesterday is not forgotten.
    if (days !== null && days < 2) continue
    const own = Object.entries(uses[muscle] || {}).sort((a, b) => b[1] - a[1]).map(([id]) => id)
    const id = [...own, ...MAIN_MUSCLES[muscle]].find(x => EXIDX[x] && !taken.has(x))
    if (!id) continue
    taken.add(id); out.push({ muscle, days, id: String(id) })
    if (out.length === count) break
  }
  return out
}
