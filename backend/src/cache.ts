/**
 * A small read-through cache for the answers that are the same for everyone.
 *
 * The heavy reads on this API are catalogue searches and the content pages: the
 * same rows, asked for by every client, changing when an admin edits them. Each
 * one used to be a round trip to Postgres per request. This keeps the last
 * answer for a short window, keyed by the exact query, and lets the writers
 * clear it so an edit is visible immediately rather than after the TTL.
 *
 * Deliberately not used for anything per-user: an answer that depends on who is
 * asking must never be shared between callers.
 */

interface Entry {
  value: unknown;
  expiresAt: number;
}

const store = new Map<string, Entry>();
const pending = new Map<string, Promise<unknown>>();

/** Above this many keys the oldest quarter is dropped, so it cannot grow without bound. */
const MAX_ENTRIES = 400;

export interface CacheStats {
  entries: number;
  hits: number;
  misses: number;
}

let hits = 0;
let misses = 0;

function evictIfNeeded(): void {
  if (store.size < MAX_ENTRIES) return;
  const drop = Math.ceil(MAX_ENTRIES / 4);
  let i = 0;
  for (const key of store.keys()) {
    store.delete(key);
    if (++i >= drop) break;
  }
}

/** The cached answer for `key`, or one load. Concurrent callers share the load. */
export async function cached<T>(key: string, ttlMs: number, load: () => Promise<T>): Promise<T> {
  const now = Date.now();
  const hit = store.get(key);
  if (hit && hit.expiresAt > now) {
    hits += 1;
    return hit.value as T;
  }
  misses += 1;
  const inFlight = pending.get(key);
  if (inFlight) return inFlight as Promise<T>;
  const work = load()
    .then((value) => {
      evictIfNeeded();
      store.set(key, { value, expiresAt: Date.now() + ttlMs });
      return value;
    })
    .finally(() => {
      pending.delete(key);
    });
  pending.set(key, work);
  return work;
}

/** Drop every key that starts with `prefix`. Called by the writers. */
export function invalidate(prefix: string): void {
  for (const key of store.keys()) {
    if (key.startsWith(prefix)) store.delete(key);
  }
}

export function cacheStats(): CacheStats {
  const now = Date.now();
  let live = 0;
  for (const entry of store.values()) if (entry.expiresAt > now) live += 1;
  return { entries: live, hits, misses };
}

/** Test seam. */
export function resetCache(): void {
  store.clear();
  pending.clear();
  hits = 0;
  misses = 0;
}
