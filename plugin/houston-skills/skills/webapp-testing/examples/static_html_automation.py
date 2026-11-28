from pathlib import Path

from playwright.sync_api import sync_playwright

file_url = Path('path/to/your/file.html').resolve().as_uri()
out = Path('artifacts')
out.mkdir(exist_ok=True)

with sync_playwright() as p:
    browser = p.chromium.launch(headless=True)
    page = browser.new_page(viewport={'width': 1920, 'height': 1080})

    page.goto(file_url)
    page.screenshot(path=str(out / 'static_page.png'), full_page=True)

    page.click('text=Click Me')
    page.fill('#name', 'John Doe')
    page.fill('#email', 'john@example.com')

    page.click('button[type="submit"]')
    page.wait_for_timeout(500)

    page.screenshot(path=str(out / 'after_submit.png'), full_page=True)

    browser.close()

print(f"Static HTML automation completed; screenshots in {out}")
