# Client app: every screen, in flow order

The client app is the Flutter project in `app/`. These are the screens it contains, ordered the way a person walks them: launch, intro, account, the five registration steps, then the five tabs and everything reached from them.

Two capture sources, both from the code at this commit:

- **Live** (13, 14, 15, 18, 36): rendered against the running API at https://fitclub-api-9nnt.onrender.com with the demo client's real programme, assignment and session.
- **Fixture**: rendered from the app's own widgets with the fixture data the golden suite uses. Same code, stand-in content.

## The flow

| # | Screen | What it is and how it is reached |
| --- | --- | --- |
| 01 | `01-splash.png` Splash | The launch screen: the Fit Club mark while the session is restored. |
| 02 | `02-onboarding-1.png` Onboarding slide 1 | First of the three intro slides shown once, before account creation. |
| 03 | `03-onboarding-2.png` Onboarding slide 2 | Second intro slide. |
| 04 | `04-onboarding-3.png` Onboarding slide 3 | Last intro slide; its button leads to the account screens. |
| 05 | `05-account-type.png` Account type | Choose client or coach before signing up or signing in. |
| 06 | `06-sign-in.png` Sign in | Email and password for an existing account. |
| 07 | `07-register.png` Register | Email, password and name for a new client account. |
| 08 | `08-goal-step.png` Registration step 1: goal | First questionnaire step, reached right after registering. |
| 09 | `09-days-step.png` Registration step 2: training days | How many days a week he trains. |
| 10 | `10-place-step.png` Registration step 3: place | Where he trains, which sets the equipment list. |
| 11 | `11-injuries-step.png` Registration step 4: injuries | Anything the programme must work around. |
| 12 | `12-registration-success.png` Registration step 5: done | Confirms the account and the programme are ready. |
| 13 | `13-home.png` Home | First tab after sign-in: coach card, today's workout, weekly ring. Live: the demo client's real coach, assignment and logged days. |
| 14 | `14-workout-detail.png` Workout detail | Opened from Today's workout on Home; START SESSION lives here. |
| 15 | `15-active-session.png` Active session | Started from workout detail: per-set logging and the rest timer. |
| 16 | `16-session-log.png` Session log | The per-exercise log inside the active session. |
| 17 | `17-plan.png` Plan tab | The Plans tab: the coach's programme for the week. |
| 18 | `18-programme.png` Programme | The full programme screen, opened from the plan. |
| 19 | `19-progress.png` Progress | Third tab: logged sessions, streak and weekly volume. |
| 20 | `20-meal-log.png` Meals | The day's meals and macros. |
| 21 | `21-meal-check-in.png` Meal check-in | A meal sent to the coach with a photo. |
| 22 | `22-chat.png` Chat | Fourth tab: the conversation with the coach. |
| 23 | `23-profile.png` Profile | Fifth tab: photo, name, targets and settings. |
| 24 | `24-notifications.png` Notifications | Opened from the bell on Home: coach decisions and reminders. |
| 25 | `25-coaches.png` Coaches | All Coaches from the home card: search, chips, subscribed badge. |
| 26 | `26-coach-profile.png` Coach profile | Opened from a coach card: plans, reviews, subscribe. |
| 27 | `27-memberships.png` Memberships | From the profile: the current membership and the plans on offer. |
| 28 | `28-membership-checkout.png` Membership checkout | Chosen plan, transfer receipt upload, submit. |
| 29 | `29-membership-confirmation.png` Membership confirmation | After submitting: what was sent and what happens next. |
| 30 | `30-membership-waiting.png` Membership waiting for review | Once the receipt is in and the admin has not answered. |
| 31 | `31-form-check.png` Form check | Video form check with the coach. |
| 32 | `32-targets.png` Client targets | The coach's view of one client's targets. |
| 33 | `33-program-week.png` Program week | The coach's week view of a programme. |
| 34 | `34-workout-builder.png` Workout builder | The coach's workout editor. |
| 35 | `35-assign-sheet.png` Assign programme sheet | The sheet the coach assigns a programme from. |

## In the app but not reachable in the flow

These screens exist in the tree and nothing routes to them: no tab, no button, no named route. They are kept, not deleted, and stay as they are until the admin decides.

| # | Screen | What it is |
| --- | --- | --- |
| 36 | `36-workout-home.png` Workout home | An older workout home. Nothing routes to it. |
| 37 | `37-client-plan.png` Client plan | An older client plan screen. Nothing routes to it. |
| 38 | `38-push-day.png` Push day | A single-day workout screen. Nothing routes to it. |
| 39 | `39-workout-plan.png` Workout plan | An older plan screen. Nothing routes to it. |
| 40 | `40-journey-intro.png` Journey intro | An onboarding-style intro. Nothing routes to it. |
| 41 | `41-exercise-browse.png` Exercise browse | The exercise catalogue browser. Nothing routes to it. |
| 42 | `42-exercise-detail.png` Exercise detail | One exercise with its sets and history. Nothing routes to it. |
| 43 | `43-exercise-picker.png` Exercise picker | Picking exercises for a workout. Nothing routes to it. |
| 44 | `44-muscle-map.png` Muscle map | Body map for choosing a muscle. Nothing routes to it. |

Also present and unreachable: `lib/features/auth/presentation/screens/reset_password_screen.dart`, a reset-password form with no route and no capture yet.

## Arabic

The same screens in the app's Arabic mode, right to left. Arabic is a full second language here, not a translation layer: the layout flips and the numerals stay Latin.

| File | Screen |
| --- | --- |
| `arabic/01-onboarding-arabic-1.png` | onboarding arabic 1 |
| `arabic/02-onboarding-arabic-2.png` | onboarding arabic 2 |
| `arabic/03-onboarding-arabic-3.png` | onboarding arabic 3 |
| `arabic/04-exercise-browse-arabic.png` | exercise browse arabic |
| `arabic/05-exercise-detail-arabic.png` | exercise detail arabic |
| `arabic/06-programme-arabic.png` | programme arabic |
| `arabic/07-memberships-arabic.png` | memberships arabic |
| `arabic/08-workout-home-arabic.png` | workout home arabic |

## Not captured yet

Two screens have no image here: the verify-email screen (`lib/features/auth/presentation/screens/verify_email_screen.dart`, routed at `/verify-email`) and the reset-password screen above. Both need a capture pass of their own.

