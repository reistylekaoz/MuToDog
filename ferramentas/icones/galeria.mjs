// node galeria.mjs: monta hud_propostas/skills.html (pagina unica, SVG embutido)
import { writeFileSync } from 'node:fs';
import { icone } from './glifos.mjs';
import { todos, master, CLASSES } from './skills.mjs';
const lista = todos(), ms = master();
console.error(`classe: ${lista.length}, master: ${ms.length} desenhos`);
const cartao = (svg, nome, sub) => `<figure>${svg}<figcaption>${nome}<small>${sub}</small></figcaption></figure>`;
let html = '';
for (const [classe] of CLASSES) {
  const d = lista.filter(s => s.classe === classe);
  html += `<h2>${classe} <small>${d.length}</small></h2><div class="grade">` + d.map(s => cartao(icone(s.glifo, s.elem, s.selo, 64), s.nome, '#' + s.id)).join('') + '</div>';
}
html += `<h2>Master <small>${ms.length} desenhos para ${ms.reduce((a, m) => a + m.ids.length, 0)} skills</small></h2><div class="grade">` +
  ms.map(m => cartao(icone(m.svg[0], m.svg[1], m.svg[2], 64), m.nome, '#' + m.ids.join(' #'))).join('') + '</div>';
const barra = [3, 7, 9, 14, 22, 43, 24, 61, 215, 270].map(id => lista.find(s => s.id === id)).map((s, i) =>
  `<div class="slot">${icone(s.glifo, s.elem, s.selo, 56)}<b>${(i + 1) % 10}</b></div>`).join('');
const pagina = `<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Ícones das skills</title>
<link href="https://fonts.googleapis.com/css2?family=Cinzel:wght@600;700&family=Inter:wght@500;600;700;800&display=swap" rel="stylesheet">
<style>
:root{--ouro:#d9b46a;--ouro2:#8a6a2e;--texto:#f3ead8;--apagado:#a99d86}
*{box-sizing:border-box;margin:0}
body{background:#0b0b0e;color:var(--texto);font-family:Inter,sans-serif;padding:24px 16px 60px;max-width:1180px;margin:0 auto}
h1{font-family:Cinzel,serif;color:var(--ouro);letter-spacing:2px;font-size:24px}
p.sub{color:var(--apagado);margin:6px 0 18px;font-size:14px;line-height:1.5}
h2{font-family:Cinzel,serif;color:var(--ouro);font-size:17px;margin:30px 0 12px;padding-bottom:6px;border-bottom:1px solid #2a2418}
h2 small{font-family:Inter;color:var(--apagado);font-size:12px;font-weight:600;margin-left:6px}
.grade{display:grid;grid-template-columns:repeat(auto-fill,minmax(96px,1fr));gap:14px 8px}
figure{text-align:center}figure svg{display:block;margin:0 auto 5px}
figcaption{font-size:11.5px;font-weight:600;line-height:1.25}figcaption small{display:block;color:#6f6656;font-weight:500;font-size:10px;margin-top:2px}
.palco{background:radial-gradient(ellipse at 50% 120%,#3a2a18,#0b0b0e 70%);border:1px solid #2a2418;border-radius:14px;padding:22px 12px 18px;overflow-x:auto}
.trilho{display:flex;gap:6px;justify-content:center;padding:10px 14px;background:linear-gradient(180deg,#2a2a30,#121216);border:1px solid var(--ouro2);border-radius:18px 18px 6px 6px;width:max-content;margin:0 auto}
.slot{position:relative;width:56px;height:56px}.slot b{position:absolute;left:5px;top:3px;font-size:11px;text-shadow:0 0 3px #000,0 0 3px #000}
.tam{display:flex;gap:18px;justify-content:center;align-items:end;margin-top:16px;color:var(--apagado);font-size:11px;flex-wrap:wrap}
.tam div{text-align:center}.tam svg{display:block;margin:0 auto 4px}
.legenda{display:flex;flex-wrap:wrap;gap:10px 18px;margin-top:14px;font-size:12.5px;color:var(--apagado)}
.legenda span{display:flex;align-items:center;gap:6px}.legenda svg{width:22px;height:22px}
</style></head><body>
<h1>Ícones das skills · proposta</h1>
<p class="sub">Desenho próprio no estilo da MuDream (glifo prata em placa de metal escuro) com o aro dourado do tema Joia e um brilho de fundo na cor do elemento.
Nada aqui usa arte da Webzen. Ainda não está no jogo: escolha, aponte o que trocar, e eu aplico.</p>
<div class="palco"><div class="trilho">${barra}</div>
<div class="tam">${[24, 28, 40, 56, 80].map(t => `<div>${icone(lista[2].glifo, lista[2].elem, '', t)}${t}px</div>`).join('')}</div></div>
<div class="legenda">
<span><svg viewBox="40 40 22 22"><circle cx="51" cy="51" r="9" fill="#1a140a" stroke="#d9b46a" stroke-width="1.5"/><path d="M51 46 V56 M46 51 H56" stroke="#f2d48c" stroke-width="2.6" stroke-linecap="round"/></svg>fortalece a skill</span>
<span><svg viewBox="40 40 22 22"><circle cx="51" cy="51" r="9" fill="#1a140a" stroke="#d9b46a" stroke-width="1.5"/><path d="M45.5 54.5 L46.5 47 L49 50.5 L51 46 L53 50.5 L55.5 47 L56.5 54.5 Z" fill="#f2d48c"/></svg>maestria</span>
<span><svg viewBox="40 40 22 22"><circle cx="51" cy="51" r="9" fill="#0d1a10" stroke="#d9b46a" stroke-width="1.5"/><path d="M51 45.5 L56 52 H53 V56 H49 V52 H46 Z" fill="#8ff0a0"/></svg>aumenta</span>
<span><svg viewBox="40 40 22 22"><circle cx="51" cy="51" r="9" fill="#1a0d0d" stroke="#d9b46a" stroke-width="1.5"/><path d="M51 56.5 L56 50 H53 V46 H49 V50 H46 Z" fill="#ff9a8a"/></svg>diminui</span>
<span><svg viewBox="40 40 22 22"><circle cx="51" cy="51" r="9" fill="#1a0d0d" stroke="#d9b46a" stroke-width="1.5"/><path d="M47 47 L55 55 M55 47 L47 55" stroke="#ff8a7a" stroke-width="2.6" stroke-linecap="round"/></svg>cancela</span>
</div>
${html}
</body></html>`;
writeFileSync(new URL('../../hud_propostas/skills.html', import.meta.url), pagina);
