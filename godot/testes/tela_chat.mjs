// Fotos do chat remaster (03/11) no navegador, sem servidor: sessao gravada da cidade (test1Dk) com ?chat_teste=1
// (uma linha de cada canal e do jogo). Parado, com o mouse no alto (nao acende), na faixa de baixo (fundo de vidro e abas, 04/11), com a
// engrenagem aberta, com a caixa do Enter aberta, e a janela do F10 (JanelaMU) no tema Joia.
// Uso: node testes/tela_chat.mjs <pasta> [export, padrao build/web]
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');

const pasta = process.argv[2] || '/tmp/mu-chat';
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
await page.goto('https://mu.local/index.html?auto=test1,x,test1Dk&gravacao=cidade&chat_teste=1');
for (let i = 0; i < 480 && !marcas.some(t => /TESTE chat_teste/.test(t)); i++) await page.waitForTimeout(500);
console.log(marcas.find(t => /chat_teste/.test(t)));
await page.mouse.move(800, 200);
await page.waitForTimeout(1500);
const tela = n => page.screenshot({ path: path.join(pasta, n + '.png') });
await tela('1-parado');
// faixa de baixo do chat (04/11): o pe fica 90 (480-390) acima do pe da tela; o padrao tem 104+15 de altura; x 6..256;
// a faixa vai de 106 a 119 do topo do chat
const esc = 2, pe = 720 - 90 * esc, topo = pe - (104 + 15) * esc;
await page.mouse.move((6 + 120) * esc, topo + 8 * esc);
await page.waitForTimeout(600);
await tela('2a-mouse-no-alto');
await page.mouse.move((6 + 60) * esc, topo + 112 * esc);
await page.waitForTimeout(600);
await page.mouse.move((6 + 120) * esc, topo + 40 * esc);
await page.waitForTimeout(600);
await tela('2-mouse');
// engrenagem: tam.x - 14 + 5.5, na faixa de baixo
await page.mouse.click((6 + 250 - 14 + 5.5) * esc, topo + 112.5 * esc);
await page.waitForTimeout(600);
await tela('3-engrenagem');
await page.mouse.click((6 + 250 - 14 + 5.5) * esc, topo + 112.5 * esc);
await page.mouse.move(800, 200);
await page.waitForTimeout(400);
await page.keyboard.press('Enter');
await page.waitForTimeout(600);
await page.keyboard.type('bora BC');
await page.waitForTimeout(300);
await tela('4-enter');
await page.keyboard.press('Escape');
await page.waitForTimeout(300);
await page.keyboard.press('F10');
await page.waitForTimeout(800);
await tela('5-janela');
console.log(marcas.filter(t => /chat (aba|config)|atalhos/.test(t)).join('\n'));
await nav.close();
console.log('fotos em', pasta);
