// Fotos da camera do jogo (03/11) no navegador, sem servidor: toca dados/gravacao_brinco.txt (test1Dk em Noria).
// 1: longe (padrao); 2: 4 voltas da roda (meio); 3: 8 voltas (perto, de frente); 4: setas apertadas (nao gira);
// 5: roda pra tras ate o fim e mais 5 (para no limite).
// Uso: node testes/tela_camera.mjs <pasta-das-fotos> [pasta do export, padrao build/web]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');

const pasta = process.argv[2] || '/tmp/mu-camera';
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
await page.waitForTimeout(3000);
await page.mouse.move(900, 300);
const foto = async (n) => { await page.waitForTimeout(1200); await page.screenshot({ path: path.join(pasta, n) }); };
const roda = async (dy, vezes) => { for (let i = 0; i < vezes; i++) { await page.mouse.wheel(0, dy); await page.waitForTimeout(120); } };
await foto('1-longe.png');
await roda(-100, 4);
await foto('2-meio.png');
await roda(-100, 4);
await foto('3-perto.png');
await page.keyboard.down('ArrowLeft');
await page.waitForTimeout(1500);
await page.keyboard.up('ArrowLeft');
await foto('4-seta.png');
await roda(100, 13);
await foto('5-limite-longe.png');
await nav.close();
console.log('fotos em', pasta);
