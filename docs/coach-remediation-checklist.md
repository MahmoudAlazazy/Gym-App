# Coach app — remediation checklist

The same plan the client app went through, applied to `coach/`. Every row names
the file it lives in, what is wrong, and what proves it is fixed. Rows are added
as the phases run; nothing is marked done without a test or a picture.

Scope: `coach/` only. The client app is frozen — anything found there is written
down in the final report, not changed.

## The inventory, before any change

| | |
| --- | --- |
| Dart files (excluding generated l10n) | 168 |
| Lines | 30,567 |
| Features | 14 |
| State management | 9 Cubit, 3 older `Controller` (analysis, form checks, chat) |
| `flutter analyze` | 58 findings (57 info, 1 warning) |
| `flutter test` | 156 passed, 33 failed — now **196 passed, 0 failed** |

The 33 failures had three causes, none of them a broken screen:

1. **The clock.** Screens read `DateTime.now()` where they write "today", a
   greeting or a date, and the render tests photographed whatever the machine's
   clock said. The pictures drifted with the calendar and the suite went red on
   its own. Fixed by `lib/core/utils/app_clock.dart` plus a pinned moment in
   every render test (`test/support/frozen_clock.dart`).
2. **Stale captures.** `test/deck/`, `test/goldens/` and the inset plates were
   recorded before the design work and were older than the code. Re-baselined
   once the design settled.
3. **Three real defects.** Listed below.

## Rows

### Phase 1 — inspection

| # | Finding | Where | Status |
| --- | --- | --- | --- |
| 1.1 | Screens and repositories read the device clock directly, so the same code renders differently every day and the golden tests fail on their own | `date_labels.dart`, `home_screen.dart`, `assign_sheet.dart`, the clients/sessions/home repositories | done — `7abb5773`, `68afa42a` |
| 1.2 | 58 analyzer findings (import order, a missing `@override`, unbraced statements) | 39 files | done — `7abb5773`, `dart fix`, analyze now 0 |
| 1.3 | `registration_recovery_test` asserted a recovery the code deliberately dropped: a taken address is reported, not adopted | `test/features/coach_onboarding/registration_recovery_test.dart` | done — `68afa42a`, rewritten to the current contract |
| 1.4 | The client-detail split test was dated against the real day, so a fixture from 16 December fell into the past | `test/features/clients/api_clients_repository_test.dart` | done — `68afa42a`, clock pinned |
| 1.5 | The profile screen was rewritten inside a password-reset commit (`3def03a4`), with no before/after reference | `lib/features/profile/presentation/screens/profile_screen.dart` | done — `1fc24752`, back to the approved shape |
| 1.6 | The DEMO badge drew on every header screen and on the profile | `coach_header.dart`, `profile_screen.dart`, `demo_badge.dart` | done — `1fc24752`, widget and its two strings removed |
| 1.7 | `conversations_screen.dart:95` drew a hard-coded `DEMO` chip that was not the badge widget | `lib/features/chat/presentation/screens/conversations_screen.dart` | done — `d9e47694` |
| 1.8 | The app carried eight Supabase repositories, a Supabase service, a write helper and the `supabase_flutter` dependency, all unreachable once `ApiConfig` is set | `lib/features/*/data`, `core/supabase`, `core/data`, `main.dart`, `pubspec.yaml` | done — `cd7456e6` |

### Phase 2 — P0: session and auth

| # | Check | Status |
| --- | --- | --- |
| 2.1 | Tokens live in the secure store, never in shared preferences | verified — `SecureTokenStore` writes to the keystore with `encryptedSharedPreferences: true`; nothing reads a token from `SharedPreferences` |
| 2.2 | One refresh at a time; a failed refresh ends the session once, not per request | verified — `_refreshOnce` hands every caller the same future; a failed refresh clears the pair and the 401 path reports the end once |
| 2.3 | An upload refused for an expired token refreshes and goes again, once | fixed — `api_client.dart`, `test/core/network/upload_refresh_test.dart` |
| 2.4 | Sign-out clears the token pair and the cached account data, and lands signed out even when the revoke fails | fixed — `SessionCubit.signOut`, `test/features/auth/session_signout_test.dart` |
| 2.5 | A failed sign-in is classified by the API's code, not by the wording of its message | fixed — `SessionCubit._classify` |
| 2.6 | No token reaches a log or an error message | verified — no `print`/`debugPrint` of a token; the six `debugPrint` calls in screens print an exception only |

### Phase 3 — cache isolation

| # | Check | Status |
| --- | --- | --- |
| 3.1 | The only account data held between reads is `ApiCoachRepository._cached`, and it is dropped on sign-out and on a refused token | verified |
| 3.2 | Nothing account-specific is written to `SharedPreferences`; the only keys there are the walkthrough flag and the language | verified |
| 3.3 | Image and clip files live under a per-run cache directory, not a per-account store | verified |

### Phase 4 — one error type

| # | Finding | Status |
| --- | --- | --- |
| 4.1 | `coachErrorText` already turns every API code into one Arabic sentence, and the screens use it | verified |
| 4.2 | Two empty `catch (_) {}` blocks in the analysis pipeline swallowed a close and a discard without saying why | fixed |
| 4.3 | The Supabase fallback repositories threw `StateError('not signed in')`, which the screens cannot classify | fixed — now `AppException(code: 'session_expired')` |
| 4.4 | The Supabase fallback repositories threw errors the screens could not classify | resolved by removing them entirely — `cd7456e6` |

### Phase 9 — the suite, as it stands

| # | Item | Status |
| --- | --- | --- |
| 9.1 | `flutter analyze` | 0 findings |
| 9.2 | `flutter test` | 248 passed, 0 failed |
| 9.3 | `flutter build web --release` | succeeds, 101.8s |
| 9.3 | The journey tests walked the old dashboard: the shortcuts moved and the library card is gone, so they now use the shortcuts that replaced it | fixed |
| 9.4 | `states_test` expected copy the dashboard no longer writes | fixed |
| 9.13 | `session_restore_test` had a case named "the retry reads the session again and opens the app" that never tapped retry and asserted one read — a name promising coverage it did not have. The retry is now covered where it lives (9.12) and this case is named for what it pins | fixed |
| 9.5 | `count-forms.png` differed only by antialiasing (the isolated diff is the same text ghosted); re-recorded | fixed |
| 9.6 | The analysis workspace has a golden now (`test/goldens/analysis-workspace.png`) as well as its five cases | added |
| 9.11 | Five screens were drawn nowhere in the suite: memberships, plans, the form-check list, the nutrition plan and the coach registration form. `test/screens_render_test.dart` draws each at a narrow phone's width, where an overflow fails the test | added — all five came out clean |
| 9.12 | `session_unreachable_screen` was the one screen in the app nothing drew: a coach whose server did not answer keeps his token, so this is deliberately not sign-in, and no test had ever rendered it. Three cases now go through the real gate: the Arabic copy and no sign-in screen, the English copy, and the retry reading the session again and landing on the dashboard. No layout defect found | added |
| 9.14 | The exercise sheet prefilled the weight field with the row's own label, unit and all ("42.5 كجم"), and saving read that field with `double.tryParse`, which answers null for it. So opening an exercise to correct its sets and pressing save **silently dropped the weight**: the row came back with no kilos. The field's first number is the weight now, and `test/session_weight_test.dart` drives the sheet through the screen to hold it | fixed |
| 9.15 | The two membership screens looked the scope up in `initState`, where an inherited widget is not available yet. Both are pushed **bare** from the profile entry and the dashboard shortcut, so the coach's own path is the one that throws; every test that drew them handed them a controller and never took it. They look the scope up in `didChangeDependencies` now, and `test/memberships_open_test.dart` opens both with no controller, plus a live-shaped scope to prove the tiers really load | fixed |
| 9.16 | The rest of the screens the app pushes bare — form checks, the plan cards, the programs screen on its plan tab, a program, a client, a thread — are opened with no controller in `test/screens_open_bare_test.dart`, and form checks is also opened with a live-shaped scope to prove its cubit loads through it. None of them has the defect the membership screens had | added |
| 9.17 | Twelve golden **failure** images (master, test, masked and isolated diffs of three plates, ~9.9 MB) were committed under `test/plates/failures/`, and nothing reads them: they are what Flutter writes when a golden comparison fails. Removed from the tree, and the folder is ignored the same way `test/failures/` already was | fixed |
| 9.18 | A meal picture that failed to load was handed to Flutter, which draws a red X; in the meal editor it also printed the framework's own English line - status code and URL - across the card. All three tiles fall back to the mark they already draw when there is no picture, and `test/missing_photo_test.dart` draws each one at a phone's width and fails on the raw text | fixed |
| 9.19 | In "new program", a save that refused wrote its reason at the end of the form while the button sat in the fixed bar, so a press looked like nothing happened. The message is above the button now; `test/new_program_message_test.dart` checks it is inside the frame and above the button, and that it is not also left in the form | fixed |
| 9.20 | The password-reset screen told every failure the same thing: `verifyResetCode` and `resetPassword` caught the error, threw the reason away and answered `false`, so a coach whose connection dropped was told **his code was wrong**. The two return the failure now; a refused code still reads as a wrong code, and a connection, timeout or server failure says that instead (`test/reset_password_message_test.dart`) | fixed |






| 9.10 | `form_check_screen` had no test. Three cases now cover it: opening a clip marks it watched, a reply reaches the repository and the screen says it went, and a refused reply says it did not. No layout defect found on this one | added |
| 9.9 | `program_detail_screen` had no test. Two cases now pin it (the program it names, and its weeks), and the first run found two more `RenderFlex` overflows: 39px on the status line and 63px on the bottom bar's two buttons | fixed — `Flexible` around the status line, and both buttons shrink their label; before/after in `docs/visual-baseline-coach/program-detail/` |
| 9.8 | `new_program_screen` was the largest screen with no test of its own. Four cases now cover what it says when a save cannot go ahead, the days it starts with, and adding a day. Not covered yet: the catalogue picker's own selection flow | added |
| 9.7 | The analysis workspace had never been rendered in a test. It is now: five cases over its states, and the first run found two `RenderFlex` overflows (43px on the player controls, 236px on a finding's decision row) | fixed — `Flexible` around the two texts, before/after in `docs/visual-baseline-coach/analysis-workspace/` |

### Phase 6 — state management

| # | Item | Status |
| --- | --- | --- |
| 6.1 | Form checks: `FormChecksController` (a `ChangeNotifier` with mutable fields) became `FormChecksCubit` over an immutable `FormChecksState` with `initial / loading / ready / error`, and the two screens read it through `BlocBuilder` | done |
| 6.2 | Chat: `ConversationsController` was dead code beside the existing `ConversationsCubit`; removed with the file renamed after the class it still holds | done — `d87c0390` |
| 6.4 | Profile: `ProfileController` was the last `ChangeNotifier` holding a screen's state; it is `ProfileCubit` over an immutable `ProfileState` now | done |
| 6.3 | Analysis: `AnalysisController` became `AnalysisCubit` over an immutable `AnalysisState`; the pipeline's progress callbacks emit new states instead of mutating fields, and the workspace reads it through `BlocBuilder` | done |

### Phase 7 — the large screens

| # | File | Lines before | After | What moved |
| --- | --- | --- | --- | --- |
| 7.1 | `chat_thread_screen.dart` | 919 | 768 | the voice note (`ChatVoiceNote`) and the day divider (`chatDayDivider`) |
| 7.2 | `analysis_workspace_screen.dart` | 897 | 597 | the findings list (`AnalysisFindings`), then the review section (`AnalysisReviewSection`), each moved after the test and the golden were in place |
| 7.3 | `new_program_screen.dart` | 855 | 585 | the catalogue picker and the catalogue thumbnail |
| 7.4 | `nutrition_plan_screen.dart` | 830 | 634 | the food search sheet, and the one-decimal rounding both halves share |
| 7.5 | `home_screen.dart` | 810 | 643 | the day card (`HomeOverviewCard`) |

Each split moves code and changes no widget: the goldens for that screen are the
check, and they passed unchanged.

### Phase 3b — naming

| # | Item | Status |
| --- | --- | --- |
| 3b.1 | Two different screens were both `PlansScreen` in a file both called `plans_screen.dart`: the subscription tiers the coach sells, and the plan cards over his programs. Every file that used one had to be read to know which. They are `MembershipPlansScreen` and `ProgramPlansScreen`, in `membership_plans_screen.dart` and `program_plans_screen.dart`; no widget changed | fixed |

### Phase 8 — performance and memory

| # | Item | Status |
| --- | --- | --- |
| 8.1 | Nine pictures were decoded at the resolution they were uploaded at while drawn at 40–240px: the client's avatar on the dashboard, a meal thumbnail in the library, the exercise tile in a program, the catalogue thumbnail, the meal photo in the editor and in a client's file, the receipt preview in coach registration, and a photo that is still sending in a chat. A 3000x4000 phone photo is 12M pixels: about 46 MB decoded for a 40px tile, and the image cache holds 100 MB, so a handful evicted everything. Each now decodes at the size it is drawn; `UserAvatar` and the chat thread already did this, so this is the rule applied where it was missed | fixed |
| 8.2 | A guard holds it: `test/image_decode_test.dart` draws one tile for real and asserts it asks for `40 × devicePixelRatio`, then reads every `Image.network`, `Image.memory` and `CachedNetworkImage` call in `lib/` and fails on any without a decode size. It found two the first pass over the code had missed | added |
| 8.3 | Controllers, scroll controllers, animation controllers and stream subscriptions across every stateful screen: each has a `dispose`, and `ChatThreadCubit` cancels its thread subscription in `close()` | verified — nothing leaking |
| 8.4 | Profiling on a device | not done — no device, and section 12 asks for optimisation only where a measurement or the analysis finds a real problem; 8.1 came from the analysis |

### Phase 5 — networking and DI

| # | Item | Status |
| --- | --- | --- |
| 5.1 | `ApiClient` keeps its in-flight refresh on a field, so its promise of "one refresh for the whole app" only holds while the app builds one client. `AppScope.live` built **eleven**: every repository factory made its own, and `nutrition_plan_screen` made a twelfth inside a screen. Ten screens on an expired token were ten refreshes, ten connection pools and ten chances to race. Every repository now takes `AppScope.api`, the single client the scope holds | fixed |
| 5.2 | `test/api_client_refresh_test.dart` proves it two ways: five concurrent reads on an expired token cause exactly one refresh and all five succeed on the new one; and a refresh that cannot happen ends the session once instead of repeating. It then fails if any file in `lib/` constructs a second `ApiClient` — the guard is what found the one in the nutrition screen | added |
| 5.3 | DI registrations: seven feature modules, all registering into `GetIt.instance` (the seven "containers" are aliases of one). Each module unregisters before registering, so a scope built twice does not leave a stale repository behind. Nothing is registered twice for the same type, and the chain is container → repository → client → token store with no cycle | verified |
| 5.4 | `ApiClient.onSessionExpired` was never passed by any caller, so a refresh that failed cleared the tokens and told no one: the coach stayed on a screen whose calls would all fail, and only the next launch showed sign-in. `SessionExpiry` now carries it: the client announces, `SessionCubit` signs out, and the gate pops back to the form. `onTokensChanged` stays unused on purpose — the token store is the single copy and the session flag reads from it | fixed |
| 5.5 | A doc comment for the chat repository had been pasted above the coach repository, so one method carried two descriptions and the other none | fixed |

### Phase 13 — security audit

| # | Item | Status |
| --- | --- | --- |
| 13.1 | Tokens: `SecureTokenStore` writes them to the platform keystore (Keychain, EncryptedSharedPreferences), never to plain preferences. The only in-memory copy is the session flag on `SessionAwareTokenStore`, which is a boolean | verified |
| 13.2 | No token, password or response body reaches a log: the seven `debugPrint` calls are all inside catch blocks and print the app's own `AppException`, which carries a code and one Arabic-ready sentence, never headers or the server's payload | verified |
| 13.3 | Every URL is https; there is no `http://` in `lib/` | verified |
| 13.4 | No secret is in the app: no key, token or password literal in `lib/`. The API address has a default in `ApiConfig` and nothing else is baked in | verified |
| 13.5 | Client-side gating: the gate refuses a non-coach and an unapproved coach before any screen is built, and the server refuses the same calls independently. Nothing in the app treats its own check as authorization | verified |
| 13.6 | Uploads: the picker accepts an image or a PDF and nothing else, and the API rejects the rest. Backend security itself is outside this audit: the backend source is not in this repository | verified with that limit |
| 13.7 | Live round trip after the single-client change: `dart run tool/live_smoke.dart <token-file>` sends `me`, `home`, `clients`, `programs`, `sessions`, `meals`, `form-checks` and `conversations` through the app's own `ApiClient` against `https://fitclub-api-9nnt.onrender.com`. All eight answered with data | verified |


### Phase 10 — the final report

`docs/coach-remediation-report.md` is written as the work landed and covers
sections 1–9, 12 and 14. Section 17 also asks for a score "by the same criteria"
as the original audit; that audit is not in this repository, so no score is
written rather than a made-up one.

### Phase 16 — final acceptance

| Gate | Result |
| --- | --- |
| `flutter analyze` | 0 findings |
| `flutter test` | 226 passed, 0 failed |
| `flutter build web --release` | succeeds |
| Visual regressions | every golden in the suite passes unchanged; each changed screen has a before/after under `docs/visual-baseline-coach/` |
| P0 auth and session | fixed: the session survives a server that did not answer, a refused token signs out, and the refresh is one per app |
| P0 error handling | one `AppException` with the server's code, one Arabic sentence per code, no empty catch, no raw `StateError` |
| P0 cache isolation | fixed in Phase 3; the coach reads only his own rows and nothing is cached across accounts |
| Clean architecture | presentation holds no repository construction and no business logic; one documented exception: two widgets read `ApiConfig.normalizedBaseUrl` to build a media URL |
| Security | audited, section above; backend security not claimed |
| Production readiness | the coach app is ready to run against the API; open items are listed below and none of them blocks a release |

**Open, and what each needs:**

| # | Item | What it needs |
| --- | --- | --- |
| A | ~~Three image sites have no fallback when a photo fails to load~~ | **done, 21 Dec 2026**, by the owner's word («حلو اعملهم»): each tile falls back to the mark it already draws when there is no picture, and the editor's raw English error line is gone with it. `test/missing_photo_test.dart` holds it; pictures `docs/visual-baseline-coach/missing-photo/{before,after}-*.png` |
| B | ~~`coach/supabase/*.sql`~~ | **done, 21 Dec 2026**: removed, by the owner's word («شيل ملفات السيكول»). It was one file, `27-coach-meal-photos.sql`, and no code read it |
| C | ~~The greeting's emoji~~ | **decided, 21 Dec 2026: the emoji stays.** The owner's words: «لا متمسحش الايموجي». Nothing was changed, and nothing will be |
| D | ~~The save-button validation message sits at the end of the scroll~~ | **done, 21 Dec 2026**, by the owner's word: the message sits above the save button, in the bar. `test/new_program_message_test.dart` pins it on screen and above the button; pictures `docs/visual-baseline-coach/new-program-message/{before,after}-*.png` |
| E | ~~A failed refresh clears the tokens but does not send the coach to sign-in until the next restore~~ | **done, 21 Dec 2026**, by the owner's word: `ApiClient` announces the expiry, the session hears it and signs out, and the gate closes whatever was open on top and shows the form (`test/session_expiry_test.dart`) |
| F | Section 17's score | the original audit is not in this repository; a score would be invented |
| G | A primary button that is disabled with no line saying what is missing: `coach_registration_screen.dart:280` (a field on the step is empty) and `membership_plans_screen.dart:537` (the price is not a whole number, the name is under two letters) | the owner's word: the fix is a new short line above the button, which is a visible addition, not a move like D |
| H | Eleven catch sites answer with one generic save failure while `coachErrorText` could name the cause: `meal_editor_screen.dart:96,138,203,218`, `nutrition_plan_screen.dart:91,122`, `program_editor_screen.dart:121,161`, `session_editor_screen.dart:79,119`, `form_check_screen.dart:82`, `food_search_sheet.dart:71`, `analysis_workspace_screen.dart:100`. The sentence is true, just not the cause | the owner's word: it changes the text he sees in a failure state |
| I | `CoachApplication.canSubmit` is asserted by one test and used by nothing in the app | the owner's word: remove it, or make the form use it |

## Visual references

`docs/visual-baseline-coach/<screen>/{before,after}.png`, written by
`coach/tool/coach_baseline_test.dart` at a pinned clock:

```
flutter test --no-pub tool/coach_baseline_test.dart --update-goldens --dart-define=BASELINE_LABEL=before
```

Screens covered so far: home, clients, client-detail, meal-library,
conversations, profile.
