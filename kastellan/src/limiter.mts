// A first-come slot limiter: given a cap, hands out slots and lets callers wait. It knows nothing of
// Sandcastle, tickets or handlers; callers label their requests and get callbacks when one waits or is served.

export interface LimiterHooks {
  /** A request found no free slot; `open` slots are held. */
  onWait?: (label: string, open: number) => void;
  /** A request that had waited got its slot. */
  onGrant?: (label: string) => void;
}

export interface Limiter {
  /** Resolves with a release function once a slot is free. Releasing twice frees the slot once. */
  acquire: (label: string) => Promise<() => void>;
}

export function createLimiter(cap: number, hooks: LimiterHooks = {}): Limiter {
  let open = 0;
  const waiting: { label: string; grant: () => void }[] = [];
  const take = (): (() => void) => {
    open++;
    let freed = false;
    return () => {
      if (freed) return;
      freed = true;
      open--;
      waiting.shift()?.grant();
    };
  };
  return {
    acquire: (label) => {
      if (open < cap && waiting.length === 0) return Promise.resolve(take());
      hooks.onWait?.(label, open);
      return new Promise((resolve) => {
        waiting.push({ label, grant: () => { const release = take(); hooks.onGrant?.(label); resolve(release); } });
      });
    },
  };
}
