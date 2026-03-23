import os
import pytest
from selenium import webdriver
from selenium.webdriver.common.by import By
from selenium.webdriver.firefox.options import Options
from selenium.webdriver.firefox.service import Service
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC

APP_URL   = os.environ.get("APP_URL",   "http://localhost:5000")
TEST_USER = os.environ.get("TEST_USER", "testuser")
TEST_PASS = os.environ.get("TEST_PASS", "test1234")


@pytest.fixture(scope="module")
def driver():
    options = Options()
    options.add_argument("--headless")
    drv = webdriver.Firefox(
        service=Service("/usr/bin/geckodriver"),
        options=options
    )
    drv.implicitly_wait(5)
    yield drv
    drv.quit()


def test_homepage_loads(driver):
    driver.get(APP_URL)
    assert "GRB Music" in driver.page_source
    cards = driver.find_elements(By.CSS_SELECTOR, ".album-card")
    assert len(cards) > 0


def test_login_success(driver):
    driver.get(f"{APP_URL}/logout")
    driver.get(f"{APP_URL}/login")
    driver.find_element(By.CSS_SELECTOR, "input[name='username']").send_keys(TEST_USER)
    driver.find_element(By.CSS_SELECTOR, "input[name='password']").send_keys(TEST_PASS)
    driver.find_element(By.CSS_SELECTOR, ".auth-form button[type='submit']").click()
    WebDriverWait(driver, 10).until(EC.presence_of_element_located((By.CSS_SELECTOR, ".logo")))
    assert driver.current_url.rstrip("/") == APP_URL.rstrip("/")
