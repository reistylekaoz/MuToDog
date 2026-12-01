// Fotos dos tiers dos excelentes (ExcellentTiers): ?inv_teste=1 poe um pendente com as 6 linhas (Comum a Lendario)
// na casa 68 e um anel com 3 linhas na 70; passa o mouse em cada um e tira a tela inteira (a caixa abre pra esquerda).
// Uso: node testes/tela_tiers.mjs <pasta-das-fotos> [pasta do export, padrao build/web]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { servir } from './rota_web.mjs';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');

const pasta = process.argv[2] || '/tmp/mu-tiers';
const web = process.argv[3] || path.join(path.dirname(new URL(import.meta.url).pathname), '..', 'build', 'web');
fs.mkdirSync(pasta, { recursive: true });
const nav = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await nav.newPage({ viewport: { width: 1280, height: 720 } });
const marcas = [];
page.on('console', m => { const t = m.text(); if (/TESTE|ERROR|SCRIPT/.test(t)) { marcas.push(t); if (!/TESTE/.test(t)) console.log(t); } });
page.on('pageerror', e => console.log('[pageerror]', e.message));
await servir(page, web);
async function esperar(re, seg) {
  for (let i = 0; i < seg * 2; i++) { const t = marcas.find(t => re.test(t)); if (t) return t; await page.waitForTimeout(500); }
  return null;
}
const esc = Math.min(1280 / 640, (720 - 51 * 1280 / 640) / 429);
const x0 = 1280 - 190 * esc;
const casa = s => [x0 + (15 + ((s - 12) % 8) * 20 + 10) * esc, (200 + Math.floor((s - 12) / 8) * 20 + 10) * esc];
const janela = { x: Math.floor(x0), y: 0, width: Math.ceil(190 * esc), height: Math.ceil(429 * esc) };
await page.goto('https://mu.local/index.html?auto=test1,x,test1Dk&gravacao=cidade&inv_teste=1');
console.log(await esperar(/TESTE entrou/, 300) ? 'entrou' : 'nao entrou');
console.log(await esperar(/TESTE inv pronto/, 30) || 'sem inv');
await page.mouse.move(100, 100);
await page.waitForTimeout(5000);
// a mochila do HUD remaster em 1280x720: casa de ~27 px a partir de (1037, 278)
const casa2 = s => [1037 + ((s - 12) % 8) * 27 + 13, 278 + Math.floor((s - 12) / 8) * 27 + 13];
for (const [nome, s] of [['pendente', 68], ['anel', 70]]) {
  await page.mouse.move(...casa2(s));
  await page.waitForTimeout(1500);
  await page.screenshot({ path: path.join(pasta, `${nome}.png`) });
}
await nav.close();
console.log('fotos em', pasta);
