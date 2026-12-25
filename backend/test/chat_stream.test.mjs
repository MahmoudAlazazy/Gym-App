// The coach's chat is pushed, not asked for.
//
// The app used to poll every four seconds. A message now opens a stream and
// arrives on it. These pin the three things that make that safe: the stream is
// only for a client this coach actually has, a message for another client never
// lands on it, and the stream says what it is.
import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { bootApp, makeDb, token, JWT_SECRET } from './helpers.mjs';

process.env.JWT_SECRET = JWT_SECRET;
process.env.NODE_ENV = 'test';
process.env.CORS_ORIGINS = 'https://console.example';

const require = createRequire(import.meta.url);
const { deliverChatSignal } = require('../dist/live.js');

const COACH_ID = '44444444-4444-4444-4444-444444444444';
const CLIENT_ID = '11111111-1111-1111-1111-111111111111';
const OTHER_CLIENT = '22222222-2222-2222-2222-222222222222';
const COACH = {
  id: COACH_ID,
  email: 'coach@example.com',
  role: 'coach',
  status: 'active',
  full_name: 'Coach',
  avatar_url: null,
  coach_status: 'approved',
  token_version: 0,
};
const authRow = { match: 'coalesce(u.token_version, 0)', rows: [COACH] };
const ownsRow = { match: 'from api.subscriptions', rows: [{ id: CLIENT_ID }] };

/** Reads the stream until [predicate] is happy with what has arrived. */
async function readUntil(reader, predicate, budgetMs = 2000) {
  const decoder = new TextDecoder();
  let buffer = '';
  const deadline = Date.now() + budgetMs;
  while (Date.now() < deadline) {
    const chunk = await Promise.race([
      reader.read(),
      new Promise((resolve) => setTimeout(() => resolve({ timeout: true }), deadline - Date.now())),
    ]);
    if (chunk.timeout) break;
    if (chunk.done) break;
    buffer += decoder.decode(chunk.value, { stream: true });
    if (predicate(buffer)) return buffer;
  }
  return buffer;
}

test('the stream opens as an event stream for a client the coach has', async () => {
  const db = makeDb([authRow, ownsRow]);
  const { server, base } = await bootApp(db);
  const controller = new AbortController();
  try {
    const res = await fetch(`${base}/api/v1/coach/chat/${CLIENT_ID}/stream`, {
      headers: { Authorization: `Bearer ${token({ sub: COACH_ID, role: 'coach' })}` },
      signal: controller.signal,
    });
    assert.equal(res.status, 200);
    assert.match(res.headers.get('content-type') ?? '', /text\/event-stream/);
    assert.equal(res.headers.get('x-accel-buffering'), 'no');
    const connected = await readUntil(res.body.getReader(), (b) => b.includes(': connected'));
    assert.match(connected, /: connected/);
  } finally {
    controller.abort();
    server.close();
  }
});

test('a message for this client arrives on the stream', async () => {
  const db = makeDb([authRow, ownsRow]);
  const { server, base } = await bootApp(db);
  const controller = new AbortController();
  try {
    const res = await fetch(`${base}/api/v1/coach/chat/${CLIENT_ID}/stream`, {
      headers: { Authorization: `Bearer ${token({ sub: COACH_ID, role: 'coach' })}` },
      signal: controller.signal,
    });
    const reader = res.body.getReader();
    await readUntil(reader, (b) => b.includes(': connected'));
    deliverChatSignal({
      clientId: CLIENT_ID,
      coachId: COACH_ID,
      messageId: 'm1',
      message: { id: 'm1', body: 'hello', client_id: CLIENT_ID },
    });
    const body = await readUntil(reader, (b) => b.includes('data:'));
    assert.match(body, /event: message/);
    assert.match(body, /"body":"hello"/);
  } finally {
    controller.abort();
    server.close();
  }
});

test('a message for another client never lands on this stream', async () => {
  const db = makeDb([authRow, ownsRow]);
  const { server, base } = await bootApp(db);
  const controller = new AbortController();
  try {
    const res = await fetch(`${base}/api/v1/coach/chat/${CLIENT_ID}/stream`, {
      headers: { Authorization: `Bearer ${token({ sub: COACH_ID, role: 'coach' })}` },
      signal: controller.signal,
    });
    const reader = res.body.getReader();
    await readUntil(reader, (b) => b.includes(': connected'));
    deliverChatSignal({
      clientId: OTHER_CLIENT,
      coachId: COACH_ID,
      messageId: 'm2',
      message: { id: 'm2', body: 'not for you' },
    });
    const body = await readUntil(reader, (b) => b.includes('not for you'), 400);
    assert.equal(body.includes('not for you'), false);
  } finally {
    controller.abort();
    server.close();
  }
});

test('a coach without that client gets no stream at all', async () => {
  const db = makeDb([authRow, { match: 'from api.subscriptions', rows: [] }]);
  const { server, base } = await bootApp(db);
  const controller = new AbortController();
  try {
    const res = await fetch(`${base}/api/v1/coach/chat/${CLIENT_ID}/stream`, {
      headers: { Authorization: `Bearer ${token({ sub: COACH_ID, role: 'coach' })}` },
      signal: controller.signal,
    });
    assert.notEqual(res.status, 200);
    assert.doesNotMatch(res.headers.get('content-type') ?? '', /event-stream/);
  } finally {
    controller.abort();
    server.close();
  }
});
