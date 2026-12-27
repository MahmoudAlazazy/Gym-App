// One day, one definition.
//
// Every date column used to be written from `toISOString()`, which is the UTC
// date, while the water counter used Africa/Cairo. Between midnight and 02:00
// in Cairo those disagree, so the same day was written under two dates. These
// pin the definition at the hours where the two calendars differ.
import test from 'node:test';
import assert from 'node:assert/strict';

const { dateInCairo } = await import('../dist/util.js');

test('the club day is the Cairo day, not the UTC day', () => {
  // 22:30 UTC on the 25th is already 00:30 on the 26th in Cairo (UTC+2).
  assert.equal(dateInCairo(new Date('2026-12-25T22:30:00Z')), '2026-12-26');
  // 21:59 UTC is still the 25th in Cairo.
  assert.equal(dateInCairo(new Date('2026-12-25T21:59:00Z')), '2026-12-25');
  // Midday agrees in both calendars.
  assert.equal(dateInCairo(new Date('2026-12-25T12:00:00Z')), '2026-12-25');
  // The first minute of the Cairo day belongs to the new day.
  assert.equal(dateInCairo(new Date('2026-12-25T22:00:00Z')), '2026-12-26');
});

test('summer time does not shift the answer', () => {
  // Egypt reintroduced daylight saving, so July is UTC+3: 21:30 UTC is the 26th.
  assert.equal(dateInCairo(new Date('2026-07-25T21:30:00Z')), '2026-07-26');
  assert.equal(dateInCairo(new Date('2026-07-25T20:30:00Z')), '2026-07-25');
});
