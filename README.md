# Smart Task Manager Pro

Smart Task Manager Pro is a Flutter task and productivity app for Android, web, Windows, macOS, and Linux. It includes task planning, AI-assisted scheduling, reminders, statistics, and per-account local task storage with optional backend synchronization.

## Project status

- Flutter unit and widget tests run on every push and pull request.
- Django backend tests run in the same GitHub Actions checks.
- Each CI run publishes a downloadable HTML test report in its GitHub Actions artifacts for 30 days.
- GitHub Pages deploys automatically from `main` after Pages is configured to use GitHub Actions.
- Pushing a version tag such as `v2.0.0` builds an Android preview APK and creates a GitHub prerelease with a SHA-256 checksum.
- The current Android Gradle configuration signs release builds with the debug key. The generated APK is for testing and must not be distributed through Google Play.

## Download for Android

[Download Smart Task Manager v2.0.4 preview APK](https://github.com/ROHITH-4121/STMP/releases/tag/v2.0.4) from the GitHub release. The release also includes a SHA-256 checksum. This preview build uses the public Render API by default, is signed with the debug key, and is for testing.

## Requirements

- Flutter stable and the Dart SDK version supported by `pubspec.yaml`.
- Android Studio and Android SDK for Android builds, or the platform tools for the desktop target you plan to run.
- A reachable Django API server for account authentication, password recovery, Google sign-in exchange, and cloud synchronization. Backend source and preview hosting configuration are in `backend/` and `render.yaml`.

## Run locally

```sh
flutter pub get
flutter run
```

Android builds use the public preview API by default. For local development, you can pass a reachable LAN API address (the phone cannot use the computer's `localhost`):

```sh
flutter run --dart-define=API_BASE_URL=http://YOUR_COMPUTER_LAN_IP:8000/api/v1
```

For Flutter web, pass the API URL reachable from the browser:

```sh
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000/api/v1
```

The API must be running and configured to allow the app's origin. Do not put passwords, mail credentials, signing keys, or private API keys in Dart defines that are compiled into a client app.

## GitHub Pages deployment

1. In repository **Settings / Pages**, select **GitHub Actions** as the build and deployment source.
2. The workflow defaults to `https://smart-task-manager-api-preview.onrender.com/api/v1`. To override it, add `API_BASE_URL` under **Settings / Secrets and variables / Actions / Variables**. Use a public HTTPS Django URL ending in `/api/v1`, not `localhost` or a private LAN address.
3. The Render blueprint sets the Pages origin (`https://rohith-4121.github.io`) in backend CORS. If Google sign-in is enabled, add that same origin to the Web OAuth client's authorized JavaScript origins in Google Cloud Console.
4. Push to `main` to build and publish the app automatically, or start **Deploy Flutter Web** manually from the Actions tab. The site URL is `https://rohith-4121.github.io/STMP/`.

The deployment workflow validates that its API URL is public HTTPS. A public web app cannot call the development API at `localhost` or `10.x.x.x`.

## Deploy the preview API

The Django API source is in `backend/`. The `render.yaml` blueprint creates a free Render web service; use Neon Free for PostgreSQL because Render's free PostgreSQL databases expire after 30 days. Neon free projects have usage and storage limits, and the compute sleeps when idle.

[Create the preview API from this repository in Render](https://dashboard.render.com/blueprint/new?repo=https://github.com/ROHITH-4121/STMP)

1. Create a Neon Postgres project, copy its pooled connection string, and keep it private.
2. In Render, choose **New → Blueprint**, connect this repository, and select `render.yaml`. Provide the Neon connection string as `DATABASE_URL`, your SMTP mailbox and app password as `EMAIL_HOST_USER` and `EMAIL_HOST_PASSWORD`, and your sender address as `DEFAULT_FROM_EMAIL` when prompted. These values are stored by Render and are not committed to Git.
3. Wait for the first Render deploy to finish. Copy the HTTPS service URL shown in Render and verify its `/api/schema/` endpoint.
4. The web build uses the Render API by default. If you use a different API, add its `<HTTPS URL>/api/v1` value as the `API_BASE_URL` Actions repository variable.

Free hosting is for preview use: Render may sleep after inactivity and Neon can suspend compute at its free quotas. Do not treat this setup as a production service or the only backup of user data.

## Test and analyze

```sh
flutter analyze
flutter test
```

GitHub Actions runs the tests and stores `test-report.html` as the `flutter-test-report` artifact. Open the workflow run and download it from the **Artifacts** section.

GitHub Actions runs the Node.js Selenium browser checks on pushes and pull requests and uploads an Excel workbook named `selenium-web-e2e-excel-report`. Manually run the workflow with **workflow_dispatch** to also build the Android app, run Appium on an emulator, and download `appium-android-e2e-excel-report`.

Both E2E suites live in separate Node.js folders. Install Node.js 20.19+ (Node 22 recommended). Build the web app, then leave this server running in one terminal:

```sh
flutter pub get
flutter build web --release --base-href /
python -m http.server 8080 --directory build/web
```

In a second terminal, run the browser suite:

```sh
cd e2e/selenium
npm install
WEB_URL=http://127.0.0.1:8080 npm test
```

For Android E2E, connect an emulator or USB-debugging-enabled device, build an APK, install the Appium UiAutomator2 driver, and start Appium. See [`e2e/appium/README.md`](e2e/appium/README.md) for the exact environment variables and commands. Each suite writes its Excel report under its own `reports/` folder. Signed-in CRUD and API/database checks need a reachable test backend and disposable credentials; the reports mark these checks skipped until configured.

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
