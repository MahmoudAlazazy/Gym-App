# FIT CLUB backend (Node + TypeScript + Postgres)

Real backend for the client app and the coach app: email/password accounts with a
confirmation email, Google Sign-In, JWT access + refresh tokens, the coach approval
gate, and three separate API surfaces with Swagger docs.

- Swagger UI: `/docs`
- OpenAPI document: `/openapi.json`
- Health: `/api/health`

## Surfaces

| Group | Prefix | Guard |
| --- | --- | --- |
| Auth (shared) | `/api/auth/*` | public, plus `any` for /me |
| Catalogue (shared) | `/api/catalogue/*` | any signed-in account |
| Uploads (shared) | `/api/uploads/*` | any signed-in account |
| **Client** | `/api/client/*` | role `client` |
| **Coach** | `/api/coach/*` | role `coach`; approved by an admin for everything except `/me` and the application |
| **Super Admin** | `/api/admin/*` | role `admin` |

A token from one surface is refused on another with `403 role_forbidden`.

## Run locally

```bash
cp .env.example .env     # fill DATABASE_URL, JWT_SECRET, SMTP_*
npm install
npm run build
npm run migrate          # creates the `api` schema
npm run seed             # 1322-row exercise catalogue (optional)
npm start                # http://localhost:8080/docs
```

`SMTP_TRANSPORT=ethereal` sends to a throwaway test inbox and prints a preview URL,
which is handy before real SMTP credentials exist.

## Email

Nodemailer over plain SMTP, configured only by environment variables:

```
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_SECURE=false
SMTP_USER=<gmail address>
SMTP_PASS=<16-character Google app password>
MAIL_FROM="FIT CLUB <same gmail address>"
```

Gmail needs 2-Step Verification before an app password can be created. Consumer
Gmail allows roughly 500 recipients a day. Swapping to a real provider later is a
change of these variables only.

## What the apps change

See `APP-MIGRATION.md`: base URL, auth calls, the Google sign-in call, and every
Supabase call that gets replaced.

## Layout

```
src/env.ts        environment
src/db.ts         pg pool (schema `api`)
src/auth.ts       bcrypt, JWT, refresh rotation, guards
src/http.ts       route registry -> express routes + OpenAPI document + Swagger page
src/mailer.ts     nodemailer transports and the email templates
src/routes/*.ts   auth, google, catalogue, uploads, client, coach, admin
migrations/       schema (idempotent, runs on boot)
seeds/            exercise catalogue data
```

## Production environment variables

The service only sends real email when these are set (Render dashboard, or `PUT /v1/services/<id>/env-vars` on the Render API):

| Key | Example | Notes |
| --- | --- | --- |
| `NODE_ENV` | `production` | |
| `PUBLIC_BASE_URL` | `https://fitclub-api-9nnt.onrender.com` | used in email links; `RENDER_EXTERNAL_URL` wins when present |
| `DATABASE_URL` | `postgresql://...` | Supabase pooler, `?sslmode=require` |
| `JWT_SECRET` | 64 hex chars | |
| `ADMIN_EMAIL` | owner address | seeded admin |
| `ADMIN_PASSWORD` | strong password | change after first login |
| `SMTP_HOST` | `smtp.gmail.com` | |
| `SMTP_PORT` | `587` | |
| `SMTP_SECURE` | `false` | STARTTLS on 587 |
| `SMTP_USER` | mailbox address | |
| `SMTP_PASS` | Gmail app password | 16 characters, no spaces |
| `MAIL_FROM` | `FIT CLUB <mailbox>` | From header |

`GET /api/health` reports `"email_transport": "smtp"` once SMTP is configured, and `"log"` while mail is only written to the log.

## Launch-phase switch: `REQUIRE_EMAIL_VERIFICATION`

`REQUIRE_EMAIL_VERIFICATION=false` is set on the live service while no mail sender is verified. It changes one thing:

- **false (current live setting).** `POST /api/auth/register` creates the account immediately and returns the token pair, so the app goes straight in. The address is stored with `email_verified_at = null`, so it is honestly recorded as unconfirmed, and `POST /api/auth/login` accepts it.
- **true.** The original flow runs unchanged: a pending registration, an emailed six-digit code and link, and the account is created only when the code is used.

Everything for the second mode is still in place - the code path, the verify and resend endpoints, the app's code screen and its tests - so switching back is one environment variable and one redeploy. Accounts created during this phase carry unconfirmed addresses; turning verification on means those people are asked to confirm before their next sign-in.

## Building: the compiler comes from `node_modules`, never from the machine

`npm run build` and `npm run typecheck` run `./node_modules/.bin/tsc`, the TypeScript pinned in `package.json` (5.5.4). They used to run bare `tsc`, which falls back to a global compiler when `node_modules` is missing - and a global TypeScript 7 rejects this tsconfig's `moduleResolution: "node"` with `TS5108`, so the build failed for a reason that had nothing to do with the code. With the path spelled out, a missing install is a plain "no such file" instead of a compiler that disagrees with the config. From a fresh clone: `npm ci && npm run build`, and `dist/` is built here, not committed (`backend/.gitignore` keeps it out of git).
