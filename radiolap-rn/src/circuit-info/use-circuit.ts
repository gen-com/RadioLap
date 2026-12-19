import { useEffect, useState } from 'react';

import { type Circuit, fetchCircuit } from './openf1';

export type LoadState =
  | { status: 'loading' }
  | { status: 'failed' }
  | { status: 'loaded'; circuit: Circuit };

export function useCircuit(sessionKey: number) {
  const [state, setState] = useState<LoadState>({ status: 'loading' });
  const [attempt, setAttempt] = useState(0);

  useEffect(() => {
    const controller = new AbortController();

    fetchCircuit(sessionKey, controller.signal)
      .then((circuit) => setState({ status: 'loaded', circuit }))
      .catch(() => {
        if (controller.signal.aborted) return;
        setState({ status: 'failed' });
      });

    return () => controller.abort();
  }, [sessionKey, attempt]);

  function retry() {
    setState({ status: 'loading' });
    setAttempt((count) => count + 1);
  }

  return { state, retry };
}
