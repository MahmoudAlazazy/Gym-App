import type { Role } from '../lib/database.types';
import { supabase } from '../lib/supabase';

export interface Identity {
  userId: string;
  email: string | null;
  fullName: string | null;
  /** Null when the auth user has no profiles row at all. */
  role: Role | null;
}

export async function signIn(email: string, password: string): Promise<void> {
  const { error } = await supabase().auth.signInWithPassword({ email: email.trim(), password });
  if (error) throw new Error(error.message);
}

export async function signOut(): Promise<void> {
  await supabase().auth.signOut();
}

/** Who the signed-in user is, and what his profiles row says he may do. */
export async function fetchIdentity(): Promise<Identity> {
  const { data: userData, error: userError } = await supabase().auth.getUser();
  if (userError) throw new Error(userError.message);
  const user = userData.user;
  if (!user) throw new Error('Not signed in.');

  const { data, error } = await supabase()
    .from('profiles')
    .select('id, role, full_name')
    .eq('id', user.id)
    .maybeSingle();
  if (error) throw new Error(error.message);

  return {
    userId: user.id,
    email: user.email ?? null,
    fullName: data?.full_name ?? null,
    role: data?.role ?? null,
  };
}
