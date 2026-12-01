// Rastreio de missoes (12/11): preso na borda direita numa tela larga, arrastavel e salvo. Toca dados/gravacao_missoes.txt
// (test2Dk com Lorencia 7/20 e Devias 13/200; gravada com MU_GRAVAR=dados/gravacao_missoes.txt ... -- --auto test2,test2,test2Dk --sair 14).
// Uso: node testes/tela_missoes.mjs <pasta-das-fotos> [pasta do export, padrao build/web]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');

const pasta = process.argv[2] || '/tmp/mu-missoes';
const web = process.argv[3] || path.join(path.dirname(new URL(import.meta.url).pathname), '..', 'build', 'web');
fs.mkdirSync(pasta, { recursive: true });
const tipos = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png' };
const W = 1920, H = 960, esc = Math.min(W / 640, H / 480);
const nav = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });

const marcas = [];
async function abrir() {
  const page = await nav.newPage({ viewport: { width: W, height: H } });
  page.on('console', m => { const t = m.text(); if (/TESTE/.test(t)) marcas.push(t); console.log(t.slice(0, 200)); });
  page.on('crash', () => console.log('[crash]'));
  page.on('close', () => console.log('[close]'));
  page.on('pageerror', e => console.log('[pageerror]', e.message));
  await page.route('https://mu.local/**', async rota => {
    const arq = path.join(web, new URL(rota.request().url()).pathname.replace(/^\//, '') || 'index.html');
    if (!fs.existsSync(arq)) return rota.fulfill({ status: 404, body: '' });
    await rota.fulfill({ status: 200, body: fs.readFileSync(arq), headers: { 'content-type': tipos[path.extname(arq)] || 'application/octet-stream' } });
  });
  marcas.length = 0;
  await page.goto('https://mu.local/index.html?auto=test2,x,test2Dk&gravacao=missoes');
  for (let i = 0; i < 480 && !marcas.some(t => /TESTE quests main/.test(t)); i++) await page.waitForTimeout(500);
  await page.waitForTimeout(4000);
  return page;
}
let p = await abrir();
await p.screenshot({ path: path.join(pasta, '1-canto-direito.png') });
// canto padrao: x = largura/esc - 128 - 4, y = 118 (tela de 640x480 escalada)
const x0 = (W / esc - 132) * esc, y0 = 118 * esc;
await p.mouse.move(x0 + 60 * esc, y0 + 30 * esc);
await p.mouse.down();
for (let i = 1; i <= 10; i++) await p.mouse.move(x0 + 60 * esc - i * 150, y0 + 30 * esc + i * 25);
await p.mouse.up();
await p.waitForTimeout(800);
await p.screenshot({ path: path.join(pasta, '2-arrastado.png') });
await p.close();
p = await abrir();
await p.screenshot({ path: path.join(pasta, '3-reaberto.png') });
const x1 = x0 - 1500, y1 = y0 + 250;
await p.mouse.click(x1 + 60 * esc, y1 + 30 * esc, { button: 'right' });
await p.waitForTimeout(800);
await p.screenshot({ path: path.join(pasta, '4-direito-volta.png') });
await nav.close();
console.log('fotos em', pasta);
