import { supabase } from '../lib/supabase';
import { t } from '../lib/copy';

/**
 * When someone last did something, and what it was.
 *
 * There is no "last opened the app" column on his project yet
 * (supabase/25-last-seen.sql adds one, and the apps write it). Until then the
 * console answers with what the database can prove: the last workout logged, the
 * last meal photo, the last clip, the last message. It is labelled activity, not
 * a visit, because that is what it is.
 */
export type ActivityKind = 'workout' | 'meal' | 'clip' | 'message' | 'seen';
export type Activity = { at: string; what: ActivityKind };

const KIND_LABELS: Record<ActivityKind, string> = {
  get workout() {
    return t('تمرين مسجّل');
  },
  get meal() {
    return t('صورة أكل');
  },
  get clip() {
    return t('فيديو مراجعة');
  },
  get message() {
    return t('رسالة');
  },
  get seen() {
    return t('فتح التطبيق');
  },
};

export function activityLabel(activity: Activity): string {
  return KIND_LABELS[activity.what];
}

type Source = {
  table: 'workout_logs' | 'meal_photos' | 'workout_clips' | 'chat_messages';
  /** The column that says when it happened: a log has completed_at, the rest created_at. */
  column: 'created_at' | 'completed_at';
  what: ActivityKind;
};

const SOURCES: Source[] = [
  { table: 'workout_logs', column: 'completed_at', what: 'workout' },
  { table: 'meal_photos', column: 'created_at', what: 'meal' },
  { table: 'workout_clips', column: 'created_at', what: 'clip' },
  { table: 'chat_messages', column: 'created_at', what: 'message' },
];

/**
 * The last thing each of these people did. Rows come back newest first and the
 * newest one per person wins, so this is one bounded query per source rather
 * than a scan of every table.
 */
export async function lastActivity(ids: string[]): Promise<Map<string, Activity>> {
  const result = new Map<string, Activity>();
  if (ids.length === 0) return result;

  const answers = await Promise.all(
    SOURCES.map((source) =>
      supabase()
        .from(source.table)
        .select(`client_id, ${source.column}`)
        .in('client_id', ids)
        .order(source.column, { ascending: false })
        .limit(500),
    ),
  );

  for (const [index, answer] of answers.entries()) {
    // A table the project does not have yet is not a reason to fail the screen.
    if (answer.error) continue;
    const source = SOURCES[index];
    for (const row of (answer.data ?? []) as unknown as Record<string, string>[]) {
      const at = row[source.column];
      const clientId = row.client_id;
      if (!at || !clientId) continue;
      const existing = result.get(clientId);
      if (!existing || at > existing.at) {
        result.set(clientId, { at, what: source.what });
      }
    }
  }
  return result;
}

/**
 * `profiles.last_seen_at`, when the column is on the project.
 *
 * Returns null when it is not, so the caller keeps using derived activity and
 * never prints an empty column that reads as nobody ever opening the app.
 */
export async function lastSeen(ids: string[]): Promise<Map<string, string> | null> {
  if (ids.length === 0) return new Map();
  const { data, error } = await supabase().from('profiles').select('id, last_seen_at').in('id', ids);
  if (error) {
    if (/last_seen_at|column .* does not exist|42703|PGRST204/i.test(error.message)) return null;
    throw new Error(error.message);
  }
  const seen = new Map<string, string>();
  for (const row of (data ?? []) as { id: string; last_seen_at: string | null }[]) {
    if (row.last_seen_at) seen.set(row.id, row.last_seen_at);
  }
  return seen;
}
