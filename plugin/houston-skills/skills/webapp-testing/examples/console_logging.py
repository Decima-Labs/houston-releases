from pathlib import Path

from playwright.sync_api import sync_playwright

url = 'http://localhost:5173'
out = Path('artifacts')
out.mkdir(exist_ok=True)

console_logs = []

with sync_playwright() as p:
    browser = p.chromium.launch(headless=True)
    page = browser.new_page(viewport={'width': 1920, 'height': 1080})

    def handle_console_message(msg):
        console_logs.append(f"[{msg.type}] {msg.text}")
        print(f"Console: [{msg.type}] {msg.text}")

    page.on("console", handle_console_message)

    page.goto(url)
    page.wait_for_load_state('networkidle')

    page.click('text=Dashboard')
    page.wait_for_timeout(1000)

    browser.close()

log = out / 'console.log'
log.write_text('\n'.join(console_logs))

print(f"\nCaptured {len(console_logs)} console messages")
print(f"Logs saved to: {log}")
