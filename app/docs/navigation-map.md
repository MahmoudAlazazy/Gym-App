# Navigation map: audit and target graph

Phase 1 is the audit of what the app does today. Phase 2 is the graph I propose to build, under the rules of the brief: no screen file changes, entries added only through callbacks a screen already exposes, new wrapper/host widgets, new route modules, or one hub screen.

Nothing here is implemented yet.

## Ground truth

- Route table: `lib/core/ui/navigation/app_routes.dart`, a manual `Map<String, WidgetBuilder>` with 27 route constants.
- First screen: `SplashScreen` asks `SessionGate.decide()` and `pushReplacementNamed(routeFor(decision))`. The gate answers one of four destinations: `onboarding`, `clientQuestionnaire`, `clientStart` (the coaches list), `missingSchema`.
- Shell: `RootShell` holds five sibling tabs (first tab, Plan, Progress, Chat, Profile) with per-tab state.
- Arguments are passed as `ModalRoute.settings.arguments` and cast at the receiving route (`as String?`, `as MembershipPlan?`, `as CoachProfileArgs`). Two routes cast with `!` and will throw on a bad argument.
- `START_SCREEN` / `?screen=` covers six values only: `onboarding`, `coaches`, `coach-profile`, `workout-detail`, `programme`, `session`. Everything else falls back to the splash.

## Phase 1: every screen, its entries, its callbacks

`Exposed` lists the navigation-shaped parameters the screen already has. `Wireable` answers: can this screen get a real entry point without touching its file?

| # | Screen | File | Reached from today | Exposed | Wireable |
| --- | --- | --- | --- | --- | --- |
| 1 | SplashScreen | onboarding/screens/splash_screen.dart | `initialRoute`, then the gate decides | `gate` | yes, already live |
| 2 | OnboardingScreen | onboarding/screens/onboarding_screen.dart | gate destination `onboarding`; sign-out | `onSkip`; its own button pushes `/sign-in` | yes, already live |
| 3 | AuthScreen | auth/screens/auth_screen.dart | **nothing**. `/auth` is registered, no screen and no gate destination pushes it | `onSignedUp`, `onSignedIn` | yes: give `SignInScreen.onRegister` this route instead of `/register`, so "create an account" opens the account-type chooser, which then continues to Register or Sign In |
| 4 | SignInScreen | auth/screens/sign_in_screen.dart | onboarding's button (`pushReplacementNamed(/sign-in)`), route `/sign-in` | `onSignedIn`, `onRegister`, `initialEmail` | yes, already live |
| 5 | RegisterScreen | auth/screens/register_screen.dart | `SignInScreen.onRegister`; `AuthScreen` | `onContinue`, `onGoToSignIn`, `initialEmail`, `initialName` | yes, already live |
| 6 | ResetPasswordScreen | auth/screens/reset_password_screen.dart | pushed inline from SignInScreen's "forgot" link, not a named route | `onSignedIn`, `initialEmail` | yes, already live; also worth a named route for deep links |
| 7 | VerifyEmailScreen | auth/screens/verify_email_screen.dart | pushed inline from the questionnaire when the API asks for confirmation | `onVerified` | yes, already live; not addressable by route |
| 8 | GoalScreen | onboarding/screens/goal_screen.dart | `QuestionnaireFlow` step 1 | `onNext` | yes, already live |
| 9 | DaysScreen | onboarding/screens/days_screen.dart | `QuestionnaireFlow` step 2 | `onNext` | yes, already live |
| 10 | PlaceScreen | onboarding/screens/place_screen.dart | `QuestionnaireFlow` step 3 | `onNext` | yes, already live |
| 11 | InjuriesScreen | onboarding/screens/injuries_screen.dart | `QuestionnaireFlow` step 4 | `onFinish` | yes, already live |
| 12 | JourneyIntroScreen | onboarding/screens/journey_screens.dart | **nothing** | none (no callbacks) | yes: wrap it in a new host widget that shows the intro, then the questionnaire, and register that host at `/questionnaire` |
| 13 | RegistrationSuccessScreen | onboarding/screens/journey_screens.dart | **nothing** | none | yes: register it and change the questionnaire's `onDone` in the route table to land on it, then on to the coaches list |
| 14 | CoachesScreen | coaches/screens/coaches_screen.dart | gate destination `clientStart`; `HomeScreen.onOpenCoaches`; route `/coaches` | `coaches`, `controller`; pushes `CoachProfile` itself | yes, already live |
| 15 | CoachProfileScreen | coaches/screens/coach_profile_screen.dart | coaches card (`CoachProfileArgs`) | `onSubscribe`, `loadPlans` | yes, already live |
| 16 | MembershipConfirmationScreen | memberships/screens/membership_confirmation_screen.dart | `CoachProfileScreen.onSubscribe` via route `/memberships/checkout` | `onPickDocument`, `onUploadReceipt`, `onSubmit`, `onSaved` | yes, already live (keep as the live checkout) |
| 17 | CheckoutScreen | checkout/screens/checkout_screen.dart | **nothing** | none (takes `plan`, `coachName`) | yes: register it as `/checkout` and open it from the hub and from the coach profile path as the alternate checkout |
| 18 | MembershipsScreen | memberships/screens/memberships_screen.dart | `ProfileScreen.onOpenMemberships` | `onMessageCoach`, `onManage`, `onMenu` | yes, already live |
| 19 | HomeScreen | home/screens/home_screen.dart | shell first tab when a coach is set | `onOpenToday`, `onMessageCoach`, `onOpenCoaches`, `onNotifications`, `onTab` | yes, already live |
| 20 | WorkoutDetailScreen | workouts/screens/workout_detail_screen.dart | `HomeScreen.onOpenToday` (route `/workout-detail` + assignment id) | `onViewPlan`, `onStart`, `onMenu` | yes, already live |
| 21 | ActiveSessionScreen | workouts/screens/active_session_screen.dart | `WorkoutDetailScreen.onStart` (route `/session`) | `onFinished` | yes, already live |
| 22 | SessionLogScreen | workouts/screens/session_log_screen.dart | built inside ActiveSessionScreen; also a bare route `/session-log` with no arguments | `onFinish`, `logSet`, `setExerciseStatus` | yes, already live; the bare route is a dead end (empty session) and should become a documented demo entry or be dropped from the table |
| 23 | YourPlanScreen | plan/screens/your_plan_screen.dart | Plan tab (`/plan`) | none | yes, already live |
| 24 | ProgrammeScreen | plan/screens/programme_screen.dart | `WorkoutDetailScreen.onViewPlan`; route `/programme` | `onBack` | yes, already live |
| 25 | ProgressScreen | progress/screens/progress_screen.dart | Progress tab | none | yes, already live |
| 26 | ChatScreen | chat/screens/chat_screen.dart | Chat tab; `HomeScreen.onMessageCoach`; `MembershipsScreen.onMessageCoach` | `onCheckInMeal` | yes, already live |
| 27 | ProfileScreen | profile/screens/profile_screen.dart | Profile tab | `onOpenMemberships`, `onOpenFormCheck`, `onSignOut` | yes, already live |
| 28 | FormCheckScreen | form_check/screens/form_check_screen.dart | `ProfileScreen.onOpenFormCheck` | `picker` | yes, already live |
| 29 | NotificationsScreen | notifications/screens/notifications_screen.dart | `HomeScreen.onNotifications` (the bell) | none | yes, already live |
| 30 | MealLogScreen | meals/screens/meal_log_screen.dart | **nothing**. Registered at `/meals`, and the home card that opened it was removed | `onAddEntry`, `onAddPhoto`, `onOpenEntry` | yes: give it an entry from the chat (meal check-in area) or the hub; it already takes `onAddEntry` |
| 31 | MealCheckInScreen | meals/screens/meal_check_in_screen.dart | `ChatScreen.onCheckInMeal`; `MealLogScreen.onAddEntry` | `onSend`, `onPickPhoto` | yes, already live |
| 32 | TargetsScreen | targets/screens/targets_screen.dart | **nothing**. Registered at `/coach/client/targets`, never pushed | `onApprove` | yes: hub "tools" section, and a real entry needs a client name argument |
| 33 | ProgramWeekScreen | workouts/screens/program_week_screen.dart | **nothing**. Registered at `/coach/program`, never pushed | `onAssign`, `loadMyWorkouts`, `createProgram`, `onAssignRequested` | yes: hub "tools" section; it takes `loadMyWorkouts`/`createProgram`, so a factory can make it live |
| 34 | WorkoutBuilderScreen | workouts/screens/workout_builder_screen.dart | **nothing**. Registered at `/coach/workout`, never pushed | `onAddExercises`, `onSave`, `createWorkout`, `seed` | yes: hub "tools" section |
| 35 | ClientPlanScreen | plan/screens/client_plan_screen.dart | **nothing** | `onOpenSession` | yes: register it in the plan area, opened from the Plan tab through a wrapper, and from the hub |
| 36 | ExerciseBrowseScreen | catalogue/screens/exercise_browse_screen.dart | **nothing** | `onOpen`, `browse` | yes: register it, open from the hub's exercise area |
| 37 | ExerciseDetailScreen | workouts/screens/exercise_detail_screen.dart | **nothing** | none (all data arguments) | yes: opened from ExerciseBrowseScreen's `onOpen` once browse is routed |
| 38 | ExercisePickerScreen | workouts/screens/exercise_picker_screen.dart | **nothing** | `onDone`, `search` | yes: opened from the workout builder's `onAddExercises`, and from the hub |
| 39 | MuscleMapScreen | workouts/screens/muscle_map_screen.dart | **nothing** | none (data arguments) | yes: opened from ExerciseDetailScreen's area through the hub, or a host that pairs them |
| 40 | PushDayScreen | workouts/screens/push_day_screen.dart | **nothing** | none | yes: registered route plus a hub entry |
| 41 | WorkoutPlanScreen | workouts/screens/workout_plan_screen.dart | **nothing** | none | yes: registered route plus a hub entry |
| 42 | WorkoutHomeScreen | home/screens/workout_home_screen.dart | **nothing** | `onViewPlan`, `onOpenWorkout`, `onMenu` | yes: it takes `onOpenWorkout`, so a factory can open workout detail from it; register it and link from the hub |
| 43 | CreditsScreen | credits/screens/credits_screen.dart | **nothing** | none (`attributions`) | yes: register it and reach it from the profile area through a wrapper, and from the hub |

### What the audit shows

1. **Fourteen screens have no entry at all**: AuthScreen, JourneyIntro, RegistrationSuccess, Checkout, MealLog, ClientPlan, ExerciseBrowse, ExerciseDetail, ExercisePicker, MuscleMap, PushDay, WorkoutPlan, WorkoutHome, Credits.
2. **Three are registered but never pushed**: Targets, ProgramWeek, WorkoutBuilder. A route that nothing opens is not an entry.
3. **The registration story skips its own screens**: onboarding pushes `/sign-in` directly, so the account-type screen never appears, and the intro and success screens never appear either.
4. **Two routes are dead ends**: `/session-log` and `/workout-home`-style bare routes build a screen with no data.
5. **Arguments are untyped**: five casts, two of them `!`. A bad argument is a crash, not an error screen.
6. **`START_SCREEN` covers six of 43 screens**, so the design and capture tooling can only open a fraction of the app.
7. **Auth and onboarding state is decided in two places**: the gate at launch, and the route table's `_afterSignIn`. A deep link into a tab bypasses both.

## Phase 2: the target graph

### Shape

- `AppRoutes` stays the single source of truth, but it composes per-feature modules: `auth_routes.dart`, `onboarding_routes.dart`, `coaches_routes.dart`, `memberships_routes.dart`, `home_routes.dart`, `workouts_routes.dart`, `plan_routes.dart`, `meals_routes.dart`, `profile_routes.dart`, `tools_routes.dart`. Each module owns its paths, its typed argument class and a factory that builds the screen with its controller.
- Typed arguments replace the casts: `WorkoutDetailArgs(assignmentId)`, `SessionArgs(assignmentId)`, `CoachProfileArgs` (already exists), `MembershipCheckoutArgs(plan, coachName)`, `MealCheckInArgs(slot)`, `TargetsArgs(clientName)`, `ExerciseDetailArgs(...)`. A new `onGenerateRoute` validates each argument and, on a mismatch, shows a new `RouteErrorScreen` instead of throwing.
- One decision point: a new `AppEntry` (new file, called from `app.dart`) asks the gate once and builds the initial route from it; `_afterSignIn` and the deep-link path call the same function, so a URL cannot land inside a tab while signed out.

### Entries the graph adds

| Screen | New entry |
| --- | --- |
| AuthScreen | `SignInScreen.onRegister` → `/auth`; AuthScreen's `onSignedUp` → Register, `onSignedIn` → gate |
| JourneyIntro | `/questionnaire` becomes a host widget: intro → questionnaire flow |
| RegistrationSuccess | questionnaire `onDone` → `/registration-success` → coaches |
| CheckoutScreen | `/checkout` from the coach profile path (alternate) and the hub |
| MealLog | `/meals` from the chat's meal area and the hub |
| Targets, ProgramWeek, WorkoutBuilder | `/tools/...` from the hub's "Coach tools" section |
| ClientPlan | `/plan/client` from the hub and from the Plan tab wrapper |
| ExerciseBrowse → ExerciseDetail → MuscleMap | browse route from the hub; detail from `onOpen`; muscle map from the detail area |
| ExercisePicker | from WorkoutBuilder's `onAddExercises`, and the hub |
| PushDay, WorkoutPlan, WorkoutHome | registered routes, opened from the hub's exercise/workout section |
| Credits | from the profile area through a wrapper, and the hub |

### The hub

One new `ScreenIndexScreen` at `/screens`, reached from the Profile area through a wrapper (ProfileScreen exposes no "open index" callback, so the wrapper adds one button around it, in a new file). It lists every screen grouped by feature: Onboarding, Auth, Coaches, Memberships, Home, Workouts, Plan, Meals, Profile, Coach tools. Each row opens the real route with fixture arguments where the screen needs data. Nothing is orphaned after this: every screen in `presentation/screens/` is either in the live flow or on this page.

### Back behaviour, stated per flow

- Splash → Onboarding → Sign In: `pushReplacement`, so back closes the app rather than walking backwards through the intro.
- Sign In ↔ Register ↔ Auth: `pushReplacement` between the three; back from Register closes the app.
- Questionnaire steps: `pop` inside the flow; finishing clears the stack and lands on coaches.
- Coaches → Coach Profile → Checkout: `push`; back returns to the coach. A completed checkout clears back to coaches.
- Home → Workout Detail → Session → Session Log: `push`; finishing the session pops back to detail and then to home with the ring refreshed.
- Plan → Programme → Workout Detail: `push`; back returns to the plan.
- Tabs: no stack at all, five siblings with their own state.

### Mermaid (target)

```mermaid
flowchart TD
  Splash -->|gate| Onboarding
  Splash -->|gate: answers on file| Coaches
  Splash -->|gate: missing schema| MissingSchema
  Splash -->|gate: questionnaire pending| Questionnaire
  Onboarding -->|sign in| SignIn
  SignIn -->|create account| Auth
  SignIn -->|forgot| ResetPassword
  Auth -->|I want to train| Register
  Auth -->|I am a coach| SignIn
  Register -->|continue| Questionnaire
  Questionnaire --> JourneyIntro
  JourneyIntro --> Goal --> Days --> Place --> Injuries
  Injuries -->|needs confirmation| VerifyEmail
  VerifyEmail --> RegistrationSuccess
  Injuries -->|no confirmation| RegistrationSuccess
  RegistrationSuccess --> Coaches
  Coaches --> CoachProfile
  CoachProfile -->|subscribe| MembershipCheckout
  CoachProfile -.->|alternate| Checkout
  MembershipCheckout --> Tabs
  Tabs --> Home
  Tabs --> Plan
  Tabs --> Progress
  Tabs --> Chat
  Tabs --> Profile
  Home --> WorkoutDetail
  WorkoutDetail --> ActiveSession --> SessionLog
  WorkoutDetail --> Programme
  Plan --> Programme
  Plan -.->|wrapper| ClientPlan
  Plan --> ProgramWeek
  Chat --> MealCheckIn
  Chat -.-> MealLog
  MealLog --> MealCheckIn
  Profile --> Memberships
  Profile --> FormCheck
  Profile -.->|wrapper| ScreenIndex
  Profile -.->|wrapper| Credits
  Home --> Notifications
  ScreenIndex --> ExerciseBrowse --> ExerciseDetail --> MuscleMap
  ScreenIndex --> ExercisePicker
  ScreenIndex --> PushDay
  ScreenIndex --> WorkoutPlan
  ScreenIndex --> WorkoutHome
  ScreenIndex --> Checkout
  ScreenIndex --> MealLog
  ScreenIndex --> ClientPlan
  ScreenIndex --> Targets
  ScreenIndex --> WorkoutBuilder
  ScreenIndex --> Credits
  WorkoutBuilder --> ExercisePicker
  WorkoutHome --> WorkoutDetail
```

Solid arrows are in the live flow. Dotted arrows are entries added by the new host widgets and the hub.

## Phase 3, in order

1. `navigation/args.dart`: the typed argument classes and their validators.
2. `navigation/<feature>_routes.dart`: one module per feature, each exposing its path constants and a `WidgetBuilder` factory.
3. `navigation/app_routes.dart`: composes the modules, `onGenerateRoute` validates and falls back to `RouteErrorScreen`.
4. `navigation/screen_index_screen.dart`: the hub.
5. `navigation/hosts/`: the wrappers that add an entry around a screen it cannot edit (profile with the index button, plan with the client-plan button, questionnaire with the intro, registration success).
6. `navigation/app_entry.dart`: the one place the gate is asked.
7. `START_SCREEN` / `?screen=` extended to every route, with fixture arguments per screen.

## Phase 4, proof

- `test/navigation_graph_test.dart`: walks splash → onboarding → auth → questionnaire → coaches → coach profile → checkout → tabs → workout detail → session, asserting each route resolves and each back step lands where the table says.
- `test/navigation_coverage_test.dart`: reads every `*_screen.dart` under `presentation/screens/`, extracts its class names, and fails if any class is not reachable from a route or from the hub.
- `flutter gen-l10n`, `flutter analyze`, `flutter test`, plus the empty `git diff --stat -- '**/presentation/screens/**'`.

## Needs a decision

1. **Which checkout is live**: I plan to keep `MembershipConfirmationScreen` on `/memberships/checkout` and make `CheckoutScreen` the alternate at `/checkout`. Say if you want the reverse.
2. **The bare `/session-log` route**: keep it as a demo entry from the hub, or remove it from the table so a session can only be logged inside a real session.
3. **The hub's home**: it needs one entry point in the live UI. The only screen with a spare callback is Profile (none), so I plan a wrapper that adds one row above the profile, not a new button inside it. Confirm that is acceptable.
4. **Coach-era tools in the client app**: Targets, ProgramWeek and WorkoutBuilder stay and get a "Coach tools" section in the hub. Confirm they belong in the client build rather than being left unlisted.
