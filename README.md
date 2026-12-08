# Mental Zen

A private, secure mental wellness journal built with Flutter and Firebase for the GSU Mobile App Development final project.

Users log one mood check in per day, write private journal entries, view mood trends, browse wellness resources and set reminders. A bounded Featured AI Logic module suggests a reflective writing prompt from recent mood patterns, with a fixed prompt baseline and a safe fallback.

> Mental Zen is a self reflection tool, not a medical or diagnostic service. If you are in crisis, call or text 988.

## Setup

1. Install Flutter (stable) and the Firebase CLI, then run `dart pub global activate flutterfire_cli`.
2. Clone this repo and generate the platform folders:
   ```
   flutter create . --org edu.gsu.mentalzen --platforms android,ios
   ```
3. Connect Firebase (creates `lib/firebase_options.dart`, which is git ignored):
   ```
   firebase login
   flutterfire configure --project mental-zen-baa3f
   ```
4. Install packages and run:
   ```
   flutter pub get
   flutter run
   ```
5. Deploy rules: `firebase use mental-zen-baa3f && firebase deploy --only firestore:rules,firestore:indexes` (Storage rules need the Blaze plan)

## Tests

All suites run automatically on every push (GitHub Actions, see the badge on the Actions tab).

| Suite | What it covers | Run it |
|---|---|---|
| Flutter unit and widget tests (`test/`) | Mood model and daily key, streak, trends math, journal model and list, resources and favorites, reminders rules and form, auth messages and sign in form, AI engine, AI evaluation, prompt card, theme contrast, photo upload | `flutter test` |
| End to end (`integration_test/`) | Sign up, log a mood, see it on Home, write an entry, search, delete, on a real device against the emulators | `flutter test integration_test --dart-define=USE_EMULATORS=true` (with emulators running) |
| Security rules (`rules-tests/`) | Owner, other user, signed out, invalid scores and dates, length limits, unknown collections, Storage type and size | see Security rules tests below |
| Cloud Functions (`functions/test/`) | Reminder decisions, quiet hours, time zones, streak | `cd functions && npm test` |

## Cloud Functions and Storage (Firebase emulator)

The project is on the free **Spark** plan, which cannot deploy Cloud Functions or create a Cloud Storage bucket, so Functions and journal photos run on the **Firebase Local Emulator Suite**. This is disclosed here and in the demo. The function code is complete and unit tested.

| Function | Trigger | What it does |
|---|---|---|
| `onMoodWrite` | Firestore write to `users/{uid}/moods/{day}` | Recomputes the check in streak on the server and stores it at `users/{uid}.stats` |
| `sendDailyReminders` | Schedule, every 15 minutes | Sends each user's check in reminder through FCM when the rules allow (time, weekdays, quiet hours, daily cap, skip if already logged) |
| `deleteUserData` | Callable from Settings | Deletes all of a user's Firestore data, photos and Auth account |
| Journal photos (#8) | Cloud Storage emulator | Upload with a progress bar to `users/{uid}/entries/{id}.jpg`; rules allow owner only, images only, under 5 MB |
| `runRemindersNow` | HTTP, emulator only | Runs the reminder pass now and returns every decision for the demo |

Run everything locally (if the Functions emulator says "Timeout after 10000", run `set FUNCTIONS_DISCOVERY_TIMEOUT=60` in the same window first):

```
cd functions
npm install
npm test
cd ..
firebase emulators:start --only auth,firestore,functions,storage --project mental-zen-baa3f
```

In a second terminal: `flutter run --dart-define=USE_EMULATORS=true`. The app then uses the local emulators (Emulator UI at http://localhost:4000). Use the real project id so the app and the functions share the same emulator data. Emulator data is separate from your live data, so sign up again inside the emulator. Trigger reminders with http://127.0.0.1:5001/mental-zen-baa3f/us-central1/runRemindersNow. Sending real push messages from the emulator needs Google credentials, so in the demo the endpoint shows each decision and logs the send attempt.

## Security rules tests

Firestore and Storage rules are tested against the local emulators (needs Java 11+ and the Firebase CLI):

```
cd rules-tests
npm install
cd ..
firebase emulators:exec --only firestore,storage --project demo-mental-zen "cd rules-tests && npm test"
```

They cover the owner path, another user, signed out users, invalid scores and dates, length limits, unknown collections, and Storage file type and size limits.

## Project tracking

Work is tracked in GitHub Issues (#1 to #19). Commits reference their issue number.

## Featured AI Logic

**What it does:** suggests one reflective journaling prompt per day on Home, with a plain language reason ("Your mood dipped on 3 days tagged School") and a Helpful? Yes / No rating.

| | |
|---|---|
| **Inputs** | Last 14 days of mood scores (1 to 5), mood tags, dates. Journal text is never used. |
| **Output** | A prompt from a vetted bank of 35 prompts in 6 categories, plus the reason it was chosen. |
| **Method** | Explainable rules in `lib/ai/prompt_engine.dart`: crisis guard, minimum data check, low day tags, week over week trend, volatility. Runs on the device, no external API. |
| **Baseline** | A fixed daily prompt: "What's one thing on your mind today?" |
| **Fallbacks** | Fewer than 5 check ins: baseline prompt with "Not enough data yet". Last 3 check ins all 1: no prompt, shows 988 and Resources instead. |
| **Privacy** | Only scores, tags and dates are read. Ratings store the category and reason, never journal text. |

### Evaluation

Fixed set of 20 hand labeled mood histories in `test/fixtures/ai_eval_cases.json`. Metric: **relevance@1**, the share of cases where the chosen prompt category matches the expected one.

| | relevance@1 |
|---|---|
| Rule based engine | **95% (19/20)** |
| Fixed prompt baseline | 15% (3/20) |

Reproduce: `flutter test test/ai_eval_test.dart` (prints the numbers).

**Failure case:** `lonely_untagged`, a week of steady 2s with no tags from a user who felt lonely. Without tags the engine cannot tell the low mood is social, so it gives a gratitude prompt. This is the main limitation: the engine depends on users tagging their check ins.

**Live demo:** in a debug build, Settings > AI logic debug panel lets you change each day's score and tags and watch the features, category and reason update.

## AI usage

See [AI_Usage_Log.md](AI_Usage_Log.md).
