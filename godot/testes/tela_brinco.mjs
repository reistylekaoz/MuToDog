// Fotos do brinco do S21 no navegador, sem servidor: toca dados/gravacao_brinco.txt (test1Dk com o
// Rage Earring esquerdo no 238 e o direito no 237, gravado com MU_GRAVAR depois do testes/brinco_vivo.sh).
// 1: inventario com a dica do esquerdo; 2: dica do direito; 3: janela C do lado (dano e defesa com o par).
// Uso: node testes/tela_brinco.mjs <pasta-das-fotos> [pasta do export, padrao build/web]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');

const pasta = process.argv[2] || '/tmp/mu-brinco';
const web = process.argv[3] || path.join(path.dirname(new URL(import.meta.url).pathname), '..', 'build', 'web');
fs.mkdirSync(pasta, { recursive: true });
const tipos = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png' };

const nav = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await nav.newPage({ viewport: { width: 1280, height: 720 } });
const marcas = [];
page.on('console', m => { const t = m.text(); if (/TESTE/.test(t)) marcas.push(t); if (/SCRIPT ERROR|pageerror/i.test(t)) console.log(t.slice(0, 200)); });
page.on('pageerror', e => console.log('[pageerror]', e.message));
await page.route('https://mu.local/**', async rota => {
  const arq = path.join(web, new URL(rota.request().url()).pathname.replace(/^\//, '') || 'index.html');
  if (!fs.existsSync(arq)) return rota.fulfill({ status: 404, body: '' });
  await rota.fulfill({ status: 200, body: fs.readFileSync(arq), headers: { 'content-type': tipos[path.extname(arq)] || 'application/octet-stream' } });
});
async function esperar(re, seg) {
  for (let i = 0; i < seg * 2; i++) { if (marcas.some(t => re.test(t))) return true; await page.waitForTimeout(500); }
  return false;
}
await page.goto('https://mu.local/index.html?auto=test1,x,test1Dk&gravacao=brinco');
console.log('entrou:', await esperar(/TESTE entrou/, 240));
console.log('inventario:', await esperar(/TESTE inventario/, 30));
await page.waitForTimeout(1500);
await page.keyboard.press('i');
await page.waitForTimeout(800);
// janela do inventario: 190 x 429 colada na direita, na escala de jogo.gd/inventario.gd (_ajustar)
const esc = Math.min(1280 / 640, (720 - 51 * 1280 / 640) / 429);
const x0 = 1280 - 190 * esc;
await page.mouse.move(x0 + (54 + 14) * esc, (119 + 14) * esc);   // brinco esquerdo (238)
await page.waitForTimeout(600);
await page.screenshot({ path: path.join(pasta, '1-esquerdo.png') });
await page.mouse.move(x0 + (114 + 14) * esc, (119 + 14) * esc);  // brinco direito (237)
await page.waitForTimeout(600);
await page.screenshot({ path: path.join(pasta, '2-direito.png') });
await page.mouse.move(640, 600);
await page.keyboard.press('c');
await page.waitForTimeout(800);
await page.screenshot({ path: path.join(pasta, '3-janela-c.png') });
await nav.close();
console.log('fotos em', pasta);
