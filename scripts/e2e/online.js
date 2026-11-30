// Offline flow (backend may be stopped) + online part: price update and exact online planning (backend on :8000).
// End-to-end MVP flow against the real backend (demo data). Screenshots: e2e/*.png
const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  const ctx = await b.newContext({ viewport: { width: 412, height: 915 }, deviceScaleFactor: 2, locale: 'de-DE' });
  const p = await ctx.newPage();
  const errors = [];
  p.on('console', m => { if (m.type() === 'error') errors.push(m.text().slice(0, 200)); });
  const btn = (name) => p.getByRole('button', { name, exact: true });
  const next = async (shot) => { if (shot) await p.screenshot({ path: shot }); await btn('Dalej').click(); await p.waitForTimeout(700); };
  await p.goto('http://localhost:8080');
  await btn('Dalej').waitFor({ timeout: 20000 });           // unsupported device locale → Polish
  await next('01-language.png');
  await p.getByRole('button', { name: /^Biedronka/ }).click();
  await p.getByRole('button', { name: /^Lidl\b/ }).first().click();
  await p.getByRole('button', { name: /^Dino/ }).click();        // a store without price data
  await next('02-stores.png');
  await next('03-members.png');
  await next('04-meals.png');
  await next('05-days.png');
  await p.getByRole('button', { name: /Kuchenka elektryczna/ }).click();
  await p.getByRole('button', { name: /^Piekarnik/ }).click();
  await next('06-kitchen.png');
  await next('07-diet.png');
  await next('08-style.png');
  await next('09-calories.png');
  await next('10-allergies.png');
  await next('11-dislikes.png');
  await next('12-pantry.png');
  await p.getByRole('button', { name: /Lidl Plus/ }).click();
  await next('13-loyalty.png');
  await next('14-budget.png');
  await p.screenshot({ path: '15-summary.png' });
  await btn('Ułóż menu').click();
  await p.waitForTimeout(800);
  await p.screenshot({ path: '16-generating.png' });
  await btn('Zobacz menu').waitFor({ timeout: 40000 });
  await p.screenshot({ path: '17-generated.png' });
  await btn('Zobacz menu').click();
  await p.waitForTimeout(1500);
  await p.screenshot({ path: '18-menu.png' });
  // open first recipe card
  await p.getByRole('button', { name: /^OBIAD/ }).first().click();
  await p.waitForTimeout(2500);
  await p.screenshot({ path: '19-recipe.png' });
  await p.mouse.wheel(0, 1400); await p.waitForTimeout(800);
  await p.screenshot({ path: '19b-recipe-scrolled.png' });
  await p.getByRole('button', { name: /Wstecz|Back/ }).first().click(); await p.waitForTimeout(1200);
  const nav = (name) => p.getByRole('tab', { name: new RegExp('^' + name) }).or(p.getByRole('button', { name: new RegExp('^' + name + '$') })).first();
  await nav('Zakupy').click();
  await p.waitForTimeout(2000);
  await p.screenshot({ path: '20-shopping.png' });
  const boxes = p.getByRole('checkbox');
  const n = await boxes.count();
  for (let i = 0; i < Math.min(3, n); i++) { await boxes.nth(i).click(); await p.waitForTimeout(400); }
  await p.screenshot({ path: '21-checked.png' });
  await p.getByRole('button', { name: /Dodaj kupione do zapasów/ }).click();
  await p.waitForTimeout(1500);
  await nav('Zapasy').click();
  await p.waitForTimeout(1500);
  await p.screenshot({ path: '22-pantry.png' });
  await nav('Promocje').click();
  await p.waitForTimeout(1500);
  await p.screenshot({ path: '23-promotions.png' });
  // ---- online part: update prices + exact online planning
  await nav('Profil').click();
  await p.waitForTimeout(1200);
  await p.getByRole('button', { name: /Aktualizuj ceny/ }).click();
  await p.waitForTimeout(4000);
  await p.screenshot({ path: '30-prices-updated.png' });
  await p.screenshot({ path: '30-prices-updated.png' });
  await p.getByRole('switch', { name: /Dokładniejszy plan online/ }).or(p.getByRole('checkbox', { name: /Dokładniejszy plan online/ })).first().click();
  await p.waitForTimeout(500);
  await p.screenshot({ path: '31-exact-online.png' });
  await nav('Menu').click();
  await p.waitForTimeout(800);
  await p.getByRole('button', { name: 'Ułóż od nowa' }).click();
  await btn('Zobacz menu').waitFor({ timeout: 60000 });
  await btn('Zobacz menu').click();
  await p.waitForTimeout(1500);
  await p.screenshot({ path: '32-menu-online.png' });
  const exact = await p.getByText(/Plan z dokładnego solvera/).count();
  const local = await p.getByText(/Obliczono na telefonie/).count();
  console.log('online plan source: exact=', exact, 'local=', local);
  console.log('checkboxes:', n, 'console errors:', errors.length, errors.slice(0, 5));
  await b.close();
})().catch(e => { console.error('FAILED', e.message); process.exit(1); });
