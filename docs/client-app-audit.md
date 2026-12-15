# FIT CLUB client app: architecture and UX audit (Phases 1 to 5)

Read-only audit of the client Flutter app at `app/` in the Gym-App repository, at commit `a7e93e0`.
No code was changed for this document. Every finding below names the file and line where it lives.

## 0. How this was produced

- The structure was read from the code, not assumed: `lib/core/ui/navigation/app_routes.dart` (route table), `lib/core/ui/navigation/root_shell.dart` (bottom nav), `lib/core/session/session_gate.dart` (where a sign-in lands), every file under `lib/features/*/presentation/screens/`, and the client API surface under `lib/features/*/data/datasources/`.
- "Reachable" means a screen is built by the route table or by another reachable screen. "Orphan" means no file in `lib/` imports it; those are confirmed by an import count over the whole app.
- Scope is the client app only. The `coach/` project, the web console and the backend admin surface are out of scope.

## 1. Screen inventory (39 screen files)

### 1.1 Auth and onboarding

| Screen file | Purpose | Route | Reachable |
|---|---|---|---|
| `onboarding/screens/splash_screen.dart` | Full-bleed splash, artwork only | `/` | Yes |
| `onboarding/screens/onboarding_screen.dart` | The three intro slides | `/onboarding` | Yes |
| `auth/screens/auth_screen.dart` | Sign up or sign in on one screen with a switch | `/auth` | Yes |
| `auth/screens/register_screen.dart` | "Create Your Account", step 1 of 5; creates nothing, holds the draft | `/register` | Yes |
| `onboarding/screens/goal_screen.dart` | Step 2: goal, weight, height, age | `/questionnaire` | Yes |
| `onboarding/screens/days_screen.dart` | Step 3: days per week | `/questionnaire` | Yes |
| `onboarding/screens/place_screen.dart` | Step 4: where he works out | `/questionnaire` | Yes |
| `onboarding/screens/injuries_screen.dart` | Step 5: injuries and preferred time | `/questionnaire` | Yes |
| `onboarding/screens/journey_screens.dart` | "Registration Successful" | none | **Orphan** |
| `auth/screens/verify_email_screen.dart` | Six-digit code that creates the account | `/auth` (internal step) | Yes |
| `auth/screens/sign_in_screen.dart` | Sign in | `/sign-in` | Yes |
| `auth/screens/reset_password_screen.dart` | Forgot password: email, then code, then new password | `/auth` (internal step) | Yes |
| `auth/screens/reset_password_screen.dart` | Same file also holds the missing-schema screen usage | `/setup` | Yes |

### 1.2 The commercial path

| Screen file | Purpose | Route | Reachable |
|---|---|---|---|
| `coaches/screens/coaches_screen.dart` | The coach directory: search, specialty filter, cards | `/coaches` | Yes, and it is where a sign-in lands |
| `coaches/screens/coach_profile_screen.dart` | One coach, his plans, Subscribe | `/coach-profile` | Yes |
| `memberships/screens/memberships_screen.dart` | The client's own tiers, prices, current status | `/memberships` | Yes, from Profile only |
| `memberships/screens/membership_confirmation_screen.dart` | Pick a tier, pay by transfer, send the receipt | `/memberships/checkout` | Yes |
| `checkout/screens/checkout_screen.dart` | Checkout "as an interface only", payment parked | none | **Orphan** |
| `credits/screens/credits_screen.dart` | Licences and attribution | none | **Orphan** |

### 1.3 The client's own area

| Screen file | Purpose | Route | Reachable |
|---|---|---|---|
| `home/screens/home_screen.dart` | The dashboard: greeting, coach card, today's workout, weekly ring and streak | `/home`, first tab | Yes |
| `home/screens/workout_home_screen.dart` | Full-bleed hero workout home (earlier direction) | none | **Orphan** |
| `plan/screens/your_plan_screen.dart` | "YOUR PLAN": week strip, one day's sessions | `/plan`, Plans tab | Yes |
| `plan/screens/programme_screen.dart` | The coach's programme: days with each day's exercises | `/programme` | Yes, from VIEW PLAN |
| `plan/screens/client_plan_screen.dart` | Earlier client plan screen | none | **Orphan** (kept alive by goldens) |
| `workouts/screens/workout_detail_screen.dart` | One assigned session: hero, focus, exercise list, VIEW PLAN | `/workout-detail` | Yes, from Start |
| `workouts/screens/session_log_screen.dart` | One exercise with what the client actually did; accepts `logSet`, `onFinish`, `assignmentId` | `/session-log` | Route exists, **built empty** |
| `workouts/screens/exercise_detail_screen.dart` | Exercise detail with media area | none | **Orphan** |
| `workouts/screens/muscle_map_screen.dart` | Which muscles an exercise trains | none | **Orphan** |
| `catalogue/screens/exercise_browse_screen.dart` | The exercise catalogue as a list | none | **Orphan** |
| `progress/screens/progress_screen.dart` | What was actually logged, from `workout_logs` | `/progress`, Progress tab | Yes |
| `meals/screens/meal_log_screen.dart` | The client's day by meal slot | `/meals` | Route exists, no UI entry |
| `meals/screens/meal_check_in_screen.dart` | Send a meal to the coach | `/meals/check-in` | From the meal log |
| `chat/screens/chat_screen.dart` | The thread with his coach; sends are real | `/chat`, Chat tab | Yes |
| `profile/screens/profile_screen.dart` | His own page, memberships and form check entries, sign out | `/profile`, Profile tab | Yes |
| `notifications/screens/notifications_screen.dart` | Decisions and alerts in one list | `/notifications` | Yes, from the bell |
| `form_check/screens/form_check_screen.dart` | Form check submission | `/form-check` | Yes, from Profile |

### 1.4 Trainer-side screens that live in the client app

| Screen file | Purpose | Route | Reachable |
|---|---|---|---|
| `targets/screens/targets_screen.dart` | The coach's decision on suggested targets | `/coach/client/targets` | Route exists |
| `workouts/screens/program_week_screen.dart` | One day of a weekly programme, coach side | `/coach/program` | Route exists |
| `workouts/screens/workout_builder_screen.dart` | Building a workout, coach side | `/coach/workout` | Route exists |
| `workouts/screens/exercise_picker_screen.dart` | Coach-side exercise picker | none | **Orphan** |
| `workouts/screens/push_day_screen.dart` | Earlier "PUSH DAY" session detail | none | **Orphan** (goldens only) |
| `workouts/screens/workout_plan_screen.dart` | Earlier "PUSH DAY" plan | none | **Orphan** (goldens only) |

Orphan count: 11 of 39 screen files are imported by nothing in `lib/`.

## 2. The current flow, as built

```
App start
└── /  splash
    └── gate decides (SessionGate.decide, lib/core/session/session_gate.dart:58)
        ├── no session ..................... /onboarding -> /auth
        │     ├── sign up: /register (name, email, password)
        │     │     └── /questionnaire: goal -> days -> place -> injuries   (all four in one route)
        │     │           └── account created, then gate runs again
        │     └── sign in: /sign-in  -> gate
        └── client with answers on file .... /coaches          <-- clientStart
              └── /coach-profile (one coach)
                    └── /memberships/checkout (tier, transfer, receipt)
                          └── approval happens outside the app
              └── /home  (first tab)
                    ├── coach card: Message -> /chat, All Coaches -> /coaches
                    ├── Today's workout: Start -> /workout-detail
                    │     └── VIEW PLAN -> /programme (days + each day's exercises)
                    │     └── (no way to start, log or finish the session)
                    ├── Plans tab -> /plan (week strip, same programme, different shape)
                    ├── Progress tab -> /progress
                    ├── Chat tab -> /chat
                    ├── Profile tab -> /profile
                    │     ├── /memberships
                    │     ├── /form-check
                    │     └── sign out
                    └── bell -> /notifications
```

Reached by route but with no visible entry point: `/meals`, `/session-log`, `/coach/client/targets`, `/coach/program`, `/coach/workout`.

## 3. Problems, with where they live

**P1. The client cannot actually do a workout.** `sessionLog` is built as `const SessionLogScreen()` (`lib/core/ui/navigation/app_routes.dart:424`): no exercises, no `assignmentId`, no `logSet`, no `onFinish`. The screen itself supports all of them (`lib/features/workouts/presentation/screens/session_log_screen.dart:52-62`), and the API has the endpoints (`POST /api/v1/client/workouts/:id/start`, `/complete`, `/logs` in `backend/src/routes/client.ts`), but nothing in the app calls them. Phase 5's whole flow is missing at the last step.

**P2. Start leads to a page with no start.** `workout_detail_screen.dart` shows the exercises and VIEW PLAN. There is no "begin", no timer, no per-set logging, no completion. Home's Start (`app_routes.dart:324`) is the only entry, and it opens this read-only page.

**P3. Two plan screens for one programme.** The Plans tab (`your_plan_screen.dart`) and VIEW PLAN (`programme_screen.dart`) both present the coach's programme in different shapes. Same data, two designs, two mental models.

**P4. Eleven orphan screens.** Listed in section 1. Three of them (`push_day_screen`, `workout_plan_screen`, `client_plan_screen`) are earlier designs of screens that now exist properly, and they survive only because the golden tests still render them (`test/design_golden_test.dart:452`, `:664`, `:679`; `test/support/screen_fixtures.dart:380-381`). `journey_screens.dart` ("Registration Successful") is imported by nothing at all, so the success screen of sign-up is not shown by any path.

**P5. Trainer surfaces inside the client app.** `/coach/client/targets`, `/coach/program` and `/coach/workout` are routes in the client app (`app_routes.dart:79-81`), and three more coach screens sit in the same folders. This is the management surface his brief excludes.

**P6. Meals have no way in.** `/meals` and `/meals/check-in` are routed and the home payload already carries today's calories, protein, carbs and fat (`backend/src/routes/client.ts`, `meals_today`), but no screen links to them and the dashboard shows none of it.

**P7. Memberships is buried.** The only entry is the Profile page (`profile_screen.dart`, `onOpenMemberships`). The commercial action of the product, choosing and paying for a coach, is three taps deep in a settings-shaped page.

**P8. Paying changes nothing the client can see.** `membership_confirmation_screen.dart` never says "you are subscribed": the receipt goes for approval and the client's status stays pending until an admin acts. There is no visible "waiting for approval" state on Home or Memberships after sending.

**P9. A sign-up can be lost mid-way.** `RegistrationDraft` (`lib/features/auth/domain/registration_draft.dart`) is a plain in-memory object held by the service locator, with no persistence. The account is created on the last step, so an app restart during the five steps loses name, email, password and all the answers.

**P10. Decisions and alerts share one list.** `notifications_screen.dart` holds both "your coach application was approved" and ordinary alerts. Two different jobs, one screen, one badge.

**P11. A hardcoded coach name in a client screen.** `SessionLogScreen.coachName` defaults to `'أحمد خالد'` (`session_log_screen.dart:56`), so an unconfigured session log names a coach who is not the client's.

**P12. No rest timer, no exercise instructions, no water.** Verified absent from `lib/`: no rest timer or pause/resume anywhere in the workout flow, no exercise instruction or video playback in any reachable screen (the detail screen for it exists but is orphaned), and no water tracking at all.

**P13. The streak and the ring are computed but the ring has no explanation.** The dashboard shows a percentage against the client's own days-per-week answer (`home_overview.dart`, `fraction`), with no caption saying what the percentage is of. On a Tuesday the honest number is low and reads like a bug.

Not verified in this pass: loading, empty and error states for coaches, memberships, profile and notifications. Home (`_failureBanner`), progress (two distinct empty reasons) and the workout detail (failure state with retry) were checked and are present.

## 4. Proposed flow (Phase 3 and 4)

Rules applied: one purpose per screen, the next action is always visible, nothing reachable only by a route, no trainer surface in the client app, and no data shown that the API does not have.

```
App start
└── splash -> gate
    ├── signed out -> onboarding -> auth (sign in / sign up)
    │      └── sign up: account form -> goal -> days -> place -> injuries -> verify -> done
    └── signed in, no coach -> Coaches (first tab reads All Coaches)
    └── signed in, coach chosen -> Home
          ├── coach card: Message | All Coaches
          ├── Today: Start -> Session (active) -> Finish -> Summary -> Progress updated
          ├── Today's meals card -> Meals -> Check-in
          ├── membership card: status, or Upgrade -> Memberships -> Checkout -> "waiting for approval"
          └── tabs: Home | Train | Progress | Chat | Profile
```

What changes, in order of value:

1. **Wire the session.** Start opens the session itself: exercises in the coach's order, per-set logging through the existing use cases, a rest timer between sets, Finish posting `/complete`, then a summary that lands on Progress. This is the product's core and it is the largest gap.
2. **One plan, not two.** The Plans tab becomes **Train**: today's session first, then the programme's days with their exercises (the `programme_screen` shape), each day opening the session. Delete `your_plan_screen` or reduce it to the day strip inside Train.
3. **Nutrition gets a door.** A meals card on Home (calories and macros the API already returns) opening the meal log, with the check-in as its action.
4. **Membership status on Home.** A small card that says Active, or Pending approval after a receipt is sent, with Upgrade opening Memberships.
5. **Remove the trainer surfaces** from the client app: `/coach/*` routes and the coach-side screens belong in the coach project. Keep the API contracts untouched; only the client app stops exposing them.
6. **Delete the orphans** and their golden cases, and either wire "Registration Successful" into the end of sign-up or drop the file.
7. **Persist the registration draft** so an interrupted sign-up resumes instead of starting over.
8. **Separate decisions from alerts** in notifications: a decision row that opens the thing it is about, and alerts under it.
9. **Caption the ring** with what it measures: "1 of 4 sessions this week".

### Proposed bottom nav

| Tab | Screen | Why |
|---|---|---|
| Home | Dashboard | Today's session, coach, meals, membership, streak |
| Train | Programme | The coach's plan, today first; the one place plans live |
| Progress | Progress | Logged work, measurements, history |
| Chat | Chat | The coach conversation |
| Profile | Profile | Identity, memberships, form check, settings, sign out |

Not a tab: memberships (a card on Home plus Profile), meals (a card on Home), notifications (the bell), checkout (a step inside Memberships), exercise catalogue (contextual, inside a session).

## 5. Screen-to-screen map

```
splash ──> gate ──> onboarding ──> auth ──> register ──> questionnaire(goal, days, place, injuries) ──> verify ──> gate
gate ──> coaches ──> coach-profile ──> membershipCheckout ──> (approval) ──> home
home ──> chat                        home ──> coaches (All Coaches)
home ──> workout-detail ──> programme
home ──> session (active) ──> summary ──> progress
home ──> meals ──> meal check-in
home ──> memberships ──> membershipCheckout
profile ──> memberships | form-check | sign out
bell ──> notifications
tabs: home | train(programme) | progress | chat | profile
```

## 6. What I recommend deciding before Phase 6

1. Whether Train replaces Plans outright, or Plans keeps the week strip and Train is added as a sixth surface (I recommend replacing).
2. Whether the active session needs a rest timer in this phase, since it does not exist today and the brief lists it.
3. Whether the client app keeps any coach-side screen at all, given the hard rule, and if not, where the targets decision lives.
4. Whether nutrition becomes a tab or stays a Home card (I recommend the card, with the log as a screen).
