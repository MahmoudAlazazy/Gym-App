# Client app: every screen, in flow order

The client app is the Flutter project in `app/`. These are the screens it contains, ordered the way a person walks them: launch, intro, account, the five registration steps, then the five tabs and everything reached from them.

Two capture sources, both from the code at this commit:

- **Live** (13, 14, 15, 18, 36): rendered against the running API at https://fitclub-api-9nnt.onrender.com with the demo client's real programme, assignment and session.
- **Fixture**: rendered from the app's own widgets with the fixture data the golden suite uses. Same code, stand-in content.

The demo database is English now: the coach is Ahmed Shawky, the client Seif El Din. The five live captures (13, 14, 15, 18, 36) are re-shot against that data. The fixture captures still carry the older Arabic fixture names; re-shooting those is in progress.

---

## The flow

### 01 · Splash

The launch screen: the Fit Club mark while the session is restored.

![Splash](01-splash.png)

### 02 · Onboarding slide 1

First of the three intro slides shown once, before account creation.

![Onboarding slide 1](02-onboarding-1.png)

### 03 · Onboarding slide 2

Second intro slide.

![Onboarding slide 2](03-onboarding-2.png)

### 04 · Onboarding slide 3

Last intro slide; its button leads to the account screens.

![Onboarding slide 3](04-onboarding-3.png)

### 05 · Account type

Choose client or coach before signing up or signing in.

![Account type](05-account-type.png)

### 06 · Sign in

Email and password for an existing account.

![Sign in](06-sign-in.png)

### 07 · Register

Email, password and name for a new client account.

![Register](07-register.png)

### 08 · Registration step 1: goal

First questionnaire step, reached right after registering.

![Registration step 1: goal](08-goal-step.png)

### 09 · Registration step 2: training days

How many days a week he trains.

![Registration step 2: training days](09-days-step.png)

### 10 · Registration step 3: place

Where he trains, which sets the equipment list.

![Registration step 3: place](10-place-step.png)

### 11 · Registration step 4: injuries

Anything the programme must work around.

![Registration step 4: injuries](11-injuries-step.png)

### 12 · Registration step 5: done

Confirms the account and the programme are ready.

![Registration step 5: done](12-registration-success.png)

### 13 · Home

First tab after sign-in: coach card, today's workout, weekly ring.

![Home](13-home.png)

### 14 · Workout detail

Opened from Today's workout on Home; START SESSION lives here.

![Workout detail](14-workout-detail.png)

### 15 · Active session

Started from workout detail: per-set logging and the rest timer.

![Active session](15-active-session.png)

### 16 · Session log

The per-exercise log inside the active session.

![Session log](16-session-log.png)

### 17 · Plan tab

The Plans tab: the coach's programme for the week.

![Plan tab](17-plan.png)

### 18 · Programme

The full programme screen, opened from the plan.

![Programme](18-programme.png)

### 19 · Progress

Third tab: logged sessions, streak and weekly volume.

![Progress](19-progress.png)

### 20 · Meals

The day's meals and macros.

![Meals](20-meal-log.png)

### 21 · Meal check-in

A meal sent to the coach with a photo.

![Meal check-in](21-meal-check-in.png)

### 22 · Chat

Fourth tab: the conversation with the coach.

![Chat](22-chat.png)

### 23 · Profile

Fifth tab: photo, name, targets and settings.

![Profile](23-profile.png)

### 24 · Notifications

Opened from the bell on Home: coach decisions and reminders.

![Notifications](24-notifications.png)

### 25 · Coaches

All Coaches from the home card: search, chips, subscribed badge.

![Coaches](25-coaches.png)

### 26 · Coach profile

Opened from a coach card: plans, reviews, subscribe.

![Coach profile](26-coach-profile.png)

### 27 · Memberships

From the profile: the current membership and the plans on offer.

![Memberships](27-memberships.png)

### 28 · Membership checkout

Chosen plan, transfer receipt upload, submit.

![Membership checkout](28-membership-checkout.png)

### 29 · Membership confirmation

After submitting: what was sent and what happens next.

![Membership confirmation](29-membership-confirmation.png)

### 30 · Membership waiting for review

Once the receipt is in and the admin has not answered.

![Membership waiting for review](30-membership-waiting.png)

### 31 · Form check

Video form check with the coach.

![Form check](31-form-check.png)

### 32 · Client targets

The coach's view of one client's targets.

![Client targets](32-targets.png)

### 33 · Program week

The coach's week view of a programme.

![Program week](33-program-week.png)

### 34 · Workout builder

The coach's workout editor.

![Workout builder](34-workout-builder.png)

### 35 · Assign programme sheet

The sheet the coach assigns a programme from.

![Assign programme sheet](35-assign-sheet.png)

---

## In the app but not reachable in the flow

These screens exist in the tree and nothing routes to them: no tab, no button, no named route. They are kept, not deleted.

### 36 · Workout home

An older workout home. Nothing routes to it.

![Workout home](36-workout-home.png)

### 37 · Client plan

An older client plan screen. Nothing routes to it.

![Client plan](37-client-plan.png)

### 38 · Push day

A single-day workout screen. Nothing routes to it.

![Push day](38-push-day.png)

### 39 · Workout plan

An older plan screen. Nothing routes to it.

![Workout plan](39-workout-plan.png)

### 40 · Journey intro

An onboarding-style intro. Nothing routes to it.

![Journey intro](40-journey-intro.png)

### 41 · Exercise browse

The exercise catalogue browser. Nothing routes to it.

![Exercise browse](41-exercise-browse.png)

### 42 · Exercise detail

One exercise with its sets and history. Nothing routes to it.

![Exercise detail](42-exercise-detail.png)

### 43 · Exercise picker

Picking exercises for a workout. Nothing routes to it.

![Exercise picker](43-exercise-picker.png)

### 44 · Muscle map

Body map for choosing a muscle. Nothing routes to it.

![Muscle map](44-muscle-map.png)

Also present and unreachable: `lib/features/auth/presentation/screens/reset_password_screen.dart`, a reset-password form with no route and no capture yet.

---

## Arabic

The same screens in the app's Arabic mode, right to left. Arabic is a full second language here, not a translation layer: the layout flips and the numerals stay Latin.

### 01 · onboarding arabic 1

![onboarding arabic 1](arabic/01-onboarding-arabic-1.png)

### 02 · onboarding arabic 2

![onboarding arabic 2](arabic/02-onboarding-arabic-2.png)

### 03 · onboarding arabic 3

![onboarding arabic 3](arabic/03-onboarding-arabic-3.png)

### 04 · exercise browse arabic

![exercise browse arabic](arabic/04-exercise-browse-arabic.png)

### 05 · exercise detail arabic

![exercise detail arabic](arabic/05-exercise-detail-arabic.png)

### 06 · programme arabic

![programme arabic](arabic/06-programme-arabic.png)

### 07 · memberships arabic

![memberships arabic](arabic/07-memberships-arabic.png)

### 08 · workout home arabic

![workout home arabic](arabic/08-workout-home-arabic.png)

---

## Not captured yet

Two screens have no image here: the verify-email screen (`lib/features/auth/presentation/screens/verify_email_screen.dart`, routed at `/verify-email`) and the reset-password screen above. Both need a capture pass of their own.

