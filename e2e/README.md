# End-to-end automation

The two Node.js suites are intentionally isolated:

- [`selenium/`](selenium/README.md): Flutter web UI and optional Django API checks.
- [`appium/`](appium/README.md): Android UI checks through Appium and UiAutomator2.

Each suite creates an Excel workbook under its own `reports/` folder. Configure only disposable test accounts and never commit secrets or reports containing personal data. The workbooks include a coverage sheet that separates executed checks from checks requiring a live API, credentials, browser, or Android device.

## GitHub Actions QA pipeline

The `Smart Task Manager QA Automation` workflow runs separate Selenium web, Appium Android emulator, Flutter unit, Django API, web-load-smoke, catalog-validation, and deployment-readiness jobs. A final job combines the generated catalog and available Selenium/Appium results into `Smart-Task-Manager-Master-QA-Report.xlsx` and uploads it as a workflow artifact.

The catalog contains 300 test definitions. Its count is not the number executed: the reports keep cases blocked or unrun until the required services, test credentials, and device coverage exist. The load smoke sends 100 concurrent-batched requests to the locally built web shell; it does not measure the hosted Django API or production capacity. Actual GitHub Pages deployment remains in the separate manual `Deploy Flutter Web` workflow.

## Test categories tracked

Functional, UI/UX, compatibility, performance, security, API, database persistence/isolation, accessibility, mobile-specific behavior, regression, and end-to-end flows. Several categories require separate tools or production-like test infrastructure; the reports record these limitations rather than treating unrun checks as passed.
