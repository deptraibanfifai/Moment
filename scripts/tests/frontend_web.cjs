// Run from the project root with the local demo running on port 5173.
const { chromium } = require('playwright-core');
const assert = require('node:assert/strict');
const path = require('node:path');

async function check() {
  const browser = await chromium.launch({
    channel: 'chrome',
    args: ['--use-fake-device-for-media-stream', '--use-fake-ui-for-media-stream',
      '--use-angle=swiftshader', '--enable-unsafe-swiftshader'],
  });
  const page = await browser.newPage({
    viewport: { width: 1440, height: 900 },
    reducedMotion: 'reduce',
  });
  page.setDefaultTimeout(90000);
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  page.on('console', m => {
    if (m.type() === 'error' || /overflowed|EXCEPTION CAUGHT/.test(m.text())) errors.push(m.text());
  });
  const button = name => page.getByRole('button', {name, exact: true});
  // Flutter paints to canvas. Its scrollable semantics layer may cover the
  // labels, so locate by accessibility name and tap the painted position.
  async function activate(name) {
    const item = button(name);
    await item.waitFor();
    const box = await item.boundingBox();
    assert.ok(box, name);
    await page.mouse.click(box.x + box.width / 2, box.y + box.height / 2);
  }
  try {
    await page.goto('http://localhost:5173/');
    await page.locator('flt-semantics-placeholder').first().evaluate(node => node.click());
    await activate('Trải nghiệm Demo');
    await page.waitForURL('**/camera');
    const [chooser] = await Promise.all([
      page.waitForEvent('filechooser'),
      button('Thư viện ảnh').click(),
    ]);
    await chooser.setFiles(path.resolve('frontend/assets/photos/1.webp'));
    await page.waitForURL('**/editor');
    await activate('Xoay');
    await activate('Tiếp tục');
    await page.waitForURL('**/send');
    await activate('Chọn tất cả');
    await activate('Gửi cho 8 bạn');
    await page.waitForURL('**/history');
    await activate('Đã gửi');
    await page.waitForURL('**/history?mode=sent');
    assert.deepEqual(errors, []);
    console.log('PASS gallery, editor, send and sent history');
  } finally {
    await browser.close();
  }
}

check().catch(error => {
  console.error(error.message);
  process.exitCode = 1;
});
