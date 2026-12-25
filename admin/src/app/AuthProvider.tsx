import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react';
import { cachedIdentity, fetchIdentity, signOut as signOutRequest, type Identity } from '../data/auth';
import { hasApiConfig, UNAUTHORIZED_EVENT } from '../lib/api';

type Status = 'loading' | 'signedOut' | 'signedIn';

interface AuthValue {
  status: Status;
  userId: string | null;
  email: string | null;
  signOut: () => Promise<void>;
  /**
   * Re-read the stored session after a sign-in, so the guards move forward.
   * Resolves true when there is now a session to show, false when the API
   * refused it.
   */
  reload: () => Promise<boolean>;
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
      // No secret is stored here any more: the cookie is the session. The last
      // account's name is only what decides whether asking the API is worth it.
      if (!hasApiConfig || !cachedIdentity()) {
        if (active) setStatus('signedOut');
        return;
      }
      // The account we last saw is only a name to show while the API is asked
      // whether that session is still real. The status stays 'loading' until it
      // answers, so a dead token never reaches a screen that would call the API.
      const cached = cachedIdentity();
      if (cached && active) setIdentity(cached);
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
    // A refused token anywhere in the console ends the session here, and the
    // guards take him to sign-in instead of leaving an error card on screen.
    const onUnauthorized = () => {
      setIdentity(null);
      setStatus('signedOut');
    };
    window.addEventListener(UNAUTHORIZED_EVENT, onUnauthorized);
    return () => {
      active = false;
      window.removeEventListener(UNAUTHORIZED_EVENT, onUnauthorized);
    };
  }, []);

  const reload = useCallback(async () => {
    setStatus('loading');
    if (!hasApiConfig) {
      setIdentity(null);
      setStatus('signedOut');
      return false;
    }
    try {
      setIdentity(await fetchIdentity());
      setStatus('signedIn');
      return true;
    } catch {
      setIdentity(null);
      setStatus('signedOut');
      return false;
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
