// Qual glifo cada skill usa. node skills.mjs > galeria (hud_propostas/skills.html)
// Skills de classe: um desenho por skill. Master: o desenho da skill (ou do atributo) que ela melhora + selo
// no canto (+ fortalece, coroa maestria, seta verde aumenta, seta vermelha diminui).
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { g, F, S, C, G, anel, selo, icone, ELEMENTOS } from './glifos.mjs';

// por cima de um desenho prata cheio (livro, coracao), o detalhe vai em grafite pra aparecer
const escuro = (svg) => svg.replaceAll('url(#prata)', '#1a1a20');
const mini = (glifo, x, y, s) => G(`translate(${x} ${y}) scale(${s}) translate(-32 -32)`, glifo);
const girar = (glifo, a, x = 32, y = 32) => G(`rotate(${a} ${x} ${y})`, glifo);
const roda = (glifo, n, r, s, girarJunto = true) => Array.from({ length: n }, (_, i) => {
  const a = i * 360 / n, rad = (a - 90) * Math.PI / 180;
  return G(`translate(${32 + r * Math.cos(rad)} ${32 + r * Math.sin(rad)}) ${girarJunto ? `rotate(${a})` : ''} scale(${s}) translate(-32 -32)`, glifo);
}).join('');
const leque = (glifo, angs, s = 0.82) => angs.map(a => G(`rotate(${a} 32 52) translate(32 32) scale(${s}) translate(-32 -32)`, glifo)).join('');
const flechaCima = () => S('M32 56 V14', 3.2) + F('M32 6 L39 18 H25 Z') + S('M32 52 L26 58 M32 52 L38 58', 2.3);
const rastro = (pontos, w = 2.5) => S(pontos, w, 'stroke-opacity=".75"');
const cajado = () => S('M18 58 L42 22', 4) + g.orbe(46, 16, 9) + S('M38 14 Q46 4 54 14', 2);
const espadas = () => girar(mini(g.espada(), 32, 32, 0.9), -40) + girar(mini(g.espada(), 32, 32, 0.9), 40);
const sd = () => g.escudo() + `<text x="32" y="38" font-family="Inter,Arial,sans-serif" font-weight="800" font-size="15" text-anchor="middle" fill="url(#prata)">SD</text>`;
const infinito = () => S('M18 32 C18 22 28 22 32 32 C36 42 46 42 46 32 C46 22 36 22 32 32 C28 42 18 42 18 32 Z', 3.5);
const z = () => S('M40 10 H50 L40 20 H50 M50 24 H56 L50 30 H56', 2.4);
const tres = (glifo, s = 0.5) => mini(glifo, 18, 34, s) + mini(glifo, 46, 34, s) + mini(glifo, 32, 26, s + 0.08);
const invocar = (emblema) => g.portal() + mini(emblema, 32, 34, 0.48);

// [nome curto em portugues pro rotulo? nao: o nome do jogo fica], glifo, elemento
export const CLASSES = [
  ['Dark Wizard', {
    1: [g.gota() + mini(g.bolhas(), 46, 18, 0.35), 'veneno'],
    2: [g.meteoro(40, 22, 11), 'fogo'],
    3: [g.raio(), 'raio'],
    4: [anel(32, 32, 23, 3) + mini(g.chama(), 32, 33, 0.62), 'fogo'],
    5: [g.chama(), 'fogo'],
    6: [g.portal() + mini(g.pessoa(), 32, 35, 0.5), 'luz'],
    7: [g.cristal(), 'gelo'],
    8: [g.tornado(), 'vento'],
    9: [g.fantasma(), 'trevas'],
    10: [roda(g.chama(), 6, 19, 0.32) + C(32, 32, 6), 'fogo'],
    11: [g.onda(), 'agua'],
    12: [g.feixe() + mini(g.gota(), 18, 18, 0.32) + mini(g.gota(), 44, 46, 0.32), 'agua'],
    13: [g.meteoro(46, 14, 5.5) + g.meteoro(36, 30, 7) + g.meteoro(52, 42, 5), 'luz'],
    14: [roda(g.chama(), 8, 21, 0.28) + mini(g.explosao(), 32, 32, 0.42), 'fogo'],
    15: [g.portal() + mini(g.pessoa(), 25, 37, 0.4) + mini(g.pessoa(), 39, 37, 0.4), 'luz'],
    16: [g.barreira() + mini(g.pessoa(), 32, 34, 0.55), 'agua'],
    17: [g.orbe(32, 32, 13) + S('M32 6 V13 M32 51 V58 M6 32 H13 M51 32 H58 M14 14 L19 19 M45 45 L50 50 M50 14 L45 19 M19 45 L14 50', 2.5), 'luz'],
    38: [g.caveira() + mini(g.bolhas(), 50, 50, 0.3), 'veneno'],
    39: [g.tornado() + mini(g.cristal(), 48, 46, 0.4), 'gelo'],
    40: [g.brilho(32, 32, 27) + anel(32, 32, 13, 2.5), 'luz'],
    233: [g.runa() + mini(g.brilho(), 32, 32, 0.28), 'trevas'],
  }],
  ['Dark Knight', {
    18: [g.escudo() + mini(g.espada(), 32, 32, 0.45), 'fisico'],
    19: [girar(g.espada(), 180) + rastro('M14 8 V24 M50 8 V24 M20 4 V14 M44 4 V14'), 'fisico'],
    20: [girar(mini(g.espada(), 36, 32, 0.9), 90, 36, 32) + rastro('M4 24 H14 M2 32 H12 M4 40 H14'), 'fisico'],
    21: [girar(mini(g.espada(), 36, 32, 0.85), 20, 36, 32) + S('M10 54 Q8 28 26 12', 3, 'stroke-opacity=".8"'), 'fisico'],
    22: [girar(mini(g.espada(), 32, 32, 0.7), 45) + S('M8 32 A24 24 0 0 1 32 8 M56 32 A24 24 0 0 1 32 56', 3.2) + F('M32 3 L38 8 L32 13 Z M32 51 L26 56 L32 61 Z'), 'vento'],
    23: [g.corte(), 'fisico'],
    41: [g.corte() + girar(g.corte(), 180), 'vento'],
    42: [mini(g.explosao(), 32, 30, 0.85) + S('M6 58 H58', 3), 'sangue'],
    43: [girar(g.espada(), 135) + mini(g.caveira(), 16, 16, 0.3), 'sangue'],
    44: [g.lua() + S('M50 12 Q40 32 50 52', 2), 'luz'],
    45: [g.lanca(), 'fisico'],
    47: [F('M14 58 L19 24 L24 58 Z M27 58 L32 6 L37 58 Z M40 58 L45 24 L50 58 Z') + S('M6 58 H58', 2.5), 'fisico'],
    48: [g.coracao() + escuro(mini(g.setaCima(), 32, 32, 0.38)), 'sangue'],
    49: [mini(g.dragao(), 26, 34, 0.75) + mini(g.chama(), 50, 22, 0.38) + mini(g.chama(), 54, 38, 0.3), 'fogo'],
    232: [girar(mini(g.espada(), 32, 26, 0.85), 180, 32, 26) + F('M4 52 H24 L28 46 L32 54 L36 46 L40 52 H60 V60 H4 Z'), 'terra'],
  }],
  ['Elf', {
    24: [leque(g.flecha(), [-22, 0, 22], 0.62).replace(/rotate\(([-\d]+) 32 52\)/g, 'rotate($1 32 52)') , 'fisico'],
    26: [g.cruz(), '#7dff9a'],
    27: [g.escudo() + mini(g.setaCima(), 32, 31, 0.4), 'buff'],
    28: [girar(g.espada(), -30) + mini(g.setaCima(), 48, 46, 0.32), 'buff'],
    30: [invocar(g.adaga()), 'trevas'],
    31: [invocar(g.punho()), 'terra'],
    32: [invocar(g.caveira()), 'trevas'],
    33: [invocar(g.garra()), 'gelo'],
    34: [invocar(g.espada()), 'sangue'],
    35: [invocar(g.chifres()), 'fogo'],
    36: [invocar(g.lanca()), 'luz'],
    46: [g.brilho(38, 24, 17) + rastro('M28 34 L8 54 M34 40 L20 56 M22 28 L6 40') + g.estrela(16, 50, 4), 'luz'],
    51: [g.flecha() + mini(g.cristal(), 18, 18, 0.36), 'gelo'],
    52: [g.alvo() + S('M4 60 L56 8', 3) + F('M60 4 L46 9 L55 18 Z'), 'fisico'],
    77: [flechaCima() + mini(infinito(), 32, 40, 0.75), 'luz'],
    234: [g.coracao() + escuro(mini(g.cruz(), 32, 30, 0.42)), '#7dff9a'],
    235: [[-40, -20, 0, 20, 40].map(a => G(`rotate(${a} 32 58)`, S('M32 56 V18', 2.6) + F('M32 9 L37 20 H27 Z'))).join(''), 'fisico'],
  }],
  ['Magic Gladiator', {
    55: [g.corte() + mini(g.chama(), 44, 40, 0.4), 'fogo'],
    56: [g.corte2() + g.brilho(50, 14, 7), 'fisico'],
    57: [g.espiral() + mini(g.espada(), 50, 50, 0.32), 'vento'],
    73: [S('M14 6 L22 58 M32 4 V60 M50 6 L42 58', 5) + S('M14 6 L22 58 M32 4 V60 M50 6 L42 58', 1.6, 'stroke="#fff"'), 'agua'],
    76: [g.plasma(), 'raio'],
    236: [g.espada() + mini(g.chama(), 14, 34, 0.32) + mini(g.chama(), 50, 34, 0.32), 'fogo'],
    237: [g.tornado() + mini(g.raio(), 48, 44, 0.36), 'raio'],
  }],
  ['Dark Lord', {
    60: [g.brilho(32, 32, 26) + C(32, 32, 7), 'trevas'],
    61: [g.explosao() + mini(g.chama(), 32, 33, 0.28), 'fogo'],
    62: [g.terremoto(), 'terra'],
    63: [g.portal() + mini(g.pessoa(), 22, 38, 0.34) + mini(g.pessoa(), 42, 38, 0.34) + mini(g.pessoa(), 32, 32, 0.4), 'luz'],
    64: [g.alvo() + mini(g.setaCima(), 48, 48, 0.32), 'sangue'],
    65: [mini(g.raio(), 16, 34, 0.5) + mini(g.raio(), 32, 30, 0.62) + mini(g.raio(), 48, 34, 0.5), 'raio'],
    66: [g.vento(), 'trevas'],
    74: [mini(g.chama(), 16, 38, 0.45) + mini(g.chama(), 48, 38, 0.45) + mini(g.chama(), 32, 30, 0.6), 'fogo'],
    78: [mini(g.chama(), 24, 34, 0.7) + S('M44 18 Q52 32 44 46 M51 12 Q61 32 51 52', 3), 'fogo'],
    238: [g.espiral() + mini(g.estrela(), 32, 32, 0.3), 'trevas'],
  }],
  ['Summoner', {
    210: [g.livro() + escuro(mini(g.escudoCheio(), 32, 30, 0.38)), 'luz'],
    211: [g.livro() + escuro(mini(g.corrente(), 32, 30, 0.42)), 'trevas'],
    212: [g.livro() + escuro(mini(g.olho(), 32, 30, 0.4)), 'trevas'],
    213: [g.quebrado() + mini(g.chama(), 48, 46, 0.34), 'fogo'],
    214: [mini(g.coracao(), 32, 42, 0.62) + S('M32 26 C24 18 40 12 32 4', 3) + F('M26 8 L32 2 L38 8 Z'), 'sangue'],
    215: [S('M8 12 L22 22 L16 30 L36 36 L30 44 L56 54', 3.2) + C(8, 12, 4.5) + C(36, 36, 4.5) + C(56, 54, 4.5), 'raio'],
    217: [mini(g.escudoCheio(), 40, 32, 0.8) + S('M4 12 L20 30 L6 50', 3) + F('M2 44 L10 54 L12 44 Z'), 'trevas'],
    218: [g.chifres(), 'sangue'],
    219: [g.lua2() + z(), 'trevas'],
    221: [g.espada(), 'trevas', selo.desce()],
    222: [g.escudo(), 'trevas', selo.desce()],
    223: [g.livro() + escuro(mini(g.explosao(), 32, 28, 0.42)), 'fogo'],
    224: [mini(g.fantasma(), 22, 36, 0.62) + mini(g.fantasma(), 42, 28, 0.62), 'trevas'],
    225: [g.bolhas() + mini(g.caveira(), 46, 48, 0.28), 'veneno'],
    230: [g.raio() + S('M8 50 Q32 62 56 50', 2.5) + S('M14 44 Q32 54 50 44', 2), 'raio'],
  }],
  ['Rage Fighter', {
    260: [g.punho() + rastro('M56 22 H62 M56 32 H62 M56 42 H62'), 'fisico'],
    261: [g.garra(), 'sangue'],
    262: [mini(g.punho(), 20, 22, 0.45) + mini(g.punho(), 44, 32, 0.45) + mini(g.punho(), 24, 46, 0.45) + S('M28 22 L36 32 L30 46', 1.8, 'stroke-dasharray="3 3"'), 'fisico'],
    263: [g.lua2() + mini(g.garra(), 38, 38, 0.5), 'trevas'],
    264: [g.dragao() + S('M2 30 Q6 40 2 50', 2.5), 'trevas'],
    265: [mini(g.dragao(), 28, 36, 0.7) + girar(mini(g.corte(), 40, 26, 0.6), 0), 'sangue'],
    266: [g.quebrado(), 'fisico'],
    267: [g.pessoa() + mini(g.coracao(), 46, 44, 0.36), 'sangue'],
    268: [g.maoAberta(), 'fisico'],
    269: [girar(mini(g.setaCima(), 38, 32, 0.8), 90, 38, 32) + rastro('M4 22 H14 M2 32 H12 M4 42 H14'), 'fisico'],
    270: [g.fenix(), 'fogo'],
  }],
  ['Cerco e gerais', {
    67: [mini(g.pessoa(), 32, 38, 0.7) + g.estrela(14, 14, 6) + g.estrela(32, 7, 6) + g.estrela(50, 14, 6), 'luz'],
    68: [mini(g.pessoa(), 32, 38, 0.7) + g.estrela(14, 14, 6) + g.estrela(32, 7, 6) + g.estrela(50, 14, 6), 'luz', selo.x()],
    69: [g.gota() + escuro(mini(g.setaCima(), 32, 40, 0.3)), 'agua'],
    70: [g.olhoFechado(), 'trevas'],
    71: [g.olho(), 'luz'],
    72: [g.runa(), 'trevas', selo.x()],
    79: [g.explosao(), 'fogo'],
  }],
];

// master: o primeiro nome que bate (do mais longo pro mais curto) define o desenho base
const base = {};
for (const [, mapa] of CLASSES) Object.assign(base, mapa);
const nomes = JSON.parse(readFileSync(new URL('../../godot/dados/skills.json', import.meta.url)));
const ATRIBUTOS = [
  ['Durability', g.bigorna(), 'fisico'], ['PvP Def', g.escudo() + mini(espadas(), 32, 31, 0.42), 'sangue'],
  ['PvP Attack', espadas(), 'sangue'], ['Maximum SD', sd(), 'buff'], ['Increase Maximum SD', sd(), 'buff'],
  ['SD Recovery', sd(), 'buff'], ['Recover SD', sd() + mini(g.caveira(), 14, 14, 0.24), 'buff'], ['Monster Attack SD', sd() + mini(g.caveira(), 14, 14, 0.24), 'buff'],
  ['Mana Rec', g.gota(), 'agua'], ['Mana Recovery', g.gota(), 'agua'], ['HP Rec', g.coracao(), 'sangue'], ['AG Rec', g.vento(), 'vento'],
  ['Poison Resist', g.gota() + mini(g.escudoCheio(), 48, 18, 0.3), 'veneno'], ['Lightning Resist', g.raio() + mini(g.escudoCheio(), 48, 16, 0.3), 'raio'],
  ['Ice Resist', g.cristal() + mini(g.escudoCheio(), 50, 50, 0.3), 'gelo'],
  ['Defense Success', g.escudo() + mini(g.alvo(), 32, 31, 0.36), 'fisico'], ['Def Success', g.escudo() + mini(g.alvo(), 32, 31, 0.36), 'fisico'],
  ['DefSuccess', g.escudo() + mini(g.alvo(), 32, 31, 0.36), 'fisico'],
  ['Defense Increase', g.escudo(), 'fisico'], ['Increases Defense', g.escudo(), 'fisico'], ['Attack Succ', g.alvo(), 'fisico'], ['Increase Attack Success', g.alvo(), 'fisico'],
  ['Maximum Life', g.coracao(), 'sangue'], ['Maximum HP', g.coracao(), 'sangue'], ['Maximum Mana', g.gota(), 'agua'],
  ['Mana Reduction', g.gota(), 'agua'], ['Decrease Mana', g.gota(), 'agua'],
  ['Monster Attack Life', g.coracao() + mini(g.caveira(), 14, 14, 0.24), 'sangue'], ['Recover HP', g.coracao() + mini(g.caveira(), 14, 14, 0.24), 'sangue'],
  ['Monster Attack Mana', g.gota() + mini(g.caveira(), 14, 14, 0.24), 'agua'], ['Recover Mana', g.gota() + mini(g.caveira(), 14, 14, 0.24), 'agua'],
  ['Minimum Attack', girar(g.espada(), -30), 'fisico'], ['Minimum Att', girar(g.espada(), -30), 'fisico'], ['Increase Minimum Attack', girar(g.espada(), -30), 'fisico'],
  ['Minimum Wiz', cajado(), 'trevas'], ['Weapon Mastery', espadas(), 'fisico'], ['Magic Mastery', g.runa(), 'trevas'],
  ['Two-handed Sword', girar(mini(g.espada(), 32, 32, 1.05), -35), 'fisico'], ['One-handed Sword', girar(mini(g.espada(), 32, 32, 0.8), -35), 'fisico'],
  ['Mace', g.martelo(), 'fisico'], ['Spear', g.lanca(), 'fisico'], ['One-handed Staff', mini(cajado(), 32, 32, 0.8), 'trevas'], ['Two-handed Staff', cajado(), 'trevas'],
  ['Shield', g.escudoCheio(), 'fisico'], ['Bow', g.arco(), 'fisico'], ['Crossbow', girar(g.arco(), 90), 'fisico'],
  ['Fire Tome', g.livro() + escuro(mini(g.chama(), 32, 30, 0.4)), 'fogo'], ['Wind Tome', g.livro() + escuro(mini(g.tornado(), 32, 30, 0.45)), 'vento'],
  ['Lightning Tome', g.livro() + escuro(mini(g.raio(), 32, 30, 0.4)), 'raio'], ['Other World Tome', g.livro() + escuro(mini(g.fantasma(), 32, 30, 0.4)), 'trevas'],
  ['Stick', S('M16 58 L44 18', 4) + g.brilho(46, 16, 10), 'trevas'], ['Summoned Monster', g.portal(), 'trevas'],
  ['Attack Increase', base[28][0], 'buff'], ['Dark Horse', g.pegada(), 'terra'], ['Critical DMG', base[64][0], 'sangue'], ['Crit DMG', base[64][0], 'sangue'],
  ['Dark Spirit', g.asa(), 'trevas'], ['Use Scepter', g.asa(), 'trevas'], ['Scepter', mini(cajado(), 32, 32, 0.9) + mini(g.coroa(), 46, 14, 0.3), 'buff'],
  ['Command Attack', g.coroa(), 'buff'], ['Pet Durability', g.bigorna() + mini(g.asa(), 18, 14, 0.3), 'fisico'],
  ['Equipped Weapon', g.punho(), 'fisico'], ['Stamina', g.pegada(), 'vento'],
];
const SKILL_POR_NOME = [
  ['Expansion of Wiz', 233], ['Strike of Destr', 232], ['Twisting Slash', 41], ['Rageful Blow', 42], ['Death Stab', 43], ['Falling Slash', 19],
  ['Swell Life', 48], ['Soul Barrier', 16], ['Triple Shot', 24], ['Ice Arrow', 51], ['Infinity Arrow', 77], ['Penetration', 52],
  ['Defense Increase Str', 27], ['Defense Increase Mast', 27], ['Chain Lightning', 215], ['Lightning Shock', 230], ['Drain Life', 214],
  ['Power Slash', 56], ['Blood Attack', 55], ['Fire Burst', 61], ['Force Wave', 66], ['Earthshake', 62], ['Fire Scream', 78],
  ['Killing Blow', 260], ['Beast Uppercut', 261], ['Chain Drive', 262], ['Dark Side', 263], ['Dragon Roar', 264], ['Evil Spirit', 9],
  ['Hellfire', 10], ['Berserker', 218], ['Inferno', 14], ['Cyclone', 22], ['Lightning', 3], ['Poison', 1], ['Decay', 38], ['Flame', 5],
  ['Blast', 13], ['Slash', 23], ['Lunge', 20], ['Sleep', 219], ['Heal', 26], ['Ice', 7],
];

function seloDe(nome) {
  if (/Reduction|Decrease/.test(nome)) return selo.desce();
  if (/Mastery|Mast\b|Mas\b|Proficien/.test(nome)) return selo.coroa();
  if (/Streng|Stren|\bStr\b|Str \(|PowUp/.test(nome)) return selo.mais();
  return selo.sobe();
}

export function master() {
  const vistos = new Map();
  for (const id of Object.keys(nomes).map(Number).filter(n => n >= 300).sort((a, b) => a - b)) {
    const nome = nomes[id][0];
    // o nome mais longo que bate ganha: "Lightning Tome" vence "Lightning", "Ice Resist" vence "Ice"
    const sk = SKILL_POR_NOME.filter(([p]) => nome.startsWith(p)).sort((a, b) => b[0].length - a[0].length)[0];
    const at = ATRIBUTOS.filter(([p]) => nome.includes(p)).sort((a, b) => b[0].length - a[0].length)[0];
    let desenho = null;
    if (sk && (!at || sk[0].length >= at[0].length)) desenho = base[sk[1]];
    else if (at) desenho = [at[1], at[2]];
    if (!desenho) { console.error('sem desenho:', id, nome); continue; }
    const s = seloDe(nome);
    const chave = nome.replace(/\s*\(\d\)|\(\d\)/, '').trim();
    const k = chave + '|' + s;
    if (vistos.has(k)) { vistos.get(k).ids.push(id); continue; }
    vistos.set(k, { ids: [id], nome: chave, svg: [desenho[0], desenho[1], s] });
  }
  return [...vistos.values()];
}

export function todos() {
  const lista = [];
  for (const [classe, mapa] of CLASSES)
    for (const [id, [glifo, elem, s]] of Object.entries(mapa)) lista.push({ id: +id, classe, nome: nomes[id][0], glifo, elem, selo: s || '' });
  return lista;
}
