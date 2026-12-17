# StrikePot MVP

A dark-mode Flutter application for bowling pot management. Targets iPhone, iPad, and web from one codebase.

## Included
- Dashboard, scratch pots, bowler entries, payment tracking, game scores, series totals and payout previews.
- Local demo/offline storage and Supabase email authentication.
- Cloud persistence for pots, bowlers, payment status and game scores.

## Requirements
- Flutter stable (3.24+ recommended)
- Dart 3.3+
- Supabase project

## Run locally
```bash
flutter pub get
flutter run -d chrome
```
The app is preconfigured for the StrikePot Supabase project using its public publishable key. No build-time credentials are required for the default project. Override the project URL or key with `--dart-define` when building another environment.

## Configure Supabase
1. The app connects to the configured project automatically on launch.
2. The database grants and RLS policies are maintained in `supabase/cloud_sync_permissions.sql` and have already been applied to the connected project.
3. Run the app with:
```bash
flutter run -d chrome
```
4. Create an account or sign in from the Profile tab.
5. Configure the Supabase Auth Site URL and allowed redirect URLs for the domains where you deploy the app. Never put a Supabase secret or service-role key in the Flutter app.

The app creates a default organization and event for a new signed-in account. If the cloud account has no pots, previously saved local pots are imported and legacy local IDs are remapped to UUIDs. Never put a Supabase secret or service-role key in the Flutter app.

## Web and iOS builds
Use the same two dart-defines shown above with flutter build web --release or flutter build ios --release. Deploy build/web to a static host with SPA fallback to index.html. Use Xcode to configure iOS signing and TestFlight distribution.

## MVP boundaries
- The app records payment status; it does not move or hold money.
- Cloud sync covers pots, bowler entries, payment status and game scores. Payout finalization records, multi-organization membership management, conflict resolution and real-time live updates remain future work.
- Test with separate accounts before using real participant data or money.
- Payout calculations use integer cents and split ties equally across tied places.

## Project structure
- lib/: Flutter application
- supabase/schema.sql: initial database schema and RLS
- supabase/cloud_sync_permissions.sql: proposed API grants and function permission hardening
- test/: calculation tests