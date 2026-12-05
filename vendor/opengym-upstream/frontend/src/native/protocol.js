// A local, versioned command boundary. Never evaluate caller-supplied JavaScript.
export const PROTOCOL_VERSION = 1
export function createCommandQueue(execute, { limit = 256 } = {}) {
  if (typeof execute !== 'function' || !Number.isSafeInteger(limit) || limit < 0)
    throw new TypeError('Invalid native command queue configuration.')
  let tail = Promise.resolve()
  const requests = new Map()
  const completed = new Map()
  return command => {
    if (!command || command.v !== PROTOCOL_VERSION || typeof command.id !== 'string' ||
        !/^[a-zA-Z0-9-]{1,100}$/.test(command.id) || typeof command.action !== 'string' ||
        !command.action || (command.payload != null && (typeof command.payload !== 'object' || Array.isArray(command.payload))))
      return Promise.reject(new Error('Ungültige native Anfrage.'))
    // Freeze the submitted JSON, not the caller's mutable object. A retry must have
    // the same bytes and a queued save must not observe later edits to its input.
    let signature, snapshot
    try {
      signature = JSON.stringify(command)
      snapshot = safeJSON(signature)
      if (snapshot.v !== PROTOCOL_VERSION || snapshot.id !== command.id || snapshot.action !== command.action ||
          (snapshot.payload != null && (typeof snapshot.payload !== 'object' || Array.isArray(snapshot.payload))))
        throw new Error('Invalid serialized command.')
    } catch {
      return Promise.reject(new Error('Ungültige native Anfrage.'))
    }
    const id = snapshot.id
    if (requests.has(id)) {
      const prior = requests.get(id)
      return prior.signature === signature ? prior.promise : Promise.reject(new Error('Anfrage-ID wurde bereits verwendet.'))
    }
    const promise = tail.then(() => execute(snapshot.action, snapshot.payload || {}))
    tail = promise.catch(() => {})
    requests.set(id, { signature, promise })
    const settle = () => {
      // Only completed requests count toward the replay cache limit. Never evict
      // queued or running writes when another command completes under load.
      completed.set(id, true)
      while (completed.size > limit) {
        const oldest = completed.keys().next().value
        completed.delete(oldest)
        requests.delete(oldest)
      }
    }
    promise.then(settle, settle)
    return promise
  }
}

export function finiteNumber(value, min, max) {
  if (typeof value !== 'number' || !Number.isFinite(value) || value < min || value > max)
    throw new Error('Bitte einen gültigen Wert eingeben.')
  return value
}
export function safeJSON(text) {
  if (typeof text !== 'string' || text.length > 64 * 1024 * 1024) throw new Error('Die Sicherung ist zu gross.')
  return JSON.parse(text, (key, value) => {
    if (['__proto__', 'constructor', 'prototype'].includes(key)) throw new Error('Unsichere Sicherungsdatei.')
    return value
  })
}
