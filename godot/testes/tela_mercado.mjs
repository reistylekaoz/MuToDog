// Fotos do mercado e do horario dos eventos (10/11): ?mercado_teste=1 Mercado, 2 escolher a moeda, 3 eventos (H), 4 F10.
// Sem servidor: fita "cidade" + ?mercado_teste= (jogo.gd _teste_mercado_foto).
// Uso: node testes/tela_mercado.mjs <pasta> [export, padrao build/web]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');

const pasta = process.argv[2] || '/tmp/mu-mercado';
const web = process.argv[3] || path.join(path.dirname(new URL(import.meta.url).pathname), '..', 'build', 'web');
fs.mkdirSync(pasta, { recursive: true });
const tipos = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png' };
const nav = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
for (const modo of ['1', '2', '3', '4']) {
  const page = await nav.newPage({ viewport: { width: 1280, height: 720 } });
  const marcas = [];
  page.on('console', m => { const t = m.text(); if (/TESTE/.test(t)) marcas.push(t); });
  page.on('pageerror', e => console.log('[pageerror]', e.message));
  await page.route('https://mu.local/**', async rota => {
    const arq = path.join(web, new URL(rota.request().url()).pathname.replace(/^\//, '') || 'index.html');
    if (!fs.existsSync(arq)) return rota.fulfill({ status: 404, body: '' });
    await rota.fulfill({ status: 200, body: fs.readFileSync(arq), headers: { 'content-type': tipos[path.extname(arq)] || 'application/octet-stream' } });
  });
  await page.goto(`https://mu.local/index.html?auto=test1,x,test1Dk&gravacao=cidade&mercado_teste=${modo}`);
  for (let i = 0; i < 480 && !marcas.some(t => /mercado foto pronto/.test(t)); i++) await page.waitForTimeout(500);
  await page.mouse.move(700, 600);
  await page.waitForTimeout(1500);
  await page.screenshot({ path: path.join(pasta, `mercado-${modo}.png`) });
  console.log(modo, marcas.filter(t => /mercado|eventos|atalhos/.test(t)).join(' | ').slice(0, 300));
  await page.close();
}
await nav.close();
console.log('fotos em', pasta);
