// Fotos do bau com o mouse novo: ?inv_teste=1&bau_teste=1 (mochila e bau de mentira, sem servidor), segura com o
// botao esquerdo o item da casa <slot> do bau e leva o mouse pra cima da mochila (o item vai junto, casa verde embaixo).
// Uso: node testes/tela_bau_cliques.mjs <pasta-das-fotos> <slot do bau> [slot da mochila, padrao 50]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { servir } from './rota_web.mjs';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');

const pasta = process.argv[2] || '/tmp/mu-bau';
const slot = Number(process.argv[3] || 0);
const mochila = Number(process.argv[4] || 50);
const web = path.join(path.dirname(new URL(import.meta.url).pathname), '..', 'build', process.env.WEB || 'web');
fs.mkdirSync(pasta, { recursive: true });
const nav = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await nav.newPage({ viewport: { width: 1280, height: 720 } });
const marcas = [];
page.on('console', m => { const t = m.text(); if (/TESTE/.test(t)) marcas.push(t); });
page.on('pageerror', e => console.log('[pageerror]', e.message));
await servir(page, web);
async function esperar(re, seg) {
  for (let i = 0; i < seg * 2; i++) { const t = marcas.find(t => re.test(t)); if (t) return t; await page.waitForTimeout(500); }
  return null;
}
const esc = Math.min(1280 / 640, (720 - 51 * 1280 / 640) / 429);
const x0 = 1280 - 190 * esc;      // mochila colada na direita
const xb = x0 - 190 * esc;        // bau colado na esquerda da mochila
const casaBau = s => [xb + (15 + (s % 8) * 20 + 10) * esc, (50 + Math.floor(s / 8) * 20 + 10) * esc];
const casaInv = s => [x0 + (15 + ((s - 12) % 8) * 20 + 10) * esc, (200 + Math.floor((s - 12) / 8) * 20 + 10) * esc];
await page.goto('https://mu.local/index.html?auto=test300,x,test300Dk&gravacao=bau&inv_teste=1&bau_teste=1');
console.log(await esperar(/TESTE entrou/, 300) ? 'entrou' : 'nao entrou');
console.log(await esperar(/TESTE inv pronto/, 120));
await page.waitForTimeout(1500);
await page.mouse.move(...casaBau(slot));
await page.waitForTimeout(600);
await page.screenshot({ path: path.join(pasta, '1-bau-aberto.png') });
await page.mouse.click(...casaBau(slot));
await page.mouse.move(casaBau(slot)[0] + 30, casaBau(slot)[1] + 40, { steps: 4 });
await page.waitForTimeout(600);
await page.screenshot({ path: path.join(pasta, '2-segurando-no-bau.png') });
await page.mouse.move(...casaInv(mochila), { steps: 8 });
await page.waitForTimeout(600);
await page.screenshot({ path: path.join(pasta, '3-segurando-na-mochila.png') });
await page.mouse.click(...casaInv(mochila), { button: 'right' });
await page.waitForTimeout(600);
await page.screenshot({ path: path.join(pasta, '4-direito-solta.png') });
await nav.close();
console.log('fotos em', pasta);
