// Nutrition inside the ordinary RED Fit backup. The training state keeps its shape, so older
// versions still read the file; meals travel under one extra key and are merged on import,
// never replaced or deleted.
import { MOBILE } from '../lib/mobile.js'
import { validateBackup } from './model.js'
import { exportNutrition, importNutrition } from './repository.js'
import { changeExtras, loadExtras, validateExtras } from './extras.js'
import { nutritionScope } from './scope.js'

export const NUTRITION_KEY = 'redfitNutrition'

/** The nutrition store that belongs to this profile (same rule as the Nutrition page). */
export const scopeOf = st => nutritionScope({ userId: st.localProfile?.userId ?? st.user?.id,
  server: st.localProfile?.server ?? st.sync?.server, origin: MOBILE ? null : globalThis.location?.origin })

const isEmpty = ({ nutrition, extras }) =>
  ![nutrition.foods, nutrition.entries, nutrition.plans, extras.water, extras.goals, extras.shopping].some(list => list?.length)

/** `S` plus this profile's nutrition. Throws when nutrition cannot be read: the caller says so. */
export async function withNutrition(S, scope) {
  const part = { nutrition: JSON.parse(await exportNutrition(scope)), extras: await loadExtras(scope) }
  return isEmpty(part) ? S : { ...S, [NUTRITION_KEY]: part }
}

/** Splits a parsed backup into training state and checked nutrition (or null). Also takes the
 *  iPhone app's `redfit-ios` file. Throws on damaged nutrition, before anything is imported. */
export function splitNutrition(raw) {
  if (raw?.format === 'redfit-ios')
    return { state: raw.training, nutrition: { nutrition: validateBackup(raw.nutrition), extras: validateExtras(raw.extras) } }
  if (!raw || typeof raw !== 'object' || !(NUTRITION_KEY in raw)) return { state: raw, nutrition: null }
  const { [NUTRITION_KEY]: part, ...state } = raw
  return { state, nutrition: { nutrition: validateBackup(part?.nutrition), extras: validateExtras(part?.extras) } }
}

/** Adds what the backup holds to what is here. */
export async function mergeNutrition(scope, part) {
  await importNutrition(scope, part.nutrition)
  await changeExtras(scope, 'import', part.extras)
}
