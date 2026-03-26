#!/usr/bin/env bash

set -euo pipefail

E2E_DIR="${HOME:-/home/whipz}/.local/share/cvat-e2e"
mkdir -p "$E2E_DIR"

python3 - <<'PY2'
from pathlib import Path

root = Path.home() / '.local' / 'share' / 'cvat-e2e'
root.mkdir(parents=True, exist_ok=True)

(root / 'package.json').write_text(
    '{\n'
    '  "name": "cvat-e2e",\n'
    '  "private": true,\n'
    '  "type": "module",\n'
    '  "dependencies": {\n'
    '    "playwright-core": "^1.58.2"\n'
    '  }\n'
    '}\n',
    encoding='ascii',
)

(root / 'browser-check.mjs').write_text(
    r'''import process from 'node:process';
import { chromium } from 'playwright-core';

const baseUrl = process.env.CVAT_URL || 'http://127.0.0.1:18080/';
const executablePath = process.env.CVAT_BROWSER_EXECUTABLE || '/snap/bin/chromium';
const stepTimeoutMs = Number.parseInt(process.env.CVAT_BROWSER_STEP_TIMEOUT_MS || '15000', 10);
const ignoredConsolePatterns = [/401 \(Unauthorized\)/i, /404 \(Not Found\)/i];
const consoleErrors = [];
const serverErrors = [];
let healthOk = false;
let browser;

try {
  browser = await chromium.launch({
    headless: true,
    executablePath,
    args: ['--no-sandbox', '--disable-dev-shm-usage', '--disable-gpu'],
  });

  const page = await browser.newPage({
    ignoreHTTPSErrors: true,
    viewport: { width: 1440, height: 1024 },
  });

  page.setDefaultTimeout(stepTimeoutMs);

  page.on('console', (message) => {
    if (message.type() !== 'error') {
      return;
    }

    const text = message.text();
    if (ignoredConsolePatterns.some((pattern) => pattern.test(text))) {
      return;
    }

    consoleErrors.push(text);
  });

  page.on('response', (response) => {
    const status = response.status();
    const url = response.url();

    if (url.includes('/api/server/health/')) {
      if (status === 200) {
        healthOk = true;
      } else {
        serverErrors.push(`${status} ${url}`);
      }
      return;
    }

    if (status >= 500) {
      serverErrors.push(`${status} ${url}`);
    }
  });

  await page.goto(baseUrl, { waitUntil: 'domcontentloaded', timeout: stepTimeoutMs });
  await page.waitForURL(/\/auth\/login(?:[/?#].*)?$/, { timeout: stepTimeoutMs });
  await page.locator('#credential').waitFor({ state: 'visible', timeout: stepTimeoutMs });

  const cannotConnectText = page.getByText(/cannot connect to the server/i);
  if (await cannotConnectText.count()) {
    throw new Error('frontend still shows Cannot connect to the server');
  }

  await page.waitForFunction(
    () => Boolean(document.querySelector('a[href="/auth/register"]')),
    { timeout: stepTimeoutMs },
  );
  const registerLink = page.locator('a[href="/auth/register"]').first();
  await registerLink.click({ force: true });
  await page.waitForURL(/\/auth\/register(?:[/?#].*)?$/, { timeout: stepTimeoutMs });
  const registerInputs = page.locator('input');
  await registerInputs.first().waitFor({ state: 'visible', timeout: stepTimeoutMs });
  await registerInputs.first().fill('probe-first-name');

  await page.goBack({ waitUntil: 'domcontentloaded' });
  await page.waitForURL(/\/auth\/login(?:[/?#].*)?$/, { timeout: stepTimeoutMs });
  const credentialInput = page.locator('#credential');
  await credentialInput.waitFor({ state: 'visible', timeout: stepTimeoutMs });
  await credentialInput.fill('probe-user');
  if ((await credentialInput.inputValue()) !== 'probe-user') {
    throw new Error('login input did not accept typed text');
  }

  if (!healthOk) {
    throw new Error('browser session never observed a successful /api/server/health/ response');
  }

  if (serverErrors.length) {
    throw new Error(`server returned 5xx responses: ${serverErrors.join('; ')}`);
  }

  if (consoleErrors.length) {
    throw new Error(`unexpected console errors: ${consoleErrors.join('; ')}`);
  }

  console.log(JSON.stringify({
    ok: true,
    finalUrl: page.url(),
    observedHealth: healthOk,
    serverErrors,
    consoleErrors,
  }));
} catch (error) {
  const message = error instanceof Error ? error.message : String(error);
  console.error(JSON.stringify({
    ok: false,
    error: message,
    healthOk,
    serverErrors,
    consoleErrors,
  }));
  process.exitCode = 1;
} finally {
  if (browser) {
    await browser.close();
  }
}
''',
    encoding='utf-8',
)
PY2

if [[ ! -d "$E2E_DIR/node_modules/playwright-core" ]]; then
  npm install --prefix "$E2E_DIR" --no-audit --no-fund --silent
fi
