// @vitest-environment happy-dom
import 'fake-indexeddb/auto'
import { beforeAll, describe, expect, it } from 'vitest'
import { withNutrition, splitNutrition, mergeNutrition, NUTRITION_KEY } from './combined-backup.js'
import { loadNutrition, saveFood, saveMealEntry } from './repository.js'
import { changeExtras, loadExtras } from './extras.js'
import { makeMealEntry } from './model.js'
import { readBackupFile } from '../lib/backup-media.js'
import { useStore, freshState } from '../store/useStore.js'
import { executeNativeCommand, nativeSnapshot } from '../native/bridge.js'

const S = { workouts: [], routines: [], unit: 'kg' }
const file = data => new File([JSON.stringify(data)], 'b.json')
let backup
beforeAll(async () => {
  const food = await saveFood('from', { id: 'f1', name: 'Hafer', kcal100: 370, protein100: 13, carbs100: 60, fat100: 7 })
  await saveMealEntry('from', makeMealEntry(food, 80, 'Frühstück', '2026-12-25', 'e1'))
  await changeExtras('from', 'water', { id: 'w1', date: '2026-12-25', ml: 250 })
  backup = await withNutrition(S, 'from')
})
describe('one backup for training and nutrition', () => {
  it('leaves a backup without nutrition exactly as it was', async () => {
    expect(await withNutrition(S, 'nothing-here')).toBe(S)
  })
  it('round-trips meals and water, keeps existing meals, and importing twice adds nothing', async () => {
    const own = await saveFood('to', { id: 'own', name: 'Reis', kcal100: 350, protein100: 7, carbs100: 78, fat100: 1 })
    await saveMealEntry('to', makeMealEntry(own, 100, 'Snack', '2026-12-24', 'mine'))
    const read = await readBackupFile(file(backup))
    expect(read.state).toEqual(S)
    await mergeNutrition('to', read.nutrition)
    await mergeNutrition('to', read.nutrition)
    const { entries, foods } = await loadNutrition('to')
    expect(entries.map(e => e.id).sort()).toEqual(['e1', 'mine'])
    expect(entries.find(e => e.id === 'e1')).toMatchObject({ kcal: 296, protein: 10.4, carbs: 48, fat: 5.6 })
    expect(foods).toHaveLength(2)
    expect((await loadExtras('to')).water).toEqual([{ id: 'w1', date: '2026-12-25', ml: 250 }])
  })
  it('refuses damaged nutrition before anything is imported', async () => {
    await expect(readBackupFile(file({ ...S, [NUTRITION_KEY]: { nutrition: { format: 'x' } } }))).rejects.toThrow()
  })
  it('reads old backups and the iPhone app format', () => {
    expect(splitNutrition(S)).toEqual({ state: S, nutrition: null })
    const ios = splitNutrition({ format: 'redfit-ios', version: 1, training: S, ...backup[NUTRITION_KEY] })
    expect(ios.state).toBe(S)
    expect(ios.nutrition.nutrition.entries).toHaveLength(1)
  })
  it('the iPhone app takes the meals out of an ordinary Settings backup', async () => {
    useStore.setState({ ready: true, S: freshState(), localProfile: null, user: null, sync: { server: null } })
    const seen = await executeNativeCommand('previewImport', { text: JSON.stringify({ ...freshState(), ...backup }) })
    expect(seen.meals).toBe(1)
    await executeNativeCommand('import', { token: seen.token })
    expect(nativeSnapshot().nutrition.entries).toContainEqual(expect.objectContaining({ id: 'e1', kcal: 296 }))
    expect(useStore.getState().S[NUTRITION_KEY]).toBeUndefined()
  })
})
