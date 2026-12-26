# Evidence

Every number below is the output of a command that was run, not an estimate.

## Build and type check

```
$ npm run build          # tsc -p tsconfig.json
(no output)              # clean
```

## Unit tests (no database)

```
$ node --test test/*.test.mjs
# tests 74
# pass 66
# fail 0
# skipped 8              # the database tests, which need DATABASE_URL_TEST
```

## Database tests, on a fresh Postgres 16

The database is created empty; the suite runs every migration first.

```
$ createdb fitclub_final
$ DATABASE_URL_TEST=postgresql://postgres@/fitclub_final?host=/tmp/pgdata node --test test/db.*.test.mjs
ok 1 - the boundary between two accounts
ok 2 - the outbox runs, retries and finishes
ok 3 - each kind of money at its own rate
ok 4 - the states around a payment
ok 5 - the shared limiter counts across callers
ok 6 - retention moves old rows and expiry runs
ok 7 - routes on a real database
ok 8 - one review, one outcome
# tests 29
# pass 29
# fail 0
```

What those files prove:

- `db.authz` — a coach reads nothing of another coach's client; a coach edits nothing of
  another coach's workout; a client cancels only his own subscription; client and coach
  are refused on the admin surface; a token whose role claim says `admin` for a client
  account is refused; an upload belongs to the account that made it.
- `db.money` / `db.money2` — each kind of money at its own rate; a refunded and a failed
  payment are not revenue; a coach's personal rate never reaches the platform streams; a
  split always adds back to the amount it split; the stored client counter is recomputed
  from the rows.
- `db.subscriptions` — one approval writes one payment row and moves the counter; a second
  approval writes nothing; a rejected subscription cannot be approved; two concurrent
  approvals produce one payment row.
- `db.retention` — old rows move to the archive table, recent rows stay, the dry run counts
  before moving, subscriptions are out of scope.
- `db.ratelimit` — the shared counter increments across callers, refuses past the budget,
  restarts an expired window, and is swept.
- `db.routes` — the F-01 archive fix, the F-28 counter, and the list that used to be cut
  silently, all against real SQL.

## Schema drift

A database built only from `migrations/` used to answer `GET /api/v1/client/home` with a
500: `column w.name_ar does not exist`. Comparing the production schema with a clean one,
column by column, found five columns that existed only in production:

```
$ comm -23 <(prod columns) <(clean columns)
workouts.name_ar
training_programs.title_ar
program_days.label_ar
nutrition_plans.client_edited_at
nutrition_plan_items.replaced_at
```

`migrations/047_schema_drift.sql` adds them, idempotently.

## Load test

`scripts/loadtest.mjs`, locally booted API with a real Postgres, endpoints rotating
`/health`, `/client/home`, `/catalogue/meta`:

| Target req/s | Requests | p50 ms | p95 ms | p99 ms | Errors % |
| --- | --- | --- | --- | --- | --- |
| 20 | 200 | 2 | 12 | 16 | 0 |
| 50 | 500 | 1 | 6 | 11 | 0 |

This is one instance on one machine with no network, no TLS and no real users. It is a
floor for this box, not a capacity claim for the Render free plan.

## Production checks after the password rotation

```
GET  /api/health/ready          200  {"status":"ready","db":"up"}
POST /api/auth/login (client)   200  role=client
POST /api/auth/login (coach)    200  role=coach
POST /api/auth/login (admin@fitclub.local)  403 account_suspended
```

## Deploy

Render deploy `dep-dcnk1kek1f9s7397f3s0` on commit `667be42`, status `live`.
