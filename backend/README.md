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
