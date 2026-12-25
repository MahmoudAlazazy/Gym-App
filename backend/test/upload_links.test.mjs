// A file link is minted by the API, not handed out as a bare capability.
//
// The URL a response carries works for a signed-in caller for a few hours and
// nothing else does: a link copied out of a log, a screenshot or an old export
// is refused, and so is the same link after its expiry.
import test from 'node:test';
import assert from 'node:assert/strict';
import { bootApp, call, makeDb, token, JWT_SECRET } from './helpers.mjs';

process.env.JWT_SECRET = JWT_SECRET;
process.env.NODE_ENV = 'test';
process.env.CORS_ORIGINS = 'https://console.example';

const { signUploadUrls, uploadLinkQuery, uploadLinkValid } = await import('../dist/security.js');

const ID = '6f1d3c2a-9a44-4a1e-9f5b-2c1d3e4f5a6b';

test('a URL in a response body comes out signed, once', () => {
  const body = {
    avatar_url: `https://api.example/api/v1/uploads/${ID}`,
    nested: { list: [`/api/v1/uploads/${ID}`, 'https://picsum.photos/seed/x/600'] },
    count: 2,
  };
  const signed = signUploadUrls(body);
  assert.match(signed.avatar_url, /\/api\/v1\/uploads\/[0-9a-f-]+\?exp=\d+&sig=[A-Za-z0-9_-]+$/);
  assert.match(signed.nested.list[0], /exp=\d+&sig=/);
  // An external image is not ours to sign.
  assert.equal(signed.nested.list[1], 'https://picsum.photos/seed/x/600');
  assert.equal(signed.count, 2);
  // Signing a signed body again does not stack query parameters.
  assert.deepEqual(signUploadUrls(signed), signed);
});

test('the signature only validates for its own id and before it expires', () => {
  const now = 1_700_000_000;
  const query = new URLSearchParams(uploadLinkQuery(ID, now));
  const exp = query.get('exp');
  const sig = query.get('sig');
  assert.equal(uploadLinkValid(ID, exp, sig, now + 60), true);
  assert.equal(uploadLinkValid(ID, exp, sig, Number(exp) + 1), false, 'expired');
  assert.equal(uploadLinkValid('00000000-0000-4000-8000-000000000000', exp, sig, now), false, 'other id');
  assert.equal(uploadLinkValid(ID, exp, sig.slice(0, -2) + 'aa', now), false, 'tampered');
  assert.equal(uploadLinkValid(ID, exp, '', now), false, 'missing');
});

test('a bare file id is refused, a signed link is served', async () => {
  const db = makeDb([
    { match: 'from api.uploads', rows: [{ id: ID, mime: 'image/png', data: Buffer.from([1, 2, 3]) }] },
  ]);
  const { server, base } = await bootApp(db);
  try {
    const bare = await call(base, `/api/v1/uploads/${ID}`);
    assert.equal(bare.status, 401);
    assert.equal(bare.json.error.code, 'unauthorized');

    const forged = await call(base, `/api/v1/uploads/${ID}?exp=99999999999&sig=not-a-signature`);
    assert.equal(forged.status, 401);

    const query = uploadLinkQuery(ID);
    const good = await call(base, `/api/v1/uploads/${ID}?${query}`);
    assert.equal(good.status, 200);
    assert.equal(good.headers.get('content-type'), 'image/png');
    assert.equal(good.headers.get('cache-control'), 'private, max-age=31536000, immutable');

    // The unversioned path the older rows point at answers the same way.
    const legacy = await call(base, `/api/uploads/${ID}?${query}`);
    assert.equal(legacy.status, 200);
  } finally {
    server.close();
  }
});

test('a timestamp survives the walk that signs file links', () => {
  // A row straight from the database carries Date objects. The signer used to
  // rebuild every object from its own entries, and a Date has none, so every
  // timestamp left the API as {} and the console crashed reading it.
  const when = new Date('2026-12-25T04:00:00.000Z');
  const body = {
    created_at: when,
    rows: [{ id: 'a', joined_at: when, avatar_url: `/api/v1/uploads/${ID}` }],
  };
  const signed = signUploadUrls(body);
  assert.ok(signed.created_at instanceof Date, 'the date itself, not a plain object');
  assert.equal(signed.created_at.toISOString(), when.toISOString());
  assert.ok(signed.rows[0].joined_at instanceof Date);
  assert.equal(JSON.stringify(signed).includes('"created_at":"2026-12-25T04:00:00.000Z"'), true);
  assert.match(signed.rows[0].avatar_url, /exp=\d+&sig=/);
});
