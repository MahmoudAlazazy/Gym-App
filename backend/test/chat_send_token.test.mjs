// A chat send that is retried must be the same message, not a second one.
//
// The app mints a token per message and reuses it when a send is retried after
// a timeout. The API has to accept that token and answer a repeat with the row
// it already wrote, or a slow first send leaves two copies of what he typed once.
import test from 'node:test';
import assert from 'node:assert/strict';
import { bootApp, call, makeDb, token, JWT_SECRET } from './helpers.mjs';

process.env.JWT_SECRET = JWT_SECRET;
process.env.NODE_ENV = 'test';
process.env.CORS_ORIGINS = 'https://console.example';

const CLIENT = {
  id: '11111111-1111-1111-1111-111111111111',
  email: 'c@example.com',
  role: 'client',
  status: 'active',
  full_name: 'C',
  avatar_url: null,
  coach_status: null,
  token_version: 0,
};
const COACH_ID = '44444444-4444-4444-4444-444444444444';
const TOKEN = 'send-token-0001';

const authRow = { match: 'coalesce(u.token_version, 0)', rows: [CLIENT] };
// The gate in front of every client route asks whether he has a coach at all
// (`select id from api.subscriptions`) and then the chat route asks which coach
// it is (`select coach_id from api.subscriptions`). He is on an active roster,
// so the gate opens and the send has a coach to land in.
const gateRow = { match: 'select id from api.subscriptions', rows: [{ id: 'sub-0001' }] };
const subscriptionRow = { match: 'select coach_id from api.subscriptions', rows: [{ coach_id: COACH_ID }] };

test('a send carries the client token to the insert', async () => {
  const db = makeDb([
    authRow,
    gateRow,
    subscriptionRow,
    { match: 'insert into api.chat_messages', rows: [{ id: 'm1', body: 'hello', client_token: TOKEN }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/client/chat', {
      method: 'POST',
      body: { body: 'hello', client_token: TOKEN },
      token: token({ sub: CLIENT.id, role: 'client' }),
    });
    assert.equal(res.status, 200);
    assert.equal(res.json.data.duplicate, false);
    const insert = db.calls.find((c) => c.text.includes('insert into api.chat_messages'));
    assert.ok(insert.text.includes('client_token'), 'the column is written');
    // The column list is (client_id, coach_id, sender_id, body, attachment_url,
    // attachment_type, attachment_duration_s, client_token): the voice-note
    // length sits in front of the token, so the token is the last parameter.
    assert.equal(insert.params[insert.params.length - 1], TOKEN, 'the token reaches the row');
  } finally {
    server.close();
  }
});

test('a repeated token answers with the row already written', async () => {
  // The insert refuses the second copy the way Postgres does, with 23505, and
  // the route answers with the message that is already there.
  const db = makeDb([authRow, gateRow, subscriptionRow]);
  const insertCalls = { count: 0 };
  const realOne = db.one;
  db.one = async (text, params = []) => {
    if (text.includes('insert into api.chat_messages')) {
      insertCalls.count += 1;
      if (insertCalls.count > 1) {
        const err = new Error('duplicate key value violates unique constraint "chat_messages_sender_token_key"');
        err.code = '23505';
        throw err;
      }
      return { id: 'm1', body: 'hello', client_token: params[6] };
    }
    if (text.includes('client_token = $2')) {
      return { id: 'm1', body: 'hello', client_token: params[1] };
    }
    return realOne(text, params);
  };

  const { server, base } = await bootApp(db);
  try {
    const send = () =>
      call(base, '/api/v1/client/chat', {
        method: 'POST',
        body: { body: 'hello', client_token: TOKEN },
        token: token({ sub: CLIENT.id, role: 'client' }),
      });
    const first = await send();
    const second = await send();
    assert.equal(first.status, 200);
    assert.equal(first.json.data.duplicate, false);
    assert.equal(second.status, 200, 'a retry is not an error');
    assert.equal(second.json.data.duplicate, true);
    assert.equal(second.json.data.message.id, 'm1', 'the retry points at the row that exists');
  } finally {
    server.close();
  }
});

test('a token the API did not write is never invented', async () => {
  // A repeat that cannot find the row is a real failure, not a silent success.
  const db = makeDb([authRow, gateRow, subscriptionRow]);
  const realOne = db.one;
  db.one = async (text, params = []) => {
    if (text.includes('insert into api.chat_messages')) {
      const err = new Error('duplicate key value violates unique constraint');
      err.code = '23505';
      throw err;
    }
    if (text.includes('client_token = $2')) return null;
    return realOne(text, params);
  };
  const { server, base } = await bootApp(db);
  try {
    const res = await call(base, '/api/v1/client/chat', {
      method: 'POST',
      body: { body: 'hello', client_token: TOKEN },
      token: token({ sub: CLIENT.id, role: 'client' }),
    });
    assert.equal(res.status, 409);
    assert.equal(res.json.error.code, 'chat_send_failed');
  } finally {
    server.close();
  }
});
