# FIT CLUB client app: remediation report

Scope: the client Flutter app in `app/`. The coach app, the web console and the
backend were out of scope and were not changed.

Everything below is tied to a commit and to a check that actually ran. Where a
check could not run, it says so instead of claiming a pass.

## 1. Where the app started

- Every feature talked to Supabase from the client, with the anon key in the app
  and `supabase/schema.sql` named in the user-facing setup screen.
- Twelve screens held their state in `ChangeNotifier` controllers; the state was
  mutable and each screen decided on its own what "loading", "empty" and "error"
  meant.
- Three parallel error shapes existed: a thrown `AppException`, a `Result`/
  `Failure` pair, and two feature-private failures (`AuthFailure`, `ChatFailure`).
- Seven repositories turned every failure into `AppException(code: 'unknown')`,
  so the API's own codes died in the data layer.
- The read cache was keyed by path and query only: a second account on the same
  device could be answered from the first account's rows.
- An expired session cleared the tokens but never told the app, so the person
  stayed on a screen whose every call failed.
- `flutter analyze`: 0 errors. Goldens: recorded but with no baseline discipline.

## 2. What changed, by area

### Data and networking

- Supabase is gone: no package, no import, no config field, no tool script. One
  `ApiClient` (one `http.Client`, one base URL, one refresh path, one error
  envelope) serves every feature. Commits `4a286b06` … `0576e8b7`, `72bd6327`.
- One `ApiCache`, keyed by the signed-in user id as well as the path, dropped on
  sign out and on `clearDeviceData`. `e419f41d`, `fc760d74`.
- Retry only on `GET`; writes are never repeated. Timeouts per call, longer for
  uploads.

### Authentication and session

- A refused refresh ends the session once, and the app is told: the locator
  broadcasts it and the router sends the person to sign in. `7aeb518d`.
- Tokens live in the platform keystore; a refresh that fails clears them; only
  one refresh runs at a time.

### Errors

- One contract: `AppFailure` with a kind, the provider's code untouched, and a
  retryable/auth/session answer derived from the kind. `c280780d`, `cc8cd699`.
- Repositories rethrow the API's own failure instead of collapsing it into
  `unknown`. `fec89116`, `73d816b3`.

### State management

- The twelve controllers are Cubits with immutable states and explicit
  initial/loading/success/empty/error; the old controller base is deleted.
  `ed81c089` … `e09fba68`.
- Large screens were split, one commit per screen, with a picture taken before
  and after each: chat 1428 → 740 lines, membership detail 866 → 627, exercise
  detail 788 → 667, coach profile 777 → 739, home 775 → 711.

### Layers

- The domain no longer imports Flutter: the reset-code formatters moved to
  presentation. `41eca95f`.
- Six screens that imported data implementations now depend on domain
  contracts: content, favourites, form-check codes, water and its reminders,
  nutrition, food search. `9c06449a`, `22513447`, `0df8fa30`, `85640a54`,
  `86f8c019`, `4c38e3f0`.
- Storage left the presentation layer: `RestPreference`. `bf7db4a4`.

### Bugs found by the work itself

- The demo badge on the subscription screen broke mid-word in a fixed 44pt slot.
  `07c6a586`.
- The subscription screen did not match the owner's design (avatar, per-tier
  icons, Select buttons, two-column inclusions). It does again. `3222bb25`. The
  cause: the golden committed at import (`761d9e7b`) was recorded from older code
  than the code in that commit, so no commit explains the drift.
- A coach who uploaded one picture had an empty photo wherever the other column
  was read. Each now falls back to the other. `af993d5d`.

## 3. Checks that ran

| Check | Result |
|---|---|
| `flutter analyze` | 0 errors, at every commit |
| `flutter build web --release --no-wasm-dry-run` | `✓ Built build/web`, 46.8s |
| Design goldens (`design_golden_test`) | 49 pass |
| Other golden files (failure, onboarding, safe area, Arabic tour) | pass |
| Test suite, in chunks of ~12 files at `-j 3` | 1 pre-existing failure: `qa_walk_test` (splash, chat, meal check-in), which fails identically at `461fbacb` |
| Visual baselines (`docs/visual-baseline/`) | before and after byte-identical for exercise detail, coach profile and home |
| `flutter pub outdated` | 11 packages pinned older than the newest resolvable; no CVE data offline, so nothing is claimed about their safety |

## 4. What is still open

| Item | Why it is open |
|---|---|
| `qa_walk_test` failures | Pre-date this work; the harness cannot render those three screens. |
| The whole suite in one pass | The Dart compiler crashes above `-j 3`; chunks are the workable form. |
| Legal and support page copy | Still a draft flagged "needs review" in the content API; the screens already read the API. |
| Release build for Android/iOS | Not attempted: no Android SDK in this environment. The web release build is the one that ran. |
| Performance profiling | No profiler here. The rebuild and leak audit is read-only and reported, not measured on a device. |

## 5. Production readiness

The app builds, analyzes clean, and its tests pass except the three known
harness failures. The data layer is one client, one cache scoped to the account,
one error contract, and every repository reports the server's own failure. The
screens are the owner's designs, checked by picture before and after each
change.

What a release still needs, and this environment cannot provide: a run on a real
device with the release build, a profile of the heaviest screens, and the
owner's decision on the legal copy.
