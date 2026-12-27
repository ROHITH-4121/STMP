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
const result = spawnSync(process.execPath, [path.join(dir, 'node_modules/mocha/bin/mocha.js'), '--reporter', 'json', '--timeout', '30000', '--exit', ...files], { cwd: dir, encoding: 'utf8', env: process.env });
let mocha;
try { mocha = JSON.parse(result.stdout); } catch (error) {
  await writeFile(path.join(reports, 'selenium-run.log'), `${result.stdout || ''}\n${result.stderr || ''}`);
  console.error('Could not parse Mocha JSON output. See reports/selenium-run.log');
  process.exit(result.status || 1);
}

const book = new ExcelJS.Workbook();
book.creator = 'Smart Task Manager E2E';
book.created = new Date();
const summary = book.addWorksheet('Summary');
summary.addRows([
  ['Smart Task Manager Pro — Selenium Web E2E'],
  ['Generated at', new Date().toISOString()],
  ['Web URL', process.env.WEB_URL || 'http://127.0.0.1:65308'],
  ['Total', (mocha.stats?.passes ?? 0) + (mocha.stats?.failures ?? 0) + (mocha.stats?.pending ?? 0)], ['Passed', mocha.stats?.passes ?? 0],
  ['Failed', mocha.stats?.failures ?? 0], ['Skipped / pending', mocha.stats?.pending ?? 0],
  [], ['Interpretation', 'Only executed assertions are marked passed. Pending tests need credentials or platform setup.'],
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
  const status = skippedNames.has(t.fullTitle) ? 'SKIPPED' : (failure ? 'FAILED' : (passedNames.has(t.fullTitle) ? 'PASSED' : 'UNKNOWN'));
  cases.addRow({ test: t.fullTitle || t.title, result: status, duration: t.duration ?? '', details: failure?.err?.message || failure?.err?.stack || '' });
  recordedNames.add(t.fullTitle);
}
for (const failure of mocha.failures || []) {
  if (!recordedNames.has(failure.fullTitle)) cases.addRow({ test: failure.fullTitle || 'Browser setup failure', result: 'FAILED', duration: failure.duration ?? '', details: failure.err?.message || failure.err?.stack || JSON.stringify(failure.err || {}) });
}
const coverage = book.addWorksheet('Coverage');
coverage.columns = [{ header: 'Category', key: 'category', width: 28 }, { header: 'Status', key: 'status', width: 26 }, { header: 'Evidence / prerequisites', key: 'evidence', width: 100 }];
coverage.addRows([
  ['Functional', 'Automated', 'Login/signup validation; authenticated CRUD runs when E2E_EMAIL and E2E_PASSWORD are set.'],
  ['UI/UX', 'Automated', 'Login and signup screens, desktop and phone-sized browser layout.'],
  ['Compatibility', 'Partial', 'Chrome automated; add Firefox/Edge runs for full browser coverage.'],
  ['Performance', 'Basic browser timing', 'Navigation timing captured; use Lighthouse or load testing for meaningful performance coverage.'],
  ['Security', 'Not a security audit', 'Auth checks only; use a dedicated scanner and authorized test environment.'],
  ['API', 'Environment-dependent', 'Requires deployed API checks and test account credentials.'],
  ['Database', 'Environment-dependent', 'Verify persistence/isolation through API using disposable accounts.'],
  ['Accessibility', 'Partial', 'Flutter semantics presence; full WCAG scan requires axe/browser integration.'],
  ['Mobile-specific', 'Not covered here', 'Use the separate Appium Android suite.'],
  ['Regression', 'Automated smoke', 'Run this suite after changes; scope is the tests listed above.'],
  ['End-to-end', 'Credential-dependent', 'Task create/read/delete is pending without disposable test credentials.'],
]);
for (const sheet of book.worksheets) { sheet.getRow(1).font = { bold: true }; sheet.views = [{ state: 'frozen', ySplit: 1 }]; }
const output = path.join(reports, 'selenium-e2e-report.xlsx');
await book.xlsx.writeFile(output);
console.log(`Excel report: ${output}`);
for (const failure of mocha.failures || []) {
  console.error(`SELENIUM TEST FAILED: ${failure.fullTitle || failure.title || 'Unknown test'}`);
  console.error(failure.err?.stack || failure.err?.message || JSON.stringify(failure.err || {}));
}
process.exitCode = result.status || 0;
