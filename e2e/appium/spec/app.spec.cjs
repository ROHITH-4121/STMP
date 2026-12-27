const assert = require('node:assert/strict');
const { remote } = require('webdriverio');

const hasDeviceConfig = Boolean(process.env.ANDROID_APP_PATH);
let driver;
const timeout = 20000;

async function findText(text, ms = timeout) {
  const escaped = text.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
  const element = await driver.$(`android=new UiSelector().text("${escaped}")`);
  // Flutter's auth page is a SingleChildScrollView. Validation messages can
  // push the bottom controls outside the viewport, where UiAutomator reports
  // them as present but not displayed. Scroll the native view to the target.
  try {
    await element.waitForDisplayed({ timeout: Math.min(ms, 3000) });
  } catch (_) {
    const size = await driver.getWindowSize();
    const scroller = await driver.$(
      `android=new UiScrollable(new UiSelector().scrollable(true)).scrollIntoView(new UiSelector().text("${escaped}"))`,
    );
    try {
      await scroller.waitForDisplayed({ timeout: Math.min(ms, 8000) });
    } catch (_) {
      for (let attempt = 0; attempt < 4; attempt += 1) {
        await driver.execute('mobile: scrollGesture', {
          left: 0,
          top: Math.floor(size.height * 0.2),
          width: size.width,
          height: Math.floor(size.height * 0.65),
          direction: 'down',
          percent: 0.65,
        });
        if (await element.isDisplayed().catch(() => false)) break;
      }
      await element.waitForDisplayed({ timeout: Math.max(1000, ms - 3000) });
    }
  }
  return element;
}

async function clickText(text) { const el = await findText(text); await el.click(); }

async function openLogin() {
  const subtitle = 'Sign in to manage your productivity';
  const loginSubtitle = await driver.$(`android=new UiSelector().text("${subtitle}")`);
  if (await loginSubtitle.waitForExist({ timeout: 7000 }).then(() => true).catch(() => false)) {
    await findText(subtitle, 15000);
    return;
  }

  // The signup validation test leaves the app on SignupScreen. Return to the
  // login screen before the next test instead of treating that page as a fresh
  // onboarding flow.
  const signupHeading = await driver.$('android=new UiSelector().text("SIGN UP")');
  if (await signupHeading.isExisting().catch(() => false)) {
    await driver.back();
    await findText(subtitle, 15000);
    return;
  }

  // New installs show onboarding. Skip jumps to its final page; GET STARTED
  // then opens the login screen. Use short probes so a failed route is clear.
  const skip = await driver.$('android=new UiSelector().text("SKIP")');
  if (await skip.waitForDisplayed({ timeout: 12000 }).then(() => true).catch(() => false)) {
    await skip.click();
  }
  const start = await driver.$('android=new UiSelector().text("GET STARTED")');
  if (await start.waitForDisplayed({ timeout: 10000 }).then(() => true).catch(() => false)) {
    await start.click();
  }

  // Give the splash/onboarding route time to settle, then fail with the
  // expected screen instead of silently continuing from an unrelated page.
  await findText(subtitle, 45000);
}

describe('Smart Task Manager Android application', function () {
  this.timeout(120000);

  before(async function () {
    if (!hasDeviceConfig) this.skip();
    driver = await remote({
      hostname: new URL(process.env.APPIUM_SERVER_URL || 'http://127.0.0.1:4723').hostname,
      port: Number(new URL(process.env.APPIUM_SERVER_URL || 'http://127.0.0.1:4723').port || 4723),
      path: new URL(process.env.APPIUM_SERVER_URL || 'http://127.0.0.1:4723').pathname || '/',
      capabilities: {
        platformName: 'Android',
        'appium:automationName': 'UiAutomator2',
        'appium:deviceName': process.env.ANDROID_DEVICE_NAME || 'Android device',
        'appium:app': process.env.ANDROID_APP_PATH,
        'appium:appPackage': process.env.ANDROID_APP_PACKAGE || 'com.example.smart_task_manager_pro',
        'appium:appActivity': process.env.ANDROID_APP_ACTIVITY || '.MainActivity',
        'appium:autoGrantPermissions': true,
        'appium:adbExecTimeout': 120000,
        'appium:androidInstallTimeout': 120000,
        'appium:uiautomator2ServerInstallTimeout': 120000,
        'appium:uiautomator2ServerLaunchTimeout': 120000,
        'appium:newCommandTimeout': 180,
      },
    });
  });

  after(async function () { if (driver) await driver.deleteSession(); });

  it('launches the Android app and renders the login screen', async function () {
    await openLogin();
    await findText('Sign in to manage your productivity');
  });

  it('validates an empty login form', async function () {
    await openLogin();
    await clickText('LOGIN');
    await findText('Enter your email');
    await findText('Password too short');
  });

  it('opens signup and validates required fields', async function () {
    await openLogin();
    await clickText('Sign Up');
    await findText('SIGN UP');
    await clickText('SIGN UP');
    await findText('Enter your name');
    await findText('Enter email');
    await findText('Password must be at least 8 characters');
    // Leave the shared driver on login for the viewport test that follows.
    await driver.back();
    await findText('Sign in to manage your productivity', 15000);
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

  it('checks device dimensions and displays the app within the screen', async function () {
    await openLogin();
    const size = await driver.getWindowSize();
    assert.ok(size.width > 0 && size.height > 0, 'Android should report a usable viewport');
    await findText('LOGIN');
  });
});
