import { q } from './db';
import { registerJob } from './jobs';
import { notify } from './notify';

/**
 * A subscription that has run out is a state, not a calculation.
 *
 * Until now `expired` was decided when someone happened to read the row: a
 * client kept coach access until his next request, and nothing told him his
 * period had ended. This moves the row and tells the client, on a job, so the
 * state is the same whichever instance answers and whether or not anyone asks.
 *
 * The rule is the one the product already had: a paid period that ended, on a
 * subscription that was active or past due. No grace period is invented here,
 * and nothing is deleted: the history stays for the renewal that brings it back.
 */

export interface ExpiredRow {
  id: string;
  client_id: string;
  coach_id: string;
}

export async function expireSubscriptions(limit = 200): Promise<ExpiredRow[]> {
  const rows = await q<ExpiredRow>(
    `update api.subscriptions s
        set status = 'expired', updated_at = now()
      where s.id in (
        select id from api.subscriptions
         where status in ('active', 'past_due')
           and current_period_end is not null
           and current_period_end < now()
         order by current_period_end asc
         limit $1
         for update skip locked
      )
      returning s.id, s.client_id, s.coach_id`,
    [limit],
  );
  for (const row of rows) {
    // The row is the record; the push is queued on top of it. A failure to
    // notify must not undo an expiry that is already true.
    await notify({
      userId: row.client_id,
      kind: 'subscription',
      title: 'انتهت مدة اشتراكك',
      body: 'جدّد اشتراكك للرجوع لبرنامجك وتمارينك مع مدربك.',
      data: { subscription_id: row.id, coach_id: row.coach_id },
    }).catch((error: any) => console.error('[lifecycle] notify failed', error?.message || error));
  }
  return rows;
}

registerJob('subscriptions.expire', async () => {
  await expireSubscriptions();
});
