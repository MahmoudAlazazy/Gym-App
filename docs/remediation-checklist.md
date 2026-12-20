# FIT CLUB client app: remediation checklist

The working list for the engineering remediation of the client app (`app/`). It
records what was wrong, where it lived, what was changed and what proves the
change. Status is only "done" when the commit is pushed and the named check was
actually run.

Scope is the client app only. The coach app, the web console and the backend are
out of scope for this list.

Last updated at the badge fix (main and backend).

## P0 items

### 1. An expired session never reached the app

- **Where:** `lib/core/di/service_locator.dart`, `lib/app.dart`
- **Root cause:** `ApiClient` had an `onSessionExpired` hook, but nothing passed
  it when the client was built. A refused refresh cleared the tokens and left
  the person on a screen whose every call now failed.
- **Fix:** the locator passes `_sessionEnded`; it clears the signed-in user,
  drops the cache and broadcasts `ServiceLocator.sessionEnded`; `app.dart`
  listens and sends the router to `paths.signIn`.
- **Verification:** `test/session_expiry_test.dart` (2 tests: a refused refresh
  ends the session and says so once).
- **Commit:** `7aeb518d`

### 2. The read cache was not scoped to the account

- **Where:** `lib/core/network/api_cache.dart`, `lib/core/session/session_holder.dart`,
  `lib/core/di/service_locator.dart`
- **Root cause:** cache keys were `path?query` only, and nothing cleared the
  cache when the account changed. A second account on the same device could be
  answered from the first account's rows. `clearDeviceData()` (used by "clear
  data" and "account deleted") left both the cache and the user id in memory.
- **Fix:** every key carries the signed-in user id; `SessionHolder` notifies once
  on sign out; the locator points that at the one shared `ApiCache`;
  `clearDeviceData()` now ends the session first, so the id and the cache go
  together.
- **Verification:** `test/cache_isolation_test.dart` (3 tests: a hit for one
  account, a miss across accounts, the cache dropped on sign out).
- **Commits:** `e419f41d`, `fc760d74`

### 3. Repositories swallowed the API's own failure

- **Where:** `lib/features/{home,plan,progress,profile,notifications,memberships,coaches}/data/repositories/`
- **Root cause:** each repository wrapped every failure in
  `AppException(..., code: 'unknown')`, including the `AppException` the API
  client had already built with the server's code. `email_not_verified`,
  `role_forbidden`, `coach_not_approved` and every other code died in the data
  layer, so no screen could tell one refusal from another.
- **Fix:** `on AppException { rethrow; }` before the generic catch, in all seven
  repositories plus the two the audit list did not name (`memberships`,
  `coaches`). `form_check`, `auth` and `targets` already did this.
- **Verification:** `test/repository_error_passthrough_test.dart` (5 tests: the
  code survives home, plan, progress and avatar; anything else becomes
  `unknown`).
- **Commits:** `fec89116`, `73d816b3`

### 4. Three parallel error contracts

- **Where:** `lib/core/error/`, `lib/core/result/`, `lib/features/auth/domain/auth_failure.dart`,
  `lib/features/chat/domain/chat_failure.dart`
- **Root cause:** a thrown `AppException`, a `Result`/`Failure` pair and two
  feature-private `Either` failures described the same failure three ways, and
  screens read code strings to decide what to show.
- **Fix:** one `AppFailure` in `lib/core/error/app_failure.dart`: a kind
  (network, timeout, sessionExpired, unauthorized, forbidden, validation,
  notFound, conflict, tooManyRequests, server, unknown), the provider's code
  untouched, and a message that is only a fallback. `AppFailure.kindOf` is the
  single place a code becomes a kind, for every code the client and the backend
  produce, including bare `http_<status>`. `isRetryable`, `isAuth` and
  `isSessionExpired` follow the kind. `AuthFailure` and `ChatFailure` are gone;
  `guardAuth` and `guardChat` are one `guardFailure` answering
  `Either<AppFailure, T>`.
- **Verification:** `test/app_failure_test.dart` (8 tests), plus the three chat
  test files that exercise the guard end to end.
- **Commits:** `c280780d`, `cc8cd699`

## Completed phases

### Supabase removed from the client

No `supabase_flutter` dependency, no import, no config field, no tool script.
Every feature reads the FIT CLUB API through one `ApiClient`.
Commits: `4a286b06`, `f32da094`, `6bd9c0c5`, `59d2ae35`, `96cfa15d`, `b6ab8159`,
`5541ed6d`, `4c9fb872`, `0576e8b7`, `72bd6327`, `a2bf949b`.

### State management

The twelve `ChangeNotifier` controllers are Cubits with immutable states and
explicit initial/loading/success/empty/error, one commit per feature, and the
old `core/state/controller.dart` base is deleted.
Commits: `ed81c089`, `f7e315df`, `de223a11`, `16300837`, `d5f2d24f`, `47e01fbe`,
`3b204ad0`, `19a5a323`, `afaca700`, `daab8fb7`, `1db058f5`, `f59bf9db`,
`e09fba68`.

### UI baseline

Goldens re-recorded from `461fbacb`, the commit before this work started, in
`de7f0bb5`. Every commit since runs them: `design_golden_test` (47),
`failure_state_golden_test` (2), `onboarding_golden_test` (6),
`safe_area_golden_test` (4). A golden that moves is a UI change and stops the
work until the owner has seen it.

## Open

| Item | Where | Status |
|---|---|---|
| Sample data reaching a real user | Fixed for the progress screen: `_stateSummary ?? _demoSummary(...)` drew a made-up fortnight while the first read ran and after a failure. A live read with no answer is now `ProgressSummary.empty` plus the app's own spinner, and an answered-but-empty read is the existing `EmptyState` with `progressEmpty`. Home and plan already had the guard (`controller != null && !controller.isDemo && state == null` → failure / spinner / empty); chat's demo thread only renders when the screen is built with no cubit at all. Pictures: `docs/visual-baseline/<screen>-loading` and `<screen>-empty`, both languages. |
| The demo badge across the client app | Removed from every client screen that had it, at the owner's request: meal log, meal check-in, workout builder, notifications, form-check, progress, chat (the subscription screen was done first, `9f1de071`). No other change on any screen. The goldens that showed the badge are re-recorded, which the owner approved by name. Evidence: `docs/visual-baseline/<screen>/before.png` and `after.png` for each. The coach app still has it in `coach/lib/core/ui/widgets/coach_header.dart` and `coach/lib/features/profile/presentation/screens/profile_screen.dart`; it was not touched. |
| The demo badge on the subscription screen | `lib/features/memberships/presentation/screens/membership_detail_screen.dart` | Removed at the owner's request, header only, with the 44pt slot kept so the title stays centred. The three membership goldens and the Arabic tour's memberships golden are re-recorded; that change is the requested one. Evidence: `docs/visual-baseline/membership-detail/` before and after. |---|
| The demo badge on the membership screen broke mid-word ("DEM / O - / not / save / d") | `lib/features/memberships/presentation/screens/membership_detail_screen.dart` (`_header`) | Fixed. The badge sat in a fixed 44pt slot meant for the back chevron; it now takes the width its words need, the title stays on one line and the two never overlap. The three membership goldens were re-recorded for it, which is the intended change. |
|---|---|---|
| The chat screen is 1069 lines (was 1428) | `lib/features/chat/presentation/screens/chat_screen.dart` | Started. The clip bubble, the clip page and the voice note moved to `widgets/chat_media_widgets.dart` in `3b835c85` with the chat golden unchanged. The bubble, media, attachment and recording bar are still inside the screen. |
| Other large presentation files (866, 788, 777, 775 lines) | `membership_detail_screen.dart`, `exercise_detail_screen.dart`, `coach_profile_screen.dart`, `home_screen.dart` | Open, same treatment, only where a real seam exists. |
| `test/qa_walk_test.dart` fails (splash, chat, meal check-in) | `test/qa_walk_test.dart` | Fails identically at `461fbacb`, before this work. Not caused by the remediation. |
| The whole suite cannot run in one pass | `test/` | Runs in chunks of about 20 files at `-j 3`; higher parallelism crashes the Dart compiler. Environment, not code. |
| ~~`'supabase/schema.sql'` text in the missing-file screen~~ | `lib/core/session/session_gate.dart`, `lib/core/ui/navigation/routes/support_routes.dart` | Done in `bd907c01`, approved by the owner: the box shows a translated sentence, the real reference (`backend/migrations`) and the provider's words sit in the muted line. Two goldens added for the screen. |
| Legal and support page copy is still a draft flagged "needs review" | content API, `pages` table | Waiting on the owner. The screens already read `/api/v1/content/pages/{slug}`. |

## Audits that were read-only

**Memory and lifecycle (section 12).** Every file that creates a
`TextEditingController`, a `StreamSubscription`, a `VideoPlayerController` or an
`AudioPlayer` was checked for a matching teardown. The two cubits that hold
subscriptions (`notifications_cubit`, `chat_thread_cubit`) cancel them in
`close()`, and the video picker disposes its controller. No undisposed
controller was found by this check. No rebuild profiling was possible here: there
is no profiler in this environment, so nothing is claimed about frame timings.

**Logging and secrets (section 13).** The app has two `debugPrint` calls, one for
the rest timer and one for a failed catalogue read; neither carries a token, a
header or a URL. Tokens live in the platform keystore, the read cache is scoped
to the account, and no error message contains credentials. `flutter pub outdated`
reports 11 packages pinned older than the newest resolvable version; there is no
offline CVE data here, so no claim is made about their safety.

## Quality gates run so far

- `flutter analyze`: zero errors.
- `flutter build web --release --no-wasm-dry-run`: `✓ Built build/web` in 46.8s.
- `flutter pub outdated`: 11 dependencies are pinned to versions older than the
  newest resolvable one. No CVE data is available offline, so nothing is claimed
  about their safety.

## Visual baseline rule (from the owner, 20 December)

A golden only proves a screen has not moved since it was last recorded, and the
record can be wrong: the subscription screen's golden was already out of date
with its own code when the repo was imported, so 49 green goldens said nothing
about the design being the owner's.

Before touching a screen in a refactor phase:

1. Record it as it is now, same widget, same fixture, same viewport, into
   `docs/visual-baseline/<screen>/before.png`
   (`flutter test tool/visual_baseline_test.dart --update-goldens`).
2. Make the change.
3. Record it again as `<screen>/after.png` and compare against the **baseline**,
   not the golden. Any visible difference stops the work and goes to the owner,
   unless he approved that difference by name.
4. Send the baseline path, the after path and the comparison result with the
   phase report.

## How each change is checked

1. `flutter analyze` with zero errors.
2. The tests the change touches, actually run.
3. The four golden files, run.
4. One commit per change, pushed to `main` and `main:backend`, with
   `git ls-remote` confirming both refs point at the reported hash.
