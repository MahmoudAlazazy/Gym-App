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
import type { ApiPathWithQuery } from './api.generated';

const CONFIGURED = ((import.meta as { env?: Record<string, string | undefined> }).env?.VITE_API_URL ?? '')
  .trim()
  .replace(/\/+$/, '');

/**
 * Where the API is.
 *
 * The build that the API serves lives on the API's own origin under /console/,
 * so there is nothing to configure: same origin, relative paths. The GitHub
 * Pages mirror is a different origin and must be told, which is what
 * VITE_API_URL is for.
 */
const BASE = CONFIGURED || (window.location.pathname.startsWith('/console') ? window.location.origin : '');
const IDENTITY_KEY = 'fitclub.admin.identity';

/**
 * The session, in a cookie the page's JavaScript cannot read.
 *
 * The token used to live here in local storage, where any script that managed to
 * run on the document could read a refresh token valid for a month. The API now
 * sets it as an HttpOnly cookie, so this file no longer holds a secret at all:
 * every request simply says `credentials: 'include'`, and a refused session is a
 * 401 that ends the session here.
 *
 * What is kept is the account's name and role, which is not a secret and lets the
 * first paint greet the right person while the API is asked whether the session
 * is still real.
 */
let memoryIdentity: unknown = null;

/** Fired when the API refuses the session, so the shell can send him to sign in. */
export const UNAUTHORIZED_EVENT = 'fitclub:unauthorized';

/** The account the console last signed in with, kept next to the session. */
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
    // Storage blocked: the name is remembered for this tab only.
  }
}

/** Forget the name this tab was holding. The cookie is cleared by the API. */
export function clearSession(): void {
  storeIdentity(null);
}

/**
 * One refresh attempt, shared by every caller in flight.
 *
 * The refresh token is in the cookie the API set, so there is nothing to send:
 * the browser brings it. The API hands back a new pair and replaces both cookies.
 */
let refreshing: Promise<boolean> | null = null;

async function refreshOnce(): Promise<boolean> {
  if (refreshing) return refreshing;
  refreshing = (async () => {
    try {
      const response = await fetchWithDeadline(`${BASE}/api/v1/auth/refresh`, {
        method: 'POST',
        credentials: 'include',
        headers: { 'content-type': 'application/json' },
        body: '{}',
      });
      if (!response.ok) return false;
      const body = (await response.json()) as Envelope<{ access_token?: string }>;
      return Boolean(body.data?.access_token);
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
/**
 * How long one call may take before it is given up on.
 *
 * Render's free instance sleeps when nobody has asked it anything for a while,
 * and the first request after that waits for the container to start. Without a
 * limit the screen waits forever with no way out; with one, the caller gets a
 * failure it can show and a retry button that works.
 */
export const REQUEST_TIMEOUT_MS = 25_000;

/** One fetch, with a deadline, and a failure that is always an ApiError. */
async function fetchWithDeadline(url: string, init: RequestInit): Promise<Response> {
  const controller = new AbortController();
  const outer = init.signal;
  const relay = () => controller.abort();
  if (outer) {
    if (outer.aborted) controller.abort();
    else outer.addEventListener('abort', relay);
  }
  const timer = setTimeout(() => controller.abort(), REQUEST_TIMEOUT_MS);
  try {
    return await fetch(url, { ...init, signal: controller.signal });
  } catch (error) {
    if (controller.signal.aborted && !outer?.aborted) {
      throw new ApiError(0, 'timeout', `The API did not answer within ${REQUEST_TIMEOUT_MS / 1000} seconds. Try again.`);
    }
    throw new ApiError(0, 'network_error', `The API could not be reached: ${(error as Error).message}`);
  } finally {
    clearTimeout(timer);
    outer?.removeEventListener('abort', relay);
  }
}

export async function apiRequest<T>(path: ApiPathWithQuery, init: RequestInit = {}): Promise<T> {
  if (!hasApiConfig) throw new ApiError(0, 'not_configured', 'VITE_API_URL is not set for this build.');

  const headers = new Headers(init.headers);
  if (init.body !== undefined && !headers.has('content-type')) headers.set('content-type', 'application/json');

  let response = await fetchWithDeadline(`${BASE}${path}`, { ...init, headers, credentials: 'include' });

  // An expired access token is not a signed-out admin: ask for a new pair once
  // and repeat the request before deciding anything.
  if (response.status === 401 && (await refreshOnce())) {
    const retryHeaders = new Headers(init.headers);
    if (init.body !== undefined && !retryHeaders.has('content-type')) retryHeaders.set('content-type', 'application/json');
    response = await fetchWithDeadline(`${BASE}${path}`, { ...init, headers: retryHeaders, credentials: 'include' });
  }

  const text = await response.text();
  // A sleeping instance answers 502 with a page, not with the API's envelope:
  // parsing that as JSON threw a SyntaxError the screens showed as a technical
  // string, so a body that is not JSON becomes the same ApiError as any other
  // failure, and the caller renders one message it knows.
  let body: (Envelope<T> & { error?: { code: string; message: string } }) | null = null;
  let unreadable = false;
  if (text.trim().length > 0) {
    try {
      body = JSON.parse(text) as Envelope<T> & { error?: { code: string; message: string } };
    } catch {
      unreadable = true;
    }
  }

  if (!response.ok) {
    if (response.status === 401) {
      // An expired or revoked token is not an error to show an admin: it means
      // there is no session, so the shell sends him to sign in.
      clearSession();
      window.dispatchEvent(new Event(UNAUTHORIZED_EVENT));
    }
    const error = body?.error;
    throw new ApiError(
      response.status,
      error?.code ?? (unreadable ? 'unreadable_response' : 'request_failed'),
      error?.message ??
        (unreadable
          ? `The API answered ${response.status} with something that is not JSON. The server may still be starting: try again in a moment.`
          : `The API answered ${response.status}.`),
    );
  }
  if (unreadable || body === null) {
    throw new ApiError(response.status, 'unreadable_response', 'The API answered with something that is not JSON. Try again in a moment.');
  }
  return body.data;
}

export const api = {
  get: <T>(path: ApiPathWithQuery) => apiRequest<T>(path),
  post: <T>(path: ApiPathWithQuery, body?: unknown) =>
    apiRequest<T>(path, { method: 'POST', body: body === undefined ? undefined : JSON.stringify(body) }),
  patch: <T>(path: ApiPathWithQuery, body: unknown) => apiRequest<T>(path, { method: 'PATCH', body: JSON.stringify(body) }),
  put: <T>(path: ApiPathWithQuery, body: unknown) => apiRequest<T>(path, { method: 'PUT', body: JSON.stringify(body) }),
};
