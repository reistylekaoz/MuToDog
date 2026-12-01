// Proposta de tema das janelas (14/11, pedido do Murilo: "background das janelas, botoes, fonte e caixa de texto
// de input, um padrao menos artificial e um pouco mais exclusivo"). Mesmas pecas e tamanhos do janela_dream.mjs
// (o azul padrao), mas com MATERIAL do Meshy em tudo (meshy/t<N>_*_c.png, recorte tileavel) e sem brilho de
// plastico: luz so pelo bisel do alfa, sombra de recesso nos campos, acento fino no mouse.
//   1 Ferro e couro: couro escuro no fundo, aco escovado na moldura e nos botoes, rebites, acento ambar
//   2 Pergaminho e bronze: pergaminho escuro no fundo, bronze com patina na moldura e nos botoes
//   3 Obsidiana e prata: obsidiana polida no fundo e nos botoes, filete de prata, acento azul do servidor (cobalto)
// Uso: node ferramentas/hud/tema_hud.mjs <1|2|3> [peca ...]  -> godot/dados/hud/tema<N>/<peca>.png (4x)
// No jogo: ?tema=N (web) ou --tema N; HudMu.tema troca a pasta, TemaJoia.paleta_tema as cores e os StyleBox.
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');
const aqui = path.dirname(new URL(import.meta.url).pathname);
const godot = path.join(aqui, '..', '..', 'godot');
const hud = path.join(godot, 'dados', 'hud');
const N = Number(process.argv[2]);
if (![1, 2, 3].includes(N)) { console.error('uso: tema_hud.mjs <1|2|3> [peca ...]'); process.exit(1); }
const saida = path.join(hud, 'tema' + N);
fs.mkdirSync(saida, { recursive: true });
const ESC = 4;

const uri = (arq) => 'data:image/png;base64,' + fs.readFileSync(arq).toString('base64');
const meshy = (n) => uri(path.join(aqui, 'meshy', n + '.png'));
const original = (n) => uri(path.join(hud, n + '.png'));

// face: material do botao; tons por estado [normal, mouse, apertado, desligado] = [cor, opacidade] por cima
const TEMAS = {
  1: { fundo: 't1_couro_c', fundoTom: ['#0d0907', .2], metal: 't1_aco_c', metalTom: ['#4a4e55', .18], face: 't1_aco_c',
    faceTom: [['#1d1f23', .30], ['#4b4f57', .05], ['#0b0c0e', .55], ['#141414', .72]],
    acento: '#c9934f', acento2: '#e8c48e', texto: '#efe6d6', campo: '#0b0806', borda: '#4c4036', rebite: true,
    fonte: 'fontes/tema/FiraSans-Medium.ttf' },
  2: { fundo: 't2_pergaminho_c', fundoTom: ['#120b05', .42], metal: 't2_bronze_c', metalTom: ['#5a3b17', .30], face: 't2_bronze_c',
    faceTom: [['#2a1a0a', .62], ['#5a3c1a', .38], ['#140c05', .78], ['#1a1612', .82]],
    acento: '#d9a85f', acento2: '#f1d29a', texto: '#f3e7cf', campo: '#0d0905', borda: '#5b4326',
    fonte: 'fontes/tema/LibreBaskerville.ttf' },
  3: { fundo: 't3_obsidiana_c', fundoTom: ['#05070b', .25], metal: 't3_prata_c', metalTom: ['#1b2028', .6], face: 't3_obsidiana_c',
    faceTom: [['#0d1724', .10], ['#1d3554', .12], ['#000000', .45], ['#111214', .65]],
    acento: '#78bfff', acento2: '#bfe0ff', texto: '#e9edf3', campo: '#04060a', borda: '#3e4652', joia: 't3_cobalto_c',
    fonte: 'fontes/tema/SourceSans3.ttf' },
};
const T = TEMAS[N];
const fonteCss = `@font-face{font-family:Corpo;src:url(data:font/ttf;base64,${fs.readFileSync(path.join(godot, T.fonte)).toString('base64')})}`;
const fonteLnum = "text{font-feature-settings:\"lnum\"}";

const defs = `
  <pattern id="metal" patternUnits="userSpaceOnUse" width="48" height="48">
    <image href="${meshy(T.metal)}" width="48" height="48" preserveAspectRatio="none"/></pattern>
  <pattern id="fundoM" patternUnits="userSpaceOnUse" width="150" height="150">
    <image href="${meshy(T.fundo)}" width="150" height="150" preserveAspectRatio="none"/></pattern>
  <pattern id="face" patternUnits="userSpaceOnUse" width="60" height="60">
    <image href="${meshy(T.face)}" width="60" height="60" preserveAspectRatio="none"/></pattern>
  ${T.joia ? `<pattern id="joia" patternUnits="userSpaceOnUse" width="20" height="20">
    <image href="${meshy(T.joia)}" width="20" height="20" preserveAspectRatio="none"/></pattern>` : ''}
  <radialGradient id="vinheta" cx=".5" cy=".45" r=".75">
    <stop offset=".55" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".5"/></radialGradient>
  <linearGradient id="recesso" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#000" stop-opacity=".7"/><stop offset=".35" stop-color="#000" stop-opacity="0"/></linearGradient>
  <linearGradient id="gLinha" x1="0" y1="0" x2="1" y2="0">
    <stop offset="0" stop-color="${T.borda}" stop-opacity="0"/><stop offset=".15" stop-color="${T.borda}"/>
    <stop offset=".85" stop-color="${T.borda}"/><stop offset="1" stop-color="${T.borda}" stop-opacity="0"/></linearGradient>
  <filter id="bisel" x="-5%" y="-5%" width="110%" height="110%" color-interpolation-filters="sRGB">
    <feGaussianBlur in="SourceAlpha" stdDeviation=".45" result="b"/>
    <feSpecularLighting in="b" surfaceScale="1.6" specularConstant=".45" specularExponent="14" lighting-color="#fff4e0" result="s">
      <feDistantLight azimuth="235" elevation="42"/></feSpecularLighting>
    <feComposite in="s" in2="SourceAlpha" operator="in" result="s2"/>
    <feComposite in="SourceGraphic" in2="s2" operator="arithmetic" k2="1" k3="1"/></filter>
  <filter id="sombra" x="-20%" y="-20%" width="140%" height="140%">
    <feDropShadow dx="0" dy=".4" stdDeviation=".5" flood-color="#000" flood-opacity=".9"/></filter>
  <filter id="cinza"><feColorMatrix type="saturate" values=".15"/></filter>
  <filter id="contorno" x="-20%" y="-20%" width="140%" height="140%" color-interpolation-filters="sRGB">
    <feMorphology in="SourceAlpha" operator="dilate" radius=".55" result="d"/>
    <feGaussianBlur in="d" stdDeviation=".35" result="db"/>
    <feFlood flood-color="#000" flood-opacity=".8"/><feComposite in2="db" operator="in" result="aro"/>
    <feMerge><feMergeNode in="aro"/><feMergeNode in="SourceGraphic"/></feMerge></filter>`;

// barra de metal (moldura): material, tom do tema e bisel
const ferro = (x, y, w, h, r = 0) => `<g filter="url(#bisel)"><rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="url(#metal)"/>
  <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${T.metalTom[0]}" opacity="${T.metalTom[1]}"/></g>`;
const rebite = (cx, cy, r = 1.1) => `<g filter="url(#sombra)"><circle cx="${cx}" cy="${cy}" r="${r}" fill="url(#metal)" stroke="#000" stroke-width=".3" filter="url(#bisel)"/></g>`;
// enfeite do lado da placa: rebite (1), tacha de bronze (2), losango de cobalto com filete de prata (3)
const losango = (cx, cy, r) => N === 1 ? rebite(cx, cy, r * .55)
  : `<path d="M${cx},${cy - r} L${cx + r * .8},${cy} L${cx},${cy + r} L${cx - r * .8},${cy} Z"
  fill="${N === 3 ? 'url(#joia)' : 'url(#metal)'}" stroke="${N === 3 ? '#c9d2dc' : '#2a1a08'}" stroke-width="${N === 3 ? .45 : .3}" filter="url(#bisel)"/>`;
// canto: placa com rebite (1), cantoneira em L (2), quina fina de prata com o ponto de cobalto (3)
function canto(x, y, dx, dy) {
  if (N === 1) return `<g filter="url(#sombra)">${ferro(dx > 0 ? x : x - 8, dy > 0 ? y : y - 8, 8, 8, 1)}</g>${rebite(x + 4 * dx, y + 4 * dy)}`;
  if (N === 2) return `<g filter="url(#sombra)"><path d="M${x},${y} h${7 * dx} l${-1.4 * dx},${1.6 * dy} h${-4 * dx} v${4 * dy}
    l${-1.6 * dx},${1.4 * dy} Z" fill="url(#metal)" stroke="#2a1a08" stroke-width=".3" filter="url(#bisel)"/></g>`;
  return `<g filter="url(#sombra)"><path d="M${x},${y} h${6 * dx} v${1.2 * dy} h${-4.8 * dx} v${4.8 * dy} h${-1.2 * dx} Z" fill="url(#metal)" filter="url(#bisel)"/>
    <rect x="${x + (dx > 0 ? 2.4 : -4)}" y="${y + (dy > 0 ? 2.4 : -4)}" width="1.6" height="1.6" fill="url(#joia)" stroke="#c9d2dc" stroke-width=".25"/></g>`;
}

// fundo da janela: material do tema, escurecido, vinheta nas bordas
function fundo(w, h) {
  return `<rect width="${w}" height="${h}" fill="url(#fundoM)"/>
    <rect width="${w}" height="${h}" fill="${T.fundoTom[0]}" opacity="${T.fundoTom[1]}"/>
    <rect width="${w}" height="${h}" fill="url(#vinheta)"/>
    <rect width="${w}" height="${h}" fill="none" stroke="#000" stroke-opacity=".5" stroke-width="6"/>`;
}

// placa do titulo: recesso escuro com o fundo do tema
const placaTitulo = (px, py, pw, ph) => `<rect x="${px}" y="${py}" width="${pw}" height="${ph}" rx="1.5" fill="url(#fundoM)"/>
  <rect x="${px}" y="${py}" width="${pw}" height="${ph}" rx="1.5" fill="${T.campo}" opacity=".72" stroke="#000" stroke-width=".8"/>
  <rect x="${px}" y="${py}" width="${pw}" height="${ph}" fill="url(#recesso)"/>
  <rect x="${px + .6}" y="${py + ph - 1}" width="${pw - 1.2}" height=".5" fill="${T.borda}" opacity=".9"/>`;

function topo(w, h, xis, placa = true) {
  const R = 4;
  let s = ferro(0, 0, w, 5, 1) + ferro(0, 0, R, h) + ferro(w - R, 0, R, h);
  if (placa) {
    const px = 24, pw = w - 48, py = 5, ph = 19;
    s += placaTitulo(px, py, pw, ph) + `${ferro(px - 3, py + 7, 3, 5)}${ferro(px + pw, py + 7, 3, 5)}
      ${losango(px - 7, py + ph / 2, 3)}${losango(px + pw + 7, py + ph / 2, 3)}
      <rect x="6" y="${py + ph + 4}" width="${w - 12}" height=".8" fill="url(#gLinha)" opacity=".8"/>`;
  }
  s += canto(1, 1, 1, 1) + canto(w - 1, 1, -1, 1);
  if (xis) s += botaoX(xis[0] - 6, xis[1] - 6, 12, 12, 0);
  return s;
}

function lado(w, h, esquerda) {
  const R = 4;
  const x = esquerda ? 0 : w - R;
  const g = esquerda ? `x1="0" x2="1"` : `x1="1" x2="0"`;
  return `<defs><linearGradient id="gS" ${g} y1="0" y2="0"><stop offset="0" stop-color="#000" stop-opacity=".45"/>
    <stop offset="1" stop-color="#000" stop-opacity="0"/></linearGradient></defs>
    <rect x="${esquerda ? R : w - R - 8}" y="0" width="8" height="${h}" fill="url(#gS)"/>${ferro(x, -2, R, h + 4)}`;
}

const baixo = (w, h) => ferro(0, -2, 4, h) + ferro(w - 4, -2, 4, h) + ferro(0, h - 5, w, 5, 1) +
  canto(1, h - 1, 1, -1) + canto(w - 1, h - 1, -1, -1);

// botao: aro de metal fino, face de material, sem brilho de plastico (estado 0 normal, 1 mouse, 2 apertado, 3 desligado)
function botao(x, y, w, h, estado, texto = '') {
  const [tom, op] = T.faceTom[estado];
  const d = estado === 2 ? .5 : 0;
  return `<rect x="${x + .5}" y="${y + .5}" width="${w - 1}" height="${h - 1}" rx="1.6" fill="#000" opacity=".85"/>
    <g ${estado === 3 ? 'filter="url(#cinza)"' : ''}>
    ${ferro(x + 1, y + 1, w - 2, h - 2, 1.4)}
    <rect x="${x + 2.2}" y="${y + 2.2}" width="${w - 4.4}" height="${h - 4.4}" rx=".8" fill="url(#face)" stroke="#000" stroke-opacity=".7" stroke-width=".5"/>
    <rect x="${x + 2.2}" y="${y + 2.2}" width="${w - 4.4}" height="${h - 4.4}" rx=".8" fill="${tom}" opacity="${op}"/>
    ${estado === 2 ? `<rect x="${x + 2.2}" y="${y + 2.2}" width="${w - 4.4}" height="${h - 4.4}" fill="url(#recesso)"/>` : ''}
    ${estado === 1 ? `<rect x="${x + 2.6}" y="${y + 2.6}" width="${w - 5.2}" height="${h - 5.2}" rx=".6" fill="none" stroke="${T.acento}" stroke-width=".6" opacity=".9"/>` : ''}
    </g>
    ${texto ? `<text x="${x + w / 2}" y="${y + h / 2 + 3.4 + d}" text-anchor="middle" font-family="Corpo" font-size="10" fill="${estado === 3 ? '#8a8378' : (estado === 1 ? '#fff' : T.texto)}" stroke="#000" stroke-width=".9" paint-order="stroke">${texto}</text>` : ''}`;
}

function botaoX(x, y, w, h, estado) {
  const c = Math.min(w, h) * .26;
  const cx = x + w / 2, cy = y + h / 2 + (estado === 2 ? .4 : 0);
  return botao(x, y, w, h, estado) +
    `<path d="M${cx - c},${cy - c} L${cx + c},${cy + c} M${cx + c},${cy - c} L${cx - c},${cy + c}" stroke="${estado === 1 ? T.acento2 : T.texto}" stroke-width="${Math.max(1.1, w * .09)}" stroke-linecap="square"/>`;
}

const linha = (w, h) => `<rect x="0" y="${h / 2 - .5}" width="${w}" height="1" fill="url(#gLinha)"/>${losango(w / 2, h / 2, 2.6)}`;

// casa da mochila: recesso no material do fundo
const casa = (w, h) => `<rect x=".5" y=".5" width="${w - 1}" height="${h - 1}" fill="${T.campo}" opacity=".78" stroke="${T.borda}" stroke-opacity=".7" stroke-width=".8"/>
  <rect x="1" y="1" width="${w - 2}" height="${h - 2}" fill="url(#recesso)" opacity=".6"/>`;

// campo de texto: recesso escuro, borda de metal fina; foco = borda no acento
function caixaCampo(x, y, w, h, foco) {
  return `<rect x="${x + .5}" y="${y + .5}" width="${w - 1}" height="${h - 1}" rx="1" fill="url(#fundoM)"/>
    <rect x="${x + .5}" y="${y + .5}" width="${w - 1}" height="${h - 1}" rx="1" fill="${T.campo}" opacity=".86" stroke="${foco ? T.acento : T.borda}" stroke-width="${foco ? .9 : .8}"/>
    <rect x="${x + 1}" y="${y + 1}" width="${w - 2}" height="${h - 2}" fill="url(#recesso)"/>`;
}
function campo(w, h, n, rotulo, icone) {
  let s = caixaCampo(0, 0, w, h, false);
  if (rotulo) s += `<rect x="1" y="1" width="${rotulo}" height="${h - 2}" fill="url(#metal)" opacity=".35"/><rect x="1" y="1" width="${rotulo}" height="${h - 2}" fill="#000" opacity=".45"/><rect x="${rotulo + 1}" y="1" width=".8" height="${h - 2}" fill="${T.borda}"/>`;
  if (icone) s += `<svg x="0" y="0" width="${icone[2]}" height="${h}" viewBox="${icone[0]} 0 ${icone[2]} ${h}" overflow="hidden"><image href="${original(n)}" x="0" y="0" width="${w}" height="${h}"/></svg>`;
  return s;
}

// aba: acesa no material do botao com o acento embaixo, apagada no fundo escurecido
const aba = (x, w, h, acesa) => {
  const p = `M${x + .5},${h} v${-h + 3} q0,-2.5 2.5,-2.5 h${w - 6} q2.5,0 2.5,2.5 v${h - 3}`;
  return acesa
    ? `<path d="${p}" fill="url(#face)" stroke="#000" stroke-width=".8"/><path d="${p}" fill="${T.faceTom[1][0]}" opacity="${T.faceTom[0][1]}"/>
       <path d="${p}" fill="none" stroke="url(#metal)" stroke-width="1.1" filter="url(#bisel)"/><rect x="${x + 3}" y="${h - 1.6}" width="${w - 6}" height="1" fill="${T.acento}"/>`
    : `<path d="${p}" fill="url(#fundoM)" stroke="#000" stroke-width=".8"/><path d="${p}" fill="#000" opacity=".5"/>
       <path d="${p}" fill="none" stroke="${T.borda}" stroke-width=".6"/>`;
};

const icone = (n) => uri(path.join(godot, 'icones', 'menu', n + '.png'));
function casaEquip(w, h, n, img) {
  const id = 'cE' + n;
  return `<defs><clipPath id="${id}"><rect x="4" y="4" width="${w - 10}" height="${h - 10}"/></clipPath>
    <filter id="f${id}" color-interpolation-filters="sRGB"><feColorMatrix type="matrix" values="0 0 0 0 .62  0 0 0 0 .58  0 0 0 0 .52  1.25 2.45 .5 0 -1.05"/></filter></defs>
    ${ferro(0, 0, w, h, 1.5)}
    <rect x="1.6" y="1.6" width="${w - 3.2}" height="${h - 3.2}" rx=".8" fill="url(#fundoM)"/>
    <rect x="1.6" y="1.6" width="${w - 3.2}" height="${h - 3.2}" rx=".8" fill="${T.campo}" opacity=".8" stroke="#000" stroke-width=".8"/>
    <rect x="1.6" y="1.6" width="${w - 3.2}" height="${h - 3.2}" fill="url(#recesso)"/>
    <g clip-path="url(#${id})" opacity=".45">${img ? `<image href="${img}" x="5" y="5" width="${w - 10}" height="${h - 10}" filter="url(#f${id})"/>` : `<image href="${original(n)}" width="${w}" height="${h}" filter="url(#f${id})"/>`}</g>`;
}
function casaBrinco(t) {
  const c = t / 2;
  return casaEquip(t, t, 'inv_anel').replace(/<g clip-path=[\s\S]*$/, '') +
    `<g opacity=".5" fill="none" stroke="#a89c88" stroke-width="1.3" stroke-linecap="round">
      <path d="M${c - 2.6},${c - 6} a2.8,2.8 0 1 1 4.6,2.2 L${c},${c - 1}"/>
      <path d="M${c},${c - 1.2} l3.6,5.6 l-3.6,5 l-3.6,-5 Z" fill="#a89c88" fill-opacity=".5"/></g>`;
}
function botaoIcone(w, h, nome, estados) {
  return estados.map((e, i) => {
    const y = i * 29, d = e === 2 ? .5 : 0;
    return botao(2, y + 2, 32, 25, e) + `<image href="${icone(nome)}" x="6" y="${y + 2.5 + d}" width="24" height="24" opacity="${e === 2 ? .7 : 1}" filter="url(#contorno)"/>`;
  }).join('');
}
const sinal = (y, e, mais) => botao(0, y, 16, 15, e) + `<path d="M4.5,${y + 7.5} h7${mais ? ` M8,${y + 4} v7` : ''}" stroke="${e === 2 ? '#9a9080' : T.texto}" stroke-width="1.5" stroke-linecap="square"/>`;
const marca = (y, t, acesa, redonda) => {
  const r = redonda ? t / 2 - 1 : 1;
  return `<rect x="1" y="${y + 1}" width="${t - 2}" height="${t - 2}" rx="${r}" fill="${T.campo}" stroke="${acesa ? T.acento : T.borda}" stroke-width=".9"/>
    <rect x="1.5" y="${y + 1.5}" width="${t - 3}" height="${t - 3}" rx="${r}" fill="url(#recesso)"/>` +
    (acesa ? (redonda ? `<circle cx="${t / 2}" cy="${y + t / 2}" r="${t * .2}" fill="${T.acento}"/>`
      : `<path d="M${t * .24},${y + t * .52} L${t * .43},${y + t * .72} L${t * .78},${y + t * .28}" fill="none" stroke="${T.acento}" stroke-width="1.6" stroke-linecap="square"/>`) : '');
};
const casaSkill = (acesa) => `${ferro(0, 0, 32, 38, 1.5)}<rect x="1.6" y="1.6" width="28.8" height="34.8" rx=".8" fill="${T.campo}" stroke="${acesa ? T.acento : '#000'}" stroke-width="${acesa ? 1 : .8}"/>
  <rect x="1.6" y="1.6" width="28.8" height="34.8" fill="url(#recesso)"/>`;
const volume = (w, h, cheio) => cheio
  ? [...Array(10).keys()].map(i => `<rect x="${i * 12.4 + 1.5}" y="3" width="9.4" height="${h - 6}" rx=".5" fill="${T.acento}" opacity=".85" stroke="#000" stroke-width=".5"/>`).join('')
  : caixaCampo(0, 0, w, h, false);
const borda = (x0, y0, x1, y1) => {
  const r = `x="${x0}" y="${y0}" width="${x1 - x0}" height="${y1 - y0}" rx="2" fill="none"`;
  return `<rect ${r} stroke="#000" stroke-opacity=".55" stroke-width="5"/><rect ${r} stroke="url(#metal)" stroke-width="3" filter="url(#bisel)"/>
    <rect ${r} stroke="${T.metalTom[0]}" stroke-opacity="${T.metalTom[1]}" stroke-width="3"/>`;
};
const tres = (w, f) => [w, 87, [0, 1, 2].map(e => f(0, e * 29, w, 29, e)).join('')];
const placa = (w, h) => `<clipPath id="cpP"><rect width="${w}" height="${h}" rx="2"/></clipPath>
  <g clip-path="url(#cpP)">${fundo(w, h)}</g>${ferro(0, 0, w, 3, 1)}${ferro(0, h - 3, w, 3, 1)}${ferro(0, 0, 3, h, 1)}${ferro(w - 3, 0, 3, h, 1)}
  ${canto(1, 1, 1, 1)}${canto(w - 1, 1, -1, 1)}${canto(1, h - 1, 1, -1)}${canto(w - 1, h - 1, -1, -1)}`;
// barra de rolar: trilho (quadro 0) e o cursor de metal (quadro 1), 8 x 40 cada
const rolar = () => `${caixaCampo(0, 0, 8, 40, false)}<g transform="translate(8 0)">${ferro(1, 0, 6, 40, 1)}
  <rect x="2.5" y="18" width="3" height=".6" fill="#000" opacity=".6"/><rect x="2.5" y="20" width="3" height=".6" fill="#000" opacity=".6"/><rect x="2.5" y="22" width="3" height=".6" fill="#000" opacity=".6"/></g>`;

const PECAS = {
  duelo_fundo: [131, 70, placa(131, 70)],
  placar_fundo: [131, 70, placa(131, 70)],
  inv_fundo: [225, 512, fundo(225, 512)],
  msg_fundo: [225, 512, fundo(225, 512)],
  inv_topo: [190, 64, topo(190, 64, [173.5, 12.5])],
  inv_topo04: [190, 64, topo(190, 64, [173.5, 12.5])],
  inv_topo01: [190, 64, topo(190, 64, null)],
  opc_topo: [190, 64, topo(190, 64, null)],
  msg_topo: [230, 67, topo(228, 67, null, false)],
  inv_esq: [21, 320, lado(21, 320, true)],
  inv_dir: [21, 320, lado(21, 320, false)],
  opc_esq: [21, 10, lado(21, 10, true)],
  opc_dir: [21, 10, lado(21, 10, false)],
  msg_meio: [230, 15, lado(228, 15, true) + `<g>${ferro(224, -2, 4, 19)}</g>`],
  inv_baixo: [190, 45, baixo(190, 45)],
  opc_baixo: [190, 45, baixo(190, 45)],
  msg_baixo: [230, 50, baixo(228, 48)],
  btn_vazio: tres(108, (x, y, w, h, e) => botao(x, y, w, h, e)),
  btn_pequeno: tres(64, (x, y, w, h, e) => botao(x, y, w, h, e)),
  btn_grande: tres(180, (x, y, w, h, e) => botao(x, y, w, h, e)),
  msg_ok: [54, 90, [0, 1, 2].map(e => botao(0, e * 30, 54, 30, e, 'OK')).join('')],
  msg_cancelar: [54, 90, [0, 1, 2].map(e => botao(0, e * 30, 54, 30, e, 'Cancelar')).join('')],
  opc_fechar: [54, 90, [0, 1, 2].map(e => botao(0, e * 30, 54, 30, e, 'Fechar')).join('')],
  inv_sair: [36, 58, [0, 2].map((e, i) => botaoX(2, i * 29 + 2, 32, 25, e)).join('')],
  msg_linha: [223, 21, linha(223, 21)],
  quest_linha: [188, 21, linha(188, 21)],
  inv_casa: [21, 21, casa(21, 21)],
  cha_caixa: [170, 21, campo(170, 21, 'cha_caixa', 72)],
  inv_zen: [170, 26, campo(170, 26, 'inv_zen', 0, [0, 0, 34])],
  quest_zen: [170, 24, campo(170, 24, 'quest_zen', 73) + `<svg x="55" y="0" width="22" height="24" viewBox="55 0 22 24"><image href="${original('quest_zen')}" width="170" height="24"/></svg>`],
  titulo_loja: [256, 32, campo(256, 32, 'titulo_loja', 0, [0, 0, 30])],
  quest_aba: [48, 22, aba(0, 48, 22, true)],
  quest_aba_grande: [72, 22, aba(0, 72, 22, true)],
  guilda_abas: [166, 22, [0, 1, 2].map(i => aba(i * 55.3, 55.3, 22, false)).join('')],
  guilda_aba: [56, 22, aba(0, 56, 22, true)],
  guilda_aba_titulo: [63, 26, aba(0, 63, 26, false)],
  quest_aba_fundo: [166, 22, [0, 1, 2].map(i => aba(i * 55.3, 55.3, 22, false)).join('')],
  jm_moldura: [64, 64, fundo(64, 64) + topo(64, 64, null, false) + baixo(64, 64)],
  jm_placa: [140, 19, placaTitulo(12, 0, 116, 19) + ferro(9, 7, 3, 5) + ferro(128, 7, 3, 5) + losango(5, 9.5, 3) + losango(135, 9.5, 3)],
  jm_x: [12, 24, botaoX(0, 0, 12, 12, 0) + botaoX(0, 12, 12, 12, 1)],
  tab_ce: [14, 14, borda(2.5, 1.5, 100, 100)],
  tab_cd: [14, 14, borda(-90, 1.5, 9.5, 100)],
  tab_be: [14, 14, borda(2.5, -90, 100, 8.5)],
  tab_bd: [14, 14, borda(-90, -90, 9.5, 8.5)],
  tab_c: [1, 14, borda(-50, 1.5, 50, 100)],
  tab_b: [1, 14, borda(-50, -90, 50, 8.5)],
  tab_e: [14, 1, borda(2.5, -50, 100, 50)],
  tab_d: [14, 1, borda(-90, -50, 9.5, 50)],
  inv_brinco: [28, 28, casaBrinco(28)],
  inv_montaria: [46, 46, casaEquip(46, 46, 'inv_montaria', meshy('inv_montaria'))],
  inv_pet_voa: [28, 28, casaEquip(28, 28, 'inv_pet_voa', original('inv_pet'))],
  ...Object.fromEntries([['inv_pet', 46, 46], ['inv_elmo', 46, 46], ['inv_asa', 61, 46], ['inv_arma_esq', 46, 66],
    ['inv_armadura', 46, 66], ['inv_arma_dir', 46, 66], ['inv_luvas', 46, 46], ['inv_calca', 46, 46], ['inv_botas', 46, 46],
    ['inv_anel', 28, 28], ['inv_colar', 28, 28]].map(([n, w, h]) => [n, [w, h, casaEquip(w, h, n)]])),
  cha_quest: [36, 58, botaoIcone(36, 58, 'quests', [0, 1])],
  cha_pet: [36, 58, botaoIcone(36, 58, 'pet', [0, 1])],
  cha_master: [36, 58, botaoIcone(36, 58, 'master', [0, 1])],
  bt_zen: [64, 64, botaoIcone(64, 64, 'zen', [0, 1])],
  bt_aceitar: [64, 64, botaoIcone(64, 64, 'aceitar', [0, 1])],
  cha_mais: [16, 30, sinal(0, 0, true) + sinal(15, 2, true)],
  helper_menos: [16, 32, sinal(0, 0, false) + sinal(15, 2, false)],
  opc_check: [15, 30, marca(0, 15, true, false) + marca(15, 15, false, false)],
  helper_opcao: [16, 32, marca(0, 16, true, true) + marca(16, 16, false, true)],
  helper_bt: [52, 78, [0, 1, 2].map(e => botao(0, e * 26, 52, 26, e)).join('')],
  helper_ajuste: [38, 72, [0, 1, 2].map(e => botao(0, e * 24, 38, 24, e)).join('')],
  helper_numero: [32, 16, campo(32, 16, 'helper_numero', 0)],
  helper_texto: [128, 16, campo(128, 16, 'helper_texto', 0)],
  skillbox: [32, 38, casaSkill(false)],
  skillbox2: [32, 38, casaSkill(false)],
  skillbox_uso: [32, 38, casaSkill(true)],
  pet_aba: [56, 44, aba(0, 56, 22, false) + `<g transform="translate(0 22)">${aba(0, 56, 22, true)}</g>`],
  opc_vol_fundo: [124, 16, volume(124, 16, false)],
  opc_vol_cor: [124, 16, volume(124, 16, true)],
  // pecas so do tema (TemaJoia.paleta_tema): botao em 4 quadros de 64 x 24, campo em 2 de 64 x 18, barra de rolar
  tm_botao: [64, 96, [0, 1, 2, 3].map(e => botao(0, e * 24, 64, 24, e)).join('')],
  tm_campo: [64, 36, caixaCampo(0, 0, 64, 18, false) + caixaCampo(0, 18, 64, 18, true)],
  tm_rolar: [16, 40, rolar()],
};

const pedidas = process.argv.slice(3);
const nav = await chromium.launch();
const page = await nav.newPage({ deviceScaleFactor: 1 });
for (const [nome, [w, h, corpo]] of Object.entries(PECAS)) {
  if (pedidas.length && !pedidas.includes(nome)) continue;
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${w * ESC}" height="${h * ESC}" viewBox="0 0 ${w} ${h}"><defs>${defs}</defs>${corpo}</svg>`;
  await page.setContent(`<html><head><style>${fonteCss}${fonteLnum}</style></head><body style="margin:0;background:transparent">${svg}</body></html>`);
  await page.evaluate(() => document.fonts.ready);
  await page.locator('svg').first().screenshot({ path: path.join(saida, nome + '.png'), omitBackground: true });
}
console.log('tema', N, Object.keys(PECAS).length, 'pecas em', saida);
await nav.close();
