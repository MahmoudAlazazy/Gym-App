import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react';
import { fetchIdentity, signOut as signOutRequest, type Identity } from '../data/auth';
import { hasApiConfig, storedToken } from '../lib/api';

type Status = 'loading' | 'signedOut' | 'signedIn';

interface AuthValue {
  status: Status;
  userId: string | null;
  email: string | null;
  signOut: () => Promise<void>;
  /** Re-read the stored session after a sign-in, so the guards move forward. */
  reload: () => Promise<void>;
}

const AuthContext = createContext<AuthValue | null>(null);

/**
 * The admin's session, kept in one place.
 *
 * The token is read from local storage first, so a returning admin is never sent
 * back to the sign-in screen while the check runs. The check itself is a read of
 * the stored identity; the API is what decides whether the token still counts,
 * and a refused token clears it here.
 */
export function AuthProvider({ children }: { children: ReactNode }) {
  const [status, setStatus] = useState<Status>('loading');
  const [identity, setIdentity] = useState<Identity | null>(null);

  useEffect(() => {
    let active = true;

    async function boot() {
      if (!hasApiConfig || !storedToken()) {
        if (active) setStatus('signedOut');
        return;
      }
      try {
        const found = await fetchIdentity();
        if (!active) return;
        setIdentity(found);
        setStatus('signedIn');
      } catch {
        if (!active) return;
        setIdentity(null);
        setStatus('signedOut');
      }
    }

    void boot();
    return () => {
      active = false;
    };
  }, []);

  const reload = useCallback(async () => {
    setStatus('loading');
    if (!hasApiConfig || !storedToken()) {
      setIdentity(null);
      setStatus('signedOut');
      return;
    }
    try {
      setIdentity(await fetchIdentity());
      setStatus('signedIn');
    } catch {
      setIdentity(null);
      setStatus('signedOut');
    }
  }, []);

  const signOut = useCallback(async () => {
    await signOutRequest();
    setStatus('signedOut');
    setIdentity(null);
  }, []);

  const value = useMemo<AuthValue>(
    () => ({ status, userId: identity?.userId ?? null, email: identity?.email ?? null, signOut, reload }),
    [status, identity, signOut, reload],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthValue {
  const value = useContext(AuthContext);
  if (!value) throw new Error('useAuth must be used inside AuthProvider');
  return value;
}
