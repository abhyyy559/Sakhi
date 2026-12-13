// Run after npm run vercel-build. Set CHROME_PATH for an existing Chromium.
const assert = require('node:assert/strict');
const {createServer} = require('node:http');
const {readFile} = require('node:fs/promises');
const {join, sep} = require('node:path');
const {test} = require('node:test');
const {chromium} = require('playwright');

const root = join(__dirname, '..', 'public');
const types = {html:'text/html', js:'text/javascript', css:'text/css', png:'image/png', webp:'image/webp',ttf:'font/ttf'};

test('responsive pages, motion controls, phase slider, keyboard and dark theme', async t => {
  const server = createServer(async (req,res) => {
    try {
      const path = decodeURIComponent(new URL(req.url, 'http://localhost').pathname);
      const file = join(root, path === '/' ? 'index.html' : path);
      if (!file.startsWith(root + sep)) throw Error();
      const body = await readFile(file);
      res.setHeader('content-type', types[file.split('.').pop()] || 'application/octet-stream');
      res.end(body);
    } catch {
      res.writeHead(404).end();
    }
  });
  await new Promise(resolve => server.listen(0,'127.0.0.1',resolve));
  t.after(() => server.close());
  const origin = 'http://127.0.0.1:' + server.address().port;
  const browser = await chromium.launch({
    executablePath: process.env.CHROME_PATH || undefined,
    args: ['--enable-unsafe-swiftshader'],
  });
  t.after(() => browser.close());
  const errors = [];
  for (const width of [1440, 390, 768, 320]) {
    const small = width < 960;
    const height = width > 900 ? 940 : 844;
    const page = await browser.newPage({viewport:{width, height}, reducedMotion: small ? 'reduce' : 'no-preference'});
    page.setDefaultTimeout(15000);
    page.on('pageerror', err => errors.push(err.message));
    page.on('response', res => {
      if (res.status() >= 400 && res.url().startsWith(origin)) errors.push(res.url());
    });
    await page.route('**/*',r => r.request().url().startsWith(origin) ? r.continue() : r.abort());
    await page.goto(origin);
    await page.evaluate(() => document.fonts.ready);
    if (process.env.PREVIEW_DIR) {
      await page.evaluate(() => Promise.all(document.getAnimations().map(a => a.finished)));
      await page.screenshot({path:join(process.env.PREVIEW_DIR, 'home-' + width + '.png')});
    }
    const noOverflow = async () => {
      const size = await page.evaluate(() => [document.documentElement.scrollWidth,window.innerWidth]);
      assert.ok(size[0] <= size[1]+1, page.url() + ' at ' + width + ' overflows: ' + size);
    };
    await noOverflow();
    assert.ok(await page.locator('.download').evaluate(el => el.getBoundingClientRect().bottom < innerHeight));
    assert.ok(await page.locator('.model').evaluate(el => el.getBoundingClientRect().top < innerHeight));
    assert.equal(await page.locator('.intro p').count(),1);
    assert.equal(await page.locator('details[open]').count(),0);
    if (!small && await page.isVisible('#cyclePlay')) {
      assert.equal(await page.getAttribute('#cyclePlay', 'aria-pressed'), 'true');
      await page.click('#cyclePlay');
      assert.equal(await page.getAttribute('#cyclePlay', 'aria-pressed'), 'false');
    }
    await page.click('[data-play]');
    assert.equal(await page.isVisible('dialog[open]'),true);
    if (small) assert.equal(await page.textContent('[data-pause]'),'Play');
    else await page.click('[data-pause]');
    await page.keyboard.press('ArrowRight');
    assert.equal(await page.textContent('#scene-title'),'Today');
    await page.keyboard.press('Escape');
    assert.equal(await page.isVisible('dialog'),false);
    if (small) {
      await page.click('[data-menu-toggle]');
      await page.click('.nav-list a[href="#app"]');
      assert.equal(await page.getAttribute('[data-menu-toggle]','aria-expanded'),'false');
    }
    for (const name of ['home','log','insights','learn','partner']) {
      await page.click('[data-screen="'+name+'"]');
      await page.locator('#screen').evaluate(img => img.decode());
      assert.equal(await page.getAttribute('#screen','src'),'assets/screens/'+name+'.png');
    }
    await page.click('[data-story-step="3"]');
    assert.equal(await page.textContent('#cycleDayLabel'),'Day 22');
    assert.equal(await page.getAttribute('[data-story-step="3"]','aria-current'),'step');
    assert.equal(await page.isVisible('#cycle-notes'),false);
    await page.click('#about-cycle');
    assert.equal(await page.isVisible('#cycle-notes'),true);
    await page.click('#about-cycle');
    await page.focus('#cycleDay');
    await page.keyboard.press('Home');
    assert.equal(await page.textContent('#cycleDayLabel'),'Day 1');
    assert.match(await page.getAttribute('#cycleDay', 'aria-valuetext'),/Menstrual/);
    if (small) assert.equal(await page.isVisible('#cyclePlay'),false);
    if (await page.isVisible('#cyclePlay')) {
      await page.click('#cyclePlay');
      await page.waitForFunction(() => Number(document.querySelector('#cycleDay').value) >= 2);
      await page.click('#cyclePlay');
    }
    await page.click('summary');
    assert.equal(await page.locator('details[open]').count(),1);
    assert.equal(await page.getAttribute('html','data-theme'),'dark');
    await page.click('[data-theme-toggle]');
    await page.waitForSelector('html[data-theme=light]:not([data-theme-vt])');
    await noOverflow();
    await page.click('[data-theme-toggle]');
    await page.waitForSelector('html[data-theme=dark]:not([data-theme-vt])');
    for (const path of ['apk.html','architecture.html','changelog.html','docs-html/README.html']) {
      await page.goto(origin + '/' + path);
      await page.evaluate(() => document.fonts.ready);
      if (small) {
        await page.click('[data-menu-toggle]');
        await page.locator('.nav-menu a').first().waitFor({state:'visible'});
        await page.keyboard.press('Escape');
        assert.equal(await page.getAttribute('[data-menu-toggle]','aria-expanded'),'false');
        if (path.includes('README')) {
          await page.click('[data-docs-toggle]');
          assert.equal(await page.isVisible('.docs-sidebar'), true);
          await page.keyboard.press('Escape');
          assert.equal(await page.isVisible('.docs-sidebar'), false);
        }
      }
      assert.equal(await page.getAttribute('html','data-theme'),'dark');
      await noOverflow();
    }
    await page.close();
  }
  assert.deepEqual(errors,[]);
});
