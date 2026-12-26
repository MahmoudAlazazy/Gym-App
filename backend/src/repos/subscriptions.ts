import { PoolClient } from 'pg';
import { one, q } from '../db';

/**
 * The subscription rows, and only the rows.
 *
 * These functions answer questions and write rows; they decide nothing. The
 * rules about what may follow what live in services/subscriptions.ts, which is
 * the only place that owns the transaction. Keeping the two apart is what makes
 * the money path testable without an HTTP request and readable without scrolling
 * through fifteen hundred lines of route definitions.
 */

export interface SubscriptionForReview {
  id: string;
  client_id: string;
  coach_id: string;
  plan_id: string;
  status: string;
  receipt_url: string | null;
  price_cents: number;
  currency: string;
  interval_months: number | null;
}

export async function findForReview(id: string): Promise<SubscriptionForReview | null> {
  return one<SubscriptionForReview>(
    `select s.id, s.client_id, s.coach_id, s.plan_id, s.status, s.receipt_url,
            p.price_cents, p.currency, p.interval_months
       from api.subscriptions s
       join api.plans p on p.id = s.plan_id
      where s.id = $1`,
    [id],
  );
}

/** Moves a pending row to active. The `status = 'pending'` predicate is the guard. */
export async function activatePending(c: PoolClient, id: string, start: string, end: string, adminId: string): Promise<any | null> {
  const res = await c.query(
    `update api.subscriptions set status = 'active', started_at = $2, current_period_end = $3,
       reviewed_by = $4, reviewed_at = now(), updated_at = now()
     where id = $1 and status = 'pending' returning *`,
    [id, start, end, adminId],
  );
  return res.rows[0] ?? null;
}

/** The money row a receipt stands for. */
export async function insertReceiptPayment(c: PoolClient, sub: SubscriptionForReview): Promise<any> {
  const res = await c.query(
    `insert into api.payments (subscription_id, client_id, coach_id, amount_cents, currency, status, method, reference, kind)
     values ($1,$2,$3,$4,$5,'paid','transfer_receipt',$6,'client_payment') returning *`,
    [sub.id, sub.client_id, sub.coach_id, sub.price_cents, sub.currency, sub.receipt_url ?? null],
  );
  return res.rows[0];
}

/** The stored counter, recomputed from the rows it counts. */
export async function recountCoachClients(c: PoolClient | null, coachId: string): Promise<void> {
  const sql = `update api.coaches
                  set clients_count = (select count(*) from api.subscriptions where coach_id = $1 and status = 'active')
                where user_id = $1`;
  if (c) await c.query(sql, [coachId]);
  else await q(sql, [coachId]);
}

export async function markRejected(id: string, adminId: string, reason: string | null): Promise<any | null> {
  return one(
    `update api.subscriptions set status = 'rejected', review_note = $3, reviewed_by = $2,
       reviewed_at = now(), updated_at = now()
     where id = $1 returning *`,
    [id, adminId, reason],
  );
}
