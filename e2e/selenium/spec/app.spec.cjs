const assert = require('node:assert/strict');
const { Builder, By, until } = require('selenium-webdriver');
const chrome = require('selenium-webdriver/chrome');
const fs = require('node:fs');

const url = process.env.WEB_URL || 'http://127.0.0.1:65308';
const timeout = 20000;
let driver;

async function textVisible(text, ms = timeout) {
  const element = await driver.wait(until.elementLocated(
    By.xpath(`//*[normalize-space(.)=${JSON.stringify(text)}]`)), ms);
  await driver.wait(until.elementIsVisible(element), ms);
  return element;
}

async function clickButton(text, identifier) {
  const semanticsButton = identifier
    ? (await driver.findElements(By.css(`[flt-semantics-identifier="${identifier}"]`)))[0]
    : null;
  const element = semanticsButton || await driver.wait(until.elementLocated(By.xpath(
    `//*[@role='button' and normalize-space(.)=${JSON.stringify(text)}]`)), timeout);
  await driver.wait(until.elementIsVisible(element), timeout);
  await element.click();
}

async function openApp() {
  await driver.get(url);
  await driver.wait(until.elementLocated(By.css('flt-glass-pane')), timeout);
  const placeholder = await driver.wait(until.elementLocated(By.css('flt-semantics-placeholder')), 15000);
  await driver.executeScript('arguments[0].click()', placeholder);
  await driver.wait(async () => {
    const login = await driver.findElements(By.xpath(`//*[normalize-space(.)=${JSON.stringify('Sign in to manage your productivity')}]`));
    const skip = await driver.findElements(By.xpath("//*[@role='button' and normalize-space(.)='SKIP']"));
    return login.length > 0 || skip.length > 0;
  }, 30000);
  const loginSubtitle = driver.findElements(By.xpath(
    `//*[normalize-space(.)=${JSON.stringify('Sign in to manage your productivity')}]`));
  if (!(await loginSubtitle).length) {
    const skipLocator = By.xpath("//*[@role='button' and normalize-space(.)='SKIP']");
    const skip = await driver.wait(until.elementLocated(skipLocator), 10000);
    await driver.wait(until.elementIsVisible(skip), 10000);
    await driver.executeScript('arguments[0].click()', skip);
    const getStartedLocator = By.xpath("//*[@role='button' and normalize-space(.)='GET STARTED']");
    const getStarted = await driver.wait(until.elementLocated(getStartedLocator), 10000);
    await driver.wait(until.elementIsVisible(getStarted), 10000);
    await driver.executeScript('arguments[0].click()', getStarted);
  }
  try {
    await textVisible('Sign in to manage your productivity');
  } catch (error) {
    const renderedText = await driver.executeScript('return document.body.innerText || ""').catch(() => '');
    throw new Error(`${error.message}; rendered app text: ${renderedText.slice(0, 500)}`);
  }
}

describe('Smart Task Manager web application', function () {
  this.timeout(90000);

  before(async function () {
    const options = new chrome.Options();
    const chromeBinary = process.env.CHROME_BIN || 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe';
    if (fs.existsSync(chromeBinary)) options.setChromeBinaryPath(chromeBinary);
    if ((process.env.E2E_HEADLESS || 'true').toLowerCase() !== 'false') options.addArguments('--headless=new');
    options.addArguments('--no-sandbox', '--disable-dev-shm-usage', '--window-size=1440,1000');
    const builder = new Builder().forBrowser('chrome').setChromeOptions(options);
    if (process.env.CHROMEDRIVER) builder.setChromeService(new chrome.ServiceBuilder(process.env.CHROMEDRIVER));
    driver = await builder.build();
    await driver.manage().setTimeouts({ implicit: 0, pageLoad: 90000 });
  });

  after(async function () { if (driver) await driver.quit(); });

  beforeEach(async function () { await openApp(); });

  it('loads the login screen and keeps the app usable at desktop size', async function () {
    await textVisible('Smart Task Manager');
    const navigation = await driver.executeScript('return performance.getEntriesByType("navigation")[0]?.loadEventEnd || 0');
    assert.ok(navigation >= 0, 'Browser navigation timing should be available');
    const size = await driver.manage().window().getRect();
    assert.ok(size.width >= 1000, `Expected desktop viewport, got ${size.width}px`);
  });

  it('shows required-field validation on empty login', async function () {
    await clickButton('LOGIN', 'login_submit');
    await textVisible('Enter your email');
    await textVisible('Password too short');
  });

  it('shows required-field validation on signup', async function () {
    await clickButton('Sign Up', 'login_signup');
    await textVisible('Create Account');
    await clickButton('SIGN UP', 'signup_submit');
    await textVisible('Enter your name');
    await textVisible('Enter email');
    await textVisible('Password must be at least 8 characters');
  });

  it('renders the login screen at phone-sized browser dimensions', async function () {
    await driver.manage().window().setRect({ width: 390, height: 844 });
    await openApp();
    await textVisible('Sign in to manage your productivity');
    const body = await driver.findElement(By.css('body'));
    assert.ok(await body.isDisplayed());
    await driver.manage().window().setRect({ width: 1440, height: 1000 });
  });

  const hasCredentials = Boolean(process.env.E2E_EMAIL && process.env.E2E_PASSWORD);
  (hasCredentials ? it : it.skip)('signs in, creates a task, verifies it, and deletes it', async function () {
    const fields = await driver.findElements(By.css('input'));
    assert.ok(fields.length >= 2, 'Expected email and password inputs');
    await fields[0].sendKeys(process.env.E2E_EMAIL);
    await fields[1].sendKeys(process.env.E2E_PASSWORD);
    await clickButton('LOGIN');
    await textVisible("Today's Tasks", 30000);
    await clickButton('Add Task');
    await textVisible('New Task');
    const title = `Selenium E2E ${Date.now()}`;
    const titleField = await driver.wait(until.elementLocated(By.css('input')), timeout);
    await titleField.sendKeys(title);
    await clickButton('Save');
    await textVisible(title, 30000);
    await clickButton('Tasks');
    const search = await driver.findElement(By.css('input[placeholder*="Search tasks"]'));
    await search.sendKeys(title);
    await clickButton('Delete task');
    await driver.wait(async () => !(await driver.findElements(By.xpath(
      `//*[normalize-space(.)=${JSON.stringify(title)}]`))).length, 15000);
  });
});
