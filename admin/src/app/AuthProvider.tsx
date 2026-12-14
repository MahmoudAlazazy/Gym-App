import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react';
import { signOut as signOutRequest } from '../data/auth';
import { supabase } from '../lib/supabase';

type Status = 'loading' | 'signedOut' | 'signedIn';

interface AuthValue {
  status: Status;
  userId: string | null;
  email: string | null;
  signOut: () => Promise<void>;
}

const AuthContext = createContext<AuthValue | null>(null);

/**
 * The Supabase session, kept in one place.
 *
 * The session is read from local storage first, so a returning coach is never
 * sent back to the sign-in screen while the check runs.
 */
export function AuthProvider({ children }: { children: ReactNode }) {
  const [status, setStatus] = useState<Status>('loading');
  const [userId, setUserId] = useState<string | null>(null);
  const [email, setEmail] = useState<string | null>(null);

  useEffect(() => {
    let active = true;

    void supabase()
      .auth.getSession()
      .then(({ data }) => {
        if (!active) return;
        setUserId(data.session?.user.id ?? null);
        setEmail(data.session?.user.email ?? null);
        setStatus(data.session ? 'signedIn' : 'signedOut');
      });

    const { data } = supabase().auth.onAuthStateChange((_event, session) => {
      setUserId(session?.user.id ?? null);
      setEmail(session?.user.email ?? null);
      setStatus(session ? 'signedIn' : 'signedOut');
    });

    return () => {
      active = false;
      data.subscription.unsubscribe();
    };
  }, []);

  const signOut = useCallback(async () => {
    await signOutRequest();
    setStatus('signedOut');
    setUserId(null);
    setEmail(null);
  }, []);

  const value = useMemo<AuthValue>(() => ({ status, userId, email, signOut }), [status, userId, email, signOut]);

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthValue {
  const value = useContext(AuthContext);
  if (!value) throw new Error('useAuth must be used inside AuthProvider');
  return value;
}
