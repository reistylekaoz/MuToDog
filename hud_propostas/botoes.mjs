// Fotos dos 3 temas de botao (botoes.html?t=1..3) -> botoes-1.png .. botoes-3.png (1280x720, em 2x)
import { createRequire } from 'module';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');
const aqui = path.dirname(new URL(import.meta.url).pathname);
const nav = await chromium.launch();
const page = await nav.newPage({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: 2 });
page.on('pageerror', e => console.log('[pageerror]', e.message));
for (const t of [1, 2, 3]) {
  await page.goto('file://' + path.join(aqui, 'botoes.html') + '?t=' + t);
  await page.waitForLoadState('networkidle');
  await page.evaluate(() => document.fonts.ready);
  await page.screenshot({ path: path.join(aqui, `botoes-${t}.png`) });
  console.log('ok', t);
}
await nav.close();
