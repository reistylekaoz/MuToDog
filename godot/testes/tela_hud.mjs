// Fotos do HUD remaster (03/11) no navegador, sem servidor: sessao gravada da cidade (test1Dk) com ?buff_teste=a1
// (6 buffs soltos em cima do trilho). Tira a tela inteira, o pe da tela com zoom, a dica de um buff, a de uma casa
// futura, a lista de skills aberta e, pra comparar, a barra classica (?hud=classico).
// Uso: node testes/tela_hud.mjs <pasta> [export, padrao build/web]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');

const pasta = process.argv[2] || '/tmp/mu-hud';
const web = process.argv[3] || path.join(path.dirname(new URL(import.meta.url).pathname), '..', 'build', 'web');
fs.mkdirSync(pasta, { recursive: true });
const tipos = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png' };
const nav = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });

async function abrir(extra) {
  const page = await nav.newPage({ viewport: { width: 1280, height: 720 } });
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
  await page.waitForTimeout(1500);
  return { page, marcas };
}

const { page, marcas } = await abrir('');
const r = marcas.find(t => /TESTE buff rect/.test(t));
console.log(r);
const [x0, y0, w, h, passo] = r.split(' ').slice(3).map(Number);
await page.mouse.move(640, 300);
await page.waitForTimeout(500);
await page.screenshot({ path: path.join(pasta, 'tela.png') });
await page.screenshot({ path: path.join(pasta, 'pe.png'), clip: { x: 0, y: 560, width: 1280, height: 160 } });
// dica do 2o buff
await page.mouse.move((x0 + passo + w / 2) * 2, (y0 + h / 2) * 2);
await page.waitForTimeout(700);
await page.screenshot({ path: path.join(pasta, 'dica_buff.png'), clip: { x: 0, y: 320, width: 1280, height: 400 } });
// na tela de 1280x720 a de 640 tem 360 de altura: a barra sobe junto; dy leva y da tela de 480 pra tela daqui
const dy = y0 - 412;
// casa futura (a primeira: x 395..411, y 413..429 na tela de 480)
await page.mouse.move(403 * 2, (421 + dy) * 2);
await page.waitForTimeout(500);
await page.screenshot({ path: path.join(pasta, 'futura.png'), clip: { x: 0, y: 560, width: 1280, height: 160 } });
// lista de skills: a skill atual em x 458..486, y 437..465
await page.mouse.click(472 * 2, (451 + dy) * 2);
await page.waitForTimeout(700);
await page.mouse.move(640, 200);
await page.waitForTimeout(300);
await page.screenshot({ path: path.join(pasta, 'lista.png'), clip: { x: 0, y: 420, width: 1280, height: 300 } });
await page.close();

const c = await abrir('&hud=classico');
await c.page.screenshot({ path: path.join(pasta, 'classico.png') });
await nav.close();
console.log('fotos em', pasta);
