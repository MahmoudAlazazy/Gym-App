# FIT CLUB

A gym platform: a client app, a coach app, an admin console, and one API behind all three. Arabic and English.

Everything that matters lives on the API. The two Flutter apps and the console read and write through it, so a client's plan, a coach's library and an admin's payments all come from the same place.

| | |
| --- | --- |
| API | https://fitclub-api-9nnt.onrender.com |
| API reference (Swagger) | https://fitclub-api-9nnt.onrender.com/docs |
| OpenAPI document | https://fitclub-api-9nnt.onrender.com/openapi.json |
| Health | https://fitclub-api-9nnt.onrender.com/api/health |
| Admin console | https://fitclub-api-9nnt.onrender.com/console/ |
| Admin console (mirror) | https://mahmoudalazazy.github.io/Gym-App/ |

The API is on a free instance, so the first request after a quiet spell takes a few seconds while it wakes. The console shows a splash while that happens.

## What is in the repo

| Path | What it is |
| --- | --- |
| `backend/` | The API. Node + TypeScript + Express + Postgres. The authority for every account, plan, payment and upload. |
| `app/` | The client's Flutter app. |
| `coach/` | The coach's Flutter app, a separate project. |
| `admin/` | The admin console. Vite + React + TypeScript, built to `backend/public/console` and served by the API. |
| `catalogue/` | Exercise and food catalogue data used to seed the API. |
| `supabase/` | SQL from the first version of the project, kept for reference. The apps no longer read it. |
| `docs/screenshots/` | The screens in this README. |

## Running the client app

```bash
cd app
flutter pub get
flutter gen-l10n      # the generated localisations are not in git
flutter run
```

No `--dart-define`, no `env.json`, no flavour. The API address is a compile-time default in `app/lib/core/network/api_config.dart`, so a fresh clone talks to the live API immediately. Point it somewhere else when you need to:

```bash
flutter run --dart-define=API_BASE_URL=http://localhost:4000
```

`flutter test` runs the suite; `flutter analyze` is clean.

## Running the coach app

```bash
cd coach
flutter pub get
flutter gen-l10n
flutter run
```

Same default, in `coach/lib/core/network/api_config.dart`, same override.

A coach who registers is pending until an admin approves the application. Until then the app shows the waiting screen, and the API refuses the dashboard with `coach_not_approved`. That is the intended flow, not a fault.

## Running the admin console

```bash
cd admin
npm ci
VITE_API_URL=https://fitclub-api-9nnt.onrender.com npm run dev
```

`npm run build` produces the static bundle. To ship it with the API:

```bash
cd admin
VITE_API_URL=https://fitclub-api-9nnt.onrender.com npx vite build --base=/console/ --outDir dist-console
rm -rf ../backend/public/console && cp -r dist-console ../backend/public/console
```

The console signs in against `/api/v1/auth/login` and only opens for an admin account. A client or coach account is refused there by design.

## Running the API

```bash
cd backend
npm ci
npm run build
npm start          # http://localhost:4000
```

`.env` is not in the repo; copy `.env.example` and fill it in. The values that matter:

| Key | What it is for |
| --- | --- |
| `DATABASE_URL` | Postgres connection string. |
| `JWT_SECRET` | Signs access tokens. Changing it signs everyone out. |
| `PUBLIC_BASE_URL` | The API's own address, used in upload URLs and emails. |
| `CORS_ORIGINS` | Comma-separated origins allowed to call the API from a browser. |
| `ADMIN_EMAIL`, `ADMIN_PASSWORD` | The super admin seeded on first migrate. |
| `SMTP_*`, `ELASTICEMAIL_API_KEY`, `MAIL_FROM` | Outgoing mail. |
| `REQUIRE_EMAIL_VERIFICATION` | Off until mail delivery works. |

```bash
npm run migrate    # applies backend/migrations
npm run seed       # demo data
npm test           # compiles, then runs the API tests
```

### Deploying

Render builds the `backend` branch with `backend` as the root directory: `npm ci && npm run build`, then `npm start`. The console is a static bundle committed to `backend/public/console`, so it ships with the same deploy and is served from the same origin.

GitHub Pages carries a mirror of the console on the `gh-pages` branch. Every earlier asset is kept in that branch, so a page a browser cached still finds the files it names.

## The API

One versioned surface, plus the same routes on the unversioned path.

| Surface | What it serves |
| --- | --- |
| `/api/v1/auth` | Register, sign in, refresh, sign out, me, verify email, forgot and reset password |
| `/api/v1/client` | Profile, goal questionnaire, targets, meals, progress, memberships, coach directory, notifications, form checks, home, week plan |
| `/api/v1/coach` | Home, clients, programs, sessions, assignments, meal library, payments, application |
| `/api/v1/admin` | Users, coaches, clients, subscriptions, receipts, overview, coach applications |
| `/api/v1/uploads` | File storage in Postgres, public by unguessable id |

Every response is an envelope: `{ "data": ..., "meta": { "request_id": ..., "api_version": "v1" } }`. Errors carry `{ "error": { "code": ..., "message": ... } }` with the same request id, so a screenshot of a failure is enough to find the request in the logs.

Roles are checked on the server, ownership is checked per row, suspending an account takes effect on the next request, and every state change is written to an audit log. A token carries the account's session version, so signing out or resetting a password ends the old sessions immediately.

## Screens

The screens below follow the order a person actually meets them.

The client and coach screens are rendered from the apps' own widget trees by their test suites (the same images the golden tests compare), so they are the real screens, not mockups. The console screens are captured from the running console at https://fitclub-api-9nnt.onrender.com/console/.

### Client app

Only the screens a client walks, in order, from the splash to the last one they reach. English, with the demo coach Ahmed Shawky and the demo client Seif El Din.

| 01 · Splash | 02 · Onboarding slide 1 | 03 · Onboarding slide 2 |
| --- | --- | --- |
| ![Splash](app/docs/screens/01-splash.png) | ![Onboarding slide 1](app/docs/screens/02-onboarding-1.png) | ![Onboarding slide 2](app/docs/screens/03-onboarding-2.png) |

| 04 · Onboarding slide 3 | 05 · Account type | 06 · Sign in |
| --- | --- | --- |
| ![Onboarding slide 3](app/docs/screens/04-onboarding-3.png) | ![Account type](app/docs/screens/05-account-type.png) | ![Sign in](app/docs/screens/06-sign-in.png) |

| 07 · Register | 08 · Registration step 1: goal | 09 · Registration step 2: training days |
| --- | --- | --- |
| ![Register](app/docs/screens/07-register.png) | ![Registration step 1: goal](app/docs/screens/08-goal-step.png) | ![Registration step 2: training days](app/docs/screens/09-days-step.png) |

| 10 · Registration step 3: place | 11 · Registration step 4: injuries | 12 · Registration step 5: done |
| --- | --- | --- |
| ![Registration step 3: place](app/docs/screens/10-place-step.png) | ![Registration step 4: injuries](app/docs/screens/11-injuries-step.png) | ![Registration step 5: done](app/docs/screens/12-registration-success.png) |

| 13 · Home | 14 · Workout detail | 15 · Active session |
| --- | --- | --- |
| ![Home](app/docs/screens/13-home.png) | ![Workout detail](app/docs/screens/14-workout-detail.png) | ![Active session](app/docs/screens/15-active-session.png) |

| 16 · Session log | 17 · Plan tab | 18 · Programme |
| --- | --- | --- |
| ![Session log](app/docs/screens/16-session-log.png) | ![Plan tab](app/docs/screens/17-plan.png) | ![Programme](app/docs/screens/18-programme.png) |

| 19 · Progress | 20 · Meals | 21 · Meal check-in |
| --- | --- | --- |
| ![Progress](app/docs/screens/19-progress.png) | ![Meals](app/docs/screens/20-meal-log.png) | ![Meal check-in](app/docs/screens/21-meal-check-in.png) |

| 22 · Chat | 23 · Profile | 24 · Notifications |
| --- | --- | --- |
| ![Chat](app/docs/screens/22-chat.png) | ![Profile](app/docs/screens/23-profile.png) | ![Notifications](app/docs/screens/24-notifications.png) |

| 25 · Coaches | 26 · Coach profile | 27 · Memberships |
| --- | --- | --- |
| ![Coaches](app/docs/screens/25-coaches.png) | ![Coach profile](app/docs/screens/26-coach-profile.png) | ![Memberships](app/docs/screens/27-memberships.png) |

| 28 · Membership checkout | 29 · Membership confirmation | 30 · Membership waiting for review |
| --- | --- | --- |
| ![Membership checkout](app/docs/screens/28-membership-checkout.png) | ![Membership confirmation](app/docs/screens/29-membership-confirmation.png) | ![Membership waiting for review](app/docs/screens/30-membership-waiting.png) |

The full list, one line per screen saying what it is and how it is reached, is in [app/docs/screens/README.md](app/docs/screens/README.md).

Client screens that exist but nothing routes to are kept in the code and captured there too, at the end of that page.

### Coach app

| | | |
| --- | --- | --- |
| Sign in | Home | Clients |
| ![Sign in](docs/screenshots/coach/01-sign-in.png) | ![Home](docs/screenshots/coach/02-home.png) | ![Clients](docs/screenshots/coach/03-clients.png) |
| One client | Programs | The program editor |
| ![Client](docs/screenshots/coach/04-client-detail.png) | ![Programs](docs/screenshots/coach/05-programs.png) | ![Program editor](docs/screenshots/coach/06-program-editor.png) |
| Meal library | The meal editor | Conversations |
| ![Meals](docs/screenshots/coach/07-meals.png) | ![Meal editor](docs/screenshots/coach/08-meal-editor.png) | ![Conversations](docs/screenshots/coach/09-conversations.png) |
| A conversation | Form checks | Profile |
| ![Chat](docs/screenshots/coach/10-chat.png) | ![Form checks](docs/screenshots/coach/11-form-checks.png) | ![Profile](docs/screenshots/coach/12-profile.png) |

The coach screens that show data carry the app's own demo badge, because the golden suite renders them without a server. The layout is what a live account sees; only the badge is different.

### Admin console

| | |
| --- | --- |
| Sign in | The platform at a glance |
| ![Console sign in](docs/screenshots/admin/01-sign-in.png) | ![Overview](docs/screenshots/admin/02-overview.png) |
| Coaches | One coach, with the clients and money under him |
| ![Coaches](docs/screenshots/admin/03-coaches.png) | ![Coach](docs/screenshots/admin/04-coach-detail.png) |
| Clients | One client, with the subscription and the payments |
| ![Clients](docs/screenshots/admin/05-clients.png) | ![Client](docs/screenshots/admin/06-client-detail.png) |
| Every account, with suspend and role | Coach applications waiting for a decision |
| ![Accounts](docs/screenshots/admin/07-accounts.png) | ![Applications](docs/screenshots/admin/08-coach-applications.png) |

## Demo accounts

The seeded super admin is `admin@fitclub.local`. Its password is set from `ADMIN_PASSWORD` on the server and is not in this repo. Client and coach demo accounts exist with realistic names and photos; the console's **Accounts** screen lists them all.

## What is not done yet

- **Email delivery.** SMTP is blocked on the free tier and the transactional provider needs a domain, so email confirmation stays off and a password reset link cannot be sent. The code paths exist and are tested against a captured code, not a delivered one.
- **Google sign-in.** Coded, waiting on a client id.
- **Four surfaces still read the old Supabase project** in the apps: the exercise library, a workout session, the workout plan builder and attribution. Everything else goes through the API. A build without Supabase credentials runs those screens empty rather than broken.
- **The apps' screens** work but have not had a design pass; that is the next piece of work, not a wiring gap.
