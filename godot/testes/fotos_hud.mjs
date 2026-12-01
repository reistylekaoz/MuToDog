// Uma foto de cada tela de interface (HUD e janelas) pro painel de aprovacao, no navegador e sem servidor:
// toca as fitas gravadas (dados/gravacao_*.txt) e os modos de teste do jogo.gd (?buff_teste, ?ui_teste, ?inv_teste...),
// aperta as teclas e tira a tela inteira (1600x900, a janela das prints do Murilo) e, das janelas pequenas, um recorte
// com zoom de 2x (<id>-zoom.png, ImageMagick).
// Uso: node testes/fotos_hud.mjs <pasta> [sessoes separadas por virgula, padrao todas] [export, padrao build/web]
import { createRequire } from 'module';
import { execFileSync } from 'child_process';
import fs from 'fs';
import path from 'path';
import { servir } from './rota_web.mjs';
const require = createRequire(import.meta.url);
const { chromium } = require('/usr/local/lib/node_modules/playwright');

const pasta = process.argv[2] || '/tmp/mu-huds';
const quais = (process.argv[3] || '').split(',').filter(Boolean);
const web = process.argv[4] || path.join(path.dirname(new URL(import.meta.url).pathname), '..', 'build', 'web');
fs.mkdirSync(pasta, { recursive: true });
// geometria de uma janela WxH: E = escala das janelas de 190x429 (JanelaComandos._ajustar, cabem entre o topo e a
// barra de 51), K = largura / 640. Recortes: painel n da direita (1 = colado na borda), a barra de baixo, o topo
function geo(W, H) {
  const E = Math.min(W / 640, (H - 51 * W / 640) / 429), K = W / 640, x0 = W - 190 * E;
  return { W, H, E, K, x0,
    painel: (n, quantos = 1) => [W - (n + quantos - 1) * 190 * E, 0, 190 * E * quantos, 429 * E],
    pe: () => [0, H - 70 * K, W, 70 * K],
    topo: (h = 200) => [0, 0, W, h],
    em: (x, y) => [x0 + x * E, y * E] };
}
const G16 = geo(1600, 900), G12 = geo(1280, 720);
const CIDADE = 'auto=test1,x,test1Dk&gravacao=cidade';
const enc = encodeURIComponent;

const sessoes = {
  // HUD dream (padrao desde 06/11, arte nova de 08/11) e as janelas das teclas
  principal: { g: G16, q: CIDADE + '&buff_teste=a1', pronto: /TESTE buff_teste janela/, passos: g => [
    ['m', 800, 300], ['f', 'hud-principal'], ['r', 'hud-principal', g.pe()],
    ['m', 184 * g.K, g.H - 30 * g.K], ['w', 600], ['f', 'dica-hud-vida'], ['r', 'dica-hud-vida', [0, g.H - 110 * g.K, g.W / 2, 110 * g.K]], ['m', 800, 300],
    ['k', 'F10'], ['f', 'f10'], ['k', 'F10'],
    ['k', 'i'], ['f', 'inventario'], ['r', 'inventario', g.painel(1)], ['k', 'i'],
    ['k', 'd'], ['f', 'comandos-d'], ['r', 'comandos-d', g.painel(1)], ['k', 'd'],
    ['k', 'f'], ['f', 'amigos'], ['k', 'f'],
    ['k', 'Escape'], ['f', 'menu-esc'], ['k', 'Escape'],
    ['k', 'c'], ['f', 'personagem'], ['r', 'personagem', g.painel(1)], ['k', 'c'],
    ['k', 't'], ['f', 'quests-t'], ['r', 'quests-t', g.painel(1)], ['k', 't'],
    ['k', 'Tab'], ['f', 'minimapa-tab'], ['k', 'Tab'],
    ['k', 'm'], ['f', 'mover-m'], ['k', 'm'],
    // minha-loja-s e loja-de-outro sairam em 08/11: a loja pessoal vai pro site (jogo.gd LOJA_PESSOAL)
    ['k', 'z'], ['f', 'helper-z'], ['r', 'helper-z', g.painel(1)], ['k', 'z'],
    ['k', 'F1'], ['f', 'ajuda-f1'], ['k', 'F1'],
    ['k', 'Enter'], ['f', 'chat-caixa'], ['r', 'chat-caixa', [0, 390, 820, 420]], ['k', 'Escape'],
  ] },
  // as outras artes do HUD (?hud=)
  ...Object.fromEntries(['dream1', 'remaster', 'classico'].map(h => [`hud_${h}`, { g: G16, q: CIDADE + `&buff_teste=a1&hud=${h}`, pronto: /TESTE buff_teste janela/, passos: g => [
    ['m', 800, 300], ['f', `hud-${h}`], ['r', `hud-${h}`, g.pe()]] }])),
  // registro do chat com uma linha de cada canal e a engrenagem aberta
  chat: { g: G16, q: CIDADE + '&chat_teste=config', pronto: /TESTE chat_teste/, passos: g => [
    ['m', 1200, 200], ['w', 1000], ['f', 'chat-registro'], ['r', 'chat-registro', [0, 300, 800, 500]]] },
  // troca, loja pessoal de outro (o jogo abre e escreve TESTE foto X)
  trocas: { g: G12, q: CIDADE + '&fotos_janelas=1', passos: g => [
    ['m', 400, 300], ['e', 'TESTE foto troca', 120], ['f', 'troca'], ['r', 'troca', g.painel(1, 2)]] },
  // bau (warehouse) de mentira do lado da mochila
  bau: { g: G12, q: 'auto=test300,x,test300Dk&gravacao=bau&inv_teste=1&bau_teste=1&roteiro=' + enc('e:6;k:3,0'), pronto: /TESTE inv pronto/, passos: g => [
    ['m', 300, 300], ['w', 1500], ['f', 'bau'], ['r', 'bau', g.painel(1, 2)],
    ['e', 'TESTE roteiro teclado', 90], ['w', 1000], ['f', 'caixa-senha'], ['r', 'caixa-senha', [420, 170, 560, 360]]] },
  // Maquina do Caos do Goblin (gravacao_caos)
  maquina_caos: { g: G12, q: 'auto=test400,x,test400Dk&gravacao=caos&guarda=Goblin&so_abrir=1', pronto: /TESTE guarda aberta/, passos: g => [
    ['m', 300, 300], ['w', 1000], ['f', 'maquina-do-caos'], ['r', 'maquina-do-caos', g.painel(1, 2)]] },
  // caixa de informacao do item e a lista de skills (gravacao_skill, testgmDk)
  dica: { g: G12, q: 'auto=testgm,x,testgmDk&gravacao=skill', passos: g => [
    ['w', 2000], ['k', 'i'], ['m', ...g.em(38, 120)], ['w', 800], ['f', 'dica-item'],
    ['m', ...g.em(98, 120)], ['w', 800], ['f', 'dica-item-armadura'],
  ] },
  // janela do pet (cavalo e corvo): botao Pet da janela C (o passo P:j do roteiro ficou atras do P: de pacote do castelo)
  pet: { g: G12, q: 'auto=testgm,x,testgmDl&gravacao=pet', depois: 5000, passos: g => [
    ['k', 'c'], ['c', ...g.em(105, 406), 1200], ['m', 400, 300], ['f', 'pet-cavalo'], ['r', 'pet-cavalo', g.painel(1, 2)],
    ['c', g.W - 2 * 190 * g.E + 96 * g.E, 59 * g.E, 1000], ['m', 400, 300], ['f', 'pet-corvo'], ['r', 'pet-corvo', g.painel(1, 2)]] },
  // lista de skills: clique no quadro da skill atual (HudMu.rect_atual do dream: 320,5 446 21x23 na tela de 640x480)
  skills: { g: G12, q: 'auto=testgm,x,testgmDk&gravacao=skill', depois: 3000, passos: g => [
    ['m', 640, 300], ['c', 331 * g.K, g.H - (480 - 457.5) * g.K, 1000], ['m', 640, 300], ['w', 500], ['f', 'lista-skills'], ['r', 'lista-skills', [300, 420, 680, 300]]] },
  // janela da quest no NPC (Sevina)
  quest: { g: G12, q: 'auto=quest1,x,quest1Dw&gravacao=quest_nova&falar=Sevina', pronto: /TESTE quest npc 0/, depois: 1000, passos: g => [
    ['c', ...g.em(95, 257)], ['c', ...g.em(95, 257)], ['m', ...g.em(95, 272)], ['w', 600], ['f', 'quest-npc'], ['r', 'quest-npc', g.painel(1)]] },
  // quests novas do Elf Soldier (F6): conversa, lista e oferta
  quest_nova: { g: G12, q: 'auto=test1,x,test1Dk&gravacao=qn_lista&falar=Elf', pronto: /TESTE F6 0A/, depois: 0, passos: g => [
    ['m', ...g.em(95, 210)], ['f', 'quest-nova-lista'], ['r', 'quest-nova-lista', g.painel(1)],
    ['e', 'TESTE F6 0B 120000', 30], ['w', 800], ['f', 'quest-nova-oferta'], ['r', 'quest-nova-oferta', g.painel(1)]] },
  // arvore de skills master (A) com o test400Dk master 2
  master: { g: G12, q: 'auto=test400,x,test400Dk&gravacao=master_arvore', pronto: /TESTE master skills/, depois: 1500, passos: g => [
    ['k', 'a'], ['m', 5, 700], ['w', 500], ['f', 'master-a'], ['m', 290, 166], ['w', 600], ['f', 'master-a-dica']] },
  // escolha e criacao de personagem
  selecao: { g: G12, q: 'auto=test1,x,&gravacao=selecao', pronto: /TESTE boneco|TESTE selecao 0/, depois: 4000, passos: g => [
    ['f', 'selecao-personagem'], ['c', 58.8, 649.2, 3000], ['f', 'criar-personagem']] },
  // My Friend: cartas, carta aberta, sala de chat e escrever carta
  correio: { g: G12, q: 'auto=test2,x,test2Dk&gravacao=correio&roteiro=' + enc('e:24;M:aba,1;e:3;M:ler,-1;e:4;M:fecha,carta;M:fecha,amigos;e:1;M:fala,oi_de_volta;e:10;M:carta,test1Dk,Re:_Ola_amigo,Gostei_da_foto!,5;e:4;M:diz,valeu_pela_carta;e:8'),
    pronto: /TESTE roteiro correio \["aba"/, depois: 1500, passos: g => [
    ['f', 'amigos-cartas'], ['e', 'TESTE carta aberta', 60], ['w', 2500], ['f', 'carta-ler'],
    ['e', 'TESTE sala test2Dk: oi de volta', 60], ['w', 800], ['f', 'sala-chat'],
    ['e', 'TESTE roteiro correio \\["carta"', 60], ['w', 1000], ['f', 'carta-escrever']] },
  // Gens: conversa do Gregory (dialogo de NPC) e a janela B
  gens: { g: G12, q: 'auto=quest3,x,quest3Elf&gravacao=gens&roteiro=' + enc('e:3;n:543;e:6;o:4;e:2;o:1;e:4;B;e:5;B;e:3;e:6;o:6;e:4;e:8'),
    pronto: /TESTE dialogo do npc 543 .* contribuicao 0/, depois: 1200, passos: g => [
    ['f', 'dialogo-npc'], ['r', 'dialogo-npc', g.painel(1)], ['e', 'TESTE janela gens true', 60], ['w', 1200], ['f', 'gens-b'], ['r', 'gens-b', g.painel(1)]] },
  // guilda: criar (pergunta e marca), pedido de entrada e a janela G com guilda
  guilda: { g: G12, q: 'auto=test400,x,test400Dl&gravacao=guilda&roteiro=' + enc('e:6;G:pintar,Lobos'), pronto: /TESTE guilda: janela de criar/, depois: 800, passos: g => [
    ['f', 'guilda-criar'], ['r', 'guilda-criar', g.painel(1)], ['e', 'TESTE roteiro guilda \\["pintar"', 60], ['m', ...g.em(150, 300)], ['w', 400], ['f', 'guilda-criar-marca'], ['r', 'guilda-criar-marca', g.painel(1)],
    ['c', ...g.em(142, 393), 500], ['c', ...g.em(142, 393), 500],
    ['e', 'TESTE guilda: test1Dk pediu pra entrar', 60], ['w', 600], ['f', 'caixa-pedido'],
    ['c', 410 + 115, 200 + 82 * 2], ['e', 'TESTE guilda lista', 60], ['w', 800], ['k', 'g'], ['f', 'guilda-g-membros'], ['r', 'guilda-g-membros', g.painel(1)],
    ['c', ...g.em(40, 79), 600], ['f', 'guilda-g-info'], ['r', 'guilda-g-info', g.painel(1)]] },
  // alianca e guerra de guilda (placar)
  guilda2: { g: G12, q: 'auto=test400,x,test400Dl&gravacao=guilda2a&roteiro=' + enc('e:2;G:fim_rival,quest1Dk;e:6;G:alianca,quest1Dk;e:6;G:abrir;G:aba,2;e:8;G:tirar_alianca,Ursos;e:6;' +
    'G:rival,quest1Dk;e:6;G:aba,0;e:4;G:fechar;d:/war_Ursos;e:4;w:221,81;e:6;A:quest1Dk;e:300'), pronto: /TESTE guilda alianca lista/, depois: 1200, passos: g => [
    ['m', 640, 600], ['f', 'guilda-alianca'], ['r', 'guilda-alianca', g.painel(1)],
    ['e', 'TESTE guerra placar 8 x 0', 300], ['w', 700], ['f', 'guerra-placar'], ['r', 'guerra-placar', [g.W - 200 * g.K, g.H - 200 * g.K, 200 * g.K, 200 * g.K]]] },
  // janela B do Gens: a fita entrega a entrada no Duprian, a tecla B abre (o passo B do roteiro ficou atras de outro B)
  gens_b: { g: G12, q: 'auto=quest3,x,quest3Elf&gravacao=gens', pronto: /TESTE gens entrou/, depois: 3000, passos: g => [
    ['k', 'Escape'], ['m', 400, 300], ['k', 'b', 1500], ['f', 'gens-b'], ['r', 'gens-b', g.painel(1)]] },
  // janela G com guilda (test400Dl, mestre de Lobos): abas Guild, Members e Alliance
  guilda_g: { g: G12, q: 'auto=test400,x,test400Dl&gravacao=guilda2a', depois: 8000, passos: g => [
    ['m', 400, 300], ['k', 'g', 1500], ['f', 'guilda-g'], ['r', 'guilda-g', g.painel(1)],
    ['c', ...g.em(95, 79), 1000], ['m', 400, 300], ['f', 'guilda-g-membros'], ['r', 'guilda-g-membros', g.painel(1)],
    ['c', ...g.em(150, 79), 1000], ['m', 400, 300], ['f', 'guilda-g-alianca'], ['r', 'guilda-g-alianca', g.painel(1)],
    ['c', ...g.em(40, 79), 1000], ['m', 400, 300], ['f', 'guilda-g-guild'], ['r', 'guilda-g-guild', g.painel(1)]] },
  // escrever carta: botao Write da janela My Friend (F)
  carta: { g: G12, q: 'auto=test2,x,test2Dk&gravacao=correio', depois: 4000, passos: g => [
    ['k', 'f', 1200], ['c', 349, 307, 1500], ['m', 900, 600], ['f', 'carta-escrever']] },
  // barra do boss (Sephora em Devias 3, disputa de dano)
  boss: { g: G12, q: 'auto=test400,x,test400Dl&gravacao=sephorab', depois: 0, passos: g => [
    ['m', 640, 400], ['n', 'TESTE boss barra', 'barra-boss-1'], ['n', 'TESTE boss barra', 'barra-boss-2'], ['n', 'TESTE boss barra', 'barra-boss'], ['rc', 'barra-boss', [g.W / 4, 0, g.W / 2, 160]]] },
};

const nav = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
for (const [nome, s] of Object.entries(sessoes)) {
  if (quais.length && !quais.includes(nome)) continue;
  const t0 = Date.now();
  const g = s.g, W = g.W, H = g.H;
  const page = await nav.newPage({ viewport: { width: W, height: H } });
  const marcas = [];
  page.on('console', m => { const t = m.text(); if (/TESTE/.test(t)) marcas.push(t); if (process.env.VER && /TESTE/.test(t)) console.log('  ', t.slice(0, 160)); });
  page.on('pageerror', e => console.log('[pageerror]', e.message));
  await servir(page, web);
  const esperar = async (re, seg) => { for (let i = 0; i < seg * 2; i++) { if (marcas.some(t => re.test(t))) return true; await page.waitForTimeout(500); } return false; };
  await page.goto(`https://mu.local/index.html?${s.q}`);
  const ok = await esperar(s.pronto || /TESTE entrou/, 300);
  console.log(`[${nome}] ${ok ? 'pronto' : 'SEM MARCA'} em ${Math.round((Date.now() - t0) / 1000)} s`);
  await page.waitForTimeout(s.depois ?? 2500);
  for (const p of s.passos(g)) {
    const [op, a, b, c] = p;
    if (op === 'k') { await page.keyboard.press(a); await page.waitForTimeout(b ?? 1000); }
    else if (op === 'm') { await page.mouse.move(a, b); await page.waitForTimeout(500); }
    else if (op === 'c') { await page.mouse.click(a, b); await page.waitForTimeout(c ?? 800); }
    else if (op === 'w') await page.waitForTimeout(a);
    else if (op === 'e') console.log(`  espera ${a}:`, await esperar(new RegExp(a), b ?? 60));
    else if (op === 'n') {
      // foto na hora da proxima marca (a barra do boss some 2 s depois do ultimo pacote, menos que uma foto no swiftshader)
      const re = new RegExp(a), antes = marcas.filter(t => re.test(t)).length;
      for (let i = 0; i < 1200 && marcas.filter(t => re.test(t)).length <= antes; i++) await page.waitForTimeout(100);
      await page.screenshot({ path: path.join(pasta, `${b}.png`), timeout: 120000 }); console.log('  foto', b);
    }
    else if (op === 'rc') {
      // recorte com zoom de uma foto ja tirada
      const [x, y, w, h] = b.map(Math.round);
      execFileSync('convert', [path.join(pasta, `${a}.png`), '-crop', `${w}x${h}+${x}+${y}`, '+repage', '-filter', 'Lanczos', '-resize', '200%', path.join(pasta, `${a}-zoom.png`)]);
      console.log('  zoom', a);
    }
    else if (op === 'f') { await page.screenshot({ path: path.join(pasta, `${a}.png`), timeout: 120000 }); console.log('  foto', a); }
    else if (op === 'r') {
      const [x, y, w, h] = b.map(Math.round);
      const cru = path.join(pasta, `${a}-zoom.png`);
      await page.screenshot({ path: cru, timeout: 120000, clip: { x: Math.max(0, x), y: Math.max(0, y), width: Math.min(w, W - Math.max(0, x)), height: Math.min(h, H - Math.max(0, y)) } });
      execFileSync('convert', [cru, '-filter', 'Lanczos', '-resize', `${c || 200}%`, cru]);
      console.log('  zoom', a);
    }
  }
  await page.close();
}
await nav.close();
console.log('fotos em', pasta);
