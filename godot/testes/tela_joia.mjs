// Foto da Jewel of Shimmer (Joia Cintilante, 14,151) na mochila: ?inv_teste=1 poe ela na casa 27, do lado da Bless e da Soul;
// tira a mochila parada e com o mouse em cima (a joia gira e a caixa abre).
// Uso: node testes/tela_joia.mjs <pasta-das-fotos> [pasta do export, padrao build/web]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { servir } from './rota_web.mjs';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');

const pasta = process.argv[2] || '/tmp/mu-joia';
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
for (const [nome, s] of [["joia-mochila", 0], ["joia-dica", 27], ["anel-15", 35], ["espada-15", 24], ["asa-13", 46], ["luck-dica", 41], ["skill-dica", 42], ["excelente-dica", 43], ["corrompida-dica", 69], ["pendente-exc", 68], ["anel-exc", 70], ["bonus-armadura", 44], ["bonus-escudo", 25]]) {
  await page.mouse.move(...(s ? casa2(s) : [100, 100]));
  await page.waitForTimeout(1500);
  await page.screenshot({ path: path.join(pasta, `${nome}.png`) });
}
// janela C com a armadura excelente vestida: os status com o que os itens dao em azul
await page.mouse.move(100, 100);
await page.keyboard.press('c');
await page.waitForTimeout(1500);
await page.screenshot({ path: path.join(pasta, 'bonus-janela-c.png') });
await page.keyboard.press('c');
await nav.close();
console.log('fotos em', pasta);
