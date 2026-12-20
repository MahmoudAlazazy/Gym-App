"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.commission = commission;
exports.myCoachId = myCoachId;
exports.assertCoachOwnsClient = assertCoachOwnsClient;
exports.coachPlanOwned = coachPlanOwned;
exports.workoutOwned = workoutOwned;
exports.clientOfCoach = clientOfCoach;
exports.recordPayment = recordPayment;
exports.addMonths = addMonths;
const db_1 = require("./db");
const util_1 = require("./util");
async function commission() {
    const row = await (0, db_1.one)(`select value from api.settings where key = 'commission'`);
    const v = row?.value ?? {};
    // The basis is which kind of money the platform takes its cut from. It is
    // stored with the rates and null until an admin picks one, so nothing is
    // deducted on a guess.
    const basis = v.basis === 'coach_subscription' || v.basis === 'client_payment' || v.basis === 'both' ? v.basis : null;
    return {
        coach_subscription_percent: Number(v.coach_subscription_percent ?? 10),
        client_payment_percent: Number(v.client_payment_percent ?? 10),
        basis,
    };
}
/**
 * The coach a client is actually entitled to right now.
 *
 * `status = 'active'` alone was not enough: nothing moves a subscription to
 * `expired` when its paid period runs out, so a member kept coach access for
 * ever after the first payment. A row with a period end in the past no longer
 * counts. A null period end (an admin-approved arrangement with no end date)
 * still does.
 */
async function myCoachId(clientId) {
    const row = await (0, db_1.one)(`select coach_id from api.subscriptions
      where client_id = $1 and status = 'active'
        and (current_period_end is null or current_period_end > now())
      order by created_at desc limit 1`, [clientId]);
    return row?.coach_id ?? null;
}
async function assertCoachOwnsClient(coachId, clientId) {
    const row = await (0, db_1.one)(`select id from api.subscriptions
      where coach_id = $1 and client_id = $2 and status in ('active','past_due')
        and (current_period_end is null or current_period_end > now())
      order by created_at desc limit 1`, [coachId, clientId]);
    if (!row)
        throw (0, util_1.forbidden)('That client is not on your active roster.', 'not_your_client');
}
async function coachPlanOwned(coachId, planId) {
    const row = await (0, db_1.one)(`select * from api.plans where id = $1 and coach_id = $2`, [planId, coachId]);
    if (!row)
        throw (0, util_1.notFound)('No such plan for this coach');
    return row;
}
async function workoutOwned(coachId, workoutId) {
    const row = await (0, db_1.one)(`select * from api.workouts where id = $1 and coach_id = $2`, [workoutId, coachId]);
    if (!row)
        throw (0, util_1.notFound)('No such workout for this coach');
    return row;
}
async function clientOfCoach(coachId, clientId) {
    await assertCoachOwnsClient(coachId, clientId);
    const row = await (0, db_1.one)(`select u.id, u.email, u.full_name, u.phone, u.avatar_url, s.status as subscription_status, s.current_period_end
       from api.users u
       left join api.subscriptions s on s.client_id = u.id and s.coach_id = $1 and s.status in ('active','past_due')
      where u.id = $2`, [coachId, clientId]);
    if (!row)
        throw (0, util_1.notFound)('No such client');
    return row;
}
async function recordPayment(opts) {
    return (0, db_1.one)(`insert into api.payments (subscription_id, client_id, coach_id, amount_cents, currency, status, method, reference, raw)
     values ($1,$2,$3,$4,$5,$6,$7,$8,$9) returning *`, [
        opts.subscription_id,
        opts.client_id,
        opts.coach_id,
        opts.amount_cents,
        opts.currency ?? 'EGP',
        opts.status ?? 'paid',
        opts.method ?? null,
        opts.reference ?? null,
        opts.raw ? JSON.stringify(opts.raw) : null,
    ]);
}
async function addMonths(date, months) {
    const d = new Date(date.getTime());
    d.setMonth(d.getMonth() + months);
    return d;
}
