// node ver.mjs <glb> <foto.png> [quadro 0..1]: 4 angulos (frente, 3/4, lado, costas)
import {chromium} from '/usr/local/lib/node_modules/playwright/index.mjs';import fs from 'fs';
const [glbf,foto,f]=process.argv.slice(2);
const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});const p=await b.newPage({viewport:{width:1600,height:600}});
await p.route('http://x.test/**',r=>new URL(r.request().url()).pathname.endsWith('.glb')?r.fulfill({body:fs.readFileSync(glbf)}):r.fulfill({body:fs.readFileSync(new URL('ver.html',import.meta.url)),contentType:'text/html'}));
await p.goto('http://x.test/');await p.waitForFunction(()=>window.pronto||window.erro,null,{timeout:90000});
if(await p.evaluate(()=>window.erro)) throw new Error(await p.evaluate(()=>window.erro));
await p.evaluate(f=>window.quadro(f,[0,40,90,180]),+(f||0.3));await p.screenshot({path:foto});
console.log('altura',await p.evaluate(()=>window.altura),'anim',await p.evaluate(()=>window.nomes));await b.close();
