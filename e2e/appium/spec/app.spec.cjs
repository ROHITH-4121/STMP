const assert = require('node:assert/strict');
const { remote } = require('webdriverio');

const hasDeviceConfig = Boolean(process.env.ANDROID_APP_PATH);
const appPackage = process.env.ANDROID_APP_PACKAGE || 'com.example.smart_task_manager_pro';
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
  // Restart the Android process before every test so navigation and scroll
  // state from a previous screen (especially signup validation) cannot leak.
  await driver.terminateApp(appPackage).catch(() => {});
  await driver.activateApp(appPackage);

  const loginSubtitle = await driver.$(`android=new UiSelector().text("${subtitle}")`);
  if (await loginSubtitle.waitForDisplayed({ timeout: 20000 }).then(() => true).catch(() => false)) {
    return;
  }

  // New installs show onboarding. Skip jumps to its final page; GET STARTED
  // then opens the login screen.
  const skip = await driver.$('android=new UiSelector().text("SKIP")');
  if (await skip.waitForDisplayed({ timeout: 20000 }).then(() => true).catch(() => false)) {
    await skip.click();
  }
  const start = await driver.$('android=new UiSelector().text("GET STARTED")');
  if (await start.waitForDisplayed({ timeout: 15000 }).then(() => true).catch(() => false)) {
    await start.click();
  }

  // Give the splash/onboarding route time to settle, then fail with the
  // expected screen instead of silently continuing from an unrelated page.
    await findText(subtitle, 30000);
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
        'appium:appPackage': appPackage,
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

  it('opens signup and validates required fields', async function () {
    await clickAccessible('login_signup', 'Sign Up');
    await findText('SIGN UP');
    await clickAccessible('signup_submit', 'SIGN UP');
    await findText('Enter your name');
    await findText('Enter email');
    await findText('Password must be at least 8 characters');
    await driver.back();
    await findText('Sign in to manage your productivity', 15000);
  });

  it('validates an empty login form', async function () {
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

  it('checks device dimensions and displays the app within the screen', async function () {
    const size = await driver.getWindowSize();
    assert.ok(size.width > 0 && size.height > 0, 'Android should report a usable viewport');
    assert.equal(
      await driver.getCurrentPackage(),
      appPackage,
      'The Smart Task Manager app should remain in the foreground',
    );
  });
});
