from __future__ import annotations

from selenium.common.exceptions import TimeoutException
from selenium.webdriver.common.by import By
from selenium.webdriver.support import expected_conditions as conditions
from selenium.webdriver.support.ui import WebDriverWait

def _enable_flutter_semantics(driver) -> None:
    WebDriverWait(driver, 45).until(
        conditions.presence_of_element_located((By.CSS_SELECTOR, "flt-glass-pane"))
    )
    placeholders = driver.find_elements(By.CSS_SELECTOR, "flt-semantics-placeholder")
    if placeholders:
        driver.execute_script("arguments[0].click();", placeholders[0])


def _text_element(driver, text: str):
    locator = (By.XPATH, f"//*[normalize-space(.)={text!r}]")
    return WebDriverWait(driver, 30).until(conditions.visibility_of_element_located(locator))


def _click_text(driver, text: str) -> None:
    locator = (
        By.XPATH,
        f"//*[@role='button' and normalize-space(.)={text!r}]",
    )
    element = WebDriverWait(driver, 30).until(
        conditions.visibility_of_element_located(locator)
    )
    driver.execute_script("arguments[0].click();", element)


def _open_login(driver, app_url: str) -> None:
    driver.get(app_url)
    _enable_flutter_semantics(driver)
    try:
        _click_text(driver, "SKIP")
        _click_text(driver, "GET STARTED")
    except TimeoutException:
        # Returning visitors go directly to login; fresh CI browser profiles see onboarding.
        _text_element(driver, "Sign in to manage your productivity")
    _text_element(driver, "Sign in to manage your productivity")


def test_onboarding_reaches_login_and_validates_empty_form(browser, app_url):
    _open_login(browser, app_url)

    _click_text(browser, "LOGIN")

    _text_element(browser, "Enter your email")
    _text_element(browser, "Password too short")


def test_signup_form_shows_required_field_validation(browser, app_url):
    _open_login(browser, app_url)
    _click_text(browser, "Sign Up")
    _text_element(browser, "Create Account")

    _click_text(browser, "SIGN UP")

    _text_element(browser, "Enter your name")
    _text_element(browser, "Enter email")
    _text_element(browser, "Password must be at least 8 characters")
