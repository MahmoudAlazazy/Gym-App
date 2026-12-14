import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import type { Database } from './database.types';

const url = (import.meta.env.VITE_SUPABASE_URL ?? '').trim();
const anonKey = (import.meta.env.VITE_SUPABASE_ANON_KEY ?? '').trim();

/** True when both values are present in the environment. */
export const hasSupabaseConfig = url.length > 0 && anonKey.length > 0;

let client: SupabaseClient<Database> | null = null;

/**
 * The single Supabase client for the whole console.
 *
 * It is created on first use, not at import time, so a half-filled `.env.local`
 * shows the setup screen instead of crashing before React mounts. The key is the
 * project's publishable key: it ships in the browser bundle by design, and every
 * read below is still filtered by row level security on the server.
 */
export function supabase(): SupabaseClient<Database> {
  if (!client) {
    if (!hasSupabaseConfig) throw new Error('Supabase is not configured: set VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY.');
    client = createClient<Database>(url, anonKey, {
      auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: false },
    });
  }
  return client;
}
