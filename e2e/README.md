# End-to-end automation

The two Node.js suites are intentionally isolated:

- [`selenium/`](selenium/README.md): Flutter web UI and optional Django API checks.
- [`appium/`](appium/README.md): Android UI checks through Appium and UiAutomator2.

Each suite creates an Excel workbook under its own `reports/` folder. Configure only disposable test accounts and never commit secrets or reports containing personal data. The workbooks include a coverage sheet that separates executed checks from checks requiring a live API, credentials, browser, or Android device.

## Test categories tracked

Functional, UI/UX, compatibility, performance, security, API, database persistence/isolation, accessibility, mobile-specific behavior, regression, and end-to-end flows. Several categories require separate tools or production-like test infrastructure; the reports record these limitations rather than treating unrun checks as passed.
