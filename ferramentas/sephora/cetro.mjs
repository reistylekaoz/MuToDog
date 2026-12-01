// node cetro.mjs <glb> calc | fotos <prefixo>
import {chromium} from '/usr/local/lib/node_modules/playwright/index.mjs';import fs from 'fs';
const [glbf,modo,pref]=process.argv.slice(2);
const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});const p=await b.newPage({viewport:{width:1800,height:400}});
await p.route('http://x.test/**',r=>new URL(r.request().url()).pathname.endsWith('.glb')?r.fulfill({body:fs.readFileSync(glbf)}):r.fulfill({body:fs.readFileSync(new URL('cetro.html',import.meta.url)),contentType:'text/html'}));
await p.goto('http://x.test/?m=m.glb');await p.waitForFunction(()=>window.pronto||window.erro,null,{timeout:90000});
if(await p.evaluate(()=>window.erro)) throw new Error(await p.evaluate(()=>window.erro));
if(modo==='perto'){for(const [i,f] of [[1,0],[0,0.4]]){await p.evaluate(([i,f])=>window.perto(i,f,[0,60,120,180,240,300]),[i,f]);await p.screenshot({path:`${pref}_mao_${i}.png`});}}
else if(modo==='calc') console.log(JSON.stringify(await p.evaluate(()=>window.calc())));
else{const n=await p.evaluate(()=>window.nomes);for(let i=0;i<n.length;i++)for(const ang of [20,110]){await p.evaluate(([i,a])=>window.quadro(i,a),[i,ang]);await p.screenshot({path:`${pref}_${i}_${ang}.png`});}console.log(n.length,'animações')}
await b.close();
