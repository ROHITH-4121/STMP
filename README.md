# Smart Task Manager Pro

Smart Task Manager Pro is a Flutter task and productivity app for Android, web, Windows, macOS, and Linux. It includes task planning, AI-assisted scheduling, reminders, statistics, and per-account local task storage with optional backend synchronization.

## Project status

- Flutter unit and widget tests run on every push and pull request.
- Django backend tests run in the same GitHub Actions checks.
- Each CI run publishes a downloadable HTML test report in its GitHub Actions artifacts for 30 days.
- A GitHub Pages deployment can be started from Actions after the production API URL and Pages settings are configured.
- Pushing a version tag such as `v2.0.0` builds an Android preview APK and creates a GitHub prerelease with a SHA-256 checksum.
- The current Android Gradle configuration signs release builds with the debug key. The generated APK is for testing and must not be distributed through Google Play.

## Download for Android

[Download Smart Task Manager v2.0.3 preview APK](https://github.com/ROHITH-4121/STMP/releases/tag/v2.0.3) from the GitHub release. The release also includes a SHA-256 checksum. This preview build is signed with the debug key and is for testing.

## Requirements

- Flutter stable and the Dart SDK version supported by `pubspec.yaml`.
- Android Studio and Android SDK for Android builds, or the platform tools for the desktop target you plan to run.
- A reachable Django API server for account authentication, password recovery, Google sign-in exchange, and cloud synchronization. Backend source and preview hosting configuration are in `backend/` and `render.yaml`.

## Run locally

```sh
flutter pub get
flutter run
```

For an Android phone, pass the API server's reachable LAN address (the phone cannot use the computer's `localhost`):

```sh
flutter run --dart-define=API_BASE_URL=http://YOUR_COMPUTER_LAN_IP:8000/api/v1
```

For Flutter web, pass the API URL reachable from the browser:

```sh
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000/api/v1
```

The API must be running and configured to allow the app's origin. Do not put passwords, mail credentials, signing keys, or private API keys in Dart defines that are compiled into a client app.

## GitHub Pages deployment

1. In the repository settings, open **Pages** and select **GitHub Actions** as the build and deployment source.
2. In **Settings → Secrets and variables → Actions → Variables**, add `API_BASE_URL` with the public HTTPS Django API URL, including `/api/v1` (for example, `https://api.example.com/api/v1`). Do not use `localhost` or a private LAN address.
3. The Render blueprint sets the Pages origin (`https://rohith-4121.github.io`) in backend CORS. If Google sign-in is enabled, add that same origin to the Web OAuth client's authorized JavaScript origins in Google Cloud Console.
4. Run **Deploy Flutter Web** from the Actions tab. The deployment appears under the `github-pages` environment and is published at `https://rohith-4121.github.io/STMP/`.

The deployment workflow intentionally stops if `API_BASE_URL` is missing or is not HTTPS. A public web app cannot call the development API at `localhost` or `10.x.x.x`.

## Deploy the preview API

The Django API source is in `backend/`. The `render.yaml` blueprint creates a free Render web service; use Neon Free for PostgreSQL because Render's free PostgreSQL databases expire after 30 days. Neon free projects have usage and storage limits, and the compute sleeps when idle.

[Create the preview API from this repository in Render](https://dashboard.render.com/blueprint/new?repo=https://github.com/ROHITH-4121/STMP)

1. Create a Neon Postgres project, copy its pooled connection string, and keep it private.
2. In Render, choose **New → Blueprint**, connect this repository, and select `render.yaml`. Provide the Neon connection string as `DATABASE_URL`, your SMTP mailbox and app password as `EMAIL_HOST_USER` and `EMAIL_HOST_PASSWORD`, and your sender address as `DEFAULT_FROM_EMAIL` when prompted. These values are stored by Render and are not committed to Git.
3. Wait for the first Render deploy to finish. Copy the HTTPS service URL shown in Render and verify its `/api/schema/` endpoint.
4. Add `<Render HTTPS service URL>/api/v1` as the `API_BASE_URL` Actions repository variable, then run **Deploy Flutter Web**. The generated Pages app uses the deployed API.

Free hosting is for preview use: Render may sleep after inactivity and Neon can suspend compute at its free quotas. Do not treat this setup as a production service or the only backup of user data.

## Test and analyze

```sh
flutter analyze
flutter test
```

GitHub Actions runs the tests and stores `test-report.html` as the `flutter-test-report` artifact. Open the workflow run and download it from the **Artifacts** section.

The same Actions workflow builds the Flutter web app and runs Selenium browser smoke tests for onboarding, login form validation, and sign-up form validation. Download the pytest-html report from the `selenium-html-report` artifact; machine-readable JUnit results are in `selenium-junit-results`.

To run the browser suite locally, install Chrome and Python, then run:

```sh
flutter pub get
flutter build web --release --base-href /
python -m pip install -r requirements-e2e.txt
python -m pytest tests/selenium --html=selenium-report.html --self-contained-html -v
```

## Build

```sh
flutter build apk --release
flutter build web --release
```

The Android APK is written under `build/app/outputs/flutter-apk/`. Web output is written to `build/web/`; deploying it requires an HTTPS API endpoint and suitable backend CORS configuration.

## Create a preview release

1. Update `version` in `pubspec.yaml` (for example, `2.0.0+2`) and commit the change.
2. Push a matching version tag from that commit:

   ```sh
   git tag v2.0.0
   git push origin v2.0.0
   ```

3. GitHub Actions runs the tests, builds the Android APK, calculates its SHA-256 checksum, and publishes a prerelease containing both files.

The published APK currently uses the repository's debug signing key and application ID. Configure a unique Android application ID and secure Play release signing before making a production release.

## Configuration and secrets

The app API URL can be overridden with `API_BASE_URL` at build or run time. Keep backend `.env` files, mail credentials, OAuth secrets, database credentials, Android keystores, and signing passwords out of Git. Store server-only credentials in the backend deployment environment; use GitHub Actions secrets only for CI tasks that require them.

## License

No license has been added yet. Unless a license is added, standard copyright restrictions apply to reuse of this source code.
