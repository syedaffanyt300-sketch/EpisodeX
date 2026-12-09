# EpisodeX — Flutter starter

## Included in this first build
- AMOLED black dashboard with lime accent
- Watched / pending / overall progress totals
- Add and remove series
- Local persistence using shared_preferences
- Episode progress action (prototype control)
- Settings placeholders for Google login, playback tracking and cloud sync

## Run
1. Install Flutter SDK and Android Studio.
2. In this folder run: `flutter create .`
3. Run: `flutter pub get`
4. Connect an Android phone with USB debugging enabled.
5. Run: `flutter run`

## Build APK
`flutter build apk --release`

APK output: `build/app/outputs/flutter-apk/app-release.apk`

## Important: automatic YouTube tracking
This starter does not yet monitor playback in the YouTube app. YouTube's public Data API does not expose a user's complete watch history or reliable cross-app watch-time telemetry. The next implementation stage should embed an authorized YouTube player inside EpisodeX and count playback time there, then mark an episode complete based on a playback threshold. Google sign-in and Gmail access are separate OAuth scopes; Gmail permission is not needed for basic sign-in.

The sample Bleach and One Piece entries are demo data. Replace or delete them in the app.
