// Icones coloridos do menu F10 (03/11, no jeito do "Main Menu" da MuDream): um desenho por janela do jogo,
// com volume (gradiente, contorno escuro e brilho em cima). node menu.mjs grava godot/icones/menu/<nome>.png
// (128x128, fundo transparente) e hud_propostas/menu_icones.html pra conferir.
import { writeFileSync, mkdirSync } from 'node:fs';
import { createRequire } from 'module';
import path from 'node:path';

const L = (id, a, b, x2 = 0, y2 = 1) => `<linearGradient id="${id}" x1="0" y1="0" x2="${x2}" y2="${y2}"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient>`;
const R = (id, a, b, cx = '.35', cy = '.3') => `<radialGradient id="${id}" cx="${cx}" cy="${cy}" r=".8"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></radialGradient>`;
const borda = 'stroke="#0a0806" stroke-width="2.2" stroke-linejoin="round"';
const brilho = (d) => `<path d="${d}" fill="#fff" fill-opacity=".28"/>`;

export const MENU = {
  inventario: L('bo', '#b07a44', '#5a3518') + L('bt', '#f6d77a', '#a8781e') +
    `<path d="M14 26 C14 18 20 16 32 16 C44 16 50 18 50 26 L54 50 C54 56 48 58 32 58 C16 58 10 56 10 50 Z" fill="url(#bo)" ${borda}/>` +
    `<path d="M22 16 C22 8 42 8 42 16" fill="none" stroke="#3a2210" stroke-width="4"/>` +
    `<path d="M14 26 C22 32 42 32 50 26 L50 34 C42 40 22 40 14 34 Z" fill="#7a4b22" ${borda}/>` +
    `<rect x="27" y="31" width="10" height="11" rx="2" fill="url(#bt)" ${borda}/>` + brilho('M18 24 C22 20 30 19 36 19 C30 21 24 22 18 28 Z'),
  personagem: L('ca', '#e8ecf2', '#6b7480') + L('pl', '#ff5a4a', '#8a1010') +
    `<path d="M30 14 C30 6 38 2 48 4 C56 6 58 14 54 22 C52 14 46 10 40 12 C36 13 34 15 34 16 Z" fill="url(#pl)" ${borda}/>` +
    `<path d="M14 34 C14 18 22 12 32 12 C42 12 50 18 50 34 L50 50 L42 58 H22 L14 50 Z" fill="url(#ca)" ${borda}/>` +
    `<path d="M20 32 H44 V38 H35 V54 H29 V38 H20 Z" fill="#14161a"/>` + brilho('M18 30 C18 20 24 15 32 15 C26 18 22 24 21 32 Z'),
  quests: L('pe', '#fbe9bf', '#c79b55') + R('se', '#ff6b5a', '#7a0c0c') +
    `<path d="M12 10 H46 C50 10 52 13 52 16 V54 H18 C14 54 12 51 12 48 Z" fill="url(#pe)" ${borda}/>` +
    `<path d="M12 10 C8 10 6 13 6 16 C6 19 8 21 12 21" fill="#d8b070" ${borda}/>` +
    `<path d="M20 22 H44 M20 30 H44 M20 38 H36" stroke="#8a6332" stroke-width="2.4" stroke-linecap="round"/>` +
    `<circle cx="46" cy="48" r="9" fill="url(#se)" ${borda}/><path d="M42 54 L40 62 L46 58 L52 62 L50 54" fill="#a01818" ${borda}/>`,
  master: R('co', '#8ef08a', '#1d6a2a') + L('tr', '#9a6a3a', '#4a2c12') +
    `<path d="M28 58 L30 38 H34 L36 58 Z" fill="url(#tr)" ${borda}/>` +
    `<circle cx="20" cy="30" r="12" fill="url(#co)" ${borda}/><circle cx="44" cy="30" r="12" fill="url(#co)" ${borda}/>` +
    `<circle cx="32" cy="20" r="15" fill="url(#co)" ${borda}/>` +
    `<path d="M32 9 L34.6 15.4 L41.5 15.9 L36.2 20.3 L37.9 27 L32 23.3 L26.1 27 L27.8 20.3 L22.5 15.9 L29.4 15.4 Z" fill="#ffe27a" ${borda.replace('2.2', '1.4')}/>`,
  mover: L('mp', '#f2dfae', '#b9935a') +
    `<path d="M6 14 L22 8 L42 14 L58 8 V50 L42 56 L22 50 L6 56 Z" fill="url(#mp)" ${borda}/>` +
    `<path d="M22 8 V50 M42 14 V56" stroke="#8a6a3a" stroke-width="1.6"/>` +
    `<path d="M12 44 C18 36 26 40 30 32 C34 24 42 28 48 20" fill="none" stroke="#b02020" stroke-width="2.6" stroke-dasharray="4 3" stroke-linecap="round"/>` +
    `<path d="M44 16 L52 24 M52 16 L44 24" stroke="#b02020" stroke-width="3.2" stroke-linecap="round"/>`,
  minimapa: R('bu', '#fff6d0', '#c9a24a') + L('ar', '#f6d77a', '#8a6a1e') +
    `<circle cx="32" cy="32" r="26" fill="url(#ar)" ${borda}/><circle cx="32" cy="32" r="20" fill="url(#bu)" stroke="#6a4a12" stroke-width="1.5"/>` +
    `<path d="M32 12 L37 32 H27 Z" fill="#d42a2a" ${borda.replace('2.2', '1.2')}/><path d="M32 52 L27 32 H37 Z" fill="#e8ecf2" ${borda.replace('2.2', '1.2')}/>` +
    `<circle cx="32" cy="32" r="3" fill="#3a2a10"/>` + brilho('M16 22 C20 14 28 10 36 10 C28 14 22 18 18 26 Z'),
  chat: L('bl', '#7cc4ff', '#1f5bb5') +
    `<path d="M8 14 C8 10 11 8 15 8 H49 C53 8 56 10 56 14 V38 C56 42 53 44 49 44 H26 L14 56 L16 44 H15 C11 44 8 42 8 38 Z" fill="url(#bl)" ${borda}/>` +
    `<circle cx="20" cy="26" r="3.5" fill="#fff"/><circle cx="32" cy="26" r="3.5" fill="#fff"/><circle cx="44" cy="26" r="3.5" fill="#fff"/>` + brilho('M12 14 C12 12 14 11 16 11 H46 C30 13 20 15 12 20 Z'),
  comandos_chat: L('ro', '#c49aff', '#5a2aa8') +
    `<path d="M8 14 C8 10 11 8 15 8 H49 C53 8 56 10 56 14 V38 C56 42 53 44 49 44 H26 L14 56 L16 44 H15 C11 44 8 42 8 38 Z" fill="url(#ro)" ${borda}/>` +
    `<path d="M36 14 L26 38" stroke="#fff" stroke-width="5" stroke-linecap="round"/>` + brilho('M12 14 C12 12 14 11 16 11 H46 C30 13 20 15 12 20 Z'),
  comandos: L('la', '#ffc46a', '#c0601a') + L('az', '#8fd0ff', '#2a6ad0') +
    `<path d="M6 22 H40 V12 L58 26 L40 40 V30 H6 Z" fill="url(#la)" ${borda}/>` +
    `<path d="M58 42 H24 V32 L6 46 L24 60 V50 H58 Z" fill="url(#az)" ${borda}/>`,
  amigos: R('p1', '#9ff0a0', '#1f7a3a') + R('p2', '#9fd4ff', '#1f5aa0') + R('pk', '#ffe0c0', '#c08a5a') +
    `<path d="M30 58 C30 44 36 36 44 36 C52 36 58 44 58 58 Z" fill="url(#p2)" ${borda}/><circle cx="44" cy="26" r="9" fill="url(#pk)" ${borda}/>` +
    `<path d="M6 58 C6 42 12 34 22 34 C32 34 38 42 38 58 Z" fill="url(#p1)" ${borda}/><circle cx="22" cy="22" r="10" fill="url(#pk)" ${borda}/>`,
  guilda: L('ba', '#ff5a4a', '#7a0c10') + L('ha', '#f6d77a', '#8a6a1e') +
    `<rect x="10" y="4" width="4" height="56" rx="2" fill="url(#ha)" ${borda}/>` +
    `<path d="M14 8 H54 L46 22 L54 36 H14 Z" fill="url(#ba)" ${borda}/>` +
    `<path d="M31 13 L37 17 V24 C37 28 34 30 31 31 C28 30 25 28 25 24 V17 Z" fill="#f6d77a" ${borda.replace('2.2', '1.2')}/>` + brilho('M16 10 H50 L48 13 H16 Z'),
  gens: L('gv', '#ff6a5a', '#8a1418') + L('ga', '#6ab0ff', '#173f9a') +
    `<path d="M32 4 V60 C20 54 10 46 10 30 V12 Z" fill="url(#ga)" ${borda}/><path d="M32 4 L54 12 V30 C54 46 44 54 32 60 Z" fill="url(#gv)" ${borda}/>` +
    `<path d="M32 18 L36 28 L46 30 L38 36 L40 46 L32 40 L24 46 L26 36 L18 30 L28 28 Z" fill="#f6d77a" ${borda.replace('2.2', '1.2')}/>`,
  loja: L('ma', '#c08a52', '#6a4220') +
    `<rect x="10" y="30" width="44" height="26" fill="url(#ma)" ${borda}/>` +
    `<path d="M6 30 L12 10 H52 L58 30 Z" fill="#f2f2f2" ${borda}/>` +
    `<path d="M14 10 L10 30 H20 L22 10 Z M30 10 L28 30 H36 L34 10 Z M42 10 L44 30 H54 L50 10 Z" fill="#d42a2a"/>` +
    `<path d="M6 30 L12 10 H52 L58 30 Z" fill="none" ${borda}/>` +
    `<circle cx="24" cy="44" r="5" fill="#f6d77a" ${borda.replace('2.2', '1.4')}/><circle cx="38" cy="46" r="5" fill="#f6d77a" ${borda.replace('2.2', '1.4')}/>`,
  cash: L('j1', '#c8fbff', '#2ab0d8') + L('j2', '#6ad8f0', '#0a6a9a') +
    `<path d="M16 10 H48 L58 24 L32 58 L6 24 Z" fill="url(#j2)" ${borda}/>` +
    `<path d="M16 10 L24 24 H40 L48 10 Z M6 24 H58 M24 24 L32 58 L40 24" fill="url(#j1)" stroke="#0a3a50" stroke-width="1.4" stroke-linejoin="round"/>` + brilho('M18 13 L23 22 H12 Z'),
  helper: L('en', '#e8ecf2', '#6b7480') + L('es', '#f6d77a', '#8a6a1e') +
    `<path d="M32 6 L37 6 L38 13 L43 15 L49 11 L53 15 L49 21 L51 26 L58 27 V33 L51 34 L49 39 L53 45 L49 49 L43 45 L38 47 L37 54 H27 L26 47 L21 45 L15 49 L11 45 L15 39 L13 34 L6 33 V27 L13 26 L15 21 L11 15 L15 11 L21 15 L26 13 L27 6 Z" fill="url(#en)" ${borda}/>` +
    `<circle cx="32" cy="30" r="12" fill="#1a1c22"/>` +
    `<path d="M40 20 L44 16 L46 18 L42 22 L28 40 L24 36 Z" fill="url(#es)" ${borda.replace('2.2', '1.2')}/><path d="M22 38 L26 42 L22 46 L18 42 Z" fill="#8a6a1e"/>`,
  ligar_helper: R('vd', '#9fffa0', '#0f7a2a') +
    `<circle cx="32" cy="32" r="26" fill="url(#vd)" ${borda}/>` +
    `<path d="M22 20 A15 15 0 1 0 42 20" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round"/><path d="M32 12 V32" stroke="#fff" stroke-width="5" stroke-linecap="round"/>` + brilho('M14 26 C16 16 24 10 34 9 C26 13 20 18 17 28 Z'),
  menu_jogo: L('cz', '#5a5f6a', '#1e2026') +
    `<rect x="6" y="6" width="52" height="52" rx="12" fill="url(#cz)" ${borda}/>` +
    `<path d="M16 20 H48 M16 32 H48 M16 44 H48" stroke="#c9ced6" stroke-width="3.2" stroke-linecap="round"/>` +
    `<circle cx="38" cy="20" r="5" fill="#f6d77a" ${borda.replace('2.2', '1.4')}/><circle cx="24" cy="32" r="5" fill="#ff7a5a" ${borda.replace('2.2', '1.4')}/><circle cx="42" cy="44" r="5" fill="#7cc4ff" ${borda.replace('2.2', '1.4')}/>`,
  ajuda: L('lv', '#6ab0ff', '#173f9a') +
    `<circle cx="32" cy="32" r="26" fill="url(#lv)" ${borda}/>` +
    `<path d="M24 24 C24 16 40 16 40 24 C40 30 32 30 32 38" fill="none" stroke="#fff" stroke-width="5.5" stroke-linecap="round"/><circle cx="32" cy="47" r="3.6" fill="#fff"/>` + brilho('M14 26 C16 16 24 10 34 9 C26 13 20 18 17 28 Z'),
};

export const svgMenu = (n, tam = 64) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="${tam}" height="${tam}"><defs></defs>${MENU[n]}</svg>`;

if (process.argv[1] && process.argv[1].endsWith('menu.mjs')) {
  const require = createRequire(import.meta.url);
  const { chromium } = require('/usr/local/lib/node_modules/playwright');
  const aqui = path.dirname(new URL(import.meta.url).pathname);
  const saida = path.join(aqui, '../../godot/icones/menu');
  mkdirSync(saida, { recursive: true });
  const nav = await chromium.launch();
  const page = await nav.newPage({ viewport: { width: 128, height: 128 } });
  for (const n of Object.keys(MENU)) {
    await page.setContent(`<style>*{margin:0}body{background:transparent}</style>${svgMenu(n, 128)}`);
    await page.locator('svg').screenshot({ path: path.join(saida, n + '.png'), omitBackground: true });
  }
  await nav.close();
  writeFileSync(path.join(aqui, '../../hud_propostas/menu_icones.html'), `<!doctype html><meta charset="utf-8"><body style="background:#141418;color:#ddd;font:12px sans-serif;display:flex;flex-wrap:wrap;gap:14px;padding:16px">` +
    Object.keys(MENU).map(n => `<div style="text-align:center">${svgMenu(n, 80)}<br>${n}</div>`).join('') + '</body>');
  console.log('ok', Object.keys(MENU).length, 'icones em', saida);
}
