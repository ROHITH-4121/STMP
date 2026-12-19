from __future__ import annotations

import functools
import http.server
import socket
import threading
from pathlib import Path
from collections.abc import Iterator

import pytest
from selenium import webdriver


PROJECT_ROOT = Path(__file__).resolve().parents[2]
WEB_BUILD = PROJECT_ROOT / "build" / "web"


class QuietStaticHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, format: str, *args: object) -> None:
        pass


@pytest.fixture(scope="session")
def app_url() -> Iterator[str]:
    if not (WEB_BUILD / "index.html").is_file():
        pytest.fail("Flutter web build is missing; build it before running Selenium tests.")

    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]

    handler = functools.partial(QuietStaticHandler, directory=str(WEB_BUILD))
    server = http.server.ThreadingHTTPServer(("127.0.0.1", port), handler)
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    try:
        yield f"http://127.0.0.1:{port}/"
    finally:
        server.shutdown()
        server.server_close()
        thread.join(timeout=5)


@pytest.fixture
def browser() -> Iterator[webdriver.Chrome]:
    options = webdriver.ChromeOptions()
    options.add_argument("--headless=new")
    options.add_argument("--no-sandbox")
    options.add_argument("--disable-dev-shm-usage")
    options.add_argument("--window-size=1440,1000")
    options.add_argument("--disable-notifications")
    driver = webdriver.Chrome(options=options)
    driver.set_page_load_timeout(90)
    yield driver
    driver.quit()


def pytest_configure(config: pytest.Config) -> None:
    metadata = getattr(config, "_metadata", None)
    if metadata is not None:
        metadata["Application"] = "Smart Task Manager Pro"
        metadata["Test suite"] = "Flutter Web Selenium E2E"


def pytest_html_report_title(report: object) -> None:
    report.title = "Smart Task Manager Pro - Selenium Web E2E Report"
