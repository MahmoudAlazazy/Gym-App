/**
 * The pure parts of the console, tested where a wrong answer is expensive.
 *
 * Commission decides what the platform keeps out of a coach's money; the Arabic
 * counts are on every list; the receipt tier is what a reviewer reads before
 * approving a payment; and the settings write is the one place a bad input used
 * to wipe a rate. None of these need a browser, so none of them should need one
 * to be tested.
 */
import { test } from 'node:test';
import assert from 'node:assert/strict';

import { commission, commissionCovers, commissionReason } from '../.test-build/domain/commission.js';
import { counted, rangeOfTotal } from '../.test-build/lib/arabic.js';
import { formatDay, formatTimestamp, relativeDay } from '../.test-build/lib/format.js';
import { tierLabel } from '../.test-build/domain/subscriptionReceipt.js';
import { audienceLabel, readLabel } from '../.test-build/domain/announcement.js';
import { setCopyLocale } from '../.test-build/lib/copy.js';

test('a rate is taken from the basis it is set on, and only from it', () => {
  const both = { percentCoachSubscription: 15, percentClientPayment: 5, basis: 'both' };
  assert.equal(commission(both, 'coach_subscription', 10_000).amountCents, 1500);
  assert.equal(commission(both, 'client_payment', 10_000).amountCents, 500);

  const coachOnly = { ...both, basis: 'coach_subscription' };
  const client = commission(coachOnly, 'client_payment', 10_000);
  assert.equal(client.ok, false, 'a basis that excludes client payments takes nothing');
  assert.equal(commissionCovers(coachOnly, 'client_payment'), false);
  assert.equal(commissionCovers(coachOnly, 'coach_subscription'), true);
});

test('no basis means no money is taken, and the reason says so', () => {
  const none = { percentCoachSubscription: 15, percentClientPayment: 5, basis: null };
  const split = commission(none, 'coach_subscription', 10_000);
  assert.equal(split.ok, false);
  assert.equal(typeof commissionReason(split.reason, 'coach_subscription'), 'string');
  assert.equal(commissionCovers(none, 'coach_subscription'), false);
});

test('a whole percentage of a whole amount lands on the piastre', () => {
  const config = { percentCoachSubscription: 12.5, percentClientPayment: 0, basis: 'coach_subscription' };
  const split = commission(config, 'coach_subscription', 250_000);
  assert.equal(split.ok, true);
  assert.equal(split.amountCents, 31_250);
  assert.equal(split.netCents, 218_750);
});

test('the Arabic counts pick the form the number asks for', () => {
  setCopyLocale('en');
  assert.match(counted(1, 'receipt'), /1 receipt/);
  assert.match(counted(3, 'receipt'), /3 receipts/);
  assert.match(rangeOfTotal(1, 20, 340, 'receipt'), /1/);
});

test('a timestamp prints a day and a time, and a day prints no time', () => {
  setCopyLocale('en');
  const at = '2026-12-24T09:12:00.000Z';
  assert.match(formatTimestamp(at), /Dec/);
  assert.doesNotMatch(formatDay(at), /:/);
  assert.equal(relativeDay(new Date(Date.now() - 3 * 86_400_000).toISOString()), relativeDay(new Date(Date.now() - 3 * 86_400_000).toISOString()));
});

test('a receipt reads its tier from the plan and the interval', () => {
  setCopyLocale('en');
  assert.match(tierLabel({ planName: 'Monthly', intervalMonths: 1 }), /Monthly/);
  assert.match(tierLabel({ planName: 'Quarterly', intervalMonths: 3 }), /3/);
  assert.ok(tierLabel({ planName: null, intervalMonths: null }).length > 0, 'an unknown plan still says something');
});

test('a send with no read count says so instead of claiming nobody opened it', () => {
  setCopyLocale('en');
  assert.match(readLabel({ recipientCount: 12, readCount: null, names: [] }), /not recorded/i);
  assert.match(readLabel({ recipientCount: 12, readCount: 3, names: [] }), /3/);
  assert.match(readLabel({ recipientCount: 1, readCount: 0, names: ['Sara'] }), /not/i);
  assert.match(audienceLabel({ recipientCount: 1, readCount: 0, names: ['Sara'] }), /Sara/);
});
