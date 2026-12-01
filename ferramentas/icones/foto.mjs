// node foto.mjs <arquivo.html> <saida.png> [largura]: foto da pagina inteira
import { createRequire } from 'module';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');
const [, , arq, saida, larg = '1180'] = process.argv;
const nav = await chromium.launch();
const page = await nav.newPage({ viewport: { width: +larg, height: 800 }, deviceScaleFactor: 1 });
page.on('pageerror', e => console.log('[pageerror]', e.message));
await page.goto('file://' + arq);
await page.waitForLoadState('networkidle');
await page.evaluate(() => document.fonts.ready);
await page.screenshot({ path: saida, fullPage: true });
await nav.close();
