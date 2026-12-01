// 08/11: guardada como backup (?hud=dream1); a arte atual sai do moldura_dream.mjs.
// Moldura da HUD "dream" em 4x (06/11, no jeito do MuDream pelas prints do Murilo; arte nossa, so o layout e o
// comportamento vem de la): losangos de cristal de vida e mana, painel de metal escuro entre eles com SD e AG em
// 4 segmentos, 5 skills, a skill atual e as pocoes Q W E R, placas MU HELPER e LOJA, engrenagem e a exp no pe.
// Coordenadas da tela de referencia 640x480 (as mesmas do hud_mu.gd, estilo dream), faixa de y 404 a 480.
// Duas camadas: fundo (atras do liquido e dos icones) e frente (facetas do cristal, bordas e placas).
// Uso: node ferramentas/hud/moldura_dream.mjs  -> godot/dados/hud/dream/fundo.png e frente.png (2560x304)
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');
const aqui = path.dirname(new URL(import.meta.url).pathname);
const saida = path.join(aqui, '..', '..', 'godot', 'dados', 'hud', 'dream1');
fs.mkdirSync(saida, { recursive: true });

// mesmas contas do hud_mu.gd (estilo dream)
const ESC = 4, Y0 = 404, ALT = 76;
const GEMAS = [[184, 447, '#ff5a4a'], [456, 447, '#4aa8ff']];
const RX = 26, RY = 28;
const BARRAS = [[211, 318], [322, 429]];
const BY = 439.6, BH = 4;
const SKILLS = [...Array(5)].map((_, i) => [212.5 + i * 21.5, 447, 20, 21]);
const ATUAL = [320.5, 446, 21, 23];
const POCOES = [...Array(4)].map((_, i) => [343 + i * 22, 447, 20, 21]);
const PLACAS = [[127, 461, 40, 15], [473, 461, 40, 15]];
const ENGRENAGEM = [119.5, 468.5];

const defs = `
<defs>
  <linearGradient id="metal" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#34343c"/><stop offset=".25" stop-color="#202026"/>
    <stop offset=".7" stop-color="#131317"/><stop offset="1" stop-color="#09090b"/></linearGradient>
  <linearGradient id="aco" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#6c6c78"/><stop offset=".35" stop-color="#2c2c33"/>
    <stop offset=".65" stop-color="#18181c"/><stop offset="1" stop-color="#4a4a54"/></linearGradient>
  <linearGradient id="ouro" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#fff0c0"/><stop offset=".3" stop-color="#e8c47a"/><stop offset=".6" stop-color="#b8893e"/>
    <stop offset="1" stop-color="#5a4318"/></linearGradient>
  <linearGradient id="ouroD" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#fff0c0"/><stop offset=".3" stop-color="#e3bf73"/><stop offset=".55" stop-color="#8a6a2e"/>
    <stop offset=".75" stop-color="#d9b46a"/><stop offset="1" stop-color="#4a3510"/></linearGradient>
  <linearGradient id="ouroH" x1="0" y1="0" x2="1" y2="0">
    <stop offset="0" stop-color="#d9b46a" stop-opacity="0"/><stop offset=".2" stop-color="#d9b46a"/>
    <stop offset=".5" stop-color="#fff0c0"/><stop offset=".8" stop-color="#d9b46a"/><stop offset="1" stop-color="#d9b46a" stop-opacity="0"/></linearGradient>
  <linearGradient id="placa" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#3a3024"/><stop offset=".5" stop-color="#1e1912"/><stop offset="1" stop-color="#0c0a07"/></linearGradient>
  <linearGradient id="encaixe" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#040404"/><stop offset=".55" stop-color="#2a2a30"/><stop offset="1" stop-color="#6a6a74"/></linearGradient>
  <radialGradient id="poco" cx=".5" cy=".4" r=".6">
    <stop offset="0" stop-color="#1a1a20"/><stop offset="1" stop-color="#030304"/></radialGradient>
  <linearGradient id="faceta" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#fff" stop-opacity=".5"/><stop offset=".5" stop-color="#fff" stop-opacity=".08"/>
    <stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>
  <filter id="ruido" x="0" y="0" width="100%" height="100%">
    <feTurbulence type="fractalNoise" baseFrequency="1.4 0.1" numOctaves="2" seed="11"/>
    <feColorMatrix values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 .5 -.2"/></filter>
  <filter id="sombra" x="-10%" y="-40%" width="120%" height="180%">
    <feDropShadow dx="0" dy="-1" stdDeviation="1.6" flood-color="#000" flood-opacity=".8"/></filter>
  <filter id="brilho"><feGaussianBlur stdDeviation="1.4"/></filter>
</defs>`;

const losango = (x, y, rx, ry) => `M${x},${y - ry} L${x + rx},${y} L${x},${y + ry} L${x - rx},${y} Z`;

// painel do meio: de uma gema a outra, topo em 437 com um bico no meio, desce ate o pe
const PAINEL = 'M200,480 V440 L206,437 H312 L320,433.6 L328,437 H434 L440,440 V480 Z';
// base embaixo das gemas ate as placas (metal com pontas, como as garras da HUD de la)
const BASE = 'M110,480 L116,463 L140,459 L160,462 L172,456 L184,476 L196,456 L208,462 V480 Z M432,480 V462 L444,456 L456,476 L468,456 L480,462 L500,459 L524,463 L530,480 Z';

function garras(x, y, lado) {
  // pontas de aco em volta da gema, saindo dos lados de baixo
  let s = '';
  for (const [dx, dy, a] of [[-0.62, 0.55, 135], [0.62, 0.55, 45], [-0.95, -0.05, 190], [0.95, -0.05, -10]]) {
    const cx = x + dx * RX, cy = y + dy * RY;
    s += `<g transform="rotate(${a} ${cx} ${cy})"><path d="M${cx},${cy - 2.6} L${cx + 9},${cy} L${cx},${cy + 2.6} Z" fill="url(#aco)" stroke="#000" stroke-width=".4"/>
      <path d="M${cx},${cy - 2.6} L${cx + 9},${cy}" stroke="#fff" stroke-opacity=".25" stroke-width=".4"/></g>`;
  }
  return s;
}

function rebite(x, y) {
  return `<circle cx="${x}" cy="${y}" r="1.1" fill="url(#ouroD)" stroke="#1a1206" stroke-width=".3"/><circle cx="${x - .3}" cy="${y - .35}" r=".35" fill="#fff" opacity=".8"/>`;
}

function fundo() {
  let s = `<path d="${BASE}" fill="url(#metal)" filter="url(#sombra)"/>
    <path d="${PAINEL}" fill="url(#metal)" filter="url(#sombra)"/>
    <clipPath id="cp"><path d="${PAINEL}"/><path d="${BASE}"/></clipPath>
    <rect x="0" y="404" width="640" height="76" filter="url(#ruido)" clip-path="url(#cp)" opacity=".1"/>`;
  // sulcos das barras de SD e AG, 4 segmentos cada
  for (const [a, b] of BARRAS) {
    const w = (b - a - 3 * 1.6) / 4;
    for (let k = 0; k < 4; k++) {
      const x = a + k * (w + 1.6);
      s += `<rect x="${x - .5}" y="${BY - .6}" width="${w + 1}" height="${BH + 1.2}" rx="1.6" fill="#000" opacity=".85"/>
        <rect x="${x}" y="${BY}" width="${w}" height="${BH}" rx="1.3" fill="#0b0b0e"/>`;
    }
  }
  // encaixes: skills, atual e pocoes
  for (const [x, y, w, h] of [...SKILLS, ATUAL, ...POCOES]) {
    s += `<rect x="${x - 1}" y="${y - 1}" width="${w + 2}" height="${h + 2}" rx="2" fill="#000" opacity=".6"/>
      <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="1.6" fill="#08080a"/>
      <rect x="${x + .35}" y="${y + .35}" width="${w - .7}" height="${h - .7}" rx="1.4" fill="none" stroke="url(#encaixe)" stroke-width=".8"/>`;
  }
  // a exp no pe, de ponta a ponta
  s += `<rect x="0" y="476.6" width="640" height="3.4" fill="#000" opacity=".85"/>
    <rect x="0" y="477.3" width="640" height="2.2" fill="#06121a"/>`;
  // poco das gemas
  for (const [x, y] of GEMAS) {
    s += `<path d="${losango(x, y, RX + 4, RY + 4)}" fill="#000" opacity=".55"/>
      <path d="${losango(x, y, RX, RY)}" fill="url(#poco)"/>`;
  }
  // engrenagem (fundo)
  s += `<circle cx="${ENGRENAGEM[0]}" cy="${ENGRENAGEM[1]}" r="6.4" fill="#000" opacity=".7"/>`;
  return s;
}

function engrenagem(x, y) {
  let d = '';
  for (let k = 0; k < 8; k++) {
    const a = k * Math.PI / 4;
    d += `<rect x="${x - .9}" y="${y - 5}" width="1.8" height="2" rx=".3" transform="rotate(${k * 45} ${x} ${y})" fill="url(#ouroD)"/>`;
  }
  return `<circle cx="${x}" cy="${y}" r="5.6" fill="url(#placa)" stroke="url(#ouroD)" stroke-width=".7"/>${d}
    <circle cx="${x}" cy="${y}" r="3.3" fill="none" stroke="url(#ouroD)" stroke-width="1.1"/><circle cx="${x}" cy="${y}" r="1.1" fill="#0c0a07"/>`;
}

function frente() {
  let s = '';
  // friso de ouro no topo do painel e da base
  s += `<path d="M200,440 L206,437 H312 L320,433.6 L328,437 H434 L440,440" fill="none" stroke="#000" stroke-width="1.8" opacity=".85"/>
    <path d="M200,440 L206,437 H312 L320,433.6 L328,437 H434 L440,440" fill="none" stroke="url(#ouro)" stroke-width=".8"/>
    <path d="M116,463 L140,459 L160,462 L172,456" fill="none" stroke="url(#ouro)" stroke-width=".55" opacity=".8"/>
    <path d="M468,456 L480,462 L500,459 L524,463" fill="none" stroke="url(#ouro)" stroke-width=".55" opacity=".8"/>
    <path d="M206,445.6 H434" stroke="url(#ouroH)" stroke-width=".35" opacity=".6"/>`;
  // joia do meio, entre SD e AG
  s += `<path d="${losango(320, 441.6, 3.4, 4.2)}" fill="url(#ouroD)" stroke="#1c1306" stroke-width=".4"/>
    <path d="${losango(320, 441.6, 2, 2.6)}" fill="#c0263a"/><circle cx="319.4" cy="440.6" r=".5" fill="#fff" opacity=".9"/>`;
  // bordas dos encaixes por cima do icone; a atual em ouro
  for (const [x, y, w, h] of [...SKILLS, ...POCOES]) {
    s += `<rect x="${x + .4}" y="${y + .4}" width="${w - .8}" height="${h - .8}" rx="1.4" fill="none" stroke="#000" stroke-width="1" opacity=".9"/>
      <path d="M${x + 1.5},${y + 1} H${x + w - 1.5}" stroke="#fff" stroke-opacity=".18" stroke-width=".4"/>`;
  }
  const [ax, ay, aw, ah] = ATUAL;
  s += `<rect x="${ax - .9}" y="${ay - .9}" width="${aw + 1.8}" height="${ah + 1.8}" rx="2" fill="none" stroke="url(#ouroD)" stroke-width="1.2"/>
    <rect x="${ax + .3}" y="${ay + .3}" width="${aw - .6}" height="${ah - .6}" rx="1.4" fill="none" stroke="#000" stroke-width=".8"/>`;
  // as gemas: facetas, brilho, aro de aco com friso de ouro e garras
  for (const [x, y, cor] of GEMAS) {
    s += `<g opacity=".95">
      <path d="M${x},${y - RY} L${x - RX},${y} L${x},${y} Z" fill="url(#faceta)"/>
      <path d="M${x},${y - RY} L${x + RX},${y} L${x},${y} Z" fill="#fff" opacity=".07"/>
      <path d="M${x - RX},${y} L${x},${y + RY} L${x},${y} Z" fill="#000" opacity=".12"/>
      <path d="M${x + RX},${y} L${x},${y + RY} L${x},${y} Z" fill="#000" opacity=".3"/>
      <path d="${losango(x, y, RX * .46, RY * .46)}" fill="none" stroke="#fff" stroke-opacity=".28" stroke-width=".6"/>
      <path d="M${x},${y - RY} V${y + RY} M${x - RX},${y} H${x + RX}" stroke="#fff" stroke-opacity=".14" stroke-width=".5"/>
      <path d="M${x - RX * .46},${y} L${x - RX},${y} M${x},${y - RY * .46} L${x},${y - RY}" stroke="#fff" stroke-opacity=".3" stroke-width=".5"/>
      <ellipse cx="${x - 8}" cy="${y - 10}" rx="5" ry="2.2" transform="rotate(-45 ${x - 8} ${y - 10})" fill="#fff" opacity=".45" filter="url(#brilho)"/>
      <circle cx="${x - 9.5}" cy="${y - 11.5}" r="1" fill="#fff" opacity=".9"/>
      </g>
      <path d="${losango(x, y, RX + .8, RY + .8)}" fill="none" stroke="#000" stroke-width="1.2"/>
      <path d="${losango(x, y, RX + 2.6, RY + 2.6)}" fill="none" stroke="url(#aco)" stroke-width="3"/>
      <path d="${losango(x, y, RX + 2.6, RY + 2.6)}" fill="none" stroke="url(#ouroD)" stroke-width=".6"/>
      <path d="${losango(x, y, RX + 4.4, RY + 4.4)}" fill="none" stroke="#000" stroke-width=".6" opacity=".9"/>
      ${garras(x, y)}
      <path d="${losango(x, y - RY - 3.4, 2.2, 2.8)}" fill="url(#ouroD)" stroke="#1c1306" stroke-width=".3"/>
      <path d="${losango(x, y - RY - 3.4, 1.2, 1.6)}" fill="${cor}"/>`;
  }
  // placas MU HELPER e LOJA (o texto sai do hud_mu.gd)
  for (const [x, y, w, h] of PLACAS) {
    s += `<path d="M${x + 3},${y} H${x + w - 3} L${x + w},${y + h / 2} L${x + w - 3},${y + h} H${x + 3} L${x},${y + h / 2} Z" fill="url(#placa)" stroke="#000" stroke-width="1"/>
      <path d="M${x + 3.4},${y + .8} H${x + w - 3.4} L${x + w - .9},${y + h / 2} L${x + w - 3.4},${y + h - .8} H${x + 3.4} L${x + .9},${y + h / 2} Z" fill="none" stroke="url(#ouroD)" stroke-width=".6"/>`;
  }
  s += engrenagem(...ENGRENAGEM);
  // marcas de 10 % na exp
  for (let k = 1; k < 10; k++) {
    const x = k * 64;
    s += `<path d="${losango(x, 478.4, 1.6, 1.8)}" fill="url(#ouroD)" stroke="#000" stroke-width=".3"/>`;
  }
  s += rebite(204, 476) + rebite(436, 476);
  return s;
}

const html = (corpo) => `<!doctype html><html><body style="margin:0;background:transparent">
<svg xmlns="http://www.w3.org/2000/svg" width="${640 * ESC}" height="${ALT * ESC}" viewBox="0 ${Y0} 640 ${ALT}">${defs}${corpo}</svg></body></html>`;

const nav = await chromium.launch();
const page = await nav.newPage({ viewport: { width: 640 * ESC, height: ALT * ESC } });
for (const [nome, corpo] of [['fundo', fundo()], ['frente', frente()]]) {
  await page.setContent(html(corpo));
  await page.locator('svg').screenshot({ path: path.join(saida, nome + '.png'), omitBackground: true });
  console.log('ok', nome);
}
await nav.close();
