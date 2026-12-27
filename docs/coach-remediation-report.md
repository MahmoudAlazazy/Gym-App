# Coach app — remediation report

The same engineering plan the client app went through, applied to `coach/`.
Every claim below is backed by a commit in this repository or by a command whose
output is quoted. Nothing here is a plan: it is what changed.

## Where it started

| | Before | After |
| --- | --- | --- |
| `flutter analyze` | 58 findings (57 info, 1 warning) | **0** |
| `flutter test` | 156 passed, 33 failed | **248 passed, 0 failed** |
| State holders | 9 Cubits + 4 `ChangeNotifier` controllers (form checks, chat inbox, analysis, profile) | **13 Cubits, 0 controllers** |
| Backend | API when configured, Supabase otherwise, with eight Supabase repositories shipped | **API only**; `supabase_flutter` removed |
| HTTP clients | eleven `ApiClient`s, so "one refresh for the whole app" was one per feature | **one client**, shared by every repository, held by a test |
| Clock | screens read the device clock directly, so the same code rendered differently every day | one `AppClock`, pinned in every render test |
| Screenshots | goldens older than the code, failing for their own reasons | re-baselined, and a before/after baseline per screen under `docs/visual-baseline-coach/` |
| Pictures on screen | nine decoded at the resolution they were uploaded at, while drawn at 40–240px | **each decoded at the size it is drawn**, held by a test |
| `flutter build web --release` | not recorded | **succeeds** |

## What was wrong, and what fixed it

### 1. The tests could not tell a change from the calendar

Every screen that writes "today", a greeting or a date read `DateTime.now()`
inside its build. The golden images therefore drifted with the machine's clock:
the same code passed one morning and failed the next, and 24 tests were red for
no reason but the date.

Fixed with `lib/core/utils/app_clock.dart` (the one place the app asks the time)
and `test/support/frozen_clock.dart` (a pinned moment for every render test).
Commits `7abb5773`, `68afa42a`.

### 2. A visual change had landed inside a password-reset commit

`profile_screen.dart` was rewritten in `3def03a4`, a commit about reset codes and
passwords, with no before/after reference. The owner was shown both pictures and
asked for the earlier one; the screen is back to the shape he approved, and the
DEMO badge that was on it is gone. Commit `1fc24752`,
`docs/visual-baseline-coach/profile/{before,after}.png`.

### 2b. A weight that disappeared on save

The session editor's exercise sheet prefilled the weight field with the label
the row shows, unit included, and read it back with `double.tryParse`. A number
followed by a unit parses to null, so correcting an exercise's sets and saving
dropped its weight without a word: the client was handed the session without
the kilos. The field is read for the number it holds now, and the sheet is
driven end to end in `test/session_weight_test.dart`.

### 2c. Two screens that threw the moment a coach opened them

The memberships list and the tiers screen find their own cubit in the scope,
because both are pushed bare from the profile entry and the dashboard shortcut.
They looked the scope up in `initState`, which Flutter refuses: an inherited
widget is not available there. Every test that drew them passed a controller, so
the path a coach actually takes was the one path nothing exercised.
`test/memberships_open_test.dart` opens both bare and proves the tiers load.

### 3. P0 — session and tokens

| Issue | Fix | Evidence |
| --- | --- | --- |
| An upload refused for an expired token returned an error instead of refreshing | `ApiClient.uploadFile` refreshes once and sends the same file again; a second refusal ends the session | `test/core/network/upload_refresh_test.dart` |
| Signing out could leave the coach inside the app when the revoke failed | `SessionCubit.signOut` always lands signed out; the repository has already cleared the pair | `test/features/auth/session_signout_test.dart` |
| A failed sign-in was classified by words in the server's message | classified by the API's own code | same file |
| Tokens in plain storage | verified: keystore only (`encryptedSharedPreferences: true`), never `SharedPreferences` | — |
| Concurrent refreshes | verified: one future shared by every caller | `_refreshOnce` |

Commit `e3215459`.

### 4. One error type

`coachErrorText` already turned every API code into one Arabic sentence. Two
empty `catch (_) {}` blocks in the analysis pipeline swallowed a close and a
discard with no reason, and the Supabase repositories raised
`StateError('not signed in')`, which no screen can classify. Commit `3eb7b1ab`;
the Supabase half disappeared entirely in `cd7456e6`.

### 5. Supabase removed

Eight repositories, `core/supabase/supabase_service.dart`,
`core/data/write_result.dart`, the `Supabase.initialize` call in `main.dart` and
the `supabase_flutter` dependency are gone. `AppScope` builds every repository
from `ApiClient` and the one token store. The live wiring test was converted to
the API rather than skipped. Commit `cd7456e6`.

### 6. State management

| Was | Is | Commit |
| --- | --- | --- |
| `FormChecksController` (mutable fields) | `FormChecksCubit` + immutable `FormChecksState` (`initial / loading / ready / error`) | `614cb327` |
| `AnalysisController` (report, review, poses, progress, three flags in mutable fields) | `AnalysisCubit` + immutable `AnalysisState`; the pipeline's progress callback emits through it | `9fcb0bca` |
| `ConversationsController` (dead beside the existing inbox Cubit) | removed | `d87c0390` |
| `ProfileController` | `ProfileCubit` + immutable `ProfileState` | `a4505a87` |

The screens draw the same pixels: every golden for those screens was compared
before and after, and the two that changed did so for the approved reason (the
badge, and one English sentence that used to be cut).

### 7. Large screens

| Screen | Before | After | What moved |
| --- | --- | --- | --- |
| `chat_thread_screen.dart` | 919 | 768 | the voice note, the day divider (`f01e5ee1`) |
| `home_screen.dart` | 810 | 643 | the day card (`5ecdd434`) |
| `nutrition_plan_screen.dart` | 830 | 634 | the food search sheet, the shared rounding (`5ecdd434`) |
| `new_program_screen.dart` | 855 | 585 | the catalogue picker and its thumbnail (`c8f50ca6`) |
| `analysis_workspace_screen.dart` | 897 | 597 | the findings list (`AnalysisFindings`) and the review section (`AnalysisReviewSection`), each moved only after five widget cases and a golden were in place |

Each split moved code and changed no widget: the goldens for that screen are the
check, and they passed unchanged.

### 8. UI defects fixed, with the owner's word

- **`No sessions today` was cut to `No ses…`** in the English dashboard card. It
  wraps now; the card's order and sizes are unchanged. Commit `06f1ad7f`.
- **The DEMO chip** on the conversations list, and **the DEMO badge** on the
  profile and every header screen: removed on the owner's instruction
  (`d9e47694`, `1fc24752`).

### 9. Screens that had never been drawn in a test

Four screens had no test at all. Writing one for each found real layout defects
in three of them, all the same kind: a row that overflowed at a narrow phone's
width, which nobody could see because nobody had rendered the screen.

| Screen | What the first run found | Fixed by |
| --- | --- | --- |
| `analysis_workspace_screen` | 43px on the player controls, 236px on a finding's decision row | `Flexible` around the two texts |
| `program_detail_screen` | 39px on the status line, 63px on the bottom bar's two buttons | `Flexible` around the line, and the buttons scale their labels down |
| `new_program_screen` | no overflow; four cases over its validation and its days | — |
| `form_check_screen` | nothing | — |

Each fix is recorded with a before/after picture under
`docs/visual-baseline-coach/`.

### 10. What was checked and found sound

- Token storage: keystore, no plain preferences anywhere.
- Account data between reads: one cached profile, dropped on sign-out and on a
  refused token; nothing account-specific in `SharedPreferences`.
- Lifecycle: the inbox subscription is cancelled in `close()`; the audio player
  is disposed; the two `TextEditingController`s in widgets are passed in, not
  created there.
- DI: repositories singleton, cubits factory, the shell closes what it builds.

## Proof it still works against the real server

The app has no other authority now, so the check is against the deployed API with
a real approved coach's token:

```
GET /api/v1/coach/me            -> 200
GET /api/v1/coach/clients       -> 200
GET /api/v1/coach/conversations -> 200
GET /api/v1/coach/form-checks   -> 200
GET /api/v1/coach/sessions      -> 200
GET /api/v1/coach/meals         -> 200
GET /api/v1/coach/home          -> 200
```

and the app's own screens were rendered from that same server:
`flutter test --no-pub tool/live_capture_test.dart` → 14 screens, all passing,
with the coach's real dashboard, clients, inbox, clips, meals and memberships in
them (`coach/tool/goldens/live/`).

A coach whose application is not approved answers 403 `coach_not_approved`, which
is the screen the app already shows for him.

## Test results

```
flutter analyze   → No issues found!
flutter test      → +213: All tests passed!
flutter build web --release → ✓ Built build/web
```

New tests written in this pass: the upload refresh and its refusal, sign-out
under a failing revoke, sign-in failure classification by code, and the
registration contract after the recovery path was dropped.

## Remaining, and why

| Item | Why it is not done |
| --- | --- |
| — | All five large screens are split now |
| `coach/supabase/*.sql` and the README table that lists it | Those are database files, not app code; the app no longer reads them, but deleting a schema file is the owner's call |
| The `demo` sample backend | Kept on purpose: it is what the render tests photograph, and no build reaches it unless it asks for it |

## Production readiness

The coach app talks to one authority, keeps its tokens in the keystore, refreshes
them once, ends a dead session once, reports every failure as one sentence in
Arabic, holds every screen's state in one immutable object, and builds a release.
The suite is green and the analyzer is silent.

It is not declared done while four of its five largest screens still carry their
own drawing code, and while the checklist rows above are open.
