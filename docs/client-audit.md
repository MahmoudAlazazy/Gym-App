# Client app — read-only audit

The client app is frozen: the owner asked that nobody touch it. This is what an
inspection found, with the file, the line and what happens. **Nothing in `app/`
was changed**, and nothing below is fixed. Every row is something to decide
about, not a plan that was carried out.

Commands run, and what they answered:

```
cd app && flutter analyze          -> 521 issues: 0 errors, 10 warnings, 511 info
cd app && flutter test test/features -> 70 passed, 0 failed
cd app && flutter test test/core   -> 17 passed, 1 failed
cd app && flutter test test/        -> 349 passed, 5 failed, then the 2-minute limit
```

The full suite does not finish inside two minutes on this machine, so the count
above is a floor, not the total.

## The findings, most serious first

### 1. A write never drops the reads it affects — the cache serves stale data

`lib/core/network/api_cache.dart:50`

```dart
void invalidate(String pathPrefix) {
  _entries.removeWhere((key, _) => key.startsWith(pathPrefix));
}
```

Every key is built with the account in front of the path (`api_cache.dart:87`):

```dart
return '$owner|$path$tail';
```

so no key ever starts with the path that `invalidate` is given. The call removes
nothing, on every write, for every screen. The comment above the class says
"writes go straight through and invalidate the paths they touch"; they do not.
A coach or client who saves a meal and comes back to the list reads the copy
from before the save until the entry's TTL runs out.

The suite already says so:

```
flutter test test/core/network/api_cache_test.dart
  a write drops the reads it affects, so the screen cannot show the old state [E]
  Expected: ['/api/v1/client/meals', '/api/v1/client/meals', '/api/v1/client/meals']
  Actual:   ['/api/v1/client/meals', '/api/v1/client/meals']
```

Two network calls where three were expected: the read after the write was served
from the cache, which is the whole point of the test.

### 2. Fourteen pictures are decoded at the size they were uploaded at

Same class as the coach's nine, which were fixed there. A 3000x4000 phone photo
is about 46 MB of pixels in the image cache for a tile drawn at 56px.

`lib/core/ui/widgets/receipt_picker.dart:87`,
`lib/features/plan/presentation/screens/weekly_schedule_screen.dart:215`,
`lib/features/meals/presentation/screens/meal_check_in_screen.dart:381` and
`:404`, `lib/features/workouts/presentation/widgets/exercise_clip_player.dart:65`,
`lib/features/workouts/presentation/widgets/exercise_media_panel.dart:40`,
`lib/features/workouts/presentation/screens/own_plan_builder_screen.dart:256`,
`lib/features/workouts/presentation/screens/push_day_screen.dart:118` and
`:243`, `lib/features/workouts/presentation/screens/workout_detail_screen.dart:262`
and `:314`, `lib/features/catalogue/presentation/widgets/exercise_card.dart:144`.

### 3. The suite is not green

`flutter test test/core` fails on the cache test above. `flutter test test/` had
reached 349 passed and 5 failed when the two-minute limit stopped it, so the real
count is at least five failures.

Three of the failures are in `test/qa_walk_test.dart`, and they are the
environment, not the app: the walk harness pumps a screen with no router above it
(`No GoRouter found in context`, `splash_screen.dart:80`), and taps controls that
need a platform plugin (`MissingPluginException … com.llfbandit.record`,
`pickFiles() has not been implemented`). They still mean those three walks —
splash, chat, meal check-in — are not actually walking anything.

### 4. `flutter analyze` is not clean, and two warnings are code, not style

521 findings, of which 10 are warnings. The two that describe behaviour:

- `lib/features/coaches/presentation/screens/coaches_screen.dart:16` — the same
  library imported twice.
- `lib/features/form_check/presentation/form_check_send_cubit.dart:141` — `sent
  != null` where `sent` cannot be null, so the "did it fail" branch is decided
  before it is asked. Either the type is wrong or the check is.

The rest is style: 82 `directives_ordering`, 23
`curly_braces_in_flow_control_structures`, 7 `unnecessary_import`, 5
`use_key_in_widget_constructors` (widgets a test cannot find by key), 4
`prefer_const_constructors`, 3 `annotate_overrides` (a `build` with no
`@override`), 2 `dangling_library_doc_comments` (a doc comment attached to
nothing: `video_compressor.dart:1`, `route_paths.dart:1`).

### 5. A `BuildContext` is used after an `await`

`lib/core/ui/navigation/routes/onboarding_routes.dart:41` — inside
`onVerified`, `context.go(coaches)` runs after `registration.submit(...)`
awaits. If the verification screen is gone by then, the navigation throws on a
dead context.

### 6. "Zero findings" does not mean the same thing in the two apps

`app/analysis_options.yaml` turns on `strict-casts`, `strict-inference`,
`strict-raw-types` and seventeen extra lints. `coach/analysis_options.yaml`
silences `deprecated_member_use` with a written reason and adds five. So the
coach's clean run and the app's 521 are not the same measurement: 124 of the
app's findings are that deprecation (`package:flutter/material.dart` on the
newest SDK), which the coach does not report at all.

Worth deciding once, for both apps: either the deprecation is silenced in both,
or it is a real upgrade item in both.

## What was not audited

- No device, so nothing was profiled and no animation was watched.
- Backend security: the backend source is not in this repository.
- The full test suite, because it does not finish inside the run's limit.
