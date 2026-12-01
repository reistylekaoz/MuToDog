// Fotos do HUD dream (06/11, o jeito do MuDream) no navegador, sem servidor: sessao gravada da cidade (test1Dk) com
// ?buff_teste=a1, na mesma janela das prints do Murilo (1600x900). Tira a tela inteira, o pe com zoom, a dica da gema
// de vida, a aba da pagina 6-0 e o remaster de 03/11 pra comparar.
// Uso: node testes/tela_dream.mjs <pasta> [export, padrao build/web]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');

const pasta = process.argv[2] || '/tmp/mu-dream';
const web = process.argv[3] || path.join(path.dirname(new URL(import.meta.url).pathname), '..', 'build', 'web');
fs.mkdirSync(pasta, { recursive: true });
const tipos = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png' };
const nav = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const W = 1600, H = 900, K = W / 640;
// ponto da tela de 640x480 -> pixel da janela (a barra fica colada no pe)
const px = (x, y) => [x * K, H - (480 - y) * K];

async function abrir(extra) {
  const page = await nav.newPage({ viewport: { width: W, height: H } });
  const marcas = [];
  page.on('console', m => { const t = m.text(); if (/TESTE/.test(t)) marcas.push(t); });
  page.on('pageerror', e => console.log('[pageerror]', e.message));
  await page.route('https://mu.local/**', async rota => {
    const arq = path.join(web, new URL(rota.request().url()).pathname.replace(/^\//, '') || 'index.html');
    if (!fs.existsSync(arq)) return rota.fulfill({ status: 404, body: '' });
    await rota.fulfill({ status: 200, body: fs.readFileSync(arq), headers: { 'content-type': tipos[path.extname(arq)] || 'application/octet-stream' } });
  });
  await page.goto('https://mu.local/index.html?auto=test1,x,test1Dk&gravacao=cidade&buff_teste=a1' + extra);
  for (let i = 0; i < 480 && !marcas.some(t => /TESTE buff_teste janela/.test(t)); i++) await page.waitForTimeout(500);
  await page.waitForTimeout(2500);
  return { page, marcas };
}

const { page } = await abrir('');
await page.mouse.move(800, 300);
await page.waitForTimeout(600);
await page.screenshot({ path: path.join(pasta, 'tela.png') });
await page.screenshot({ path: path.join(pasta, 'pe.png'), clip: { x: 0, y: H - 190, width: W, height: 190 } });
await page.screenshot({ path: path.join(pasta, 'topo.png'), clip: { x: 0, y: 0, width: W, height: 70 } });
// dica da gema de vida
await page.mouse.move(...px(184, 450));
await page.waitForTimeout(600);
await page.screenshot({ path: path.join(pasta, 'dica_vida.png'), clip: { x: 0, y: H - 240, width: W, height: 240 } });
// aba da pagina: clica e fotografa a pagina 6-0
await page.mouse.click(...px(331, 473));
await page.waitForTimeout(600);
await page.mouse.move(800, 300);
await page.waitForTimeout(400);
await page.screenshot({ path: path.join(pasta, 'pagina2.png'), clip: { x: 0, y: H - 190, width: W, height: 190 } });
await page.close();

const r = await abrir('&hud=remaster');
await r.page.screenshot({ path: path.join(pasta, 'remaster.png') });
await nav.close();
console.log('fotos em', pasta);
