interface CacheEntry<T> {
  data: T;
  updatedAt: number;
}

interface InFlightEntry<T> {
  promise: Promise<T>;
  controller: AbortController;
  subscribers: number;
}

const cacheStore = new Map<string, CacheEntry<unknown>>();
const inFlightStore = new Map<string, InFlightEntry<unknown>>();

function createAbortError(): DOMException {
  return new DOMException("The operation was aborted.", "AbortError");
}

export function isAbortError(err: unknown): boolean {
  return (
    (err instanceof DOMException && err.name === "AbortError") ||
    (err instanceof Error && err.name === "AbortError")
  );
}

export async function fetchWithCache<T>(
  key: string,
  fetcher: (signal: AbortSignal) => Promise<T>,
  options?: {
    staleTimeMs?: number;
    forceRefresh?: boolean;
    signal?: AbortSignal;
  }
): Promise<T> {
  const { staleTimeMs = 30_000, forceRefresh = false, signal } = options ?? {};

  if (signal?.aborted) {
    throw createAbortError();
  }

  if (!forceRefresh) {
    const existing = cacheStore.get(key) as CacheEntry<T> | undefined;
    if (existing && Date.now() - existing.updatedAt < staleTimeMs) {
      return existing.data;
    }
  }

  let entry = inFlightStore.get(key) as InFlightEntry<T> | undefined;
  if (!entry || forceRefresh || entry.controller.signal.aborted) {
    const controller = new AbortController();
    const promise = fetcher(controller.signal)
      .then((data) => {
        cacheStore.set(key, { data, updatedAt: Date.now() });
        return data;
      })
      .finally(() => {
        const current = inFlightStore.get(key);
        if (current?.promise === promise) {
          inFlightStore.delete(key);
        }
      });

    entry = {
      promise,
      controller,
      subscribers: 0,
    };
    inFlightStore.set(key, entry as InFlightEntry<unknown>);
  }

  entry.subscribers += 1;

  if (!signal) {
    return entry.promise;
  }

  return new Promise<T>((resolve, reject) => {
    let settled = false;
    const onAbort = () => {
      if (settled) return;
      settled = true;
      entry.subscribers = Math.max(0, entry.subscribers - 1);
      if (entry.subscribers === 0) {
        if (inFlightStore.get(key) === entry) {
          inFlightStore.delete(key);
        }
        entry.controller.abort();
      }
      reject(createAbortError());
    };

    signal.addEventListener("abort", onAbort, { once: true });

    entry.promise.then(
      (data) => {
        if (settled) return;
        settled = true;
        signal.removeEventListener("abort", onAbort);
        resolve(data);
      },
      (err) => {
        if (settled) return;
        settled = true;
        signal.removeEventListener("abort", onAbort);
        reject(err);
      }
    );
  });
}

export function setQueryCacheData<T>(key: string, data: T): void {
  cacheStore.set(key, { data, updatedAt: Date.now() });
}

export function invalidateQueryCache(keyPrefix: string): void {
  for (const key of cacheStore.keys()) {
    if (key.startsWith(keyPrefix)) {
      cacheStore.delete(key);
    }
  }
}

export function invalidateQueryKeys(prefixes: string[]): void {
  prefixes.forEach((prefix) => invalidateQueryCache(prefix));
}

export function clearQueryCache(): void {
  cacheStore.clear();
  for (const entry of inFlightStore.values()) {
    entry.controller.abort();
  }
  inFlightStore.clear();
}
