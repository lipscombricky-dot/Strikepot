# StrikePot MVP

A dark-mode Flutter application for bowling pot management. Targets iPhone, iPad, and web from one codebase.

## Included in this MVP
- Dashboard with active pots and event summary
- Create and manage scratch pots
- Add bowlers and record entry payments
- Enter up to three game scores per bowler
- Automatic series totals and leaderboard
- Configurable payout percentages with cent-accurate allocation
- Local persistence for demo/offline use
- Optional Supabase email sign-up/sign-in and initial cloud database schema
- Responsive Material 3 interface

## Requirements
- Flutter stable (3.24+ recommended)
- Dart 3.3+
- Supabase project (optional for local demo; required for shared cloud use)

## Run locally
```bash
flutter pub get
flutter run -d chrome
# or connect an iPhone and run:
flutter run -d <device-id>
```

The app starts in local demo mode if Supabase credentials are not configured.

## Configure Supabase
1. Create a Supabase project.
2. Run `supabase/schema.sql` in the Supabase SQL Editor.
3. Start the app with:
```bash
flutter run   --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co   --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```
4. Email/password sign-in is enabled when both values are supplied.
5. Set up email confirmation and redirect URLs in Supabase Auth settings for your deployment.

Never put a Supabase service-role key in the Flutter app. Only use the publishable/anon key.

## Web deployment
```bash
flutter build web --release   --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co   --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```
Deploy `build/web` to Firebase Hosting, Cloudflare Pages, Netlify, or another static host. Configure SPA fallback to `index.html`.

## iOS setup
```bash
flutter build ios --release   --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co   --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```
Open `ios/Runner.xcworkspace` in Xcode, set your bundle identifier and signing team, then archive and distribute through TestFlight or the App Store.

## Important MVP boundaries
- The app tracks payments and provides payment status; it does not move or hold money.
- External payment links and automated payment-provider integrations are not yet connected.
- Pot data is currently stored locally on-device. Supabase email authentication and the normalized cloud schema are scaffolded, but shared pot-data synchronization is not yet wired into the UI. Do not treat this build as a live multi-user production service.
- The included SQL establishes the initial schema and row-level security policies. Review policies and test with separate accounts before using real participant data or money.
- Payout calculations use integer cents and split ties equally across the tied places' combined payout positions.

## Project structure
- `lib/` Flutter application
- `supabase/schema.sql` database schema and RLS
- `test/` basic calculation tests

## Next engineering milestone
Connect the app's pot repository to Supabase, add organization/event creation flows, enforce organizer/scorer permissions in the UI, and add device-to-cloud synchronization with conflict resolution. Until that milestone is complete, use local demo mode for testing only.
