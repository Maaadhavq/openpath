# OpenPath for students

The Flutter app uses Material 3 widgets for the student journey. The teacher dashboard is still served at `/teacher/` by the FastAPI app.

From this directory, use Flutter 3.50 or newer and an Android emulator or a connected Android phone:

~~~sh
flutter pub get
flutter test
flutter run
~~~

To try the offline demo, tap Open demo family, choose Kavya, and tap Sun, Leaf, Star. Tamil is the default language. English and dark mode are available in Settings.

## Demo voice and progress sync

Start the API as described in the [repository README](../README.md). Configure the native client at build time with `OPENPATH_API_URL`. For a USB-connected Android phone, forward the local server port:

~~~sh
adb reverse tcp:8000 tcp:8000
flutter run --dart-define=OPENPATH_API_URL=http://127.0.0.1:8000
~~~

For the standard Android emulator, use `http://10.0.2.2:8000`. For the hosted demo, build with `--dart-define=OPENPATH_API_URL=https://openpath.rrex.cc`; that server runs behind the team's Cloudflare Tunnel and does not use Render. If a private API requires a passcode for voice, enter it in the app's Settings. **Simulated voice** is on by default in Settings: it sends a short silent clip with `X-OpenPath-Simulate: 1`, gets the server's canned FAKE_SARVAM answer, needs no microphone, and is labelled as simulated. Turn it off to record and use real Sarvam. Voice suggestions require confirmation, and progress requests carry the same allowed fields as the web client.

Android debug builds permit HTTP for local development. The Android and iOS projects are included together. Building iOS requires Flutter and Xcode on a Mac. See the [pilot identity plan](../docs/FLUTTER_FOUNDATION.md) for the account work that follows the demo.
