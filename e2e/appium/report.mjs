import ExcelJS from 'exceljs';
import { spawnSync } from 'node:child_process';
import { mkdir, readdir, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const dir = path.dirname(fileURLToPath(import.meta.url));
const reports = path.join(dir, 'reports');
await mkdir(reports, { recursive: true });
async function specFiles(folder) {
  const entries = await readdir(folder, { withFileTypes: true });
  const nested = await Promise.all(entries.map((entry) => entry.isDirectory()
    ? specFiles(path.join(folder, entry.name))
    : (entry.isFile() && entry.name.endsWith('.spec.cjs') ? [path.join(folder, entry.name)] : [])));
  return nested.flat();
}
const files = await specFiles(path.join(dir, 'spec'));
const result = spawnSync(process.execPath, [path.join(dir, 'node_modules/mocha/bin/mocha.js'), '--reporter', 'json', '--timeout', '30000', '--exit', ...files], { cwd: dir, encoding: 'utf8', env: process.env, maxBuffer: 32 * 1024 * 1024 });
let mocha;
function parseMochaJson(output) {
  try {
    return JSON.parse(output);
  } catch {
    const starts = [...output.matchAll(/\{\s*"stats"\s*:/g)].map((match) => match.index);
    for (const start of starts) {
      let depth = 0;
      let inString = false;
      let escaped = false;
      for (let index = start; index < output.length; index += 1) {
        const character = output[index];
        if (inString) {
          if (escaped) escaped = false;
          else if (character === '\\') escaped = true;
          else if (character === '"') inString = false;
          continue;
        }
        if (character === '"') inString = true;
        else if (character === '{') depth += 1;
        else if (character === '}' && --depth === 0) {
          try {
            const parsed = JSON.parse(output.slice(start, index + 1));
            if (parsed.stats && Array.isArray(parsed.tests)) return parsed;
          } catch {
            break;
          }
        }
      }
    }
    throw new Error('Mocha did not write a complete JSON report to stdout.');
  }
}
try { mocha = parseMochaJson(result.stdout || ''); } catch (error) {
  const spawnError = result.error ? `${result.error.name}: ${result.error.message}\n${result.error.stack || ''}` : '';
  const diagnostic = `Mocha exit status: ${result.status ?? 'not available'}\n${spawnError}\n--- stdout ---\n${result.stdout || ''}\n--- stderr ---\n${result.stderr || ''}`;
  await writeFile(path.join(reports, 'appium-run.log'), diagnostic);
  console.error('Could not parse Mocha JSON output. See reports/appium-run.log');
  console.error(diagnostic.slice(-12000));
  process.exit(result.status || 1);
}

const runnerFailure = process.env.APPIUM_RUNNER_FAILURE?.trim();
const book = new ExcelJS.Workbook();
book.creator = 'Smart Task Manager E2E'; book.created = new Date();
const summary = book.addWorksheet('Summary');
summary.addRows([
  ['Smart Task Manager Pro — Appium Android E2E'],
  ['Generated at', new Date().toISOString()],
  ['Device', process.env.ANDROID_DEVICE_NAME || 'Android device'],
  ['Total', (mocha.stats?.passes ?? 0) + (mocha.stats?.failures ?? 0) + (mocha.stats?.pending ?? 0)], ['Passed', mocha.stats?.passes ?? 0],
  ['Failed', mocha.stats?.failures ?? 0], ['Skipped / pending', runnerFailure ? 0 : (mocha.stats?.pending ?? 0)],
  ['Blocked before test execution', runnerFailure ? (mocha.tests?.length ?? 0) : 0],
  ...(runnerFailure ? [['Runner failure', runnerFailure]] : []),
  [], ['Interpretation', 'A test is marked passed only when Mocha executed it and recorded a pass. Runner failures are reported as BLOCKED.'],
]);
summary.getColumn(1).width = 52; summary.getColumn(2).width = 100;
const cases = book.addWorksheet('Test Cases');
cases.columns = [{ header: 'Test', key: 'test', width: 68 }, { header: 'Result', key: 'result', width: 16 }, { header: 'Duration (ms)', key: 'duration', width: 18 }, { header: 'Details', key: 'details', width: 100 }];
const passedNames = new Set((mocha.passes || []).map((p) => p.fullTitle));
const skippedNames = new Set((mocha.pending || []).map((p) => p.fullTitle));
const failedByName = new Map((mocha.failures || []).map((f) => [f.fullTitle, f]));
const recordedNames = new Set();
for (const t of mocha.tests || []) {
  const failure = failedByName.get(t.fullTitle);
  const status = runnerFailure ? 'BLOCKED' : (skippedNames.has(t.fullTitle) ? 'SKIPPED' : (failure ? 'FAILED' : (passedNames.has(t.fullTitle) ? 'PASSED' : 'UNKNOWN')));
  cases.addRow({ test: t.fullTitle || t.title, result: status, duration: t.duration ?? '', details: runnerFailure || failure?.err?.message || failure?.err?.stack || '' });
  recordedNames.add(t.fullTitle);
}
for (const failure of mocha.failures || []) {
  if (!recordedNames.has(failure.fullTitle)) cases.addRow({ test: failure.fullTitle || 'Appium setup failure', result: 'FAILED', duration: failure.duration ?? '', details: failure.err?.message || failure.err?.stack || JSON.stringify(failure.err || {}) });
}
const coverage = book.addWorksheet('Coverage');
coverage.columns = [{ header: 'Category', key: 'category', width: 28 }, { header: 'Status', key: 'status', width: 26 }, { header: 'Evidence / prerequisites', key: 'evidence', width: 100 }];
coverage.addRows([
  ['Functional', 'Automated', 'Login/signup validation; authenticated task create/read/delete needs E2E_EMAIL and E2E_PASSWORD.'],
  ['UI/UX', 'Automated', 'Login/signup rendering and viewport dimensions on Android.'],
  ['Compatibility', 'Device-dependent', 'Run separately on each Android version/device model.'],
  ['Performance', 'Not measured', 'Requires a repeatable target device and explicit launch/interaction benchmarks.'],
  ['Security', 'Not a security audit', 'Basic auth UI only; use authorized API/security scans for deeper checks.'],
  ['API', 'Environment-dependent', 'Requires a reachable hosted API and disposable test account.'],
  ['Database', 'Environment-dependent', 'Check persistence and account isolation through disposable account flows.'],
  ['Accessibility', 'Partial', 'Appium uses Android accessibility selectors; a full accessibility audit is separate.'],
  ['Mobile-specific', 'Automated', 'Android launch and UI interactions; notification permissions/timing require physical-device verification.'],
  ['Regression', 'Automated smoke', 'Run after changes; only the listed checks are claimed.'],
  ['End-to-end', 'Credential-dependent', 'Task CRUD is skipped until test credentials are supplied.'],
  ['Notifications / voice', 'Physical-device dependent', 'Must verify notification delivery, due-time scheduling, and voice output on device.'],
]);
for (const sheet of book.worksheets) { sheet.getRow(1).font = { bold: true }; sheet.views = [{ state: 'frozen', ySplit: 1 }]; }
const output = path.join(reports, 'appium-android-e2e-report.xlsx');
await book.xlsx.writeFile(output);
console.log(`Excel report: ${output}`);
for (const failure of mocha.failures || []) {
  console.error(`\nAPPIUM TEST FAILED: ${failure.fullTitle || failure.title || 'Unnamed test'}`);
  console.error(failure.err?.message || 'No failure message was reported.');
  if (failure.err?.stack) console.error(failure.err.stack);
}
process.exitCode = runnerFailure ? 1 : (result.status || 0);
