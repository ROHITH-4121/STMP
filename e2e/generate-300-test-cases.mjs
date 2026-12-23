import { createRequire } from 'node:module';
import { access } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.dirname(fileURLToPath(import.meta.url));
const require = createRequire(path.join(root, 'selenium', 'package.json'));
const ExcelJS = require('exceljs');
const features = [
  {
    name: 'Authentication and session', category: 'Functional', platform: 'Web + Android', noun: 'account session',
    cases: [
      'loads the login page on desktop', 'validates an empty login form', 'validates an empty signup form',
      'keeps login content readable at a 390 x 844 viewport', 'launches Android and renders the login screen',
      'validates an empty Android login form', 'validates required fields on Android signup', 'reports a usable Android screen size',
      'signs in with valid credentials', 'rejects an incorrect password', 'rejects an unknown email address',
      'shows and hides the password field value', 'restores a valid session after app restart', 'clears the session after logout',
      'redirects protected screens after logout', 'prevents duplicate submissions while login is pending', 'trims surrounding whitespace from email input',
      'does not trim meaningful password characters', 'returns to login after cancelling signup',
      'keeps keyboard focus and labels available to assistive technology',
    ],
  },
  {
    name: 'Google sign-in', category: 'Authentication', platform: 'Web + Android', noun: 'Google account',
    cases: [
      'shows the Google sign-in control on supported platforms', 'starts the provider consent flow', 'completes login for an existing linked account',
      'creates a first-time account after valid provider consent', 'cancels cleanly when the user closes provider consent', 'rejects a malformed provider token',
      'rejects a token issued for a different OAuth client', 'shows a useful message when the provider is unavailable', 'prevents repeated token exchange on double tap',
      'uses the correct web OAuth client ID', 'uses the Android OAuth server client ID', 'returns from provider flow to the app',
      'preserves the authenticated session after reload', 'logs out and clears provider session state', 'does not create duplicate users on repeated login',
      'handles a provider account with no display name', 'handles a provider account with no profile image', 'blocks unauthenticated API access after provider cancellation',
      'keeps provider errors free of secrets', 'announces the sign-in button accessibly',
    ],
  },
  {
    name: 'Password reset OTP', category: 'Authentication', platform: 'Web + Android + Email', noun: 'password reset',
    cases: [
      'opens the reset dialog from login', 'rejects an empty email address', 'rejects malformed email input', 'does not reveal whether an unknown email is registered',
      'sends a six-digit OTP for a registered email', 'rejects an OTP with fewer than six digits', 'rejects an OTP with more than six digits',
      'rejects non-numeric OTP input', 'rejects an incorrect OTP', 'rejects an expired OTP', 'accepts a valid OTP once',
      'rejects reuse of a consumed OTP', 'requires a new password meeting policy', 'requires matching new-password confirmation',
      'updates the account password after valid OTP confirmation', 'allows login with the new password', 'rejects login with the old password',
      'rate-limits repeated OTP requests', 'shows delivery failure without closing the dialog', 'announces OTP field errors accessibly',
    ],
  },
  {
    name: 'Task create, edit, and delete', category: 'Functional', platform: 'Web + Android + API', noun: 'task',
    cases: [
      'creates a task with a title and due date', 'rejects a task with a blank title', 'trims leading and trailing title whitespace',
      'saves a task description', 'saves task notes', 'saves a valid due date and time', 'edits an existing task title',
      'edits an existing task due date', 'cancels editing without changing the task', 'deletes the selected task only',
      'restores a deleted task when undo is selected', 'marks a task complete', 'marks a completed task active again',
      'persists task changes after refresh', 'prevents duplicate task creation on rapid save', 'handles a failed save without losing entered text',
      'saves a task with Unicode characters', 'saves a task with punctuation in the title', 'keeps completed state after relaunch',
      'keeps task controls reachable with screen-reader labels',
    ],
  },
  {
    name: 'Task search, filters, and views', category: 'Functional', platform: 'Web + Android', noun: 'task list',
    cases: [
      'finds a task by exact title', 'finds a task by partial title', 'searches case-insensitively', 'shows an empty state for no matches',
      'clears the search query', 'filters pending tasks', 'filters completed tasks', 'filters high-priority tasks',
      'combines search and status filters', 'resets filters to All', 'switches from list to grid view', 'switches from grid to list view',
      'keeps grid preference after app restart', 'shows task cards without horizontal overflow on mobile', 'supports keyboard focus on search input',
      'handles special characters in search text', 'updates results after a task is edited', 'removes deleted tasks from filtered results',
      'shows a stable empty-state message', 'keeps view controls accessible by name',
    ],
  },
  {
    name: 'CSV export and backup', category: 'Data', platform: 'Web + Android', noun: 'task export',
    cases: [
      'exports tasks as a CSV file', 'exports only the current account tasks', 'includes task titles in CSV output', 'includes due dates in CSV output',
      'includes priority and completion fields', 'escapes commas inside task titles', 'escapes quotation marks inside task text',
      'encodes Unicode text correctly', 'exports an empty task list with headers', 'uses a meaningful filename', 'does not export another account data',
      'does not expose auth tokens in exported data', 'keeps CSV columns stable across exports', 'handles a large task list',
      'shows an error when browser download is blocked', 'allows task backup creation', 'restores a valid backup',
      'rejects a malformed backup file', 'reports backup version mismatch clearly', 'announces export completion accessibly',
    ],
  },
  {
    name: 'Planner settings', category: 'Functional', platform: 'Web + Android + API', noun: 'planner preferences',
    cases: [
      'opens planner settings from the app', 'saves work start and end time', 'rejects an end time before start time', 'saves work days of week',
      'saves break duration', 'saves wake-up and sleep times', 'saves goal preferences', 'saves planner changes to the signed-in account',
      'restores planner settings after relaunch', 'updates settings across web and Android', 'does not schedule inside configured work hours when blocked',
      'does not schedule outside allowed days', 'shows validation for invalid duration', 'handles daylight-saving/time-zone changes',
      'cancels edits without changing saved settings', 'handles a planner save API error', 'prevents repeated saves on double tap',
      'keeps settings isolated by account', 'supports keyboard operation of time controls', 'supports large text without clipped controls',
    ],
  },
  {
    name: 'AI planner and schedule generation', category: 'AI / Functional', platform: 'Web + Android + API', noun: 'AI-generated plan',
    cases: [
      'asks a new account to complete planner setup', 'creates a daily plan from eligible tasks', 'respects configured work hours',
      'respects sleep hours', 'respects configured work days', 'places high-priority tasks before low-priority tasks',
      'does not schedule completed tasks', 'does not duplicate an existing task', 'adds generated tasks to the home task list',
      'keeps generated task owner on the current account', 'handles an empty task list', 'handles a task with no due date',
      'handles conflicting task durations', 'recalculates after planner settings change', 'shows an understandable empty/error state',
      'does not overwrite user tasks unexpectedly', 'handles AI service timeout', 'does not fabricate success when API generation fails',
      'persists a generated plan after reload', 'allows keyboard access to planner actions',
    ],
  },
  {
    name: 'AI coach and personal goals', category: 'AI / Functional', platform: 'Web + Android + API', noun: 'AI coach goal',
    cases: [
      'opens the AI coach screen', 'shows insights for the current user tasks', 'adds a built-in personal goal', 'selects Others to open a custom-goal prompt',
      'saves a non-empty custom goal', 'rejects an empty custom goal', 'trims whitespace from a custom goal', 'cancels custom-goal entry cleanly',
      'keeps custom goals separate by account', 'updates recommendations after task changes', 'handles a user with no task history',
      'shows an AI-service error clearly', 'does not expose another account history in insights', 'does not duplicate a goal on double submit',
      'preserves goals after app restart', 'does not claim AI generation when offline', 'handles Unicode in custom goals',
      'announces goal validation accessibly', 'keeps insights readable on mobile', 'keeps insights readable at large text size',
    ],
  },
  {
    name: 'Categories', category: 'Functional', platform: 'Web + Android + API', noun: 'task category',
    cases: [
      'shows the available default categories', 'creates a custom category', 'rejects an empty category name', 'trims category name whitespace',
      'rejects duplicate category names', 'renames a custom category', 'cancels category rename', 'deletes an unused custom category',
      'handles deleting a category used by tasks', 'assigns a category to a task', 'filters tasks by category', 'keeps category after task edit',
      'persists categories after refresh', 'isolates categories by account', 'rejects category mutation without auth',
      'handles category API failure', 'handles Unicode category names', 'handles long category names without overflow',
      'announces category actions accessibly', 'does not delete unrelated categories',
    ],
  },
  {
    name: 'Task reminders and notifications', category: 'Notifications', platform: 'Web + Android + API', noun: 'task reminder',
    cases: [
      'requests notification permission at an appropriate time', 'schedules a reminder when a task is created', 'schedules a reminder 15 minutes before due time',
      'schedules a due-time notification', 'does not schedule reminders for tasks without reminders enabled', 'reschedules after due-time edit',
      'cancels the old reminder after task deletion', 'does not send a reminder for completed tasks', 'does not duplicate reminders after app restart',
      'handles notification permission denial', 'handles Android exact-alarm denial', 'handles browser notification denial',
      'shows a useful message when scheduling fails', 'delivers notification while app is backgrounded', 'delivers notification while app is open',
      'uses the task title in the notification text', 'uses the correct local time zone', 'handles a reminder time already in the past',
      'restores pending schedules after device reboot', 'opens the correct task when a notification is tapped',
    ],
  },
  {
    name: 'Voice notifications and text-to-speech', category: 'Mobile-specific / Accessibility', platform: 'Web + Android', noun: 'voice reminder',
    cases: [
      'enables and disables voice notifications', 'plays the Test Voice action', 'changes voice gender to female', 'changes voice gender to male',
      'uses system voice when selected', 'changes voice speed', 'changes voice pitch', 'changes voice volume',
      'persists voice settings after relaunch', 'syncs voice settings for the same account', 'speaks reminder text at reminder time',
      'does not speak when voice notifications are disabled', 'speaks once per reminder', 'handles unavailable selected voice',
      'falls back safely when TTS initialization fails', 'does not speak private notes in a reminder', 'handles screen-reader/TTS service conflict',
      'shows a clear message when no voice is installed', 'does not play audio after signing out', 'supports accessible labels for voice controls',
    ],
  },
  {
    name: 'Theme, font size, and accessibility settings', category: 'UI/UX / Accessibility', platform: 'Web + Android', noun: 'appearance preference',
    cases: [
      'changes the app theme', 'applies font size across all app screens', 'keeps text size preference after relaunch', 'switches between light and dark theme',
      'switches list/grid preferences', 'keeps controls visible at small viewport size', 'keeps text from clipping at maximum font size',
      'supports keyboard navigation on web', 'shows focus indication on interactive controls', 'provides meaningful button labels to screen readers',
      'uses readable text/background contrast', 'respects Android display scaling', 'respects browser zoom',
      'keeps dialog actions reachable when keyboard is open', 'does not lose settings after network failure', 'syncs appearance settings by account',
      'does not apply one account theme to another account', 'keeps layout stable during theme transition', 'handles reduced motion preference where supported',
      'restores defaults when reset settings is confirmed',
    ],
  },
  {
    name: 'Profile, statistics, and reports', category: 'Functional / UI/UX', platform: 'Web + Android + API', noun: 'profile and statistics',
    cases: [
      'opens the profile screen for the signed-in user', 'shows the correct display name and email', 'shows task totals for current account',
      'shows completed and pending counts accurately', 'updates completion rate after task completion', 'shows zero-state statistics for a new user',
      'opens analytics from profile', 'shows date-bounded statistics consistently', 'handles no completed tasks', 'handles no pending tasks',
      'refreshes statistics after task deletion', 'does not include another account data', 'persists profile edits after reload',
      'validates profile name input', 'handles profile API errors', 'keeps profile usable on desktop', 'keeps profile usable on mobile',
      'opens settings from profile action', 'logs out from profile action', 'announces statistic labels accessibly',
    ],
  },
  {
    name: 'Account sync, data isolation, and API security', category: 'API / Database / Security', platform: 'Web + Android + API', noun: 'account data',
    cases: [
      'loads the OpenAPI schema over HTTPS', 'rejects unauthenticated task listing', 'rejects unauthenticated task creation', 'rejects unauthenticated profile access',
      'scopes task reads to the authenticated account', 'scopes task writes to the authenticated account', 'keeps two users task sets independent',
      'syncs task creation from web to Android', 'syncs task edits from Android to web', 'syncs deletion across devices',
      'keeps data after logout and login to the same account', 'shows an empty state for a new account', 'does not seed another user data into a new account',
      'rejects expired access tokens safely', 'refreshes access token without losing user changes', 'does not log passwords or tokens',
      'uses HTTPS for production requests', 'rejects invalid request payloads', 'handles API server unavailability without corrupting local state',
      'does not expose database credentials to clients',
    ],
  },
];

if (features.length !== 15 || features.some((feature) => feature.cases.length !== 20)) {
  throw new Error('The catalog must contain exactly 15 features with 20 test cases each.');
}

const webEvidence = new Map([
  ['Authentication and session|loads the login page on desktop', 'Smart Task Manager web application loads the login screen and keeps the app usable at desktop size'],
  ['Authentication and session|validates an empty login form', 'Smart Task Manager web application shows required-field validation on empty login'],
  ['Authentication and session|validates an empty signup form', 'Smart Task Manager web application shows required-field validation on signup'],
  ['Authentication and session|keeps login content readable at a 390 x 844 viewport', 'Smart Task Manager web application renders the login screen at phone-sized browser dimensions'],
]);
const appEvidence = new Map([
  ['Authentication and session|launches Android and renders the login screen', 'Smart Task Manager Android application launches the Android app and renders the login screen'],
  ['Authentication and session|validates an empty Android login form', 'Smart Task Manager Android application validates an empty login form'],
  ['Authentication and session|validates required fields on Android signup', 'Smart Task Manager Android application opens signup and validates required fields'],
  ['Authentication and session|reports a usable Android screen size', 'Smart Task Manager Android application checks device dimensions and displays the app within the screen'],
]);
const runResults = new Map();
const evidenceNames = new Map();
for (const source of [
  { path: path.join(root, 'selenium', 'reports', 'selenium-e2e-report.xlsx'), map: webEvidence, label: 'Selenium' },
  { path: path.join(root, 'appium', 'reports', 'appium-android-e2e-report.xlsx'), map: appEvidence, label: 'Appium' },
]) {
  try {
    await access(source.path);
    const testBook = new ExcelJS.Workbook();
    await testBook.xlsx.readFile(source.path);
    const resultSheet = testBook.getWorksheet('Test Cases');
    if (!resultSheet) continue;
    for (const row of resultSheet.getRows(2, Math.max(0, resultSheet.rowCount - 1)) || []) {
      const title = row.getCell(1).value;
      const status = row.getCell(2).value;
      if (!title || !status) continue;
      const testCase = [...source.map.entries()].find(([, reportTitle]) => String(title).endsWith(reportTitle));
      if (testCase) {
        const key = testCase[0];
        runResults.set(key, String(status));
        if (String(status) === 'PASSED') evidenceNames.set(key, `${source.label} report: ${title}`);
      }
    }
  } catch (_) {
    // Missing suite report means those platform cases have not been executed.
  }
}

const rows = [];
for (const feature of features) {
  for (const testName of feature.cases) {
    const precondition = feature.platform.includes('API')
      ? 'Use a reachable test API and a disposable account; never use production data.'
      : 'Use a disposable test account and test data unless the case explicitly tests unauthenticated behavior.';
    const step = `1. Open ${feature.name}. 2. Set up the case described: ${testName}. 3. Perform the action and inspect the resulting UI/API state. 4. Reload or reopen when persistence is part of the scenario.`;
    const expected = `The app handles the case correctly for ${feature.noun}, shows an understandable result, and does not affect unrelated or other-account data.`;
    const key = `${feature.name}|${testName}`;
    const executedStatus = runResults.get(key);
    let status = executedStatus === 'PASSED' ? 'Passed' : 'Not run';
    let actual = executedStatus === 'PASSED' ? evidenceNames.get(key) || '' : '';
    let blocker = '';

    if (status !== 'Passed' && feature.name === 'Account sync, data isolation, and API security' && !process.env.API_BASE_URL) {
      status = 'Blocked';
      blocker = 'API_BASE_URL is not configured for this run.';
    } else if (status !== 'Passed' && (feature.name === 'Google sign-in' || feature.name === 'Password reset OTP')) {
      status = 'Blocked';
      blocker = 'Requires the deployed OAuth/email provider configuration; no end-to-end provider test was run.';
    } else if (status !== 'Passed' && (feature.name === 'Voice notifications and text-to-speech' || feature.name === 'Task reminders and notifications')) {
      status = 'Blocked';
      blocker = 'Requires Android device/emulator and runtime notification/TTS verification.';
      } else if (status !== 'Passed' && feature.name === 'Authentication and session' && rows.length >= 8 && rows.length <= 19) {
      status = 'Blocked';
      blocker = 'Signed-in checks require disposable E2E_EMAIL and E2E_PASSWORD credentials.';
    } else if (status !== 'Passed' && feature.name === 'Authentication and session' && rows.length >= 4 && rows.length <= 7) {
      status = 'Blocked';
      blocker = 'Requires Appium, UiAutomator2, and a connected Android device/emulator.';
    } else if (status !== 'Passed' && feature.platform.includes('Android') && feature.name !== 'Authentication and session') {
      status = 'Not run';
      blocker = 'Needs Appium Android run; no usable Android device bridge is available in this session.';
    }

    rows.push({
      id: `TC-${String(rows.length + 1).padStart(3, '0')}`,
      category: feature.category,
      feature: feature.name,
      title: `${feature.name}: ${testName}`,
      precondition,
      steps: step,
      expected,
      platform: feature.platform,
      status,
      actual,
      blocker,
    });
  }
}

const workbook = new ExcelJS.Workbook();
workbook.creator = 'Smart Task Manager E2E';
workbook.subject = '300-case application test catalog and execution results';
workbook.created = new Date();
const sheet = workbook.addWorksheet('300 Test Cases');
sheet.columns = [
  { header: 'Test Case ID', key: 'id', width: 15 },
  { header: 'Category', key: 'category', width: 32 },
  { header: 'Feature', key: 'feature', width: 38 },
  { header: 'Test Case', key: 'title', width: 70 },
  { header: 'Preconditions', key: 'precondition', width: 65 },
  { header: 'Steps', key: 'steps', width: 90 },
  { header: 'Expected Result', key: 'expected', width: 85 },
  { header: 'Platform', key: 'platform', width: 28 },
  { header: 'Status', key: 'status', width: 16 },
  { header: 'Actual Result / Evidence', key: 'actual', width: 72 },
  { header: 'Blocker / Notes', key: 'blocker', width: 75 },
];
sheet.addRows(rows);
sheet.views = [{ state: 'frozen', ySplit: 1 }];
sheet.autoFilter = { from: 'A1', to: `K${rows.length + 1}` };
sheet.getRow(1).font = { bold: true, color: { argb: 'FFFFFFFF' } };
sheet.getRow(1).fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF17365D' } };
for (let index = 2; index <= rows.length + 1; index += 1) {
  sheet.getRow(index).alignment = { vertical: 'top', wrapText: true };
  const statusCell = sheet.getCell(index, 9);
  if (statusCell.value === 'Passed') statusCell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFC6EFCE' } };
  if (statusCell.value === 'Blocked') statusCell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFFFEB9C' } };
  if (statusCell.value === 'Not run') statusCell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFD9EAF7' } };
}

const output = path.join(root, 'Smart-Task-Manager-300-Test-Cases.xlsx');
await workbook.xlsx.writeFile(output);
await access(output);
console.log(`Created one-sheet workbook with ${rows.length} test cases: ${output}`);
console.log(`Status counts: ${JSON.stringify(rows.reduce((counts, row) => ({ ...counts, [row.status]: (counts[row.status] || 0) + 1 }), {}))}`);
