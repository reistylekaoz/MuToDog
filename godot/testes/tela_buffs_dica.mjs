// Fotos da fila de buffs do topo (03/11: icones menores e dica no mouse) no navegador, sem servidor: sessao
// gravada da cidade (test1Dk) com ?buff_teste=a1 (6 icones: 78, 35, 28, 4, 1, 55). Uma foto do topo por icone,
// com o mouse em cima dele; a posicao de cada icone vem do proprio jogo (TESTE buff rect).
// Uso: node testes/tela_buffs_dica.mjs <pasta> [export, padrao build/web]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');

const pasta = process.argv[2] || '/tmp/mu-buffs-dica';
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
await page.goto('https://mu.local/index.html?auto=test1,x,test1Dk&gravacao=cidade&buff_teste=a1');
for (let i = 0; i < 480 && !marcas.some(t => /TESTE buff_teste janela/.test(t)); i++) await page.waitForTimeout(500);
console.log(marcas.find(t => /buff_teste janela/.test(t)));
await page.waitForTimeout(1000);
// icone i: x0 + i * passo, na tela de 640 vezes 2 (1280 / 640); as medidas saem do jogo
const r = marcas.find(t => /TESTE buff rect/.test(t));
const [x0, y0, w, h, passo] = r ? r.split(' ').slice(3).map(Number) : [220, 15, 20, 28, 25];
console.log('rect', x0, y0, w, h, passo);
for (let i = 0; i < 6; i++) {
  await page.mouse.move((x0 + i * passo + w / 2) * 2, (y0 + h / 2) * 2);
  await page.waitForTimeout(700);
  await page.screenshot({ path: path.join(pasta, `dica${i}.png`), clip: { x: 300, y: 0, width: 700, height: 300 } });
}
await nav.close();
console.log('fotos em', pasta);
