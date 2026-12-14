import type { Role } from '../lib/database.types';
import { api, storeToken, storedToken } from '../lib/api';

export interface Identity {
  userId: string;
  email: string | null;
  fullName: string | null;
  /** Null when the account has no role the console serves. */
  role: Role | null;
}

interface LoginResponse {
  access_token: string;
  user: { id: string; email: string | null; role: Role; full_name: string | null };
}

const IDENTITY_KEY = 'fitclub.admin.identity';

function storeIdentity(identity: Identity | null): void {
  try {
    if (identity === null) window.localStorage.removeItem(IDENTITY_KEY);
    else window.localStorage.setItem(IDENTITY_KEY, JSON.stringify(identity));
  } catch {
    // Storage blocked: the session still works, it just does not survive a reload.
  }
}

/**
 * Signing in, through the API.
 *
 * The API is the only authority: it decides whether the password is right,
 * whether the account is suspended, and which role the console may open. A
 * suspended admin is refused here, before any screen loads.
 */
export async function signIn(email: string, password: string): Promise<void> {
  const session = await api.post<LoginResponse>('/api/v1/auth/login', { email: email.trim(), password });
  storeToken(session.access_token);
  storeIdentity({
    userId: session.user.id,
    email: session.user.email,
    fullName: session.user.full_name,
    role: session.user.role,
  });
}

export async function signOut(): Promise<void> {
  storeToken(null);
  storeIdentity(null);
}

/**
 * Who the signed-in user is.
 *
 * The login response is what the console keeps: the API hands back the account
 * it authenticated, and there is nothing else to ask. Every later call carries
 * the token, so a suspension still lands on the first screen that reads data -
 * the API refuses the token itself, whatever this says.
 */
export async function fetchIdentity(): Promise<Identity> {
  if (!storedToken()) throw new Error('Not signed in.');
  try {
    const raw = window.localStorage.getItem(IDENTITY_KEY);
    const identity = raw ? (JSON.parse(raw) as Identity) : null;
    if (!identity) throw new Error('No identity stored');
    return identity;
  } catch {
    throw new Error('This session has no account details stored. Sign in again.');
  }
}
