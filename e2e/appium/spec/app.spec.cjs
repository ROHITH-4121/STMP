const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { remote } = require('webdriverio');

const hasDeviceConfig = Boolean(process.env.ANDROID_APP_PATH);
const appPackage = process.env.ANDROID_APP_PACKAGE || 'com.example.smart_task_manager_pro';
let driver;
const timeout = 20000;

async function findText(text, ms = timeout) {
  const escaped = text.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
  // Flutter exposes most Text widgets through Android accessibility
  // descriptions, not UiSelector.text(). Prefer a description match, then
  // fall back to native text for platform controls and older screens.
  const descriptionElement = await driver.$(
    `android=new UiSelector().descriptionContains("${escaped}")`,
  );
  const textElement = await driver.$(`android=new UiSelector().text("${escaped}")`);
  const usesDescription = await descriptionElement.isExisting().catch(() => false);
  const element = usesDescription
    ? descriptionElement
    : textElement;
  // Flutter's auth page is a SingleChildScrollView. Validation messages can
  // push the bottom controls outside the viewport, where UiAutomator reports
  // them as present but not displayed. Scroll the native view to the target.
  try {
    await element.waitForDisplayed({ timeout: Math.min(ms, 3000) });
  } catch (_) {
    const size = await driver.getWindowSize();
    const scroller = await driver.$(
      `android=new UiScrollable(new UiSelector().scrollable(true)).scrollIntoView(new UiSelector().${usesDescription ? 'descriptionContains' : 'text'}("${escaped}"))`,
    );
    try {
      await scroller.waitForDisplayed({ timeout: Math.min(ms, 8000) });
    } catch (_) {
      // The page may be left at either end after signup/login navigation.
      // Try both directions so controls above the current scroll offset work
      // just as reliably as controls below it.
      for (let attempt = 0; attempt < 8; attempt += 1) {
        const revealLowerContent = attempt % 2 === 1;
        const startY = Math.floor(size.height * (revealLowerContent ? 0.82 : 0.22));
        const endY = Math.floor(size.height * (revealLowerContent ? 0.22 : 0.82));
        await driver.performActions([{
          type: 'pointer',
          id: 'appium-scroll-finger',
          parameters: { pointerType: 'touch' },
          actions: [
            { type: 'pointerMove', duration: 0, x: Math.floor(size.width / 2), y: startY },
            { type: 'pointerDown', button: 0 },
            { type: 'pause', duration: 120 },
            { type: 'pointerMove', duration: 450, x: Math.floor(size.width / 2), y: endY },
            { type: 'pointerUp', button: 0 },
          ],
        }]);
        await driver.releaseActions();
        if (await element.isDisplayed().catch(() => false)) break;
      }
      await element.waitForDisplayed({ timeout: Math.max(1000, ms - 3000) });
    }
  }
  return element;
}

async function clickText(text) { const el = await findText(text); await el.click(); }

async function clickAccessible(identifier, fallbackText) {
  const element = await driver.$(
    `android=new UiSelector().resourceIdMatches(".*${identifier}")`,
  );
  try {
    await element.waitForDisplayed({ timeout: 5000 });
    await element.click();
  } catch (_) {
    await clickText(fallbackText);
  }
}

async function openLogin() {
  const subtitle = 'Sign in to manage your productivity';
  // Start the activity explicitly because a fresh Appium session may attach
  // before Android has brought the Flutter activity to the foreground.
  await driver.activateApp(appPackage).catch(() => {});
  const loginSubtitle = await driver.$(
    `android=new UiSelector().descriptionContains("${subtitle}")`,
  );
  const skip = await driver.$('~SKIP');
  const start = await driver.$('~GET STARTED');
  const waitForVisible = async (element, timeoutMs) => {
    const deadline = Date.now() + timeoutMs;
    while (Date.now() < deadline) {
      if (await element.isDisplayed().catch(() => false)) return true;
      await new Promise((resolve) => setTimeout(resolve, 500));
    }
    return false;
  };

  if (await waitForVisible(loginSubtitle, 12000)) return;

  // On a fresh install, wait for onboarding controls as the splash screen
  // completes, then move through onboarding directly to login.
  if (await waitForVisible(skip, 20000)) {
    await skip.click();
  }
  if (await waitForVisible(start, 15000)) {
    await start.click();
  }

  await loginSubtitle.waitForDisplayed({ timeout: 30000 });
}

describe('Smart Task Manager Android application', function () {
  this.timeout(120000);

  async function createDriver() {
    if (!hasDeviceConfig) this.skip();
    return remote({
      hostname: new URL(process.env.APPIUM_SERVER_URL || 'http://127.0.0.1:4723').hostname,
      port: Number(new URL(process.env.APPIUM_SERVER_URL || 'http://127.0.0.1:4723').port || 4723),
      path: new URL(process.env.APPIUM_SERVER_URL || 'http://127.0.0.1:4723').pathname || '/',
      capabilities: {
        platformName: 'Android',
        'appium:automationName': 'UiAutomator2',
        'appium:deviceName': process.env.ANDROID_DEVICE_NAME || 'Android device',
        'appium:app': process.env.ANDROID_APP_PATH,
        'appium:appPackage': appPackage,
        'appium:appActivity': process.env.ANDROID_APP_ACTIVITY || '.MainActivity',
        'appium:appWaitActivity': '*',
        'appium:appWaitDuration': 60000,
        'appium:forceAppLaunch': true,
        'appium:autoGrantPermissions': true,
        'appium:adbExecTimeout': 120000,
        'appium:androidInstallTimeout': 120000,
        'appium:uiautomator2ServerInstallTimeout': 120000,
        'appium:uiautomator2ServerLaunchTimeout': 120000,
        'appium:newCommandTimeout': 180,
      },
    });
  }

  beforeEach(async function () {
    // Each test gets a fresh Appium session and app launch so validation,
    // signup navigation, and scroll position cannot leak between tests.
    if (driver) {
      await driver.terminateApp(appPackage).catch(() => {});
      await driver.deleteSession().catch(() => {});
    }
    driver = await createDriver.call(this);
  });

  afterEach(async function () {
    if (!driver || this.currentTest?.state !== 'failed') return;
    const reportDir = path.join(__dirname, '..', 'reports');
    fs.mkdirSync(reportDir, { recursive: true });
    const safeName = (this.currentTest.fullTitle() || 'appium-failure')
      .replace(/[^a-z0-9]+/gi, '-')
      .replace(/^-|-$/g, '')
      .toLowerCase();
    try {
      fs.writeFileSync(
        path.join(reportDir, `${safeName}-ui.xml`),
        await driver.getPageSource(),
      );
    } catch (error) {
      fs.writeFileSync(
        path.join(reportDir, `${safeName}-ui-error.txt`),
        String(error),
      );
    }
    try {
      await driver.saveScreenshot(path.join(reportDir, `${safeName}.png`));
    } catch (error) {
      fs.writeFileSync(
        path.join(reportDir, `${safeName}-screenshot-error.txt`),
        String(error),
      );
    }
  });

  after(async function () { if (driver) await driver.deleteSession(); });

  it('launches the Android app and renders the login screen', async function () {
    await openLogin();
    await findText('Sign in to manage your productivity');
    const size = await driver.getWindowSize();
    assert.ok(size.width > 0 && size.height > 0, 'Android should report a usable viewport');
    assert.equal(await driver.getCurrentPackage(), appPackage,
      'The Smart Task Manager app should remain in the foreground');
  });

  it('opens signup and validates required fields', async function () {
    await openLogin();
    await clickAccessible('login_signup', 'Sign Up');
    await findText('SIGN UP');
    await clickAccessible('signup_submit', 'SIGN UP');
    await findText('Enter your name');
    await findText('Enter email');
    await findText('Password must be at least 8 characters');
  });

  it('validates an empty login form', async function () {
    await openLogin();
    await clickAccessible('login_submit', 'LOGIN');
    await findText('Enter your email');
    await findText('Password too short');
  });

  const hasCredentials = Boolean(process.env.E2E_EMAIL && process.env.E2E_PASSWORD);
  (hasCredentials ? it : it.skip)('signs in, creates a task, verifies it, and deletes it', async function () {
    await openLogin();
    const inputs = await driver.$$('android.widget.EditText');
    assert.ok(inputs.length >= 2, 'Expected email and password fields');
    await inputs[0].setValue(process.env.E2E_EMAIL);
    await inputs[1].setValue(process.env.E2E_PASSWORD);
    await clickText('LOGIN');
    await findText("Today's Tasks", 45000);
    await clickText('Add Task');
    await findText('New Task');
    const title = `Appium E2E ${Date.now()}`;
    const formFields = await driver.$$('android.widget.EditText');
    assert.ok(formFields.length > 0, 'Expected a task title input');
    const titleField = formFields[0];
    await titleField.setValue(title);
    await clickText('Save');
    await findText(title, 30000);
    await clickText('Tasks');
    await findText(title, 20000);
    const search = await driver.$('android=new UiSelector().className("android.widget.EditText").instance(0)');
    await search.setValue(title);
    await findText(title);
    await clickText('Delete task');
    await driver.$(`android=new UiSelector().text("${title}")`).waitForExist({ timeout: 15000, reverse: true });
  });

});
