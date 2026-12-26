import { tx } from '../db';
import { audit, conflict, notFound } from '../util';
import { addMonths } from '../domain';
import { activatePending, findForReview, insertReceiptPayment, markRejected, recountCoachClients } from '../repos/subscriptions';

/**
 * What approving or rejecting a receipt means.
 *
 * One review has one outcome, and the three writes it causes - access, the
 * money row, the coach's counter - commit together or not at all. This used to
 * live inside two route handlers; the rules are the same, moved here so the
 * transaction has one owner and so the behaviour can be tested without HTTP.
 */

export interface ApproveResult {
  status: 'already_active' | 'activated';
  subscription: any;
  payment?: any;
}

export async function approveSubscription(admin: { id: string; email: string }, subscriptionId: string): Promise<ApproveResult> {
  const sub = await findForReview(subscriptionId);
  if (!sub) throw notFound('No such subscription');
  // Idempotent on purpose: a second click on an already-approved row answers
  // what happened, and writes nothing.
  if (sub.status === 'active') return { status: 'already_active', subscription: sub };
  if (sub.status !== 'pending') {
    throw conflict(`Only a pending subscription can be approved; this one is ${sub.status}.`, 'not_pending');
  }

  const start = new Date();
  const end = await addMonths(start, sub.interval_months ?? 1);

  const result = await tx(async (c) => {
    const updated = await activatePending(c, sub.id, start.toISOString(), end.toISOString(), admin.id);
    // Two admins reviewing the same receipt at once: the second update matches
    // no row, and the whole transaction rolls back rather than booking a second
    // payment for the same period.
    if (!updated) throw conflict('That subscription was reviewed a moment ago.', 'already_reviewed');
    const payment = await insertReceiptPayment(c, sub);
    await recountCoachClients(c, sub.coach_id);
    return { subscription: updated, payment };
  });

  await audit({
    actorId: admin.id,
    actorEmail: admin.email,
    action: 'subscription.approve',
    entity: 'subscription',
    entityId: sub.id,
    details: { amount_cents: sub.price_cents, currency: sub.currency },
  });
  return { status: 'activated', ...result };
}

export async function rejectSubscription(
  admin: { id: string; email: string },
  subscriptionId: string,
  reason: string | null,
): Promise<{ status: 'rejected'; subscription: any }> {
  const row = await markRejected(subscriptionId, admin.id, reason);
  if (!row) throw notFound('No such subscription');
  await recountCoachClients(null, row.coach_id);
  await audit({
    actorId: admin.id,
    actorEmail: admin.email,
    action: 'subscription.reject',
    entity: 'subscription',
    entityId: subscriptionId,
    details: { reason },
  });
  return { status: 'rejected', subscription: row };
}
