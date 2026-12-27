import { createContext, useContext, type ReactNode } from 'react';
import type { Identity } from '../data/auth';

const IdentityContext = createContext<Identity | null>(null);

export function IdentityProvider({ identity, children }: { identity: Identity; children: ReactNode }) {
  return <IdentityContext.Provider value={identity}>{children}</IdentityContext.Provider>;
}

/** The signed-in coach, already checked against profiles.role. */
export function useIdentity(): Identity {
  const identity = useContext(IdentityContext);
  if (!identity) throw new Error('useIdentity must be used inside the coach guard');
  return identity;
}
