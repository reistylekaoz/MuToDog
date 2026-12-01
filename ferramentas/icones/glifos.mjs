// Glifos das skills (proposta de 03/11, depois das prints da MuDream): desenho prata em quadrado de metal escuro,
// aro dourado do tema Joia e um brilho de fundo na cor do elemento. Tudo SVG feito a mao, caixa de 64x64.
// Cada glifo e uma funcao que devolve o miolo do SVG; F() pinta cheio, S() so o contorno.

export const F = (d, extra = '') => `<path d="${d}" fill="url(#prata)" fill-rule="evenodd" ${extra}/>`;
export const S = (d, w = 3.5, extra = '') =>
  `<path d="${d}" fill="none" stroke="url(#prata)" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${extra}/>`;
export const C = (cx, cy, r, extra = '') => `<circle cx="${cx}" cy="${cy}" r="${r}" fill="url(#prata)" ${extra}/>`;
export const anel = (cx, cy, r, w = 3) => `<circle cx="${cx}" cy="${cy}" r="${r}" fill="none" stroke="url(#prata)" stroke-width="${w}"/>`;
export const G = (t, ...partes) => `<g transform="${t}">${partes.join('')}</g>`;
const rot = (a, x = 32, y = 32) => `rotate(${a} ${x} ${y})`;
const esc = (s, x = 32, y = 32) => `translate(${x} ${y}) scale(${s}) translate(${-x} ${-y})`;

function poligono(n, r1, r2, cx = 32, cy = 32, giro = -90) {
  const p = [];
  for (let i = 0; i < n * 2; i++) {
    const r = i % 2 ? r2 : r1, a = (giro + i * 180 / n) * Math.PI / 180;
    p.push(`${(cx + r * Math.cos(a)).toFixed(1)} ${(cy + r * Math.sin(a)).toFixed(1)}`);
  }
  return 'M' + p.join(' L') + ' Z';
}

export const g = {
  espada: () => F('M32 6 L36 13 L36 39 L28 39 L28 13 Z M18 39 H46 V44 H18 Z M29.5 44 H34.5 V53 H29.5 Z') + C(32, 56, 3),
  adaga: () => F('M32 14 L35.5 20 L35.5 38 L28.5 38 L28.5 20 Z M22 38 H42 V42 H22 Z M30 42 H34 V49 H30 Z') + C(32, 51.5, 2.5),
  corte: () => F('M10 52 Q16 16 54 8 Q26 22 10 52 Z'),
  corte2: () => F('M8 46 Q22 14 56 12 Q28 22 8 46 Z M14 56 Q30 30 58 28 Q34 34 14 56 Z'),
  lua: () => F('M42 8 A25 25 0 1 0 42 56 A19 19 0 1 1 42 8 Z'),
  chama: () => F('M32 5 C40 17 48 24 46 38 C45 50 38 57 32 57 C24 57 17 50 17 40 C17 30 24 26 26 17 C29 23 30 28 33 30 C35 22 34 13 32 5 Z M32 54 C27 54 24 50 24 45 C24 40 28 37 30 32 C32 37 38 40 38 45 C38 50 36 54 32 54 Z'),
  chamaP: (x, y, s) => G(`translate(${x} ${y}) scale(${s}) translate(-32 -32)`, g.chama()),
  gota: () => F('M32 6 C40 20 47 29 47 40 A15 15 0 0 1 17 40 C17 29 24 20 32 6 Z M25 40 A7 7 0 0 0 30 48 A9 9 0 0 1 25 40 Z'),
  cristal: () => S('M32 8 V56 M11.2 20 L52.8 44 M11.2 44 L52.8 20', 3.5) +
    S('M26 12 L32 18 L38 12 M26 52 L32 46 L38 52 M13 27 L21 25 L18 17 M51 37 L43 39 L46 47 M13 37 L21 39 L18 47 M51 27 L43 25 L46 17', 2.5),
  raio: () => F('M37 4 L17 34 L29 34 L23 60 L47 26 L35 26 L42 4 Z'),
  tornado: () => S('M10 13 Q32 22 54 13 M14 23 Q32 31 50 23 M19 33 Q32 40 45 33 M24 42 Q32 47 40 42 M28 50 Q32 53 35 51', 3.5),
  espiral: () => S('M32 32 a3 3 0 0 1 6 0 a6 6 0 0 1 -12 0 a9 9 0 0 1 18 0 a12 12 0 0 1 -24 0 a15 15 0 0 1 30 0 a18 18 0 0 1 -36 0', 3),
  estrela: (cx = 32, cy = 32, r = 22) => F(poligono(5, r, r * 0.42, cx, cy)),
  brilho: (cx = 32, cy = 32, r = 22) => F(poligono(4, r, r * 0.22, cx, cy)),
  explosao: () => F(poligono(12, 26, 13)) + `<circle cx="32" cy="32" r="8" fill="#111"/>`,
  meteoro: (cx = 40, cy = 24, r = 10) =>
    S(`M${cx - r * 0.7} ${cy + r * 0.7} L${cx - r * 3} ${cy + r * 3} M${cx - r * 1.1} ${cy} L${cx - r * 2.8} ${cy + r * 1.6} M${cx} ${cy + r * 1.1} L${cx - r * 1.6} ${cy + r * 2.8}`, 3) + C(cx, cy, r),
  caveira: () => F('M32 7 C18 7 11 17 11 28 C11 36 15 40 20 42 V51 H44 V42 C49 40 53 36 53 28 C53 17 46 7 32 7 Z M24 25 A5.5 5.5 0 1 0 24.01 25 Z M40 25 A5.5 5.5 0 1 0 40.01 25 Z M32 35 L28.5 42 H35.5 Z') +
    `<path d="M26 45 V51 M32 45 V51 M38 45 V51" stroke="#111" stroke-width="2"/>`,
  fantasma: () => F('M17 55 V28 A15 15 0 0 1 47 28 V55 L41.5 49 L36.5 55 L32 49 L27.5 55 L22.5 49 Z M26 25 A3.5 4.5 0 1 0 26.01 25 Z M38 25 A3.5 4.5 0 1 0 38.01 25 Z'),
  escudo: () => F('M32 5 L53 12 V30 C53 44 44 52 32 59 C20 52 11 44 11 30 V12 Z M32 11 L47 16.5 V30 C47 41 41 47 32 53 C23 47 17 41 17 30 V16.5 Z'),
  escudoCheio: () => F('M32 5 L53 12 V30 C53 44 44 52 32 59 C20 52 11 44 11 30 V12 Z'),
  coracao: () => F('M32 55 C10 41 7 28 11 20 C15 11 28 11 32 21 C36 11 49 11 53 20 C57 28 54 41 32 55 Z'),
  flecha: () => S('M12 52 L46 18', 3.5) + F('M52 12 L37 16 L48 27 Z') + S('M17 47 L10 47 M17 47 L17 54 M22 42 L15 42 M22 42 L22 49', 2.5),
  arco: () => S('M22 6 Q54 32 22 58', 4.5) + S('M22 6 L22 58', 1.3) + S('M10 32 H48', 3) + F('M54 32 L44 27 L44 37 Z'),
  setaCima: () => F('M32 6 L51 27 H40 V56 H24 V27 H13 Z'),
  setaBaixo: () => F('M32 58 L51 37 H40 V8 H24 V37 H13 Z'),
  onda: () => S('M6 22 q6.5 -9 13 0 t13 0 t13 0 t13 0 M6 34 q6.5 -9 13 0 t13 0 t13 0 t13 0 M6 46 q6.5 -9 13 0 t13 0 t13 0 t13 0', 3.5),
  terremoto: () => F('M4 40 H22 L26 34 L30 42 L36 30 L40 40 H60 V58 H4 Z') + S('M30 42 L28 50 L33 56 M36 30 L34 22 M40 40 L46 48', 2.5) +
    F('M14 18 L22 14 L26 22 L18 26 Z M42 10 L50 12 L48 20 L41 18 Z'),
  olho: () => F('M5 32 Q32 8 59 32 Q32 56 5 32 Z M32 22 A10 10 0 1 0 32.01 22 Z') + C(32, 32, 5),
  olhoFechado: () => S('M7 30 Q32 50 57 30', 4) + S('M14 38 L10 45 M24 43 L22 51 M40 43 L42 51 M50 38 L54 45', 2.5),
  garra: () => S('M16 10 Q24 32 16 54 M30 8 Q38 32 30 56 M44 10 Q52 32 44 54', 4.5),
  lanca: () => S('M14 50 L44 20', 3.5) + F('M54 10 L49 26 L44 20 L38 15 Z M10 54 L14 50 L16 52 L12 56 Z'),
  pessoa: () => C(32, 15, 7) + F('M18 56 C18 37 23 26 32 26 C41 26 46 37 46 56 Z'),
  portal: () => `<ellipse cx="32" cy="34" rx="22" ry="24" fill="none" stroke="url(#prata)" stroke-width="3.5"/>` +
    `<ellipse cx="32" cy="34" rx="14" ry="16" fill="none" stroke="url(#prata)" stroke-width="2" stroke-dasharray="5 4"/>`,
  orbe: (cx = 32, cy = 32, r = 15) => C(cx, cy, r) + `<circle cx="${cx - r * 0.35}" cy="${cy - r * 0.35}" r="${r * 0.3}" fill="#fff" fill-opacity=".9"/>`,
  cruz: () => F('M27 6 H37 L36 22 L52 21 V31 L36 30 L37 58 H27 L28 30 L12 31 V21 L28 22 Z'),
  corrente: () => G(rot(-45), `<rect x="10" y="25" width="20" height="14" rx="7" fill="none" stroke="url(#prata)" stroke-width="4"/>`,
    `<rect x="34" y="25" width="20" height="14" rx="7" fill="none" stroke="url(#prata)" stroke-width="4"/>`) + S('M26 38 L38 26', 4),
  asa: () => F('M6 22 C22 20 40 11 58 8 C52 18 54 28 58 40 C47 36 41 38 35 45 C31 39 25 37 18 41 C18 33 14 27 6 22 Z') +
    `<path d="M22 26 L34 41 M34 18 L40 38 M46 14 L48 34" stroke="#111" stroke-width="2"/>`,
  punho: () => F('M18 24 C18 20 21 18 24 18 H44 C48 18 50 21 50 25 V40 C50 50 44 56 34 56 H28 C22 56 18 51 18 45 Z') +
    `<path d="M27 18 V30 M35 18 V30 M43 18 V30 M18 31 H50" stroke="#111" stroke-width="2.2"/>` + F('M12 30 C12 27 14 26 16 26 H22 V36 H16 C14 36 12 35 12 32 Z'),
  livro: () => F('M8 14 C16 10 26 11 31 16 V54 C26 49 16 48 8 52 Z M56 14 C48 10 38 11 33 16 V54 C38 49 48 48 56 52 Z'),
  runa: () => anel(32, 32, 22, 3) + S('M32 14 L32 50 M22 22 L42 42 M42 22 L22 42', 2.5) + anel(32, 32, 7, 2.5),
  martelo: () => G(rot(-35), F('M18 10 H46 V24 H18 Z M29 24 H35 V58 H29 Z')),
  bigorna: () => F('M8 18 H48 C52 18 56 20 58 24 H44 C42 30 38 32 36 34 V42 H44 V50 H16 V42 H24 V34 C18 30 12 26 8 18 Z'),
  alvo: () => anel(32, 32, 22, 3) + anel(32, 32, 13, 3) + C(32, 32, 5),
  coroa: () => F('M8 46 L12 18 L23 30 L32 12 L41 30 L52 18 L56 46 Z M8 50 H56 V56 H8 Z'),
  chifres: () => F('M10 10 C12 26 20 34 30 36 L26 28 C20 26 15 20 10 10 Z M54 10 C52 26 44 34 34 36 L38 28 C44 26 49 20 54 10 Z') + C(32, 44, 12),
  teia: () => S('M32 8 V56 M8 32 H56 M15 15 L49 49 M49 15 L15 49', 2) + S('M32 18 L42 22 L46 32 L42 42 L32 46 L22 42 L18 32 L22 22 Z M32 28 L35 29 L36 32 L35 35 L32 36 L29 35 L28 32 L29 29 Z', 2),
  bolhas: () => anel(22, 40, 9, 3) + anel(42, 28, 7, 3) + anel(36, 48, 5, 2.5) + anel(26, 18, 5, 2.5),
  ampulheta: () => F('M14 6 H50 V12 C50 22 38 28 36 32 C38 36 50 42 50 52 V58 H14 V52 C14 42 26 36 28 32 C26 28 14 22 14 12 Z M20 12 C20 20 30 26 32 30 C34 26 44 20 44 12 Z'),
  dragao: () => F('M8 40 C12 26 24 16 38 14 L46 6 L46 15 C52 17 56 22 58 28 L50 30 L56 36 C48 38 42 36 38 34 C34 40 28 46 18 50 L22 42 C16 44 12 44 8 40 Z M44 21 A2.5 2.5 0 1 0 44.01 21 Z'),
  fenix: () => F('M32 12 C36 12 38 16 37 20 C46 14 54 10 60 12 C54 18 50 24 42 28 C46 30 48 34 46 40 C42 36 38 36 36 40 L40 56 L32 48 L24 56 L28 40 C26 36 22 36 18 40 C16 34 18 30 22 28 C14 24 10 18 4 12 C10 10 18 14 27 20 C26 16 28 12 32 12 Z'),
  feixe: () => S('M8 56 L52 12', 8) + S('M8 56 L52 12', 3, 'stroke="#fff"') + C(54, 10, 6),
  plasma: () => anel(32, 32, 10, 3) + S('M32 8 Q40 20 32 22 M56 32 Q44 40 42 32 M32 56 Q24 44 32 42 M8 32 Q20 24 22 32', 3) + C(32, 32, 5),
  barreira: () => anel(32, 32, 24, 3) + `<circle cx="32" cy="32" r="18" fill="url(#prata)" fill-opacity=".25"/>`,
  maoAberta: () => F('M20 56 C14 48 12 40 12 34 C12 31 15 30 17 32 L22 38 V14 C22 11 27 11 27 14 V30 V10 C27 7 32 7 32 10 V30 V12 C32 9 37 9 37 12 V30 V16 C37 13 42 13 42 16 V40 C42 48 40 52 36 56 Z'),
  pegada: () => F('M24 30 C18 30 14 38 16 48 C18 56 26 58 30 52 C34 46 32 30 24 30 Z') + C(18, 22, 4) + C(26, 16, 4) + C(35, 18, 4) + C(42, 26, 4),
  lua2: () => F('M38 6 A26 26 0 1 0 58 40 A20 20 0 0 1 38 6 Z'),
  vento: () => S('M6 22 H40 a7 7 0 1 0 -7 -7 M6 34 H50 a7 7 0 1 1 -7 7 M10 46 H30 a5 5 0 1 1 -5 5', 3.5),
  quebrado: () => F('M32 5 L53 12 V30 C53 44 44 52 32 59 L34 44 L28 36 L34 26 L30 18 Z') + F('M28 5.5 L26 18 L30 26 L24 36 L30 44 L28 58 C18 51 11 44 11 30 V12 Z', 'fill-opacity=".55"'),
};

// selos de canto: + (fortalece), coroa (maestria), seta (aumenta), numeral (nivel)
export const selo = {
  mais: () => `<circle cx="51" cy="51" r="9" fill="#1a140a" stroke="#d9b46a" stroke-width="1.5"/><path d="M51 46 V56 M46 51 H56" stroke="#f2d48c" stroke-width="2.6" stroke-linecap="round"/>`,
  coroa: () => `<circle cx="51" cy="51" r="9" fill="#1a140a" stroke="#d9b46a" stroke-width="1.5"/><path d="M45.5 54.5 L46.5 47 L49 50.5 L51 46 L53 50.5 L55.5 47 L56.5 54.5 Z" fill="#f2d48c"/>`,
  sobe: () => `<circle cx="51" cy="51" r="9" fill="#0d1a10" stroke="#d9b46a" stroke-width="1.5"/><path d="M51 45.5 L56 52 H53 V56 H49 V52 H46 Z" fill="#8ff0a0"/>`,
  desce: () => `<circle cx="51" cy="51" r="9" fill="#1a0d0d" stroke="#d9b46a" stroke-width="1.5"/><path d="M51 56.5 L56 50 H53 V46 H49 V50 H46 Z" fill="#ff9a8a"/>`,
  num: (n) => `<circle cx="13" cy="13" r="8" fill="#1a140a" stroke="#8a6a2e" stroke-width="1.2"/><text x="13" y="16.6" font-family="Cinzel,serif" font-weight="700" font-size="10" text-anchor="middle" fill="#f2d48c">${n}</text>`,
  x: () => `<circle cx="51" cy="51" r="9" fill="#1a0d0d" stroke="#d9b46a" stroke-width="1.5"/><path d="M47 47 L55 55 M55 47 L47 55" stroke="#ff8a7a" stroke-width="2.6" stroke-linecap="round"/>`,
};

export const ELEMENTOS = {
  fogo: '#ff6a1a', gelo: '#5fd4ff', raio: '#ffe14a', veneno: '#6fe04a', trevas: '#b05cff', luz: '#ffe9a8',
  vento: '#8ff0d0', terra: '#d0954a', sangue: '#ff3048', fisico: '#c8cdd6', buff: '#d9b46a', agua: '#3a8bff',
};

let serie = 0;
export function icone(glifo, elem = 'fisico', selos = '', tam = 64) {
  const cor = ELEMENTOS[elem] || elem;
  // ids unicos: varios SVG na mesma pagina dividem o espaco de ids (e o brilho muda de cor em cada um)
  const u = 'i' + (serie++).toString(36);
  return svg(cor, glifo, selos, tam).replace(/(id="|url\(#)(fundo|prata|luz|sombra)/g, `$1$2${u}`);
}

function svg(cor, glifo, selos, tam) {
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="${tam}" height="${tam}">
<defs>
<linearGradient id="fundo" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#34343c"/><stop offset="1" stop-color="#0b0b0e"/></linearGradient>
<linearGradient id="prata" gradientUnits="userSpaceOnUse" x1="26" y1="6" x2="38" y2="58"><stop offset="0" stop-color="#ffffff"/><stop offset=".55" stop-color="#cfd3da"/><stop offset="1" stop-color="#80868f"/></linearGradient>
<radialGradient id="luz"><stop offset="0" stop-color="${cor}" stop-opacity=".55"/><stop offset=".55" stop-color="${cor}" stop-opacity=".18"/><stop offset="1" stop-color="${cor}" stop-opacity="0"/></radialGradient>
<filter id="sombra" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="1.4" stdDeviation="1.1" flood-color="#000" flood-opacity=".95"/></filter>
</defs>
<rect x="1" y="1" width="62" height="62" rx="9" fill="url(#fundo)" stroke="#8a6a2e" stroke-width="1.6"/>
<circle cx="32" cy="33" r="27" fill="url(#luz)"/>
<g filter="url(#sombra)">${glifo}</g>
<path d="M12 3.6 H52" stroke="#fff" stroke-opacity=".16" stroke-width="1.2" stroke-linecap="round"/>
${selos}
</svg>`;
}
