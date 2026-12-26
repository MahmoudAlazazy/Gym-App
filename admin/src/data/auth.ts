import type { Role } from '../lib/database.types';
import { api, clearSession, storeIdentity, storedIdentity } from '../lib/api';

export interface Identity {
  userId: string;
  email: string | null;
  fullName: string | null;
  /** Null when the account has no role the console serves. */
  role: Role | null;
}

interface LoginResponse {
  access_token: string;
  refresh_token: string;
  user: { id: string; email: string | null; role: Role; full_name: string | null };
}

interface MeResponse {
  user: { id: string; email: string | null; role: Role; full_name: string | null; status: string };
}

/**
 * Signing in, through the API.
 *
 * The API is the only authority: it decides whether the password is right,
 * whether the account is suspended, and which role the console may open.
 */
export async function signIn(email: string, password: string): Promise<void> {
  // The API answers with the tokens and sets them as cookies the page cannot
  // read; the console keeps only the name and the role.
  const session = await api.post<LoginResponse>('/api/v1/auth/login', { email: email.trim(), password });
  storeIdentity({
    userId: session.user.id,
    email: session.user.email,
    fullName: session.user.full_name,
    role: session.user.role,
  });
}

/**
 * Signing out: the session ends on the server first, then on this device.
 *
 * Clearing storage alone left the refresh token valid for its whole life, so a
 * copy of it taken off a shared machine kept working after "sign out". The API
 * revokes it; the local session is cleared either way, because a server that
 * cannot be reached must not leave him signed in here.
 */
export async function signOut(): Promise<void> {
  try {
    // The API revokes the refresh token and clears both cookies. There is no
    // token here to send: the browser brings it.
    await api.post('/api/v1/auth/logout', {});
  } catch {
    // The device still forgets the name below; the cookie expires on its own.
  }
  clearSession();
}

/**
 * Who the signed-in user is.
 *
 * It asks the API rather than trusting what was stored: a token that was
 * revoked, expired, or belongs to an account suspended since it was issued is
 * refused here, and a refused token means there is no session, not an error to
 * put on a screen.
 */
export async function fetchIdentity(): Promise<Identity> {
  // No local token to check: the API answers from the cookie, and a 401 means
  // there is no session rather than an error to show.
  const me = await api.get<MeResponse>('/api/v1/auth/me');
  const identity: Identity = {
    userId: me.user.id,
    email: me.user.email,
    fullName: me.user.full_name,
    role: me.user.role,
  };
  storeIdentity(identity);
  return identity;
}

/** The identity kept from the last successful sign-in, for an instant first paint. */
export function cachedIdentity(): Identity | null {
  return storedIdentity<Identity>();
}
