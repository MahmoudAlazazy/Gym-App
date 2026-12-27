# Navigation map: audit, target graph, and what landed

Phase 1 is the audit of what the app did before the work. Phase 2 is the graph the admin approved. Phase 3 is what is now in the code, and the last section is what is still open.

## Ground truth before the work

- Route table: `lib/core/ui/navigation/app_routes.dart`, a manual `Map<String, WidgetBuilder>` with 27 route constants.
- First screen: `SplashScreen` asks `SessionGate.decide()` and `pushReplacementNamed(routeFor(decision))`. The gate answers one of four destinations: `onboarding`, `clientQuestionnaire`, `clientStart` (the coaches list), `missingSchema`.
- Shell: `RootShell` holds five sibling tabs with per-tab state.
- Arguments were passed as `ModalRoute.settings.arguments` and cast at the receiving route, two of them with `!`.
- `START_SCREEN` / `?screen=` covered six values.

## Phase 1: every screen, its entries, its callbacks (before)

| # | Screen | Reached from before | Exposed callbacks | Was it reachable |
| --- | --- | --- | --- | --- |
| 1 | SplashScreen | `initialRoute`, then the gate | `gate` | yes |
| 2 | OnboardingScreen | gate destination; sign-out | `onSkip` | yes |
| 3 | AuthScreen | nothing | `onSignedUp`, `onSignedIn` | **no** |
| 4 | SignInScreen | onboarding's button, route | `onSignedIn`, `onRegister` | yes |
| 5 | RegisterScreen | `SignInScreen.onRegister` | `onContinue`, `onGoToSignIn` | yes |
| 6 | ResetPasswordScreen | pushed inline from SignIn | `onSignedIn` | yes, not a route |
| 7 | VerifyEmailScreen | pushed inline from the questionnaire | `onVerified` | yes, not a route |
| 8 | GoalScreen | `QuestionnaireFlow` step 1 | `onNext` | yes |
| 9 | DaysScreen | `QuestionnaireFlow` step 2 | `onNext` | yes |
| 10 | PlaceScreen | `QuestionnaireFlow` step 3 | `onNext` | yes |
| 11 | InjuriesScreen | `QuestionnaireFlow` step 4 | `onFinish` | yes |
| 12 | JourneyIntroScreen | nothing | none | **no** |
| 13 | RegistrationSuccessScreen | nothing | none | **no** |
| 14 | CoachesScreen | gate `clientStart`, home card, route | pushes CoachProfile | yes |
| 15 | CoachProfileScreen | coaches card | `onSubscribe`, `loadPlans` | yes |
| 16 | MembershipConfirmationScreen | `CoachProfileScreen.onSubscribe` | `onUploadReceipt`, `onSubmit` | yes |
| 17 | CheckoutScreen | nothing | none | **no** |
| 18 | MembershipsScreen | `ProfileScreen.onOpenMemberships` | `onMessageCoach` | yes |
| 19 | HomeScreen | shell first tab | `onOpenToday`, `onOpenCoaches`, `onNotifications` | yes |
| 20 | WorkoutDetailScreen | `HomeScreen.onOpenToday` | `onViewPlan`, `onStart` | yes |
| 21 | ActiveSessionScreen | `WorkoutDetailScreen.onStart` | `onFinished` | yes |
| 22 | SessionLogScreen | built inside ActiveSessionScreen | `onFinish`, `logSet` | yes |
| 23 | YourPlanScreen | Plan tab | none | yes |
| 24 | ProgrammeScreen | `WorkoutDetailScreen.onViewPlan` | `onBack` | yes |
| 25 | ProgressScreen | Progress tab | none | yes |
| 26 | ChatScreen | Chat tab, home, memberships | `onCheckInMeal` | yes |
| 27 | ProfileScreen | Profile tab | `onOpenMemberships`, `onOpenFormCheck`, `onSignOut` | yes |
| 28 | FormCheckScreen | `ProfileScreen.onOpenFormCheck` | `picker` | yes |
| 29 | NotificationsScreen | the bell on home | none | yes |
| 30 | MealLogScreen | nothing | `onAddEntry`, `onAddPhoto` | **no** |
| 31 | MealCheckInScreen | chat, meal log | `onSend` | yes |
| 32 | TargetsScreen | registered, never pushed | `onApprove` | **no** |
| 33 | ProgramWeekScreen | registered, never pushed | `onAssign`, `loadMyWorkouts` | **no** |
| 34 | WorkoutBuilderScreen | registered, never pushed | `onAddWorkouts`, `onSave` | **no** |
| 35 | ClientPlanScreen | nothing | `onOpenSession` | **no** |
| 36 | ExerciseBrowseScreen | nothing | `onOpen`, `browse` | **no** |
| 37 | ExerciseDetailScreen | nothing | none | **no** |
| 38 | ExercisePickerScreen | nothing | `onDone`, `search` | **no** |
| 39 | MuscleMapScreen | nothing | none | **no** |
| 40 | PushDayScreen | nothing | none | **no** |
| 41 | WorkoutPlanScreen | nothing | none | **no** |
| 42 | WorkoutHomeScreen | nothing | `onViewPlan`, `onOpenWorkout` | **no** |
| 43 | CreditsScreen | nothing | none | **no** |

Fourteen screens had no entry at all, and three more were registered but never pushed.

## Phase 2: the graph that was approved

Implemented as given. Solid edges are the live flow; dotted edges are the entries added by the new host widgets and the index.

```mermaid
flowchart TD
  Splash["Splash Screen"] --> Gate["Session Gate"]
  Gate --> State{"Auth / Onboarding State"}
  State -->|First Launch| Onboarding
  State -->|Authenticated| Shell["Root Shell"]
  State -->|Unauthenticated| SignIn["Sign In"]
  Onboarding --> SignIn
  SignIn <-->|Switch| Register
  Register --> JourneyIntro["Journey Intro"]
  JourneyIntro --> Questionnaire
  Questionnaire --> Goal
  Questionnaire --> Days
  Questionnaire --> Place
  Questionnaire --> Injuries
  Questionnaire --> Verify{"Email Verification Required?"}
  Verify -->|Yes| VerifyEmail["Verify Email"]
  Verify -->|No| RegSuccess["Registration Success"]
  VerifyEmail --> RegSuccess
  RegSuccess --> Coaches
  Coaches --> CoachProfile["Coach Profile"]
  CoachProfile --> MembershipDetail["Membership Detail"]
  MembershipDetail --> Shell
  subgraph ROOT["Root Shell - 5 Persistent Tabs"]
    Shell --> Home
    Shell --> Plan
    Shell --> Progress
    Shell --> Chat
    Shell --> Profile
  end
  Home --> WorkoutDetail["Workout Detail"]
  WorkoutDetail --> ActiveSession["Active Session"]
  ActiveSession --> SessionLog["Session Log"]
  Plan --> ClientPlan["Client Plan"]
  ClientPlan --> ProgramWeek["Program Week"]
  ProgramWeek --> WorkoutDetail
  Home -.->|host| WorkoutHome["Workout Home"]
  WorkoutHome -.->|host| Browse["Workout Browse"]
  Browse --> ExerciseDetail["Exercise Detail"]
  ExerciseDetail -.->|host| MuscleMap["Muscle Map"]
  Browse -.->|host| Picker["Exercise Picker"]
  Browse -.->|host| PushDay["Push Day"]
  PushDay -.->|host| WorkoutPlan["Workout Plan"]
  Profile --> FormCheck["Form Check"]
  Profile -.->|host| Credits
  Profile -.->|host| Index["Screen Index"]
  Index --> Tools["Tools Section"]
  Tools --> Targets
  Tools --> ProgramWeek
  Tools --> WorkoutBuilder["Workout Builder"]
  Index --> AllScreens["All Registered Screens"]
  Plan -.->|host| ClientPlan
```

## Phase 3: what is in the code now

| Screen | Entry in the running app |
| --- | --- |
| Splash | `initialRoute` `/`, then the gate |
| Onboarding | gate destination; sign-out clears back to it |
| AuthScreen | `SignInScreen.onRegister` → `/auth` |
| Sign In | onboarding button; `/sign-in`; AuthScreen |
| Register | `SignInScreen.onRegister`; AuthScreen's `onSignedUp` |
| Reset Password | `/reset-password`, and the link inside Sign In |
| Verify Email | `/verify-email`, and the questionnaire when the API asks for confirmation |
| Journey Intro | `/journey-intro`, in front of the questionnaire |
| Questionnaire | `/questionnaire`; Goal, Days, Place, Injuries are its four steps |
| Registration Success | `/registration-success`; its bar continues to the coaches |
| Coaches | gate `clientStart`; `/coaches`; home's All Coaches |
| Coach Profile | `/coach-profile` with `CoachProfileArgs`; the coaches card. Its Memberships section lists his tiers by name only |
| Membership Detail | `/memberships/detail` with `MembershipDetailArgs` (coach, and the tier whose row was tapped); a row in the profile's Memberships section. Choosing a tier, the receipt and the waiting state all live here |
| Checkout (alternate) | `/checkout` with `CheckoutArgs`, from the index. Kept, and not in the memberships flow |
| Home | shell first tab; `/home`; entry bar to Workout Home |
| Workout Home | `/workout-home`, from the Home entry bar and the index; its bar opens Workout Browse |
| Workout Detail | `/workout-detail` with `WorkoutArgs`; today's workout on Home; a client plan row |
| Active Session | `/session` with `WorkoutArgs`; START SESSION on workout detail |
| Session Log | inside Active Session; `/session-log` from the index |
| Your Plan | Plan tab `/plan`; entry bar to Client Plan |
| Client Plan | `/plan/client` with `ClientPlanArgs`, from the Plan entry bar and the index; its bar opens Program Week |
| Programme | `/programme`; VIEW PLAN on workout detail |
| Program Week | `/coach/program`, from Client Plan and the Coach tools section; its bar opens Workout Detail |
| Progress | Progress tab `/progress` |
| Chat | Chat tab `/chat`; home's Message |
| Profile | Profile tab `/profile`; entry bar to Credits and the index |
| Form Check | `/form-check`; `ProfileScreen.onOpenFormCheck` |
| Notifications | `/notifications`; the bell on Home |
| Meals | `/meals`; the index, and the chat's meal area |
| Meal Check-in | `/meals/check-in` with `MealCheckInArgs`; the chat; a meal log row |
| Targets | `/coach/client/targets`, Coach tools section |
| Workout Builder | `/coach/workout`, Coach tools section |
| Workout Browse | `/exercises`, from Workout Home and the index |
| Exercise Detail | `/exercises/detail` with `ExerciseArgs`; a browse row |
| Muscle Map | `/exercises/muscle-map` with `ExerciseArgs`; the exercise detail bar |
| Exercise Picker | `/exercises/picker`, from the index |
| Push Day | `/workouts/push-day`; its bar opens Workout Plan |
| Workout Plan | `/workouts/plan`, from Push Day and the index |
| Credits | `/credits`, from the Profile entry bar and the index |
| Screen Index | `/screens`, from the Profile entry bar |

### The rules the work was done under

- No file under `presentation/screens/` changed: `git diff --stat -- 'app/lib/**/presentation/screens/**'` is empty.
- Entries were added only through callbacks a screen already exposes, new host widgets (`hosts/entry_bar_host.dart`), new routes, or the index.
- Typed arguments in `args.dart`, validated in one place: `RouteArgs.require`. A route opened without its data shows `RouteErrorScreen` instead of throwing.
- One factory: `AppRoutes.onGenerateRoute`, used by `app.dart`.
- `START_SCREEN` / `?screen=` now accept any registered route, by path or by bare name.
- New test file `test/navigation_graph_test.dart` holds the promise: every route constant has a builder, every screen class has an entry, unknown routes and missing arguments land on the error screen, and every edge of the approved graph has a route.

## How the table is organised now

- `navigation/route_paths.dart`: the 41 paths as plain constants.
- `navigation/nav_support.dart`: the builders the table shares - the five-tab shell, the profile screen, the auth and notification controllers, the gate decision after sign-in - plus a re-export of the screens a module needs.
- `navigation/routes/`: twelve modules, one per feature (auth, onboarding, coaches, memberships, home, workouts, plan, meals, profile, tabs, tools, support). Each owns its feature's builders and constructs its own controllers in small factories.
- `navigation/app_routes.dart`: 126 lines. The public constants, the composition of the twelve modules, the start route and the single `onGenerateRoute`.

The navigation test reads the modules as well as the table, so a route that goes missing fails the suite.

## Still open

1. **The client's own pending request has no page of its own.** The membership detail shows the waiting state right after a send, but a client who comes back later cannot open it: the offers payload names the coach and the receipt, not his id, so nothing can route to that coach's detail. The pending row needs the coach id in the API, then the profile can carry one row back to it.
2. **The coach profile's About text is a fixed demo sentence** (`demoCoachBio`), not the coach's own `bio` field, which the API already returns.
3. **The Home, Plan and Profile tabs now show a slim entry bar** above the screen, which is the visible consequence of adding edges around screens that expose no callback. The plan tab golden was regenerated to match; the test files are untouched.
4. **Coach-era tools** (Targets, Program Week, Workout Builder) stay in the build under the Coach tools section, as approved.
