// Usage: backend on :8000, web build served on :8080 (see docs/TESTING_GUIDE.md). Screenshots go to the cwd.
const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 1200, height: 900 } });
  await p.goto('http://localhost:8000/admin/');
  await p.fill('input[name=email]', 'admin@example.org');
  await p.fill('input[name=password]', 'admin-password-123');
  await p.click('text=Zaloguj');
  await p.waitForSelector('text=Źródła danych');
  await p.waitForTimeout(800);
  await p.screenshot({ path: 'admin-providers.png' });
  await p.click('nav >> text=Import cen');
  await p.setInputFiles('input[type=file]', require('path').resolve(__dirname, '../../data/imports/example_offers.csv'));
  await p.click('text=Importuj');
  await p.waitForTimeout(1500);
  console.log((await p.textContent('#impres')).slice(0, 300));
  await p.click('nav >> text=Moderacja');
  await p.waitForTimeout(1000);
  await p.screenshot({ path: 'admin-moderation.png' });
  await b.close();
})().catch(e => { console.error('FAILED', e.message); process.exit(1); });
