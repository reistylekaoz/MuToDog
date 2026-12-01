// Foto do buff do gear score (05/11): o icone "GS" na frente da fila de buffs (HUD remaster) e a caixa com o mouse em cima.
// Uso: node testes/tela_gear_score.mjs <pasta-das-fotos> [pasta do export, padrao build/web]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { servir } from './rota_web.mjs';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');

const pasta = process.argv[2] || '/tmp/mu-gs';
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
await page.goto('https://mu.local/index.html?auto=test1,x,test1Dk&gravacao=cidade');
console.log(await esperar(/TESTE entrou/, 300) ? 'entrou' : 'nao entrou');
console.log(await esperar(/TESTE gear score [1-9]/, 30) || 'sem gear score');
await page.mouse.move(640, 300);
await page.waitForTimeout(4000);
await page.screenshot({ path: path.join(pasta, 'buff-gs.png') });
// janela de buffs na escala 1280/640 = 2, presa embaixo: topo em 720 - (62 + 50) * 2; o 1o icone em (136, 44), 13x18
await page.mouse.move(136 * 2 + 13, 720 - 112 * 2 + 44 * 2 + 18);
await page.waitForTimeout(1500);
await page.screenshot({ path: path.join(pasta, 'buff-gs-dica.png') });
await nav.close();
console.log('fotos em', pasta);
