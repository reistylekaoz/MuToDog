// Fotos do menu F10 em grade (03/11): aberto parado e com o mouse num icone (explicacao embaixo).
// Uso: node testes/tela_atalhos.mjs <pasta> [export, padrao build/web]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');

const pasta = process.argv[2] || '/tmp/mu-atalhos';
const web = process.argv[3] || path.join(path.dirname(new URL(import.meta.url).pathname), '..', 'build', 'web');
fs.mkdirSync(pasta, { recursive: true });
const tipos = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png' };
const nav = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await nav.newPage({ viewport: { width: 1280, height: 720 } });
const marcas = [];
page.on('console', m => { const t = m.text(); if (/TESTE/.test(t)) marcas.push(t); });
page.on('pageerror', e => console.log('[pageerror]', e.message));
await page.route('https://mu.local/**', async rota => {
  const arq = path.join(web, new URL(rota.request().url()).pathname.replace(/^\//, '') || 'index.html');
  if (!fs.existsSync(arq)) return rota.fulfill({ status: 404, body: '' });
  await rota.fulfill({ status: 200, body: fs.readFileSync(arq), headers: { 'content-type': tipos[path.extname(arq)] || 'application/octet-stream' } });
});
await page.goto('https://mu.local/index.html?auto=test1,x,test1Dk&gravacao=cidade');
for (let i = 0; i < 480 && !marcas.some(t => /TESTE (hud|entrou|mapa)/.test(t)); i++) await page.waitForTimeout(500);
await page.waitForTimeout(4000);
await page.mouse.move(1200, 100);
await page.keyboard.press('F10');
for (let i = 0; i < 20 && !marcas.some(t => /atalhos aberto/.test(t)); i++) await page.waitForTimeout(300);
const m = marcas.find(t => /atalhos aberto/.test(t)).match(/em (\d+),(\d+) esc ([\d.]+)/);
const [x0, y0, esc] = [+m[1], +m[2], +m[3]];
console.log(marcas.find(t => /atalhos aberto/.test(t)));
await page.waitForTimeout(600);
const tela = n => page.screenshot({ path: path.join(pasta, n + '.png') });
await tela('1-aberto');
// casa 3 (Arvore de master): x = 10 + 3*78, y = 21 + 18; o centro fica +36, +36
await page.mouse.move((x0 + 10 + 3 * 78 + 36) * esc, (y0 + 39 + 36) * esc);
await page.waitForTimeout(600);
await tela('2-mouse');
await page.screenshot({ path: path.join(pasta, '3-perto.png'), clip: { x: (x0 - 4) * esc, y: (y0 - 4) * esc, width: 420 * esc, height: 420 * esc } });
await nav.close();
console.log('fotos em', pasta);
