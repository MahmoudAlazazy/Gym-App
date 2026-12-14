import { t } from '../lib/copy';

/**
 * When someone last did something, and what it was.
 *
 * The API has no "last opened the app" column, so this answers with what the
 * data can prove: the last workout logged, the last meal logged, the last form
 * check sent, the last message written. It is labelled activity, not a visit,
 * because that is what it is.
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
  return KIND_LABELS[activity.what] ?? KIND_LABELS.seen;
}
