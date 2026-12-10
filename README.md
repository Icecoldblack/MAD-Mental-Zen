# Mental Zen

![Tests](https://github.com/Icecoldblack/MAD-Mental-Zen/actions/workflows/tests.yml/badge.svg)

A private, secure mental wellness journal built with **Flutter** and **Firebase** for the Georgia State University Mobile App Development final project (Undergraduate track).

Users log one mood check in per day, write private journal entries with optional photos, see honest mood trends, browse vetted wellness resources, and set gentle reminders. A bounded, explainable **Featured AI Logic** module suggests a reflective writing prompt from recent mood patterns, compared against a fixed prompt baseline, with safe fallbacks.

> Mental Zen is a self reflection tool, not a medical or diagnostic service. If you are in crisis, call or text **988**.

**Demo video:** [Watch on YouTube](https://youtu.be/52EAAg4Z0jw) · **Slides:** [Mental Zen deck](https://claude.ai/artifact/GkTvvax7VRc1rsFZfasfSw) · **APK:** [Mental Zen v1.0 release](https://github.com/Icecoldblack/MAD-Mental-Zen/releases/tag/v1.0)

## Features

| Screen | What it does |
|---|---|
| Sign in | Email and password, Google sign in, password reset, clear error messages |
| Home | Today's mood with edit, check in streak, AI reflective prompt card with "why you are seeing this" and a helpful rating |
| Mood Check In | One mood per day on an accessible 1 to 5 scale, tags (Sleep, School, Social, Work), note, update flow |
| Journal | Newest first list, keyword search, empty states |
| Entry editor | Autosave that works offline with sync status, photo attach with upload progress, delete with confirm |
| Trends | 7 and 30 day mood chart with gaps for missed days, low days by tag, 5 check in minimum, non diagnostic note |
| Resources | Vetted resources with sources, filters, saved list, 988 call and text card always on top |
| Reminders | Time, weekdays, quiet hours, daily cap, skip if logged, plain explanation of why a reminder would or would not send |
| Settings | Profile, reminders, sign out, delete all my data; debug tools (sample moods, AI debug panel, test crash) |

## Firebase services

| # | Service | How it is used |
|---|---|---|
| 1 | Authentication | Email/password and Google, password reset |
| 2 | Cloud Firestore | Moods, entries, reminders, favorites, prompt ratings; owner only security rules with validation; tested on the emulator |
| 3 | Cloud Storage | Journal photos with upload progress (Storage emulator, see below) |
| 4 | Cloud Messaging | Reminder notifications, `daily-checkin` topic, in app banner, deep link to Mood Check In |
| 5 | Cloud Functions | `onMoodWrite`, `sendDailyReminders`, `deleteUserData`, `runRemindersNow` (Functions emulator, see below) |
| 6 | Remote Config | `winter_theme` and `show_ai_prompt_card` flags with live updates |
| 7 | Analytics | `sign_up`, `login`, `mood_logged`, `entry_created`, `prompt_shown`, `prompt_rated`, `resource_opened`; funnel sign up to first mood to first entry |
| 8 | Crashlytics | All uncaught errors reported; debug only test crash button |
| 10 | Featured AI Logic | Rule based reflective prompt engine with baseline, evaluation and fallbacks |

## Architecture

```
lib/
  ai/          prompt bank and prompt engine (Featured AI Logic)
  data/        Firestore, Storage and Functions repositories, Riverpod providers
  models/      mood, entry, trends, reminder, resource (pure Dart, unit tested)
  screens/     one file per screen
  services/    auth, analytics, crash reporting, messaging, remote config, emulators
  widgets/     shared widgets (AI prompt card)
functions/     Cloud Functions (Node 22) with unit tests
rules-tests/   Firestore and Storage security rules tests
test/          Flutter unit and widget tests, AI evaluation set in test/fixtures
integration_test/  end to end flow on a device
```

State is managed with **Riverpod**, navigation with **go_router**. Repositories sit behind interfaces so screens and logic can be tested without Firebase. Firestore data lives under `users/{uid}` so every rule can be "owner only".

## Must Solve Challenges

| Challenge | How it is solved |
|---|---|
| Secure, private data storage | Per user subcollections, strict validated rules, server side delete; about 20 rules tests for owner, other user, signed out and invalid writes |
| Intuitive mood tracking interface | One tap 1 to 5 scale with number and label, screen reader labels, under 10 seconds to log, one mood per day enforced by the date key |
| Meaningful analytics from emotional data | Trends only after 5 check ins, gaps instead of zeros, low days by tag, average, clear non diagnostic note |
| Reminders without notification fatigue | Quiet hours, daily cap, weekdays, skip if already logged; the same rules run in the app and in the Cloud Function so the app can explain every skipped reminder |

## Design changes from the proposal

* Removed the add button from the Journal screen because Home already has New entry.
* Plain language summary in the AI debug panel after feedback that the raw numbers were hard to read.
* Branded sign in screen and a sunset color palette checked for accessible contrast.
* Storage and Functions run on the Firebase emulator because the project stays on the free plan.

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

## Tests

All suites run automatically on every push (GitHub Actions, see the badge on the Actions tab).

| Suite | What it covers | Run it |
|---|---|---|
| Flutter unit and widget tests (`test/`) | Mood model and daily key, streak, trends math, journal model and list, resources and favorites, reminders rules and form, auth messages and sign in form, AI engine, AI evaluation, prompt card, theme contrast, photo upload | `flutter test` |
| End to end (`integration_test/`) | Sign up, log a mood, see it on Home, write an entry, search, delete, on a real device against the emulators | `flutter test integration_test --dart-define=USE_EMULATORS=true` (with emulators running) |
| Security rules (`rules-tests/`) | Owner, other user, signed out, invalid scores and dates, length limits, unknown collections, Storage type and size | see Security rules tests below |
| Cloud Functions (`functions/test/`) | Reminder decisions, quiet hours, time zones, streak | `cd functions && npm test` |

## Security rules tests

Firestore and Storage rules are tested against the local emulators (needs Java 11+ and the Firebase CLI):

```
cd rules-tests
npm install
cd ..
firebase emulators:exec --only firestore,storage --project demo-mental-zen "cd rules-tests && npm test"
```

They cover the owner path, another user, signed out users, invalid scores and dates, length limits, unknown collections, and Storage file type and size limits.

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

## Limitations and next steps

* Storage and Cloud Functions run on the Firebase emulator, so photos and scheduled reminders only work while the emulators run. Moving to the Blaze plan would let them deploy unchanged.
* The AI engine depends on users tagging their check ins (see the failure case above). A next step is suggesting tags from patterns.
* Web push notifications are not set up; reminders are delivered on Android.
* The AI evaluation set is small (20 cases) and hand labeled; a larger, independently labeled set would make the metric stronger.

## Project tracking

Work was tracked in GitHub Issues (#1 to #19). Every commit references its issue.

## AI usage

AI tools were used as assistants. Every AI assisted change is recorded in [AI_Usage_Log.md](AI_Usage_Log.md) with what was accepted, rejected and how it was verified.
