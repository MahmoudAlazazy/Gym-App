/**
 * The settings write: the one place a keystroke used to wipe a commission.
 *
 * The screen refuses a value it cannot read, but the guard belongs here too,
 * because the screen is not the only caller this function will ever have.
 */
import { test } from 'node:test';
import assert from 'node:assert/strict';

const store = new Map();
globalThis.window = {
  location: { pathname: '/console/settings', origin: 'https://api.test' },
  localStorage: {
    getItem: (key) => (store.has(key) ? store.get(key) : null),
    setItem: (key, value) => store.set(key, String(value)),
    removeItem: (key) => store.delete(key),
  },
  dispatchEvent: () => true,
};

const { saveSettings, readSettings } = await import('../.test-build/data/settings.js');
const { storeToken } = await import('../.test-build/lib/api.js');

storeToken('access-1');

test('a save with no rate and no basis is refused instead of clearing everything', async () => {
  await assert.rejects(
    () => saveSettings({ percentCoachSubscription: null, percentClientPayment: null, basis: null, adminId: 'a' }),
    /Nothing to save/,
  );
});

test('a save sends the rates it was given and the basis beside them', async () => {
  let body = null;
  globalThis.fetch = async (_url, init = {}) => {
    body = JSON.parse(String(init.body));
    return new Response(JSON.stringify({ data: { settings: [] } }), { status: 200 });
  };
  await saveSettings({ percentCoachSubscription: 15, percentClientPayment: null, basis: 'coach_subscription', adminId: 'a' });
  assert.deepEqual(body, { coach_subscription_percent: 15, basis: 'coach_subscription' });
});

test('a settings read with no saved row reports no change time, not the moment the page opened', async () => {
  globalThis.fetch = async () =>
    new Response(
      JSON.stringify({ data: { settings: [], commission: { coach_subscription_percent: 0, client_payment_percent: 0, basis: null } } }),
      { status: 200 },
    );
  const read = await readSettings();
  assert.equal(read.status, 'ok');
  assert.equal(read.settings.updatedAt, null);
});
