# Appium Android E2E (Node.js)

This suite is isolated from the web suite and uses Appium + UiAutomator2 to drive the Android app through its accessibility tree.

## Requirements

- Node.js 20.19+ (Node 22 LTS recommended)
- Android SDK platform tools and an Android emulator or USB-debugging-enabled device (`adb devices` must show it as `device`)
- Appium 3 server with UiAutomator2 driver (`npx appium driver install uiautomator2`)
- Release/debug APK built from this repository

From this folder run `npm.cmd install`, start Appium in another terminal (`npx.cmd appium`), then run `npm.cmd test` in PowerShell. Set `ANDROID_APP_PATH` to the APK path and `APPIUM_SERVER_URL` if the server is not at `http://127.0.0.1:4723`.

Optional: `E2E_EMAIL` and `E2E_PASSWORD` enable signed-in task create/read/delete coverage. Use a disposable test account; never use personal production data. If device or APK settings are absent, the report records mobile tests as skipped.

The Excel workbook is written to `reports/appium-android-e2e-report.xlsx`, with Summary, Test Cases, and Coverage sheets. Notification timing, background delivery, and voice playback need a physical-device run with notification permissions and an audible device; the current suite reports them as device-dependent until explicitly verified.
