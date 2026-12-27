# Coverage: every screen and operation in the three clients

One row per screen or operation. "Today" is what the code calls right now.
"Endpoint" is what replaces it. Status is one of **covered** (the endpoint exists
and returns what the screen needs), **needs app change** (the endpoint exists but
the screen has to call it differently, or the behaviour changes), **missing**.

Totals: **73 operations · 69 covered · 4 need an app change · 0 missing.**

### Payload changes made while wiring the app (December 14)

Two endpoints were reshaped for the screen that reads them, so the app maps one
answer instead of six queries:

- `GET /api/v1/client/home` now also returns `client` (full name, avatar, body
  weight), `coach_card` (id, name, headline, avatar), `week`
  (completed_days, streak_days, target_days), today's workout with its workout
  id, level and exercise count, and `logged_sets` for the week. The active-energy
  estimate stays in the app: the sets travel so the app keeps computing it.
- `GET /api/v1/client/program` now returns the programme the client was sent,
  the week index for today, the coach's name, and that week's days with their
  assignment status and exercise count. `workout_assignments.program_id` was
  missing from the `api` schema and is added in `008_assignment_program.sql`;
  when an assignment carries no link the endpoint falls back to the client's
  active programme.

---

## 1. Client app (`app/`)

| # | Screen / operation | What it does | Today | Endpoint | Status |
|---|---|---|---|---|---|
| 1 | `auth_screen` | Entry: sign in or register | `auth.currentSession` | `GET /api/v1/auth/me` | covered |
| 2 | `choose_account_type_screen` | Picks client or coach before signup | none (passes a flag) | `role` field on register | covered |
| 3 | `register_screen` | Name, email, password + confirm | `auth.signUp` | `POST /api/v1/auth/register` then `POST /api/v1/auth/verify-email` | covered |
| 4 | `sign_in_screen` | Email + password | `auth.signInWithPassword` | `POST /api/v1/auth/login` | covered |
| 5 | `splash_screen` | Restores the session | `auth.currentSession` | `POST /api/v1/auth/refresh` | covered |
| 6 | `goal_screen` (questionnaire 1) | Goal, weight, height, age | `client_goal_profiles` insert | `POST /api/v1/client/goal-profile` | covered |
| 7 | `days_screen` (questionnaire 2) | Training days per week | same row | same endpoint (`days_per_week`) | covered |
| 8 | `journey_screens` (questionnaire 3) | Experience level | same row | same endpoint (`experience_level`) | covered |
| 9 | `injuries_screen` (questionnaire 4) | Injuries list | same row | same endpoint (`injuries[]`) | covered |
| 10 | `place_screen` (questionnaire 5) | Gym / home / outdoors | same row | same endpoint (`place`) | covered |
| 11 | `home_screen` | Coach, today's workout, calories, unread | `profiles`, `workout_assignments`, `nutrition_targets`, `chat_messages` | `GET /api/v1/client/home` | covered |
| 12 | `coaches_screen` | Coach directory | `coaches` | `GET /api/v1/client/coaches` | covered |
| 13 | `coach_profile_screen` | One coach + his plans | `coaches`, `plans` | `GET /api/v1/client/coaches/{id}` | covered |
| 14 | `become_coach_screen` | Intro to the coach flow | `coach_applications` | `POST /api/v1/coach/application` (coach account) | needs app change: the flow now needs a coach-role account first, which is how the approval gate already works |
| 15 | `coach_registration_screen` | 3 steps: details, specialities chips + years + certifications, bio + certificate upload | `coach_applications`, `coach-docs` bucket | `POST /api/v1/uploads` then `POST /api/v1/coach/application` | covered |
| 16 | `coach_registration_success_screen` | Shows the application state | `coach_applications.status` | `GET /api/v1/coach/application` | covered |
| 17 | `memberships_screen` | Plans and my subscription | `plans`, `subscriptions` | `GET /api/v1/client/subscriptions` | covered |
| 18 | `checkout_screen` | Receipt upload + subscribe | `receipts` bucket + `subscriptions` insert | `POST /api/v1/uploads` + `POST /api/v1/client/subscriptions` | covered |
| 19 | `membership_confirmation_screen` | Waiting for review | `subscriptions` select | `GET /api/v1/client/subscriptions` | covered |
| 20 | `your_plan_screen` | Programme overview | `training_programs` | `GET /api/v1/client/program` | covered |
| 21 | `client_plan_screen` | Read-only plan for a client (coach view in the client app) | `training_programs`, `program_days` | `GET /api/v1/client/program` | needs app change: this screen is a coach view inside the client app; it belongs to the coach app |
| 22 | `program_week_screen` | Week grid | `program_days` | `GET /api/v1/client/program` | covered |
| 23 | `push_day_screen` | Today's workout detail | `workouts`, `workout_exercises` | `GET /api/v1/client/workouts/{id}` | covered |
| 24 | `session_log_screen` | Logs sets, ticks exercises | `workout_logs`, `workout_exercise_status` | `POST /api/v1/client/workouts/{id}/logs`, `POST /workouts/{id}/exercises/{ex}/status` | covered |
| 25 | `workout_builder_screen` | Builds his own workout | `workouts`, `workout_exercises` insert | `POST /api/v1/client/workouts` | covered |
| 26 | `exercise_picker_screen` | Browse to pick exercises | `exercise_catalogue` | `GET /api/v1/catalogue/exercises` | covered |
| 27 | `exercise_detail_screen` | One exercise + clip | `exercise_catalogue`, `clips` bucket | `GET /api/v1/catalogue/exercises/{id}` | needs app change: the clip now comes from `POST /api/v1/uploads` (or stays on Supabase Storage until media moves) |
| 28 | `muscle_map_screen` | Filter by muscle | `exercise_catalogue` | `GET /api/v1/catalogue/exercises?target_muscle=` | covered |
| 29 | `form_check_screen` | Records a clip for the coach | `workout_clips`, `clips` bucket | `POST /api/v1/uploads` + `POST /api/v1/client/form-checks` | covered |
| 30 | `meal_check_in_screen` | Photo + meal from the library | `meal_photos`, `coach_meals`, `food_catalogue` | `POST /api/v1/client/meals`, `GET /api/v1/catalogue/meals`, `GET /api/v1/catalogue/foods` | covered |
| 31 | `meal_log_screen` | A day of meals + totals | `meal_entries` | `GET /api/v1/client/meals?date=` | covered |
| 32 | `targets_screen` | Targets the coach approved | `nutrition_targets`, `current_nutrition_target` | `GET /api/v1/client/targets` | covered |
| 33 | `progress_screen` | 30-day numbers | `workout_logs`, `workout_assignments` | `GET /api/v1/client/progress` | covered |
| 34 | `chat_screen` | Messages with the coach | `chat_messages` + Realtime | `GET|POST /api/v1/client/chat` | needs app change: Realtime goes away, so poll while the screen is open until there is a socket service |
| 35 | `notifications_screen` | Notifications list, mark read, register device | `notifications`, `push_tokens` | `GET /api/v1/notifications`, `POST /api/v1/notifications/{id}/read`, `POST /api/v1/notifications/devices` | covered |
| 36 | `profile_screen` | Name, phone, avatar | `profiles` update, `avatars` bucket | `PATCH /api/v1/auth/me`, `POST /api/v1/uploads` | covered |
| 37 | `credits_screen` | Data attribution | `catalogue_terms` | `GET /api/v1/catalogue/terms` | covered |
| 38 | `coach_clients_screen` | Coach's roster inside the client app | `subscriptions`, `profiles` | `GET /api/v1/coach/clients` | needs app change: coach surface, not client surface |
| 39 | `client_detail_screen` (coach_clients) | One client's details | `subscriptions`, `client_goal_profiles` | `GET /api/v1/coach/clients/{id}` | needs app change: same reason |

## 2. Coach app (`coach/`)

| # | Screen / operation | What it does | Today | Endpoint | Status |
|---|---|---|---|---|---|
| 40 | `splash_screen` | Restores the session | `auth.currentSession` | `POST /api/v1/auth/refresh` | covered |
| 41 | `sign_in_screen` | Email + password | `signInWithPassword` | `POST /api/v1/auth/login` | covered |
| 42 | `onboarding_screen` | Intro before signup | none | — | covered |
| 43 | `account_screen` | Email + password (min 6) | `auth.signUp` | `POST /api/v1/auth/register` `role: coach` | covered |
| 44 | `become_coach_screen` | Intro to the application | none | — | covered |
| 45 | `coach_registration_screen` | 3 steps incl. chips, years, certifications, about, certificate upload | `coach_applications`, `coach-docs` | `POST /api/v1/uploads` + `POST /api/v1/coach/application` | covered |
| 46 | `coach_registration_success_screen` | Submitted state | `coach_applications.status` | `GET /api/v1/coach/application` | covered |
| 47 | `awaiting_approval_screen` | Locked until an admin approves | `coach_applications.status` | `GET /api/v1/coach/me` (`approved`, `application.status`) | covered |
| 48 | `not_a_coach_screen` | Wrong role | `profiles.role` | `GET /api/v1/auth/me` | covered |
| 49 | `home_screen` | Clients, today's sessions, unread, form checks | several tables | `GET /api/v1/coach/home` | covered |
| 50 | `clients_screen` | Roster | `subscriptions`, `profiles` | `GET /api/v1/coach/clients` | covered |
| 51 | `client_detail_screen` | Goal answers, targets, programme, recent workouts, meals | `client_goal_profiles`, `nutrition_targets`, `training_programs`, `workout_assignments`, `meal_entries` | `GET /api/v1/coach/clients/{id}` | covered |
| 52 | `conversations_screen` | Threads with last message and unread | `chat_messages` | `GET /api/v1/coach/conversations` | covered |
| 53 | `chat_thread_screen` | One thread | `chat_messages` + Realtime | `GET|POST /api/v1/coach/chat/{clientId}` | needs app change: polling instead of Realtime |
| 54 | `meal_library_screen` | His meals | `coach_meals` | `GET /api/v1/coach/meals` | covered |
| 55 | `meal_editor_screen` | Create / edit a meal + photo | `coach_meals`, `meals` bucket | `POST|PATCH /api/v1/coach/meals`, `POST /api/v1/uploads` | covered |
| 56 | `programs_screen` | Programmes he built | `training_programs` | `GET /api/v1/coach/programs` | covered |
| 57 | `program_editor_screen` | Programme + week days + assign to a client | `training_programs`, `program_days`, `workouts` | `POST /api/v1/coach/programs`, `POST /programs/{id}/days`, `POST /programs/{id}/assign` | covered |
| 58 | `sessions_screen` | Assignments and booked sessions | `workout_assignments`, `sessions` | `GET /api/v1/coach/assignments`, `GET /api/v1/coach/sessions` | covered |
| 59 | `session_editor_screen` | Assign a workout / book a session | `workout_assignments`, `sessions` insert | `POST /api/v1/coach/assignments`, `POST /api/v1/coach/sessions`, `PATCH /sessions/{id}` | covered |
| 60 | `profile_screen` | Headline, bio, specialty, city, years, avatar | `coaches`, `avatars` bucket | `PATCH /api/v1/coach/me`, `POST /api/v1/uploads` | covered |

## 3. Admin dashboard (`admin/`)

| # | Page / operation | What it does | Today | Endpoint | Status |
|---|---|---|---|---|---|
| 61 | `SignInPage` | Sign in + role gate | `auth.signInWithPassword`, `profiles.role` | `POST /api/v1/auth/login`, `GET /api/v1/auth/me` | covered |
| 62 | `OverviewPage` | Platform counters and revenue | `platform_revenue_monthly`, counts | `GET /api/v1/admin/stats`, `GET /api/v1/admin/revenue` | covered |
| 63 | `PeoplePage` | All accounts | `rpc admin_accounts` | `GET /api/v1/admin/users` | covered |
| 64 | `ClientsPage` | Clients list | `profiles` where role client | `GET /api/v1/admin/users?role=client` | covered |
| 65 | `ClientDetailPage` | One client: subscriptions, payments, goal answers | `profiles`, `subscriptions`, `payments`, `current_goal_profile` | `GET /api/v1/admin/users/{id}` | covered |
| 66 | `CoachesPage` | Coaches with client counts | `coaches`, `coach_earnings` | `GET /api/v1/admin/coaches` | covered |
| 67 | `CoachDetailPage` | One coach, commission override, earnings | `coaches`, `coach_earnings` | `GET /api/v1/admin/coaches`, `PATCH /api/v1/admin/coaches/{id}`, `GET /api/v1/admin/coach-earnings` | covered |
| 68 | `ApplicationsPage` | Coach applications + approve / reject | `coach_applications`, `rpc approve_coach_application` | `GET /api/v1/admin/coach-applications`, `POST .../{id}/approve`, `POST .../{id}/reject` | covered |
| 69 | `SubscriptionsPage` | All subscriptions | `subscriptions` | `GET /api/v1/admin/subscriptions` | covered |
| 70 | `SubscriptionReceiptsPage` | Pending receipts + review | `subscriptions`, `rpc review_subscription` | `GET /api/v1/admin/subscriptions?status=pending`, `POST .../{id}/approve`, `POST .../{id}/reject` | covered |
| 71 | `MoneyPage` | Payments, monthly revenue, per-coach earnings | `payments`, `platform_revenue_monthly`, `coach_earnings` | `GET /api/v1/admin/payments`, `/revenue`, `/coach-earnings` | covered |
| 72 | `SettingsPage` | Commission rate | `platform_settings` | `GET /api/v1/admin/settings`, `PUT /api/v1/admin/settings/commission` | covered |
| 73 | `NotificationsPage` | Announcements to everyone or one role | `notifications` insert | `POST /api/v1/admin/announcements`, `GET /api/v1/admin/announcements` | covered |

---

## The four "needs app change" items, in one place

1. **Realtime chat** (client #34, coach #53): Realtime is gone; poll while the thread is open. A socket service is the permanent answer.
2. **Coach screens inside the client app** (client #14, #21, #38, #39): the coach roster, the client plan view and the become-coach flow are coach-surface work; the API keeps them behind the coach guard, so those screens move to the coach app or the coach logs in with a coach token.
3. **Exercise media** (client #27): the clip URL comes from an upload, not a signed Supabase Storage URL.

Everything else maps one-to-one, with the same fields the screens already read.

## The coach flow is coach-app only

By the user's instruction (14 December 2026): "الكوتش بقى ليه أبليكيشن لوحده ملهوش دعوة بأبليكيشن الكلاينت", and the account-type chooser is gone ("شيل شاشة الأكاونت تايب خلاص ملهاش لازمة ....دلوقتي بكل نوع في أبلكيشن لوحده").

So the coach working surface - the coach clients list, the coach application and become-a-coach flow, the coach roster and assignment screens - lives in the coach app only. The client app keeps the marketplace side it always had: browsing coaches and viewing a coach's public profile. Do not re-add the coach flow to the client app when merging; the client app's `features/coach_clients` and `features/coach_onboarding` are deliberately absent.
