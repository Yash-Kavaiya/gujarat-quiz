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
flutter test           # 29 unit tests: coins, streaks, scoring, SR deck, persistence, importer, question index, limits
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
| **Daily reward** | +20 coins once a day from Home, +100 extra on every 7th day in a row |
| **Smart practice** | 10 questions from your weakest topics (40 coins, free with Pro), from Home or Analytics |
| **Save / Report** | Under every revealed answer: save a question to revise later for free, or report a mistake to the admins |
| **Results** | Regular results (score ring, avg time, earned coins, breakdown by topic) or the **Big Win** screen (coin burst, +5,000); full answer review sheet |
| **Mock Test** | Entry gate (100 coins, free with Pro) → full paper by section, HH:MM:SS countdown (auto-submits at zero), mark for review, 8-column question palette, submit dialog with stats, +2 / −0.66 marking |
| **Coin Shop** | 5 coin packs, Pro monthly / lifetime, hint and freeze bundles. Paid through **Google Play / App Store** with server-side receipt checks; restore purchases |
| **Streak** | Real calendar (browse past months), quizzed / frozen / missed days, monthly rate, **Streak Freeze** (200 coins, max 2/week, used automatically on a missed day), milestone rewards at 7 / 14 / 30 / 100 days |
| **Capsules** | 6 study capsules with TL;DR and key points, bookmark, share, "Quiz me" |
| **1v1 Duel** | **Live duels against real friends**: create a room, share the code, they join; answers sync live through Firestore and the server pays the winner. Also free, unranked practice matches against a clearly labelled computer opponent |
| **Analytics** | Predicted score out of 200 vs cutoff, accuracy trend chart (7d / 30d / All), topic mastery grid, "Focus next" (tap to practise) |
| **Mistakes** | Spaced-repetition flashcards built from every wrong answer (Again 1 min / Good 3 days / Easy 9 days), saved questions, bookmarked capsules |
| **Exam Hub** | Live day countdowns, track / untrack exams, previous-year papers (free or 80 coins to unlock). Exams and papers can be edited in the admin panel |
| **Inbox** | App events (wins, milestones, freezes used) plus admin announcements and push notifications; mark read / mark all, tap to open |
| **Leaderboard** | Podium plus table; live weekly ranking from Firestore (points written by the server in server-economy mode). With the server on, the week's top 3 win 5,000 coins each and are shown as last week's winners |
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
  services/purchases.dart        Play / App Store billing
  services/notifications.dart    FCM push + announcements
  screens/live_duel.dart         live 1v1 via Firestore
  screens/admin/content_editors.dart  exams / capsules / papers / server tab
  screens/admin/admin.dart       admin panel
  firebase_options.dart   placeholder → replaced by `flutterfire configure`
  data/                   categories, question bank, capsules / exams / shop / leaderboard content
  widgets/                Coin (CustomPainter), coin burst / float / spin, shared UI primitives
  screens/                one file per screen
test/                    app_state_test.dart, question_import_test.dart
firebase.json · firestore.rules · firestore.indexes.json
functions/                Cloud Functions (TypeScript) + unit and emulator e2e tests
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
| `questions/{id}` | `q, gu?, opts[], answer (0-based), topic, why, active, createdAt, createdBy`, `rand` (random number for picking), `updatedAt` (for syncing changes). Deleting leaves a small `deleted: true` marker so phones drop the question | admins only (rules check the shape) |
| `stats/questions` | live question counts by topic and paper | admins |
| `reports/{uid_questionId}` | a player's report about a question (one per player per question) | players create; admins read and delete |
| `leaderboard/{week}` | last week's winners | server only |
| `users/{uid}` | `state` (the full AppState JSON), `name`, `updatedAt` | the user |
| `leaderboard/{week}/entries/{uid}` | `name, points, updatedAt` | the user, own entry only, points capped |
| `admins/{uid}` | anything | nobody (set by hand in the console) |

**Accounts.** New players create an account (name, email, password) on the first screen, or sign in to an existing one; Firebase Auth email/password handles it. Sign-up sends a verification email; Settings shows the verification status and has Change password (reset email), Sign out and Delete account (deletes the Auth user and `users/{uid}`). Before signing in the app uses an anonymous user to read public content; signing up upgrades it in place (same uid), and signing in on a new phone restores that account's progress. Players from older builds who never made an account are asked to create one (their progress is kept).

**Real data only.** The app ships no sample players, friends, exam dates or past-paper lists. The Compete tab shows only real players for the current week (with an empty state until someone scores), the Home rank is the player's real rank, category question counts are counted from the actual question bank, exams and past papers come only from what admins add in the admin panel, and a past paper is playable only once its own questions are uploaded. Practice duels are against a clearly labelled computer opponent (free, not ranked); real duels are against friends by room code.

### Bulk upload format
CSV with a header row: `question, question_gu, option_a, option_b, option_c, option_d, answer, topic, explanation`
- `answer`: `A`–`D`, `1`–`4`, or the exact option text. `option_c`, `option_d` and `question_gu` are optional.
- `topic`: one of `history gk polity geography economy science aptitude reasoning english gujarati computer environment current`. Categories pick questions by topic. Exam categories (GPSC, GSSSB…) and mocks use all topics.
- Saving from Excel / Google Sheets as CSV (UTF-8) works, Gujarati text included.
- JSON is also accepted: `[{"question": "...", "options": ["a","b","c","d"], "answer": "B", "topic": "polity", "explanation": "..."}]`

## Web app deployment

`.github/workflows/flutter.yml` (at the repo root) runs analyze + tests on every push and PR. On `main` it also:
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

## Server economy — Cloud Functions (Blaze plan)

`functions/` (TypeScript, region `asia-south1`) makes the server the source of truth. It covers coins, quiz rewards, streak milestones, leaderboard points, referrals, live-duel stakes and store purchases, so none of these can be faked from a phone.

| Function | What it does |
|---|---|
| `claimSignupBonus` | creates `wallets/{uid}` with 500 coins and a unique referral code |
| `spend` | charges coins from a server price table. For quizzes it also **picks the questions** and opens a one-time session |
| `submitQuiz` | grades the session's answers against Firestore, pays rewards, updates streak / milestones / leaderboard, and pays referrals on the referred player's first quiz |
| `redeemReferral` | links a friend's code (first 7 days; max 10 paid referrals per month) |
| `createDuel` / `joinDuel` / `settleDuel` / `cancelDuel` | live 1v1 rooms with 100-coin stakes; the winner gets 200, a draw refunds |
| `verifyPurchase` | verifies Google Play / App Store purchases, credits each one once, and handles Pro renewals |
| `broadcast` | admin announcement → every Inbox + push to the `all` topic |
| `streakReminder` | 19:30 IST daily push to players whose streak breaks at midnight |
| `claimDaily` | the daily reward |
| `closeWeek` / `closeWeekNow` | Monday 00:10 IST: pays last week's top 3 once. Admins can also run it by hand with `closeWeekNow` |
| `prepareQuestions` | admin: fills `rand` / `updatedAt` on older questions |

**Turn it on**
1. Upgrade the Firebase project to **Blaze** (pay as you go; small apps stay within the free tier).
2. Deploy: `cd functions && npm ci && curl -sSfL -o certs/AppleRootCA-G3.cer https://www.apple.com/certificateauthority/AppleRootCA-G3.cer && cd .. && firebase deploy --only functions,firestore`
   (or set the repo variable `DEPLOY_FUNCTIONS=true` and CI deploys it on every push to `main`).
3. In the admin panel → **Server**: click **Copy built-in questions** (server grading needs every question in Firestore), then turn on **Server economy**.

Each player's device switches over on its next launch and gets a fresh server wallet with the 500-coin bonus. Coins earned offline before the switch don't carry over.

**Tests**
- `cd functions && npm test`: unit tests for prices, grading, IST days and streak rules.
- `npx --prefix functions/e2e firebase emulators:exec --project demo-gq --only auth,firestore,functions "node functions/e2e/e2e.mjs"`: 24 end-to-end checks against the local emulators covering wallet, spending, grading, replay protection, leaderboard, daily / mock, freezes, referrals, live duels, smart practice, daily reward, weekly prizes, reports and admin rules.

CI runs both on every PR.

## How it scales

- **Questions download once.** After that a device reads only what changed since its last launch. With the server economy on, players don't download the bank at all; a quiz fetches just its own questions.
- **Server picking reads only what it needs.** Each question has a random `rand` number and the server reads small random windows instead of the whole bank.
- **Progress stays small.** Old history is folded into totals, so `users/{uid}` stays well under Firestore's 1 MB limit, and it is saved only when something changed.
- **Leaderboard** results are reused for a minute. **Streak reminders** query only the players at risk, in pages of 300.
- **Old quiz sessions and duels** are deleted by Firestore TTL on `expireAt` (2 and 30 days).

**Upgrading an existing project:** deploy functions, rules and indexes, then click **Admin → Server → Prepare questions** once. It adds `rand` and `updatedAt` to questions uploaded by older versions. Quizzes still work before you do this, just less efficiently.

## Payments (Google Play / App Store)

`lib/services/purchases.dart` uses `in_app_purchase`. Create these products with **exactly these ids**:

| Id | Type | Grants |
|---|---|---|
| `coins_500`, `coins_1200`, `coins_3000`, `coins_8000`, `coins_20000` | consumable | coins |
| `hints_5`, `hints_15` | consumable | hints |
| `streak_freeze` | consumable | 1 streak freeze |
| `pro_monthly` | auto-renewing subscription | Pro until expiry |
| `pro_lifetime` | non-consumable | Pro forever |

- **Google Play:** in Play Console → *Users and permissions*, invite the Cloud Functions service account (`<project-id>@appspot.gserviceaccount.com`) with *View financial data* and *Manage orders and subscriptions*.
- **App Store:** set `APPLE_APP_ID` (and `APPLE_ENV=Sandbox` while testing) in `functions/.env`.

Prices shown in the shop come from the store. Until a product exists in the store, tapping it says it isn't on sale yet; nothing is ever granted without a real store payment. With the server economy on, the server verifies every purchase with Google / Apple before crediting it. The web app has no store billing.

## Push notifications

- **Android:** works once `flutterfire configure` has added `google-services.json`.
- **iOS:** upload an APNs key in Firebase → Project settings → Cloud Messaging, and enable *Push Notifications* + *Background Modes → Remote notifications* in Xcode.
- The app saves the device token to `users/{uid}.fcmTokens` and subscribes to the `all` topic.
- Announcements also appear in the Inbox on every platform, including the web.

## Admin panel tabs

| Tab | What it does |
|---|---|
| **Bulk upload / Question bank / Add one** | Questions. The CSV now has an optional `paper` column to fill previous-year papers |
| **Exams** | Exam calendar shown in the Exam hub |
| **Capsules** | Study notes |
| **Papers** | Previous-year papers (year, title, free / paid) |
| **Reports** | Questions players reported, grouped by question: hide the question or dismiss the reports |
| **Server** | Prepare questions, copy built-in data to Firestore, server-economy switch, send announcement |

Until a collection has documents, the app shows its built-in content.

## Still to do before launch
1. **Content:** load the full question bank and fill the previous-year papers (bulk upload with the `paper` column). The built-in exam dates are samples, so replace them in **Exams**.
2. **Store listings:** create the products above, and set up privacy policy / Data safety forms.
3. **Phone OTP login** would suit this audience better than email; it needs the Blaze plan for SMS.
4. **Fonts:** loaded at runtime by `google_fonts`. To work fully offline, bundle the TTFs in `assets/`.
5. **Web push:** needs a VAPID key and a messaging service worker. Web users get announcements in the Inbox only.

### Testing sign-in locally (emulators)
```bash
cd gujarat_quiz
flutter build web --release --no-web-resources-cdn --dart-define=USE_EMULATORS=true
firebase emulators:start --only auth,firestore,functions,hosting   # needs Java 21
```
Open http://localhost:5000. Accounts and data live only in the emulators (these builds use a fake API key, so they cannot touch the live project). On the web, reloading signs you out in an emulator build; that doesn't happen with the live project. Verification and reset links appear at http://127.0.0.1:9099/emulator/v1/projects/<project>/oobCodes.
