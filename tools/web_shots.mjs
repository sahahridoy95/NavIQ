// Screenshots of the desktop app's page in headless Chromium, for the README.
import { chromium } from 'playwright';
import { mkdirSync } from 'node:fs';

mkdirSync('docs/screenshots', { recursive: true });
const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const page = await browser.newPage({ viewport: { width: 1280, height: 760 } });
const errors = [];
page.on('pageerror', e => errors.push(e.message));
await page.goto('http://localhost:8000/');
const shot = async name => {
  await page.waitForTimeout(12000);
  await page.screenshot({ path: `docs/screenshots/${name}.png` });
};
await shot('pc-map');
await page.check('[data-layer=satellite]');
await shot('pc-satellite');
await page.uncheck('[data-layer=satellite]');
await page.click('#chips button[title="হাসপাতাল"]');
await shot('pc-nearby');
await browser.close();
if (errors.length) { console.error(errors); process.exit(1); }
