# Gujarat Quiz — Flutter app

A Flutter version of the **Gujarat Quiz** design (`../project/Gujarat Quiz.html`). It is a bilingual exam-prep app for GPSC, GSSSB, Talati, PSI and other Gujarat government exams, with a coin economy, streaks, mock tests and duels.

Targets: **Android, iOS, Web** · Flutter 3.50 / Dart 3.14 · Material via `package:material_ui` · **Firebase** (Auth + Firestore + Hosting)

- **Player app**: `/` (also the Android / iOS app)
- **Admin panel**: `/#/admin` on the web app (also reachable from Settings → Admin panel)

## Run it

```bash
cd gujarat_quiz
flutter pub get
flutter run            # pick a device / emulator
flutter test           # 17 unit tests: coins, streaks, freezes, scoring, SR deck, persistence, CSV/JSON importer
flutter build apk      # Android
flutter build ipa      # iOS (needs macOS + Xcode)
flutter build web --no-web-resources-cdn
```

## What's implemented

Every screen from the design, built in Flutter and wired to real app state. That state is saved on the device with `shared_preferences`.

| Screen | Behaviour |
|---|---|
| **Onboarding** | Welcome → choose goal exam → enter name → **+500 coin** welcome gift |
| **Home** | Daily Challenge hero (once per day, 50-coin entry, 5,000 prize at 80%+), live accuracy / rank / quiz count, 8-tile quick actions, recommended cards, referral strip, "continue preparing" (based on your history), leaderboard countdown |
| **Categories** | All 25 categories, search, Hot / Easy / Medium / Hard filters |
| **Quiz** | 10 Qs × 30s timer ring, English + Gujarati prompt, answer reveal with explanation, **50/50 hint** (uses an owned hint, or 50 coins), skip, coin-pop animation, quit confirmation |
| **Results** | Regular results (score ring, avg time, earned coins, breakdown by topic) or the **Big Win** screen (coin burst, +5,000); full answer review sheet |
| **Mock Test** | Entry gate (100 coins, free with Pro) → full paper by section, HH:MM:SS countdown (auto-submits at zero), mark for review, 8-column question palette, submit dialog with stats, +2 / −0.66 marking |
| **Coin Shop** | 5 coin packs, Pro monthly / lifetime, hint and freeze bundles |
| **Streak** | Real calendar (browse past months), quizzed / frozen / missed days, monthly rate, **Streak Freeze** (200 coins, max 2/week, used automatically on a missed day), milestone rewards at 7 / 14 / 30 / 100 days |
| **Capsules** | 6 study capsules with TL;DR and key points, bookmark, share, "Quiz me" |
| **1v1 Duel** | Friend list, match settings, room code, matchmaking → live 10-question match against a simulated opponent (accuracy scales with ELO), 100-coin stakes, winner takes 200, draw refunds, ELO and win/loss record |
| **Analytics** | Predicted score out of 200 vs cutoff, accuracy trend chart (7d / 30d / All), topic mastery grid, "Focus next" (tap to practise) |
| **Mistakes** | Spaced-repetition flashcards built from every wrong answer (Again 1 min / Good 3 days / Easy 9 days), bookmarked capsules |
| **Exam Hub** | Live day countdowns, track / untrack exams, previous-year papers (first free, others unlock for 80 coins) |
| **Inbox** | Notifications created by app events (wins, milestones, freezes used), mark read / mark all, tap to open |
| **Leaderboard** | Podium plus table; your weekly points and estimated rank update as you play |
| **Profile** | Coin vault, inventory (hints / freezes / duel record / plan), menu, full transaction history |
| **Settings** | Saffron / Indigo / Midnight (dark) themes, rename, **account & cloud sync** (email sign-up/sign-in), admin panel link, reset progress |
| **Admin panel** | Admin sign-in · **bulk upload** from CSV / JSON (file picker or paste) with per-row validation, duplicate detection, error/valid/duplicate filters and a batched upload with a progress bar · question bank browser (search, topic filter, show/hide, multi-delete) · single-question form · copyable CSV template |

## Project layout

```
lib/
  main.dart               app root, routes, theme
  theme/tokens.dart       design tokens (3 themes) + Fraunces / Inter / JetBrains Mono helpers
  state/app_state.dart    ChangeNotifier: economy, streaks, history, SR deck, notifications, persistence
  services/backend.dart   Firebase: auth, cloud sync, leaderboard, question load/upload (no-op when not configured)
  services/question_import.dart  CSV/JSON parser + validator for bulk upload
  screens/admin/admin.dart       admin panel
  firebase_options.dart   placeholder → replaced by `flutterfire configure`
  data/                   categories, question bank, capsules / exams / shop / leaderboard content
  widgets/                Coin (CustomPainter), coin burst / float / spin, shared UI primitives
  screens/                one file per screen
test/                    app_state_test.dart, question_import_test.dart
firebase.json · firestore.rules · firestore.indexes.json
```

## Firebase setup (≈10 minutes)

The app runs **offline until Firebase is connected**: `lib/firebase_options.dart` is a placeholder, and the admin panel runs in validate-only mode.

1. Create a project at <https://console.firebase.google.com>.
   - **Build → Authentication → Sign-in method**: enable **Anonymous** and **Email/Password**.
   - **Build → Firestore Database**: create a database in production mode.
2. Connect the app (this generates the real `lib/firebase_options.dart` and the Android/iOS config files):
   ```bash
   npm i -g firebase-tools && firebase login
   dart pub global activate flutterfire_cli
   cd gujarat_quiz && flutterfire configure --platforms=android,ios,web
   cp .firebaserc.example .firebaserc   # put your project id in it
   firebase deploy --only firestore     # security rules + indexes
   ```
3. Make yourself an admin:
   - Authentication → Users → **Add user** (email + password).
   - Copy that user's **UID**. In Firestore, create the document `admins/{UID}` (any field, e.g. `email`).
4. Open `/#/admin`, sign in, and upload questions. They go live in the app on its next launch.

### Firestore data model
| Path | Contents | Who can write |
|---|---|---|
| `questions/{id}` | `q, gu?, opts[], answer (0-based), topic, why, active, createdAt, createdBy` | admins only (rules check the shape) |
| `users/{uid}` | `state` (the full AppState JSON), `name`, `updatedAt` | the user |
| `leaderboard/{week}/entries/{uid}` | `name, points, updatedAt` | the user, own entry only, points capped |
| `admins/{uid}` | anything | nobody (set by hand in the console) |

Every player signs in anonymously and gets a uid. Progress syncs to `users/{uid}` (debounced). Creating an account in Settings upgrades the anonymous user and keeps the same uid; signing in on a new phone restores progress. The Compete tab switches to the **live weekly leaderboard** once 3 or more players have points, and shows sample data before that.

### Bulk upload format
CSV with a header row: `question, question_gu, option_a, option_b, option_c, option_d, answer, topic, explanation`
- `answer`: `A`–`D`, `1`–`4`, or the exact option text. `option_c`, `option_d` and `question_gu` are optional.
- `topic`: one of `history gk polity geography economy science aptitude reasoning english gujarati computer environment current`. Categories pick questions by topic. Exam categories (GPSC, GSSSB…) and mocks use all topics.
- Saving from Excel / Google Sheets as CSV (UTF-8) works, Gujarati text included.
- JSON is also accepted: `[{"question": "...", "options": ["a","b","c","d"], "answer": "B", "topic": "polity", "explanation": "..."}]`

## Web app deployment

`.github/workflows/flutter.yml` (at the repo root) runs analyze + tests on every push and PR. On `main` it also:
- **deploys to GitHub Pages**: in the repo, set Settings → Pages → Source to *GitHub Actions*. The site will be at `https://<user>.github.io/<repo>/`.
- **deploys to Firebase Hosting**, if the repo secrets `FIREBASE_SERVICE_ACCOUNT` (service-account JSON) and `FIREBASE_PROJECT_ID` are set. Create them with `firebase init hosting:github`. The site will be at `https://<project>.web.app`.

### First deploy to Firebase Hosting (from your computer)
```bash
cd gujarat_quiz
firebase login                                   # opens your browser
flutterfire configure --platforms=android,ios,web
cp .firebaserc.example .firebaserc               # set your project id
flutter build web --release --no-web-resources-cdn
firebase deploy --only hosting,firestore         # web app + security rules
```
Live at `https://<project-id>.web.app`, with the admin panel at `https://<project-id>.web.app/#/admin`.

### Auto-deploy on every push to `main`
Run `firebase init hosting:github` once and choose this repo. It creates the `FIREBASE_SERVICE_ACCOUNT` secret. Then add the repo secret `FIREBASE_PROJECT_ID`.

## Going to production — what still needs a backend

This build works fully offline. A few parts are local stand-ins:

1. **Question bank**: 55 built-in starter questions, plus everything uploaded through the admin panel (loaded from Firestore at launch). Full previous-year papers still need their own upload.
2. **Payments**: shop purchases go through a confirmation dialog and are credited straight away (demo). Connect `in_app_purchase` (Play Billing / StoreKit) and verify receipts on the server.
3. **Accounts and sync**: done with Firebase (anonymous → email). Phone OTP login would suit this audience better; it needs the Blaze plan for SMS.
4. **Anti-cheat**: coins and leaderboard points are computed on the device. Rules cap them, but a determined user could still fake them. Move scoring into Cloud Functions before offering real prizes.
5. **Duels and referrals**: duels use a simulated opponent, and referral codes are generated but not redeemed. Both need Cloud Functions or a realtime backend.
6. **Exam dates**: `lib/data/content.dart` has sample dates. Feed them from official notifications.
7. **Fonts**: loaded at runtime by `google_fonts`. To work fully offline, bundle the TTFs in `assets/` and turn off runtime fetching.

Coin values are in `Econ` in `lib/state/app_state.dart`.
