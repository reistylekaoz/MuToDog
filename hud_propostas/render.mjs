// Foto de cada proposta de HUD: node render.mjs [arquivo.html ...] -> <nome>.png (1280x720, em 2x)
import { createRequire } from 'module';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');
const aqui = path.dirname(new URL(import.meta.url).pathname);
const lista = process.argv.slice(2).length ? process.argv.slice(2) : ['1-vidro.html', '2-acao.html', '3-remaster.html'];
const nav = await chromium.launch();
const page = await nav.newPage({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: 2 });
page.on('pageerror', e => console.log('[pageerror]', e.message));
for (const f of lista) {
  await page.goto('file://' + path.join(aqui, f));
  await page.waitForLoadState('networkidle');
  await page.evaluate(() => document.fonts.ready);
  await page.screenshot({ path: path.join(aqui, f.replace('.html', '.png')) });
  console.log('ok', f);
}
await nav.close();
