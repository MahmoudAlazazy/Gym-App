/**
 * The console's one door to the FIT CLUB API.
 *
 * The console used to read Supabase directly. Every screen now goes through
 * here instead, so an admin sees exactly what the apps see, and a rule about who
 * may do what lives in the API rather than in a second set of database policies.
 *
 * The admin's token is kept in local storage: it is his own session, it expires
 * on its own, and a 401 clears it so a stale token cannot make a screen look
 * empty when it is really signed out.
 */
const CONFIGURED = (import.meta.env.VITE_API_URL ?? '').trim().replace(/\/+$/, '');

/**
 * Where the API is.
 *
 * The build that the API serves lives on the API's own origin under /console/,
 * so there is nothing to configure: same origin, relative paths. The GitHub
 * Pages mirror is a different origin and must be told, which is what
 * VITE_API_URL is for.
 */
const BASE = CONFIGURED || (window.location.pathname.startsWith('/console') ? window.location.origin : '');
const TOKEN_KEY = 'fitclub.admin.token';
const REFRESH_KEY = 'fitclub.admin.refresh';
const IDENTITY_KEY = 'fitclub.admin.identity';

/**
 * The session in this tab's memory, behind local storage.
 *
 * Some browsers block local storage outright (Safari's "Block All Cookies" does
 * it on iOS). Storage is still where the session lives across reloads, but the
 * token is kept here too, so a sign-in on such a browser is not a session that
 * evaporates before the next screen asks for data.
 */
let memoryToken: string | null = null;
let memoryRefresh: string | null = null;
let memoryIdentity: unknown = null;

/** Fired when the API refuses the token, so the shell can send him to sign in. */
export const UNAUTHORIZED_EVENT = 'fitclub:unauthorized';

/** The account the console last signed in with, kept next to the token. */
export function storedIdentity<T>(): T | null {
  try {
    const raw = window.localStorage.getItem(IDENTITY_KEY);
    if (raw) return JSON.parse(raw) as T;
  } catch {
    // Fall through to the copy this tab is holding.
  }
  return (memoryIdentity as T | null) ?? null;
}

export function storeIdentity(identity: unknown | null): void {
  memoryIdentity = identity;
  try {
    if (identity === null) window.localStorage.removeItem(IDENTITY_KEY);
    else window.localStorage.setItem(IDENTITY_KEY, JSON.stringify(identity));
  } catch {
    // Storage blocked: the session works for this tab only.
  }
}

/** Forget everything about the session. Used on sign-out and on a refused token. */
export function clearSession(): void {
  storeToken(null);
  storeRefreshToken(null);
  storeIdentity(null);
}

/**
 * The refresh token: what keeps him signed in past the access token's fifteen
 * minutes. It lives next to the access token and is only used to get a new pair.
 */
export function storedRefreshToken(): string | null {
  if (memoryRefresh) return memoryRefresh;
  try {
    memoryRefresh = window.localStorage.getItem(REFRESH_KEY);
  } catch {
    // Storage blocked: this tab keeps its own copy.
  }
  return memoryRefresh;
}

export function storeRefreshToken(token: string | null): void {
  memoryRefresh = token;
  try {
    if (token === null) window.localStorage.removeItem(REFRESH_KEY);
    else window.localStorage.setItem(REFRESH_KEY, token);
  } catch {
    // Storage blocked: the session lasts as long as the access token does.
  }
}

/**
 * One refresh attempt, shared by every caller in flight.
 *
 * The API hands back a new pair; the old access token keeps working until it
 * expires, so a 401 from it is the signal to ask for a new one rather than to
 * sign him out.
 */
let refreshing: Promise<boolean> | null = null;

async function refreshOnce(): Promise<boolean> {
  if (refreshing) return refreshing;
  refreshing = (async () => {
    const refresh = storedRefreshToken();
    if (!refresh) return false;
    try {
      const response = await fetch(`${BASE}/api/v1/auth/refresh`, {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ refresh_token: refresh }),
      });
      if (!response.ok) return false;
      const body = (await response.json()) as Envelope<{ access_token?: string; refresh_token?: string }>;
      const access = body.data?.access_token;
      const nextRefresh = body.data?.refresh_token;
      if (!access || !nextRefresh) return false;
      storeToken(access);
      storeRefreshToken(nextRefresh);
      return true;
    } catch {
      return false;
    } finally {
      refreshing = null;
    }
  })();
  return refreshing;
}

/** True when the console knows where the API is. */
export const hasApiConfig = BASE.length > 0;

export function storedToken(): string | null {
  if (memoryToken) return memoryToken;
  try {
    memoryToken = window.localStorage.getItem(TOKEN_KEY);
  } catch {
    // Storage blocked: the tab's own copy is all there is.
  }
  return memoryToken;
}

export function storeToken(token: string | null): void {
  memoryToken = token;
  try {
    if (token === null) window.localStorage.removeItem(TOKEN_KEY);
    else window.localStorage.setItem(TOKEN_KEY, token);
  } catch {
    // A browser with storage blocked still works for this session: the token
    // simply does not survive a reload.
  }
}

/** The API's error body, in the one shape the screens read. */
export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    message: string,
  ) {
    super(message);
  }
}

interface Envelope<T> {
  data: T;
  meta?: { request_id?: string };
}

/**
 * One request, with the envelope unwrapped.
 *
 * A 401 clears the token: the console then shows the sign-in screen instead of
 * an empty list that looks like "there is nothing here".
 */
export async function apiRequest<T>(path: string, init: RequestInit = {}): Promise<T> {
  if (!hasApiConfig) throw new ApiError(0, 'not_configured', 'VITE_API_URL is not set for this build.');

  const token = storedToken();
  const headers = new Headers(init.headers);
  if (init.body !== undefined && !headers.has('content-type')) headers.set('content-type', 'application/json');
  if (token) headers.set('authorization', `Bearer ${token}`);

  let response = await fetch(`${BASE}${path}`, { ...init, headers });

  // An expired access token is not a signed-out admin: ask for a new pair once
  // and repeat the request before deciding anything.
  if (response.status === 401 && token && (await refreshOnce())) {
    const retryHeaders = new Headers(init.headers);
    if (init.body !== undefined && !retryHeaders.has('content-type')) retryHeaders.set('content-type', 'application/json');
    const fresh = storedToken();
    if (fresh) retryHeaders.set('authorization', `Bearer ${fresh}`);
    response = await fetch(`${BASE}${path}`, { ...init, headers: retryHeaders });
  }

  const text = await response.text();
  const body = text.length > 0 ? (JSON.parse(text) as Envelope<T> & { error?: { code: string; message: string } }) : null;

  if (!response.ok) {
    if (response.status === 401) {
      // An expired or revoked token is not an error to show an admin: it means
      // there is no session, so the shell sends him to sign in.
      clearSession();
      window.dispatchEvent(new Event(UNAUTHORIZED_EVENT));
    }
    const error = body?.error;
    throw new ApiError(response.status, error?.code ?? 'request_failed', error?.message ?? `The API answered ${response.status}.`);
  }
  return (body as Envelope<T>).data;
}

export const api = {
  get: <T>(path: string) => apiRequest<T>(path),
  post: <T>(path: string, body?: unknown) =>
    apiRequest<T>(path, { method: 'POST', body: body === undefined ? undefined : JSON.stringify(body) }),
  patch: <T>(path: string, body: unknown) => apiRequest<T>(path, { method: 'PATCH', body: JSON.stringify(body) }),
  put: <T>(path: string, body: unknown) => apiRequest<T>(path, { method: 'PUT', body: JSON.stringify(body) }),
};
