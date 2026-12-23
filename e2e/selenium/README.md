# Selenium web E2E (Node.js)

This suite is kept separate from the existing Python Selenium checks. It covers the browser UI and can optionally exercise signed-in task flows against a disposable test account.

## Requirements

- Node.js 20.19+ (Node 22 LTS recommended)
- Chrome or Chromium
- A running Flutter web app, for example `flutter run -d web-server --web-port 65308`

From this folder, run `npm.cmd install` and then set `WEB_URL` and run `npm.cmd test` in PowerShell. Selenium Manager may fetch a compatible ChromeDriver on first use. On Linux/macOS use `npm install`.

Optional environment variables:

- `WEB_URL`: app URL (default `http://127.0.0.1:65308`)
- `E2E_EMAIL` and `E2E_PASSWORD`: an existing disposable test account; when omitted, signed-in tests are reported as pending.
- `E2E_HEADLESS`: defaults to `true`.
- `CHROMEDRIVER`: optional explicit path when Selenium Manager cannot fetch a matching driver.

The Excel workbook is written to `reports/selenium-e2e-report.xlsx`, with Summary, Test Cases, and Coverage sheets. Do not use a personal account or production data for E2E tests.

## Scope and limits

Automated checks cover login/signup validation, browser layout at desktop and phone-sized viewports, navigation after authentication, and task create/read/delete when test credentials are supplied. The report also tracks API, database isolation, performance, security, accessibility, and regression coverage. These categories require the deployed API, a disposable account, or dedicated tooling and are clearly marked as environment-dependent instead of being reported as passed without evidence. Google OAuth, email OTP delivery, push notifications, and exact reminder timing require real provider/device configuration and are not simulated as passing.
