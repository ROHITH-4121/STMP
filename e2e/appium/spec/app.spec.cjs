const assert = require('node:assert/strict');
const { remote } = require('webdriverio');

const hasDeviceConfig = Boolean(process.env.ANDROID_APP_PATH);
let driver;
const timeout = 20000;

async function findText(text, ms = timeout) {
  const escaped = text.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
  const element = await driver.$(`android=new UiSelector().text("${escaped}")`);
  await element.waitForDisplayed({ timeout: ms });
  return element;
}

async function clickText(text) { const el = await findText(text); await el.click(); }

async function openLogin() {
  await findText('Smart Task Manager', 45000).catch(async () => {
    await findText('Skip', 3000).then(el => el.click()).catch(() => {});
  });
  await findText('Sign in to manage your productivity', 30000).catch(async () => {
    await findText('SKIP', 3000).then(el => el.click()).catch(() => {});
    await findText('GET STARTED', 3000).then(el => el.click()).catch(() => {});
  });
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
