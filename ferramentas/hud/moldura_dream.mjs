// Moldura da HUD "dream" em 4x (06/11, no jeito do MuDream pelas prints do Murilo; arte nossa, so o layout e o
// comportamento vem de la): losangos de cristal de vida e mana, painel de metal escuro entre eles com SD e AG em
// 4 segmentos, 5 skills, a skill atual e as pocoes Q W E R, placas MU HELPER e LOJA, engrenagem e a exp no pe.
// Coordenadas da tela de referencia 640x480 (as mesmas do hud_mu.gd, estilo dream), faixa de y 404 a 480.
// Duas camadas: fundo (atras do liquido e dos icones) e frente (facetas do cristal, bordas e placas).
// 08/11 (o Murilo achou a de 06/11 "desenhada demais, com cara de IA"; ela segue em moldura_dream1.mjs, ?hud=dream1):
// mesmos formatos, mas o material saiu do Meshy (text-to-image, ferramentas/hud/meshy_imagem.py): ferro forjado,
// ouro velho e ardosia como textura, o cristal lapidado das gemas, e o volume vem de luz de verdade (filtro bisel:
// relevo pelo alfa com luz de cima a esquerda) em vez de gradiente liso e friso claro.
// Uso: node ferramentas/hud/moldura_dream.mjs  -> godot/dados/hud/dream/fundo.png e frente.png (2560x304)
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');
const aqui = path.dirname(new URL(import.meta.url).pathname);
const saida = path.join(aqui, '..', '..', 'godot', 'dados', 'hud', 'dream');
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


// material do Meshy (ferramentas/hud/meshy): [arquivo, recorte x, y, lado] em pixels da imagem de 1024
const uri = (n) => 'data:image/png;base64,' + fs.readFileSync(path.join(aqui, 'meshy', n + '.png')).toString('base64');
const CRISTAL = { x0: 139, y0: 146, w: 745, h: 743 };   // onde o losango do cristal2 fica na imagem
function textura(id, n, tam, rec) {
  const [x, y, l] = rec;
  const k = tam / l;
  return `<pattern id="${id}" patternUnits="userSpaceOnUse" width="${tam}" height="${tam}">
    <image href="${uri(n)}" x="${-x * k}" y="${-y * k}" width="${1024 * k}" height="${1024 * k}" preserveAspectRatio="none"/></pattern>`;
}

// bisel: relevo pelo alfa da peca, luz difusa e brilho de cima a esquerda; fica so dentro da peca
const bisel = (id, alto, brilho, desfoque) => `
  <filter id="${id}" x="-10%" y="-30%" width="120%" height="160%" color-interpolation-filters="sRGB">
    <feGaussianBlur in="SourceAlpha" stdDeviation="${desfoque}" result="b"/>
    <feDiffuseLighting in="b" surfaceScale="${alto}" diffuseConstant="1.15" lighting-color="#fff" result="d">
      <feDistantLight azimuth="225" elevation="38"/></feDiffuseLighting>
    <feSpecularLighting in="b" surfaceScale="${alto}" specularConstant="${brilho}" specularExponent="18" lighting-color="#fff5e0" result="s">
      <feDistantLight azimuth="225" elevation="42"/></feSpecularLighting>
    <feComposite in="SourceGraphic" in2="d" operator="arithmetic" k1="1" result="luz"/>
    <feComposite in="s" in2="SourceAlpha" operator="in" result="s2"/>
    <feComposite in="luz" in2="s2" operator="arithmetic" k2="1" k3=".55" result="tudo"/>
    <feComposite in="tudo" in2="SourceAlpha" operator="in"/>
  </filter>`;

const defs = `
<defs>
  ${textura('ferro', 'ferro', 46, [110, 110, 800])}
  ${textura('ouro', 'ouro', 34, [0, 0, 1024])}
  ${textura('pedra', 'pedra', 24, [240, 140, 560])}
  <linearGradient id="sombraV" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#000" stop-opacity="0"/><stop offset=".55" stop-color="#000" stop-opacity=".35"/>
    <stop offset="1" stop-color="#000" stop-opacity=".7"/></linearGradient>
  <linearGradient id="tintaOuro" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#d8b070"/><stop offset="1" stop-color="#7a5a26"/></linearGradient>
  <radialGradient id="poco" cx=".5" cy=".42" r=".62">
    <stop offset="0" stop-color="#141418"/><stop offset="1" stop-color="#020203"/></radialGradient>
  <filter id="sombra" x="-10%" y="-60%" width="120%" height="220%">
    <feDropShadow dx="0" dy="-.6" stdDeviation="1.8" flood-color="#000" flood-opacity=".75"/></filter>
  <filter id="sombraB" x="-20%" y="-20%" width="140%" height="160%">
    <feDropShadow dx=".3" dy=".7" stdDeviation=".5" flood-color="#000" flood-opacity=".85"/></filter>
  ${bisel('bFerro', 1.6, .35, .9)}
  ${bisel('bFino', 1.2, .7, .35)}
  ${bisel('bOuro', 1.4, .9, .3)}
  <filter id="sujeira" x="0" y="0" width="100%" height="100%">
    <feTurbulence type="fractalNoise" baseFrequency=".09" numOctaves="3" seed="4"/>
    <feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 -1.6 .9"/></filter>
  <!-- o cristal do Meshy em duas camadas: o claro das facetas soma, o escuro fecha -->
  <filter id="cristalClaro" color-interpolation-filters="sRGB">
    <feColorMatrix values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  .72 1.42 .27 0 -1.6"/></filter>
  <filter id="cristalEscuro" color-interpolation-filters="sRGB">
    <feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  -.27 -.53 -.1 0 .72"/></filter>
</defs>`;

const losango = (x, y, rx, ry) => `M${x},${y - ry} L${x + rx},${y} L${x},${y + ry} L${x - rx},${y} Z`;

// painel do meio: de uma gema a outra, topo em 437 com um bico no meio, desce ate o pe
const PAINEL = 'M200,480 V440 L206,437 H312 L320,433.6 L328,437 H434 L440,440 V480 Z';
// base embaixo das gemas ate as placas (metal com pontas, como as garras da HUD de la)
const BASE = 'M110,480 L116,463 L140,459 L160,462 L172,456 L184,476 L196,456 L208,462 V480 Z M432,480 V462 L444,456 L456,476 L468,456 L480,462 L500,459 L524,463 L530,480 Z';

// peca de ferro: textura, escurece pra baixo, sujeira nos cantos e o bisel por cima de tudo
const ferro = (d, extra = '') => `<g filter="url(#bFerro)"><path d="${d}" fill="url(#ferro)" ${extra}/>
  <path d="${d}" fill="url(#sombraV)"/></g>`;

function garras(x, y) {
  let s = '';
  for (const [dx, dy, a] of [[-0.62, 0.55, 135], [0.62, 0.55, 45], [-0.95, -0.05, 190], [0.95, -0.05, -10]]) {
    const cx = x + dx * RX, cy = y + dy * RY;
    s += `<g transform="rotate(${a} ${cx} ${cy})" filter="url(#sombraB)"><g filter="url(#bFino)">
      <path d="M${cx},${cy - 2.8} Q${cx + 5},${cy - 1.6} ${cx + 9.4},${cy} Q${cx + 5},${cy + 1.6} ${cx},${cy + 2.8} Z" fill="url(#ferro)"/></g></g>`;
  }
  return s;
}

const rebite = (x, y) => `<g filter="url(#sombraB)"><circle cx="${x}" cy="${y}" r="1.15" fill="url(#ouro)" filter="url(#bOuro)"/></g>`;

// sulco cavado no metal: escuro, sombra na borda de cima e a luz pegando na beirada de baixo
function sulco(x, y, w, h, r, fundoCor = '#060607') {
  return `<rect x="${x}" y="${y + .5}" width="${w}" height="${h}" rx="${r}" fill="#fff" opacity=".07"/>
    <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fundoCor}"/>
    <rect x="${x}" y="${y}" width="${w}" height="${Math.min(1.4, h / 2)}" rx="${r / 2}" fill="#000" opacity=".7"/>`;
}

function fundo() {
  let s = `<g filter="url(#sombra)">${ferro(BASE)}${ferro(PAINEL)}</g>
    <clipPath id="cp"><path d="${PAINEL}"/><path d="${BASE}"/></clipPath>
    <rect x="0" y="404" width="640" height="76" filter="url(#sujeira)" clip-path="url(#cp)" opacity=".55"/>`;
  for (const [a, b] of BARRAS) {
    const w = (b - a - 3 * 1.6) / 4;
    for (let k = 0; k < 4; k++) s += sulco(a + k * (w + 1.6), BY, w, BH, 1.2);
  }
  // encaixes de ardosia: skills, atual e pocoes
  for (const [x, y, w, h] of [...SKILLS, ATUAL, ...POCOES]) {
    s += `<rect x="${x - .3}" y="${y + .3}" width="${w + .6}" height="${h + .6}" rx="1.8" fill="#fff" opacity=".06"/>
      <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="1.6" fill="url(#pedra)"/>
      <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="1.6" fill="#000" opacity=".55"/>
      <rect x="${x}" y="${y}" width="${w}" height="${h * .45}" rx="1.6" fill="url(#sombraV)" transform="rotate(180 ${x + w / 2} ${y + h * .225})" opacity=".9"/>`;
  }
  s += sulco(0, 476.8, 640, 3.2, 0, '#05090c');
  for (const [x, y] of GEMAS) {
    s += `<path d="${losango(x, y, RX + 4, RY + 4)}" fill="#000" opacity=".6"/>
      <path d="${losango(x, y, RX, RY)}" fill="url(#poco)"/>`;
  }
  s += `<circle cx="${ENGRENAGEM[0]}" cy="${ENGRENAGEM[1]}" r="6.4" fill="#000" opacity=".7"/>`;
  return s;
}

function engrenagem(x, y) {
  let d = '';
  for (let k = 0; k < 8; k++) d += `<rect x="${x - 1}" y="${y - 5.2}" width="2" height="2.2" rx=".4" transform="rotate(${k * 45} ${x} ${y})"/>`;
  return `<g filter="url(#sombraB)"><g filter="url(#bOuro)" fill="url(#ouro)">
    <path fill-rule="evenodd" d="M${x - 4},${y} a4,4 0 1,0 8,0 a4,4 0 1,0 -8,0 M${x - 2.1},${y} a2.1,2.1 0 1,0 4.2,0 a2.1,2.1 0 1,0 -4.2,0"/>${d}</g></g>`;
}

const tracoOuro = (d, w) => `<g filter="url(#sombraB)"><path d="${d}" fill="none" stroke="url(#ouro)" stroke-width="${w}" stroke-linejoin="round" filter="url(#bOuro)"/></g>`;

function frente() {
  let s = '';
  s += tracoOuro('M200,440 L206,437 H312 L320,433.6 L328,437 H434 L440,440', 1.1);
  s += tracoOuro('M116,463 L140,459 L160,462 L172,456', .8) + tracoOuro('M468,456 L480,462 L500,459 L524,463', .8);
  // joia do meio, entre SD e AG
  s += `<g filter="url(#sombraB)"><path d="${losango(320, 441.6, 3.4, 4.2)}" fill="url(#ouro)" filter="url(#bOuro)"/></g>
    <path d="${losango(320, 441.6, 2, 2.6)}" fill="#8e1426"/>
    <path d="M320,439 L321.9,441.6 L320,441.6 Z" fill="#ff8a8a" opacity=".55"/>`;
  // moldura de ferro dos encaixes por cima do icone; a atual em ouro
  for (const [x, y, w, h] of [...SKILLS, ...POCOES]) {
    s += `<g filter="url(#bFino)"><rect x="${x + .5}" y="${y + .5}" width="${w - 1}" height="${h - 1}" rx="1.4" fill="none" stroke="url(#ferro)" stroke-width="1.3"/></g>
      <rect x="${x + 1.15}" y="${y + 1.15}" width="${w - 2.3}" height="${h - 2.3}" rx="1" fill="none" stroke="#000" stroke-width=".5" opacity=".8"/>`;
  }
  const [ax, ay, aw, ah] = ATUAL;
  s += `<g filter="url(#sombraB)"><rect x="${ax - .7}" y="${ay - .7}" width="${aw + 1.4}" height="${ah + 1.4}" rx="2" fill="none" stroke="url(#ouro)" stroke-width="1.5" filter="url(#bOuro)"/></g>
    <rect x="${ax + .45}" y="${ay + .45}" width="${aw - .9}" height="${ah - .9}" rx="1.3" fill="none" stroke="#000" stroke-width=".6"/>`;
  // as gemas: o cristal lapidado do Meshy por cima do liquido, aro de ferro com filete de ouro e garras
  const cri = uri('cristal2');
  for (const [x, y, cor] of GEMAS) {
    const sx = 2 * RX / CRISTAL.w, sy = 2 * RY / CRISTAL.h;
    const img = `x="${x - RX - CRISTAL.x0 * sx}" y="${y - RY - CRISTAL.y0 * sy}" width="${1024 * sx}" height="${1024 * sy}" preserveAspectRatio="none" href="${cri}"`;
    s += `<clipPath id="g${x}"><path d="${losango(x, y, RX, RY)}"/></clipPath>
      <g clip-path="url(#g${x})">
        <image ${img} filter="url(#cristalEscuro)" opacity=".85"/>
        <image ${img} filter="url(#cristalClaro)" opacity=".75"/>
      </g>
      <path d="${losango(x, y, RX + .6, RY + .6)}" fill="none" stroke="#000" stroke-width="1.2"/>
      <g filter="url(#sombraB)"><g filter="url(#bFerro)"><path fill-rule="evenodd" fill="url(#ferro)" d="${losango(x, y, RX + 4.3, RY + 4.3)} ${losango(x, y, RX + 1, RY + 1)}"/></g></g>
      <path d="${losango(x, y, RX + 2.2, RY + 2.2)}" fill="none" stroke="url(#ouro)" stroke-width=".5" opacity=".75"/>
      ${garras(x, y)}
      <g filter="url(#sombraB)"><path d="${losango(x, y - RY - 3.6, 2.3, 2.9)}" fill="url(#ouro)" filter="url(#bOuro)"/></g>
      <path d="${losango(x, y - RY - 3.6, 1.25, 1.6)}" fill="${cor}" opacity=".85"/>`;
  }
  // placas MU HELPER e LOJA (o texto sai do hud_mu.gd)
  for (const [x, y, w, h] of PLACAS) {
    const d = `M${x + 3},${y} H${x + w - 3} L${x + w},${y + h / 2} L${x + w - 3},${y + h} H${x + 3} L${x},${y + h / 2} Z`;
    const di = `M${x + 3.6},${y + 1.2} H${x + w - 3.6} L${x + w - 1.4},${y + h / 2} L${x + w - 3.6},${y + h - 1.2} H${x + 3.6} L${x + 1.4},${y + h / 2} Z`;
    s += `<g filter="url(#sombraB)"><g filter="url(#bFerro)"><path d="${d}" fill="url(#ferro)"/></g></g>
      <path d="${di}" fill="#000" opacity=".45"/>
      <path d="${di}" fill="none" stroke="url(#ouro)" stroke-width=".6" filter="url(#bOuro)"/>`;
  }
  s += engrenagem(...ENGRENAGEM);
  for (let k = 1; k < 10; k++) s += `<path d="${losango(k * 64, 478.4, 1.4, 1.7)}" fill="url(#ouro)" filter="url(#bOuro)"/>`;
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
