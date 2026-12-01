// Pecas das janelas no jeito do MuDream (08/11, painel de aprovacao das HUDs: "modernize como no mudream").
// As janelas do S6 sao montadas com as mesmas pecas (inv_fundo, inv_topo, inv_esq, inv_dir, inv_baixo, botoes,
// separadores, casas): redesenhar as pecas muda todas as janelas de uma vez, sem mexer em conta de layout.
// Estilo das prints do MuDream (mu-ref/prints): painel azul ardosia escuro, moldura de ferro fina, placa do
// titulo afundada, botoes azuis com brilho e X azul. Material: o mesmo do Meshy da HUD dream (ferramentas/hud/meshy).
// Cada peca sai em 4x com o desenho em coordenadas da original; HudMu.peca() carrega com o tamanho da original.
// Uso: node ferramentas/hud/janela_dream.mjs [peca ...]  -> godot/dados/hud/janela/<peca>.png
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');
const aqui = path.dirname(new URL(import.meta.url).pathname);
const hud = path.join(aqui, '..', '..', 'godot', 'dados', 'hud');
const saida = path.join(hud, 'janela');
fs.mkdirSync(saida, { recursive: true });
const ESC = 4;

const uri = (arq) => 'data:image/png;base64,' + fs.readFileSync(arq).toString('base64');
const meshy = (n) => uri(path.join(aqui, 'meshy', n + '.png'));
const original = (n) => uri(path.join(hud, n + '.png'));

// cores
const FUNDO1 = '#152031', FUNDO2 = '#0b111b';
const AZUL = ['#2f7fd6', '#1a4f93', '#0f3263'];        // claro, meio, escuro
const AZUL_BORDA = '#78bfff';

const defs = `
  <pattern id="ferro" patternUnits="userSpaceOnUse" width="40" height="40">
    <image href="${meshy('ferro')}" x="-5" y="-5" width="51" height="51" preserveAspectRatio="none"/></pattern>
  <pattern id="pedra" patternUnits="userSpaceOnUse" width="120" height="120">
    <image href="${meshy('pedra')}" width="120" height="120" preserveAspectRatio="none"/></pattern>
  <pattern id="ouro" patternUnits="userSpaceOnUse" width="30" height="30">
    <image href="${meshy('ouro')}" width="30" height="30" preserveAspectRatio="none"/></pattern>
  <linearGradient id="gFundo" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="${FUNDO1}"/><stop offset="1" stop-color="${FUNDO2}"/></linearGradient>
  <linearGradient id="gPlaca" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#05080d"/><stop offset=".55" stop-color="#101826"/><stop offset="1" stop-color="#1a2638"/></linearGradient>
  <linearGradient id="gFerroV" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#fff" stop-opacity=".22"/><stop offset=".5" stop-color="#fff" stop-opacity="0"/>
    <stop offset="1" stop-color="#000" stop-opacity=".35"/></linearGradient>
  <linearGradient id="gLinha" x1="0" y1="0" x2="1" y2="0">
    <stop offset="0" stop-color="#6c86a8" stop-opacity="0"/><stop offset=".15" stop-color="#6c86a8"/>
    <stop offset=".85" stop-color="#6c86a8"/><stop offset="1" stop-color="#6c86a8" stop-opacity="0"/></linearGradient>
  <filter id="bisel" x="-5%" y="-5%" width="110%" height="110%" color-interpolation-filters="sRGB">
    <feGaussianBlur in="SourceAlpha" stdDeviation=".45" result="b"/>
    <feSpecularLighting in="b" surfaceScale="1.6" specularConstant=".55" specularExponent="14" lighting-color="#cfe2ff" result="s">
      <feDistantLight azimuth="235" elevation="42"/></feSpecularLighting>
    <feComposite in="s" in2="SourceAlpha" operator="in" result="s2"/>
    <feComposite in="SourceGraphic" in2="s2" operator="arithmetic" k2="1" k3="1"/></filter>
  <filter id="sombra" x="-20%" y="-20%" width="140%" height="140%">
    <feDropShadow dx="0" dy=".4" stdDeviation=".5" flood-color="#000" flood-opacity=".9"/></filter>
  <filter id="brilhoAzul" x="-30%" y="-60%" width="160%" height="220%">
    <feGaussianBlur stdDeviation="1.2" result="g"/><feMerge><feMergeNode in="g"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
  <!-- icone do botao: aro claro fino em volta (o cavalo escuro some no azul) e sombra embaixo -->
  <filter id="contorno" x="-20%" y="-20%" width="140%" height="140%" color-interpolation-filters="sRGB">
    <feMorphology in="SourceAlpha" operator="dilate" radius=".55" result="d"/>
    <feGaussianBlur in="d" stdDeviation=".35" result="db"/>
    <feFlood flood-color="#cfe6ff" flood-opacity=".75"/><feComposite in2="db" operator="in" result="aro"/>
    <feDropShadow in="aro" dx="0" dy=".6" stdDeviation=".6" flood-color="#000" flood-opacity=".7" result="aroS"/>
    <feMerge><feMergeNode in="aroS"/><feMergeNode in="SourceGraphic"/></feMerge></filter>`;

// barra de ferro (moldura): retangulo com textura, tom azulado e bisel
const ferro = (x, y, w, h, r = 0) => `<g filter="url(#bisel)"><rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="url(#ferro)"/>
  <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="#2c4a78" opacity=".62"/>
  <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="url(#gFerroV)"/></g>`;
const losango = (cx, cy, r, cor = 'url(#ouro)') => `<path d="M${cx},${cy - r} L${cx + r * .8},${cy} L${cx},${cy + r} L${cx - r * .8},${cy} Z"
  fill="${cor}" stroke="#2a1d08" stroke-width=".3" filter="url(#bisel)"/>`;
// cantoneira de ouro velho num canto (dx, dy = para onde o canto abre)
const canto = (x, y, dx, dy) => `<g filter="url(#sombra)"><path d="M${x},${y} h${7 * dx} l${-1.4 * dx},${1.6 * dy} h${-4 * dx} v${4 * dy}
  l${-1.6 * dx},${1.4 * dy} Z" fill="url(#ouro)" stroke="#2a1d08" stroke-width=".3" filter="url(#bisel)"/></g>`;

// fundo da janela: ardosia azul escura com a pedra bem fraca por cima
function fundo(w, h) {
  return `<rect width="${w}" height="${h}" fill="url(#gFundo)"/>
    <rect width="${w}" height="${h}" fill="url(#pedra)" opacity=".10" style="mix-blend-mode:screen"/>
    <rect width="${w}" height="${h}" fill="none" stroke="#000" stroke-opacity=".5" stroke-width="6"/>`;
}

// topo: moldura de cima, trilhos dos lados e a placa afundada do titulo; xis = [cx, cy] do X azul (ou null)
function topo(w, h, xis, placa = true) {
  const R = 4;
  let s = ferro(0, 0, w, 5, 2) + ferro(0, 0, R, h) + ferro(w - R, 0, R, h);
  if (placa) {
    const px = 24, pw = w - 48, py = 5, ph = 19;
    s += `<rect x="${px}" y="${py}" width="${pw}" height="${ph}" rx="2" fill="url(#gPlaca)" stroke="#000" stroke-width=".8"/>
      <rect x="${px + .6}" y="${py + ph - 1}" width="${pw - 1.2}" height=".6" fill="#5d7aa3" opacity=".6"/>
      ${ferro(px - 3, py + 7, 3, 5)}${ferro(px + pw, py + 7, 3, 5)}
      ${losango(px - 7, py + ph / 2, 3)}${losango(px + pw + 7, py + ph / 2, 3)}
      <rect x="6" y="${py + ph + 4}" width="${w - 12}" height=".8" fill="url(#gLinha)" opacity=".55"/>`;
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

function baixo(w, h) {
  const R = 4;
  return ferro(0, -2, R, h) + ferro(w - R, -2, R, h) + ferro(0, h - 5, w, 5, 2) +
    canto(1, h - 1, 1, -1) + canto(w - 1, h - 1, -1, -1);
}

// botao azul (estado 0 normal, 1 com o mouse, 2 apertado) com texto opcional
function botao(x, y, w, h, estado, texto = '') {
  const t = [[AZUL[1], AZUL[2]], [AZUL[0], AZUL[1]], [AZUL[2], '#0a1f3f']][estado];
  const id = `gb${x}_${y}_${estado}`;
  return `<defs><linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${t[0]}"/><stop offset="1" stop-color="${t[1]}"/></linearGradient></defs>
    <rect x="${x + .5}" y="${y + .5}" width="${w - 1}" height="${h - 1}" rx="2" fill="#03070d"/>
    <g ${estado === 1 ? 'filter="url(#brilhoAzul)"' : ''}>
    <rect x="${x + 1.5}" y="${y + 1.5}" width="${w - 3}" height="${h - 3}" rx="1.6" fill="url(#${id})" stroke="${estado === 2 ? '#3d78b8' : AZUL_BORDA}" stroke-width=".7"/></g>
    ${estado !== 2 ? `<rect x="${x + 2.5}" y="${y + 2.2}" width="${w - 5}" height="${(h - 4) * .42}" rx="1.2" fill="#fff" opacity="${estado === 1 ? .2 : .13}"/>` : ''}
    ${texto ? `<text x="${x + w / 2}" y="${y + h / 2 + 3.4 + (estado === 2 ? .5 : 0)}" text-anchor="middle" font-family="Open Sans, Arial" font-weight="600" font-size="9.5" fill="#f2f7ff" stroke="#04101f" stroke-width=".5" paint-order="stroke">${texto}</text>` : ''}`;
}

function botaoX(x, y, w, h, estado) {
  const c = Math.min(w, h) * .28;
  const cx = x + w / 2, cy = y + h / 2 + (estado === 2 ? .4 : 0);
  return botao(x, y, w, h, estado) +
    `<path d="M${cx - c},${cy - c} L${cx + c},${cy + c} M${cx + c},${cy - c} L${cx - c},${cy + c}" stroke="#f4f9ff" stroke-width="${Math.max(1.2, w * .09)}" stroke-linecap="round"/>`;
}

const linha = (w, h) => `<rect x="0" y="${h / 2 - .5}" width="${w}" height="1" fill="url(#gLinha)"/>${losango(w / 2, h / 2, 2.6)}`;

const casa = (w, h) => `<rect x=".5" y=".5" width="${w - 1}" height="${h - 1}" fill="#080d15" stroke="#26344a" stroke-width="1"/>
  <rect x="1.5" y="1.5" width="${w - 3}" height="${h - 3}" fill="none" stroke="#000" stroke-opacity=".6" stroke-width=".6"/>`;

// campo com rotulo a esquerda (cha_caixa, quest_zen) ou icone da original (inv_zen, titulo_loja)
function campo(w, h, n, rotulo, icone) {
  let s = `<rect x=".5" y=".5" width="${w - 1}" height="${h - 1}" rx="2" fill="#05090f" stroke="#2c3d57" stroke-width="1"/>`;
  if (rotulo) s += `<rect x="1" y="1" width="${rotulo}" height="${h - 2}" rx="1.5" fill="#17233a"/><rect x="${rotulo + 1}" y="1" width=".8" height="${h - 2}" fill="#2c3d57"/>`;
  if (icone) s += `<svg x="0" y="0" width="${icone[2]}" height="${h}" viewBox="${icone[0]} 0 ${icone[2]} ${h}" overflow="hidden"><image href="${original(n)}" x="0" y="0" width="${w}" height="${h}"/></svg>`;
  return s;
}

// aba (quest_aba: a acesa; quest_aba_fundo: as apagadas)
const aba = (x, w, h, acesa) => `<path d="M${x + .5},${h} v${-h + 4} q0,-3.5 3.5,-3.5 h${w - 8} q3.5,0 3.5,3.5 v${h - 4}" fill="${acesa ? AZUL[1] : '#121a28'}" stroke="${acesa ? AZUL_BORDA : '#34465f'}" stroke-width=".8"/>
  ${acesa ? `<rect x="${x + 2}" y="2" width="${w - 4}" height="${h * .35}" rx="2" fill="#fff" opacity=".14"/>` : ''}`;

// 09/11 (painel: "botoes de baixo e icones ainda os antigos", "background dos itens no modelo antigo"):
// casas do equipamento, botoes com icone, + e -, marcar, opcao e as pecas do Helper no mesmo azul.
const icone = (n) => uri(path.join(aqui, '..', '..', 'godot', 'icones', 'menu', n + '.png'));
// casa do equipamento: fundo afundado com moldura de ferro fina e a silhueta da original (arma, elmo...) em azul
function casaEquip(w, h, n, img) {
  const id = 'cE' + n;
  return `<defs><clipPath id="${id}"><rect x="4" y="4" width="${w - 10}" height="${h - 10}"/></clipPath>
    <linearGradient id="g${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0d1626"/><stop offset="1" stop-color="#060a12"/></linearGradient>
    <filter id="f${id}" color-interpolation-filters="sRGB"><feColorMatrix type="matrix" values="0 0 0 0 .5  0 0 0 0 .66  0 0 0 0 .88  1.25 2.45 .5 0 -1.05"/></filter></defs>
    ${ferro(0, 0, w, h, 2)}
    <rect x="1.6" y="1.6" width="${w - 3.2}" height="${h - 3.2}" rx="1" fill="url(#g${id})" stroke="#000" stroke-width=".8"/>
    <rect x="2.4" y="${h - 3}" width="${w - 4.8}" height=".6" fill="#5d7aa3" opacity=".45"/>
    <g clip-path="url(#${id})" opacity=".6">${img ? `<image href="${img}" x="5" y="5" width="${w - 10}" height="${h - 10}" filter="url(#f${id})"/>` : `<image href="${original(n)}" width="${w}" height="${h}" filter="url(#f${id})"/>`}</g>`;
}
// casa do brinco (S21, sem arte no S6): a mesma casa com o brinco desenhado (gancho e gota) no tom da silhueta
function casaBrinco(t) {
  const c = t / 2;
  return casaEquip(t, t, 'inv_anel').replace(/<g clip-path=[\s\S]*$/, '') +
    `<g opacity=".6" fill="none" stroke="#80a8e0" stroke-width="1.3" stroke-linecap="round">
      <path d="M${c - 2.6},${c - 6} a2.8,2.8 0 1 1 4.6,2.2 L${c},${c - 1}"/>
      <path d="M${c},${c - 1.2} l3.6,5.6 l-3.6,5 l-3.6,-5 Z" fill="#80a8e0" fill-opacity=".55"/></g>`;
}
// botao com icone do Meshy, quadros de 36 x 29 empilhados (estados[i] = estado do botao azul no quadro i)
function botaoIcone(w, h, nome, estados) {
  return estados.map((e, i) => {
    const y = i * 29, d = e === 2 ? .5 : 0;
    return botao(2, y + 2, 32, 25, e) + `<image href="${icone(nome)}" x="6" y="${y + 2.5 + d}" width="24" height="24" opacity="${e === 2 ? .7 : 1}" filter="url(#contorno)"/>`;
  }).join('');
}
// + e - pequenos (16 x 15 por quadro)
const sinal = (y, e, mais) => botao(0, y, 16, 15, e) + `<path d="M4.5,${y + 7.5} h7${mais ? ` M8,${y + 4} v7` : ''}" stroke="${e === 2 ? '#9fb6d4' : '#f4f9ff'}" stroke-width="1.6" stroke-linecap="square"/>`;
// caixa de marcar (quadrada) e opcao (redonda), acesa ou apagada
const marca = (y, t, acesa, redonda) => {
  const r = redonda ? t / 2 - 1 : 1.5;
  return `<rect x="1" y="${y + 1}" width="${t - 2}" height="${t - 2}" rx="${r}" fill="#05090f" stroke="${acesa ? AZUL_BORDA : '#3a5478'}" stroke-width=".9"/>` +
    (acesa ? (redonda ? `<circle cx="${t / 2}" cy="${y + t / 2}" r="${t * .2}" fill="${AZUL_BORDA}" filter="url(#brilhoAzul)"/>`
      : `<path d="M${t * .24},${y + t * .52} L${t * .43},${y + t * .72} L${t * .78},${y + t * .28}" fill="none" stroke="${AZUL_BORDA}" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" filter="url(#brilhoAzul)"/>`) : '');
};
// casa de skill do Helper (32 x 38), acesa = a escolhida
const casaSkill = (acesa) => `${ferro(0, 0, 32, 38, 2)}<rect x="1.6" y="1.6" width="28.8" height="34.8" rx="1" fill="#070c15" stroke="${acesa ? AZUL_BORDA : '#000'}" stroke-width="${acesa ? 1 : .8}"/>
  ${acesa ? `<rect x="2.5" y="2.5" width="27" height="33" fill="none" stroke="${AZUL_BORDA}" stroke-opacity=".35" stroke-width="1.5" filter="url(#brilhoAzul)"/>` : ''}`;
// faixa do volume e o enchimento (10 barrinhas de 12,4)
const volume = (w, h, cheio) => cheio
  ? [...Array(10).keys()].map(i => `<rect x="${i * 12.4 + 1.5}" y="3" width="9.4" height="${h - 6}" rx="1" fill="${AZUL[0]}" stroke="${AZUL_BORDA}" stroke-width=".5"/>`).join('')
  : `<rect x=".5" y=".5" width="${w - 1}" height="${h - 1}" rx="2" fill="#05090f" stroke="#2c3d57" stroke-width="1"/>`;

// borda das caixas de tabela (tab_*: Level do pet, quadro do personagem, gens...): faixa de ferro de 3 com o fio
// azul no meio; cada peca e um recorte do mesmo retangulo (esq/topo na faixa 1..4 e 0..3, dir 8..11, baixo 7..10)
const borda = (x0, y0, x1, y1) => {
  const r = `x="${x0}" y="${y0}" width="${x1 - x0}" height="${y1 - y0}" rx="3" fill="none"`;
  return `<rect ${r} stroke="#000" stroke-opacity=".55" stroke-width="5"/><rect ${r} stroke="#3a5478" stroke-width="3"/>
    <rect ${r} stroke="${AZUL_BORDA}" stroke-opacity=".45" stroke-width=".8"/>`;
};

// [largura, altura, desenho]
const tres = (w, f) => [w, 87, [0, 1, 2].map(e => f(0, e * 29, w, 29, e)).join('')];
// placa pequena inteira (placar do duelo, da guerra): fundo, moldura de ferro fina e cantoneiras
const placa = (w, h) => `<clipPath id="cpP"><rect width="${w}" height="${h}" rx="3"/></clipPath>
  <g clip-path="url(#cpP)">${fundo(w, h)}</g>${ferro(0, 0, w, 3, 1.5)}${ferro(0, h - 3, w, 3, 1.5)}${ferro(0, 0, 3, h, 1.5)}${ferro(w - 3, 0, 3, h, 1.5)}
  ${canto(1, 1, 1, 1)}${canto(w - 1, 1, -1, 1)}${canto(1, h - 1, 1, -1)}${canto(w - 1, h - 1, -1, -1)}`;

const PECAS = {
  duelo_fundo: [131, 70, placa(131, 70)],
  placar_fundo: [131, 70, placa(131, 70)],
  inv_fundo: [225, 512, fundo(225, 512)],
  msg_fundo: [225, 512, fundo(225, 512)],
  inv_topo: [190, 64, topo(190, 64, [173.5, 12.5])],
  inv_topo04: [190, 64, topo(190, 64, [173.5, 12.5])],
  inv_topo01: [190, 64, topo(190, 64, null)],
  opc_topo: [190, 64, topo(190, 64, null)],
  msg_topo: [230, 67, topo(228, 67, null, false)],   // caixa de mensagem nao tem titulo: sem a placa vazia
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
  // 09/11: abas da guilda no mesmo desenho das quests (eram de pedra)
  guilda_abas: [166, 22, [0, 1, 2].map(i => aba(i * 55.3, 55.3, 22, false)).join('')],
  guilda_aba: [56, 22, aba(0, 56, 22, true)],
  guilda_aba_titulo: [63, 26, aba(0, 63, 26, false)],
  quest_aba_fundo: [166, 22, [0, 1, 2].map(i => aba(i * 55.3, 55.3, 22, false)).join('')],
  // 09/11: moldura das janelas montadas em codigo (base JanelaMU: amigos, F10, comandos, ajuda), em 9 partes
  // (margem 8), a placa do titulo esticavel (margem 16 dos lados) e o X quadrado (quadro 0 solto, 1 mouse)
  jm_moldura: [64, 64, fundo(64, 64) + topo(64, 64, null, false) + baixo(64, 64)],
  jm_placa: [140, 19, `<g transform="translate(-12 -5)">${topo(164, 30, null, true).replace(/^.*?(?=<rect x="24")/s, '').replace(/<rect x="6" y="28"[^>]*\/>/, '').replace(/<g filter="url\(#sombra\)">.*$/s, '')}</g>`],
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
  // 13/11 (rodada 29, pet separado da montaria): a casa 8 virou montaria, com o lobo do Meshy (meshy/inv_montaria.png);
  // o pet (239) ganhou casa pequena com a fadinha da casa de pet original
  inv_montaria: [46, 46, casaEquip(46, 46, 'inv_montaria', meshy('inv_montaria'))],
  inv_pet_voa: [28, 28, casaEquip(28, 28, 'inv_pet_voa', original('inv_pet'))],
  // 09/11: casas do equipamento (inventario, troca, pet) com a silhueta da original
  ...Object.fromEntries([['inv_pet', 46, 46], ['inv_elmo', 46, 46], ['inv_asa', 61, 46], ['inv_arma_esq', 46, 66],
    ['inv_armadura', 46, 66], ['inv_arma_dir', 46, 66], ['inv_luvas', 46, 46], ['inv_calca', 46, 46], ['inv_botas', 46, 46],
    ['inv_anel', 28, 28], ['inv_colar', 28, 28]].map(([n, w, h]) => [n, [w, h, casaEquip(w, h, n)]])),
  // botoes com icone (quadro 0 solto, 1 com o mouse; no aceitar da troca o 1 e "aceitou")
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
};

const pedidas = process.argv.slice(2);
const nav = await chromium.launch();
const page = await nav.newPage({ deviceScaleFactor: 1 });
for (const [nome, [w, h, corpo]] of Object.entries(PECAS)) {
  if (pedidas.length && !pedidas.includes(nome)) continue;
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${w * ESC}" height="${h * ESC}" viewBox="0 0 ${w} ${h}"><defs>${defs}</defs>${corpo}</svg>`;
  await page.setContent(`<html><body style="margin:0;background:transparent">${svg}</body></html>`);
  await page.locator('svg').first().screenshot({ path: path.join(saida, nome + '.png'), omitBackground: true });
  console.log(nome, w * ESC + 'x' + h * ESC);
}
await nav.close();
