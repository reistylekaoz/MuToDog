// Ajudantes das 3 propostas de HUD (03/11): icone de skill ou buff recortado da folha do jogo, no tamanho pedido.
// skill1.png: celulas de 20x28, 8 por linha. buff1.png: 20x28, 10 por linha (o buff N e a celula N-1).
function icone(folha, colunas, k, w, h) {
  const esc = w / 20;
  const c = k % colunas, l = Math.floor(k / colunas);
  const larg = folha === 'skill1' ? 256 : 200, alt = folha === 'skill1' ? 256 : 224;
  // a celula tem 28 de altura: o quadrado mostra o meio dela
  const dy = (28 * esc - h) / 2;
  return `background:url(img/${folha}.png) no-repeat;background-size:${larg * esc}px ${alt * esc}px;` +
    `background-position:${-c * 20 * esc}px ${-(l * 28 * esc + dy)}px;image-rendering:auto`;
}
const SKILLS = [20, 21, 22, 41, 42, 43, 44, 46, 47, 27];   // espadas, giro, lua, estocada, furia
const BUFFS = [1, 2, 4, 8, 55];
// icones de linha (menu): saco, boneco, livro, mapa, gente, engrenagem
const SVG = {
  inv: '<path d="M7 8V6a5 5 0 0 1 10 0v2M4 8h16l-1 12H5z"/>',
  pers: '<circle cx="12" cy="7" r="4"/><path d="M4 21c0-4.4 3.6-8 8-8s8 3.6 8 8"/>',
  quest: '<path d="M5 3h11l3 3v15H5z"/><path d="M9 9h6M9 13h6M9 17h4"/>',
  mapa: '<path d="M3 6l6-3 6 3 6-3v15l-6 3-6-3-6 3z"/><path d="M9 3v15M15 6v15"/>',
  amigos: '<circle cx="9" cy="8" r="3.5"/><circle cx="17" cy="9" r="2.5"/><path d="M2 20c0-3.9 3.1-7 7-7s7 3.1 7 7M16 13.5c3 0 6 2.5 6 6"/>',
  menu: '<circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M4.9 19.1L7 17M17 7l2.1-2.1"/>',
};
function svg(n, tam = 18) {
  return `<svg width="${tam}" height="${tam}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">${SVG[n]}</svg>`;
}
const EU = { nome: 'test1Dk', classe: 'Blade Knight', nivel: 285, mapa: 'Noria', x: 175, y: 107,
  hp: [1820, 2140], mp: [412, 560], sd: [1150, 1300], ag: [210, 290], exp: 63.4, zen: '9.985.736' };
const pct = (a) => (100 * a[0] / a[1]).toFixed(1) + '%';
const num = (n) => n.toLocaleString('pt-BR');
