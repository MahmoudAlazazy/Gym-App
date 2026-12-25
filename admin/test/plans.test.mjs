/**
 * The plans screen's two writes, tested at the seam where a mistake is invisible.
 *
 * A club plan has no coach, and the console has to say so with a null the API
 * accepts; a plan made for one coach has to carry that coach. The screen looks
 * right either way, so the request body is the only place the difference shows.
 */
import { test, beforeEach } from 'node:test';
import assert from 'node:assert/strict';

function installWindow() {
  const store = new Map();
  globalThis.window = {
    location: { pathname: '/console/plans', origin: 'https://api.test' },
    localStorage: {
      getItem: (key) => (store.has(key) ? store.get(key) : null),
      setItem: (key, value) => store.set(key, String(value)),
      removeItem: (key) => store.delete(key),
    },
    dispatchEvent: () => true,
  };
  globalThis.Event = globalThis.Event ?? class {
    constructor(type) {
      this.type = type;
    }
  };
}

function json(body, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } });
}

const CLUB_PLAN = {
  id: 'p-club',
  coach_id: null,
  coach_name: null,
  coach_email: null,
  origin: 'admin',
  name: 'Club monthly',
  name_ar: 'باقة النادي الشهرية',
  price_cents: 80000,
  currency: 'EGP',
  interval_months: 1,
  sessions_per_month: 8,
  features: ['Gym access'],
  features_ar: ['دخول الجيم'],
  review_status: 'approved',
  review_note: null,
  reviewed_by_name: 'Mahmoud',
  is_active: true,
  updated_at: '2026-12-25T03:10:00.000Z',
};

let plans;

beforeEach(async () => {
  installWindow();
  plans = await import(`../.test-build/data/plans.js?case=${Math.random()}`);
  const api = await import(`../.test-build/lib/api.js?case=${Math.random()}`);
  api.storeToken('access-1');
});

test('a plan with no coach comes back as the club own, not as a missing coach', async () => {
  globalThis.fetch = async () => json({ data: { items: [CLUB_PLAN], total: 1 } });
  const page = await plans.listPlans({ status: null, page: 0 });
  assert.equal(page.rows[0].coachId, null);
  assert.equal(page.rows[0].origin, 'admin');
  assert.equal(page.total, 1);
});

test('a plan written for every coach is sent with a null coach', async () => {
  let sent = null;
  globalThis.fetch = async (_url, init = {}) => {
    sent = JSON.parse(init.body);
    return json({ data: { plan: CLUB_PLAN } });
  };
  const row = await plans.createPlan({
    coachId: null,
    name: 'Club monthly',
    nameAr: 'باقة النادي الشهرية',
    priceCents: 80000,
    intervalMonths: 1,
    sessionsPerMonth: 8,
    features: ['Gym access'],
    featuresAr: ['دخول الجيم'],
  });
  assert.equal(sent.coach_id, null);
  assert.equal(sent.price_cents, 80000);
  assert.equal(sent.name_ar, 'باقة النادي الشهرية');
  assert.deepEqual(sent.features_ar, ['دخول الجيم']);
  assert.equal(row.coachId, null);
});

test('a plan written for one coach carries him, and no session count is left out', async () => {
  let sent = null;
  globalThis.fetch = async (_url, init = {}) => {
    sent = JSON.parse(init.body);
    return json({ data: { plan: { ...CLUB_PLAN, coach_id: 'co-1', coach_name: 'Ahmed' } } });
  };
  await plans.createPlan({
    coachId: 'co-1',
    name: 'Three months with Ahmed',
    nameAr: '٣ شهور مع أحمد',
    priceCents: 210000,
    intervalMonths: 3,
    sessionsPerMonth: null,
    features: [],
    featuresAr: [],
  });
  assert.equal(sent.coach_id, 'co-1');
  assert.equal(sent.interval_months, 3);
  assert.equal('sessions_per_month' in sent, false, 'an empty session count is not sent as null');
});
