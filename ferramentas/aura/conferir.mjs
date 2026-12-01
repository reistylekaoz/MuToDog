// Abre o painel da aura (file:// da pasta publicada), confere que os videos tocam, marca um aprovar,
// monta a resposta e tira a foto da pagina inteira. Uso: node ferramentas/aura/conferir.mjs [png]
import { createRequire } from 'module';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');
const url = 'file://' + new URL('../../godot/build/web/baixar/aura/index.html', import.meta.url).pathname;
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 1280, height: 900 } });
const erros = [];
p.on('pageerror', e => erros.push(e.message));
await p.goto(url);
await p.waitForTimeout(4000);
const v = await p.$$eval('video', vs => vs.map(v => [v.dataset.n, v.readyState, v.currentTime.toFixed(2), v.currentSrc.split('.').pop()]));
const parados = v.filter(x => x[1] < 2 || x[2] === '0.00');
console.log('videos', v.length, 'parados', parados.length, JSON.stringify(parados.slice(0, 5)), 'formato', v[0] && v[0][3]);
await p.click('button[data-id="B7"][data-v="ok"]');
await p.click('input[name=estilo][value=B]');
await p.fill('textarea[data-nota="C5"]', 'asas um pouco menores');
await p.click('#copiar');
console.log((await p.inputValue('#resposta')).replace(/\n/g, ' | '));
await p.evaluate(() => localStorage.clear());
await p.screenshot({ path: process.argv[2] || '/tmp/aura_pagina.png', fullPage: true });
console.log('erros', erros.length, erros.join(' ; '));
await b.close();
