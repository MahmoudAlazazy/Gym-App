import { api } from '../lib/api';

export const AUDIT_PAGE_SIZE = 25;

/** One line of the API's audit trail: who did what, to which row, and when. */
export interface AuditRow {
  id: string;
  actorEmail: string | null;
  actorId: string | null;
  action: string;
  entity: string | null;
  entityId: string | null;
  details: Record<string, unknown> | null;
  ip: string | null;
  at: string;
}

interface ApiAudit {
  id: string;
  actor_id: string | null;
  actor_email: string | null;
  action: string;
  entity: string | null;
  entity_id: string | null;
  details: Record<string, unknown> | null;
  ip: string | null;
  created_at: string;
}

export interface AuditPage {
  rows: AuditRow[];
  total: number;
}

/**
 * The audit trail, from the API.
 *
 * The API already wrote every admin decision into `api.audit_log`; nothing in the
 * console showed it, so the only record of who approved what was a table nobody
 * could open. This is that table, read-only, newest first.
 */
export async function listAudit(page: number): Promise<AuditPage> {
  const data = await api.get<{ items: ApiAudit[]; total?: number }>(
    `/api/v1/admin/audit?page=${page + 1}&limit=${AUDIT_PAGE_SIZE}`,
  );
  return {
    rows: data.items.map((row) => ({
      id: row.id,
      actorEmail: row.actor_email,
      actorId: row.actor_id,
      action: row.action,
      entity: row.entity,
      entityId: row.entity_id,
      details: row.details ?? null,
      ip: row.ip,
      at: row.created_at,
    })),
    total: data.total ?? data.items.length,
  };
}

/**
 * What an action's name means, in the console's own words.
 *
 * The API writes a stable machine name (`subscription.approve`). A screen that
 * printed the machine name would be readable only to whoever wrote the API, so
 * every action it knows gets a sentence, and an unknown one keeps its name
 * rather than being hidden.
 */
const ACTION_LABELS: Record<string, string> = {
  'subscription.approve': 'قبول إيصال اشتراك',
  'subscription.reject': 'رفض إيصال اشتراك',
  'coach.approve': 'قبول طلب مدرب',
  'coach.reject': 'رفض طلب مدرب',
  'coach.update': 'تعديل على مدرب',
  'plan.approved': 'عرض باقة للبيع',
  'plan.rejected': 'رفض باقة',
  'plan.correct': 'تصحيح باقة',
  'user.update': 'تعديل على حساب',
  'settings.update': 'تغيير إعدادات المنصة',
  'settings.commission.update': 'تغيير نسبة العمولة',
  'content.update': 'تعديل صفحة محتوى',
  'content.put': 'تعديل صفحة محتوى',
  'account.delete': 'حذف حساب',
  'target.accept': 'قبول هدف العميل',
  'announcement.send': 'إرسال إشعار',
};

/** The Arabic sentence for an action, which the dictionary turns into English. */
export function actionLabel(action: string): string {
  return ACTION_LABELS[action] ?? action;
}
