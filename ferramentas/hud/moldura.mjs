// Moldura da HUD remaster em 4x (04/11): metal forjado com friso ouro, encaixes das skills, pocoes e botoes, sulco da exp,
// e os orbes com aro de ouro, joia no alto e vidro. Coordenadas da tela de referencia 640x480 (as mesmas do hud_mu.gd),
// faixa de y 404 a 480. Duas camadas: fundo (atras do que muda) e frente (por cima do liquido e dos icones).
// Uso: node ferramentas/hud/moldura.mjs  -> godot/dados/hud/remaster/fundo.png e frente.png (2560x304)
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');
const aqui = path.dirname(new URL(import.meta.url).pathname);
const saida = path.join(aqui, '..', '..', 'godot', 'dados', 'hud', 'remaster');
fs.mkdirSync(saida, { recursive: true });

const ESC = 4, Y0 = 404, ALT = 76;
const ORBES = [[100, 446, '#e8333f', '#5c0710'], [540, 446, '#3a78ff', '#081a5c']];
const R = 28;
const SLOTS = [...Array(10)].map((_, i) => [154 + i * 30, 437]).concat([[458, 437]]);
const POCOES = [...Array(4)].map((_, i) => [16 + (i % 2) * 26 + 11, 428 + Math.floor(i / 2) * 26 + 11]);
const BOTOES = [...Array(5)].map((_, i) => [576 + (i % 3) * 21 + 9.5, 430 + Math.floor(i / 3) * 24 + 9.5]);
const EXP = [136, 469, 368, 8];

const defs = `
<defs>
  <linearGradient id="metal" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#3b3b44"/><stop offset=".18" stop-color="#2a2a31"/>
    <stop offset=".6" stop-color="#1a1a1f"/><stop offset="1" stop-color="#0d0d10"/></linearGradient>
  <linearGradient id="ouro" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#fff0c0"/><stop offset=".25" stop-color="#f2d48c"/><stop offset=".55" stop-color="#c99a4a"/>
    <stop offset=".8" stop-color="#8a6a2e"/><stop offset="1" stop-color="#5a4318"/></linearGradient>
  <linearGradient id="ouroD" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#fff0c0"/><stop offset=".3" stop-color="#e3bf73"/><stop offset=".55" stop-color="#8a6a2e"/>
    <stop offset=".75" stop-color="#d9b46a"/><stop offset="1" stop-color="#4a3510"/></linearGradient>
  <linearGradient id="ouroH" x1="0" y1="0" x2="1" y2="0">
    <stop offset="0" stop-color="#d9b46a" stop-opacity="0"/><stop offset=".2" stop-color="#d9b46a"/>
    <stop offset=".5" stop-color="#fff0c0"/><stop offset=".8" stop-color="#d9b46a"/><stop offset="1" stop-color="#d9b46a" stop-opacity="0"/></linearGradient>
  <linearGradient id="encaixe" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#050404"/><stop offset=".5" stop-color="#3a2c12"/><stop offset="1" stop-color="#c9a052"/></linearGradient>
  <radialGradient id="poco" cx=".5" cy=".4" r=".6">
    <stop offset="0" stop-color="#1c1c22"/><stop offset="1" stop-color="#040405"/></radialGradient>
  <radialGradient id="vidroSombra" cx=".5" cy=".45" r=".55">
    <stop offset=".62" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".6"/></radialGradient>
  <radialGradient id="vidroBrilho" cx=".5" cy=".5" r=".5">
    <stop offset="0" stop-color="#fff" stop-opacity=".55"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
  <filter id="ruido" x="0" y="0" width="100%" height="100%">
    <feTurbulence type="fractalNoise" baseFrequency="1.6 0.08" numOctaves="2" seed="7"/>
    <feColorMatrix values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 .55 -.2"/></filter>
  <filter id="sombra" x="-10%" y="-40%" width="120%" height="180%">
    <feDropShadow dx="0" dy="-1" stdDeviation="2" flood-color="#000" flood-opacity=".7"/></filter>
  <filter id="brilhoJoia"><feGaussianBlur stdDeviation="1.2"/></filter>
</defs>`;

// contorno da faixa: lados mais altos (424) e o trilho do meio em 432
const FAIXA = 'M2,480 V436 Q2,424 14,424 H124 Q133,424 136,432 H504 Q507,424 516,424 H626 Q638,424 638,436 V480 Z';
const TOPO = 'M2,480 V436 Q2,424 14,424 H124 Q133,424 136,432 H504 Q507,424 516,424 H626 Q638,424 638,436 V480';

function voluta(x, y, lado) {
  // arabesco ouro: S deitado saindo da joia do meio
  const s = lado;
  return `<path d="M${x},${y} c${s * 6},-4 ${s * 12},3 ${s * 18},-1 c${s * 4},-3 ${s * 3},-7 ${s * -1},-6 c${s * -3},1 ${s * -2},4 ${s * 1},4"
    fill="none" stroke="url(#ouro)" stroke-width=".9" stroke-linecap="round"/>
    <path d="M${x + s * 20},${y - 1} c${s * 10},-2 ${s * 30},1 ${s * 60},0" fill="none" stroke="url(#ouroH)" stroke-width=".6" opacity=".8"/>`;
}

function joia(x, y, cor, tam = 3) {
  return `<g><path d="M${x},${y - tam - 1.2} L${x + tam + 1.2},${y} L${x},${y + tam + 1.2} L${x - tam - 1.2},${y} Z" fill="url(#ouroD)" stroke="#2a1c06" stroke-width=".4"/>
    <path d="M${x},${y - tam} L${x + tam},${y} L${x},${y + tam} L${x - tam},${y} Z" fill="${cor}"/>
    <path d="M${x},${y - tam} L${x + tam},${y} L${x},${y} Z" fill="#fff" opacity=".35"/>
    <circle cx="${x - tam * .3}" cy="${y - tam * .35}" r="${tam * .22}" fill="#fff" opacity=".9"/></g>`;
}

function rebite(x, y) {
  return `<circle cx="${x}" cy="${y}" r="1.3" fill="url(#ouroD)" stroke="#1a1206" stroke-width=".3"/><circle cx="${x - .35}" cy="${y - .4}" r=".4" fill="#fff" opacity=".8"/>`;
}

function medalhao(x, y, r) {
  return `<circle cx="${x}" cy="${y}" r="${r + 1.4}" fill="#000" opacity=".6"/>
    <circle cx="${x}" cy="${y}" r="${r}" fill="url(#poco)"/>
    <circle cx="${x}" cy="${y}" r="${r - .3}" fill="none" stroke="url(#ouroD)" stroke-width="1.3"/>
    <circle cx="${x}" cy="${y}" r="${r - 1.4}" fill="none" stroke="#000" stroke-width=".5" opacity=".8"/>`;
}

function fundo() {
  let s = `<path d="${FAIXA}" fill="url(#metal)" filter="url(#sombra)"/>
    <clipPath id="cf"><path d="${FAIXA}"/></clipPath>
    <rect x="0" y="404" width="640" height="76" filter="url(#ruido)" clip-path="url(#cf)" opacity=".10"/>
    <path d="M6,438 Q6,428 16,428 H122" fill="none" stroke="#fff" stroke-opacity=".07" stroke-width=".8"/>
    <path d="M518,428 H624 Q634,428 634,438" fill="none" stroke="#fff" stroke-opacity=".07" stroke-width=".8"/>
    <path d="M140,435.5 H500" stroke="#fff" stroke-opacity=".06" stroke-width=".8"/>`;
  // paineis gravados dos lados (pocoes e botoes) e do trilho
  s += `<rect x="8" y="430" width="62" height="46" rx="5" fill="#000" opacity=".25" stroke="#8a6a2e" stroke-opacity=".35" stroke-width=".5"/>`;
  s += `<rect x="572" y="428" width="64" height="48" rx="5" fill="#000" opacity=".25" stroke="#8a6a2e" stroke-opacity=".35" stroke-width=".5"/>`;
  // encaixes das skills
  for (const [x, y] of SLOTS) {
    s += `<rect x="${x - 1.2}" y="${y - 1.2}" width="30.4" height="30.4" rx="4" fill="#000" opacity=".55"/>
      <rect x="${x}" y="${y}" width="28" height="28" rx="3" fill="#060608"/>
      <rect x="${x + .4}" y="${y + .4}" width="27.2" height="27.2" rx="2.8" fill="none" stroke="url(#encaixe)" stroke-width=".9"/>`;
  }
  // separador entre o 0 e a skill atual
  s += joia(455, 451, '#d9b46a', 1.6);
  // sulco da exp
  const [ex, ey, ew, eh] = EXP;
  s += `<rect x="${ex - 2}" y="${ey - 1.5}" width="${ew + 4}" height="${eh + 3}" rx="3" fill="#000" opacity=".7"/>
    <rect x="${ex - 1.2}" y="${ey - .8}" width="${ew + 2.4}" height="${eh + 1.6}" rx="2.4" fill="#050506" stroke="url(#encaixe)" stroke-width=".7"/>`;
  s += rebite(ex - 5, ey + eh / 2) + rebite(ex + ew + 5, ey + eh / 2);
  // pocoes e botoes
  for (const [x, y] of POCOES) s += medalhao(x, y, 11);
  for (const [x, y] of BOTOES) s += medalhao(x, y, 9.5);
  // poco dos orbes
  for (const [x, y] of ORBES) {
    s += `<circle cx="${x}" cy="${y}" r="${R + 9}" fill="#000" opacity=".45"/>
      <circle cx="${x}" cy="${y}" r="${R + 2}" fill="url(#poco)"/>`;
  }
  return s;
}

function frente() {
  let s = '';
  // friso ouro no contorno de cima e embaixo
  s += `<mask id="semOrbe"><rect x="0" y="404" width="640" height="76" fill="#fff"/>${ORBES.map(([x, y]) => `<circle cx="${x}" cy="${y}" r="${R + 4.5}" fill="#000"/>`).join('')}</mask>
    <g mask="url(#semOrbe)"><path d="${TOPO}" fill="none" stroke="#000" stroke-width="2.2" opacity=".8"/>
    <path d="${TOPO}" fill="none" stroke="url(#ouro)" stroke-width="1.1"/></g>
    <path d="M140,437.2 H500" stroke="url(#ouroH)" stroke-width=".5" opacity=".7"/>
    <rect x="2" y="478.6" width="636" height="1.4" fill="url(#ouroH)" opacity=".9"/>`;
  // joia do meio e arabescos
  s += voluta(314, 432.2, -1) + voluta(326, 432.2, 1) + joia(320, 432, '#c0263a', 3.2);
  // rebites
  for (const x of [8, 70, 572, 632]) s += rebite(x, 475);
  // borda dos encaixes das skills por cima do icone e a plaquinha do numero
  SLOTS.forEach(([x, y], i) => {
    s += `<rect x="${x + .5}" y="${y + .5}" width="27" height="27" rx="2.6" fill="none" stroke="#000" stroke-width="1.2" opacity=".85"/>
      <path d="M${x + 2},${y + 1.3} H${x + 26}" stroke="#fff" stroke-opacity=".25" stroke-width=".5"/>`;
    if (i < 10) s += `<path d="M${x + .8},${y + .8} H${x + 9} Q${x + 10},${y + .8} ${x + 10},${y + 2} V${y + 8} Q${x + 10},${y + 10} ${x + 8},${y + 10} H${x + .8} Z"
      fill="#000" opacity=".72"/><path d="M${x + 10},${y + 3} V${y + 8} Q${x + 10},${y + 10} ${x + 8},${y + 10} H${x + 2}" fill="none" stroke="#8a6a2e" stroke-width=".5"/>`;
  });
  // skill atual: moldura dupla de ouro com asas
  const [ax, ay] = SLOTS[10];
  s += `<rect x="${ax - 1.6}" y="${ay - 1.6}" width="31.2" height="31.2" rx="4" fill="none" stroke="url(#ouroD)" stroke-width="1.3"/>
    <path d="M${ax - 2},${ay + 8} l-3,6 l3,6 M${ax + 30},${ay + 8} l3,6 l-3,6" fill="none" stroke="url(#ouro)" stroke-width=".9" stroke-linejoin="round"/>`;
  // orbes: sombra por dentro, brilho do vidro, aro de ouro, joia no alto e garras
  ORBES.forEach(([x, y, claro], k) => {
    const lado = k === 0 ? 1 : -1;
    s += `<circle cx="${x}" cy="${y}" r="${R}" fill="url(#vidroSombra)"/>
      <ellipse cx="${x - 8}" cy="${y - 13}" rx="14" ry="8" transform="rotate(-25 ${x - 8} ${y - 13})" fill="url(#vidroBrilho)"/>
      <ellipse cx="${x - 13}" cy="${y - 9}" rx="2.2" ry="1.4" transform="rotate(-40 ${x - 13} ${y - 9})" fill="#fff" opacity=".7"/>
      <path d="M${x - 18},${y + 17} A${R - 3},${R - 3} 0 0 0 ${x + 18},${y + 17}" fill="none" stroke="#fff" stroke-opacity=".18" stroke-width="1.2" stroke-linecap="round"/>
      <circle cx="${x}" cy="${y}" r="${R + .6}" fill="none" stroke="#000" stroke-width="1"/>
      <circle cx="${x}" cy="${y}" r="${R + 2.4}" fill="none" stroke="url(#ouroD)" stroke-width="2.8"/>
      <circle cx="${x}" cy="${y}" r="${R + 2.4}" fill="none" stroke="#000" stroke-width=".35" stroke-dasharray="1 2.2" opacity=".55"/>
      <circle cx="${x}" cy="${y}" r="${R + 4.1}" fill="none" stroke="#000" stroke-width=".7" opacity=".9"/>`;
    // garras em 4 pontos do aro
    for (const a of [45, 135, 225, 315]) {
      const rad = a * Math.PI / 180, cx = x + Math.cos(rad) * (R + 2.4), cy = y + Math.sin(rad) * (R + 2.4);
      s += `<g transform="rotate(${a + 90} ${cx} ${cy})"><path d="M${cx - 2.2},${cy + 1.5} L${cx},${cy - 2.6} L${cx + 2.2},${cy + 1.5} Z" fill="url(#ouroD)" stroke="#2a1c06" stroke-width=".3"/></g>`;
    }
    // ponte do orbe pro trilho (volta de ouro)
    const bx = x + lado * (R + 4);
    s += `<path d="M${bx - lado},${y - 9} c${lado * 3},-2 ${lado * 5},-6 ${lado * 4},-10 c${lado * -0.5},-2 ${lado * -3},-2 ${lado * -3},0 c0,1.5 ${lado * 1.5},2 ${lado * 2},1"
        fill="none" stroke="url(#ouro)" stroke-width=".9" stroke-linecap="round"/>`;
    s += joia(x, y - R - 3.2, claro, 2.8);
  });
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
