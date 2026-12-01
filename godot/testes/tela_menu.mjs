// Fotos do botao Menu do canto de cima (03/11, no lugar do Sair) no navegador, sem servidor: toca
// dados/gravacao_brinco.txt. 1: lista aberta; 2: Atalhos abre o F10; 3: clique fora fecha; 4: Sair volta pro login.
// Uso: node testes/tela_menu.mjs <pasta-das-fotos> [pasta do export, padrao build/web]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');

const pasta = process.argv[2] || '/tmp/mu-menu';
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
const foto = async (n) => { await page.waitForTimeout(900); await page.screenshot({ path: path.join(pasta, n) }); };
// o botao fica a 90 px da direita, 12 do topo (btn_pequeno)
const menu = [1280 - 90 + 30, 12 + 14];
const item = (i) => [1180, 58 + i * 26];   // lista de 130 px alinhada pela direita, um botao a cada 26 px
await page.mouse.click(...menu);
console.log('aberto:', await esperar(/TESTE menu de cima aberto/, 5));
await foto('1-lista.png');
await page.mouse.click(...item(0));
console.log('atalhos:', await esperar(/TESTE atalhos aberto/, 5));
await foto('2-atalhos.png');
await page.keyboard.press('Escape');
await page.mouse.click(...menu);
await page.waitForTimeout(500);
await page.mouse.click(400, 400);   // clique fora fecha
await foto('3-fechou.png');
await page.mouse.click(...menu);
await page.waitForTimeout(500);
await page.mouse.click(...item(3));
console.log('sair:', await esperar(/TESTE menu de cima Sair/, 5));
await foto('4-sair.png');
await nav.close();
console.log('fotos em', pasta);
