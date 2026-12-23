import { access, mkdir, readFile } from 'node:fs/promises';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const root = path.dirname(fileURLToPath(import.meta.url));
const require = createRequire(path.join(root, 'selenium', 'package.json'));
const ExcelJS = require('exceljs');
const artifactRoot = path.resolve(process.env.ARTIFACT_ROOT || path.join(root, 'artifacts'));
const outputPath = path.resolve(process.env.MASTER_REPORT_PATH || path.join(root, 'Smart-Task-Manager-Master-QA-Report.xlsx'));
const inputFile = (...parts) => path.join(artifactRoot, ...parts);
const workbook = new ExcelJS.Workbook();
workbook.creator = 'Smart Task Manager QA Automation';
workbook.subject = 'CI suite outcomes and verified test execution';
workbook.created = new Date();

const jobResults = [
  ['Selenium - Website Tests', process.env.SELENIUM_RESULT || 'unknown'],
  ['Appium - Android Tests', process.env.APPIUM_RESULT || 'unknown'],
  ['Unit Tests - Flutter', process.env.FLUTTER_RESULT || 'unknown'],
  ['Unit Tests - Django API', process.env.DJANGO_RESULT || 'unknown'],
  ['Performance - Web Load Smoke', process.env.PERFORMANCE_RESULT || 'unknown'],
  ['Validation Tests - Test Catalog', process.env.VALIDATION_RESULT || 'unknown'],
  ['Deployment readiness', process.env.DEPLOYMENT_RESULT || 'unknown'],
];

const catalogPath = inputFile('smart-task-manager-300-test-cases', 'Smart-Task-Manager-300-Test-Cases.xlsx');
const catalog = new ExcelJS.Workbook();
try {
  await access(catalogPath);
  await catalog.xlsx.readFile(catalogPath);
} catch {
  console.warn(`300-case catalog artifact not found: ${catalogPath}`);
}

const summary = workbook.addWorksheet('Summary');
summary.mergeCells('A1:D1');
summary.getCell('A1').value = 'SMART TASK MANAGER — QA AUTOMATION RUN';
summary.getCell('A1').font = { bold: true, size: 18, color: { argb: 'FFFFFFFF' } };
summary.getCell('A1').fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF17365D' } };
summary.addRow(['Generated at', new Date().toISOString()]);
summary.addRow(['Commit', process.env.GITHUB_SHA || 'Local run']);
summary.addRow(['Trigger', process.env.GITHUB_EVENT_NAME || 'Local run']);
summary.addRow([]);
summary.addRow(['CI job', 'Result', 'Executed cases', 'Passed cases']);

const suiteInputs = [
  {
    key: 'Selenium - Website Tests',
    dir: 'selenium-website-report',
    file: 'selenium-e2e-report.xlsx',
    sheetName: 'Selenium Results',
  },
  {
    key: 'Appium - Android Tests',
    dir: 'appium-android-report',
    file: 'appium-android-e2e-report.xlsx',
    sheetName: 'Appium Results',
  },
];
const executedBySuite = new Map();

for (const suite of suiteInputs) {
  const report = new ExcelJS.Workbook();
  const reportPath = inputFile(suite.dir, suite.file);
  try {
    await access(reportPath);
    await report.xlsx.readFile(reportPath);
    const resultSheet = report.getWorksheet('Test Cases');
    const rows = resultSheet?.getRows(2, Math.max(0, (resultSheet?.rowCount || 1) - 1)) || [];
    const data = rows.map((row) => ({ title: row.getCell(1).value, status: String(row.getCell(2).value || '').toUpperCase() })).filter((row) => row.title);
    const passed = data.filter((row) => row.status === 'PASSED').length;
    executedBySuite.set(suite.key, { total: data.length, passed });

    const detail = workbook.addWorksheet(suite.sheetName);
    if (resultSheet) {
      resultSheet.eachRow({ includeEmpty: false }, (row) => {
        detail.addRow(row.values.slice(1));
      });
      detail.getRow(1).font = { bold: true, color: { argb: 'FFFFFFFF' } };
      detail.getRow(1).fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF17365D' } };
      detail.views = [{ state: 'frozen', ySplit: 1 }];
      detail.autoFilter = { from: 'A1', to: `${String.fromCharCode(64 + (resultSheet.columnCount || 1))}${detail.rowCount}` };
    }
  } catch {
    executedBySuite.set(suite.key, { total: 0, passed: 0 });
  }
}

for (const [name, result] of jobResults) {
  const counts = executedBySuite.get(name) || { total: '', passed: '' };
  summary.addRow([name, result, counts.total, counts.passed]);
}

if (catalog.worksheets.length > 0) {
  const source = catalog.worksheets[0];
  const cases = workbook.addWorksheet('300 Test Cases');
  source.eachRow({ includeEmpty: true }, (row) => {
    const newRow = cases.addRow(row.values.slice(1));
    if (row.number === 1) {
      newRow.font = { bold: true, color: { argb: 'FFFFFFFF' } };
      newRow.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF17365D' } };
    } else {
      newRow.alignment = { vertical: 'top', wrapText: true };
    }
  });
  cases.views = [{ state: 'frozen', ySplit: 1 }];
  cases.autoFilter = { from: 'A1', to: `K${cases.rowCount}` };
}

const performancePath = inputFile('web-performance-smoke', 'performance-smoke.json');
try {
  const metrics = JSON.parse(await readFile(performancePath, 'utf8'));
  const sheet = workbook.addWorksheet('Performance Smoke');
  sheet.addRows([
    ['Metric', 'Result'],
    ['Target', metrics.target],
    ['Requests', metrics.requestCount],
    ['Concurrency', metrics.concurrency],
    ['Successful requests', metrics.successfulRequests],
    ['Failed requests', metrics.failedRequests],
    ['Total duration (ms)', metrics.totalDurationMs],
    ['Median latency (ms)', metrics.medianLatencyMs],
    ['p95 latency (ms)', metrics.p95LatencyMs],
    ['p95 limit (ms)', metrics.p95LimitMs],
    ['Scope', metrics.note],
  ]);
  sheet.getRow(1).font = { bold: true };
} catch {
  // Keep the summary workbook valid when the performance artifact is unavailable.
}

summary.getColumn(1).width = 42;
summary.getColumn(2).width = 24;
summary.getColumn(3).width = 18;
summary.getColumn(4).width = 18;
summary.views = [{ state: 'frozen', ySplit: 6 }];
summary.getRow(6).font = { bold: true, color: { argb: 'FFFFFFFF' } };
summary.getRow(6).fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF4472C4' } };
summary.addRow([]);
summary.addRow(['Interpretation', '300-case catalog entries are not execution results. Only PASS/PASSED rows backed by suite reports count as passed.']);
summary.addRow(['Deployment', 'This workflow reports deployment readiness; publishing the site remains in the separate manual GitHub Pages workflow.']);

await mkdir(path.dirname(outputPath), { recursive: true });
await workbook.xlsx.writeFile(outputPath);
console.log(`Master QA workbook: ${outputPath}`);
console.log(`Suite execution: ${JSON.stringify(Object.fromEntries(executedBySuite))}`);
console.log(`CI jobs: ${JSON.stringify(Object.fromEntries(jobResults))}`);
