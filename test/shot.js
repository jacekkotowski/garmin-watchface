// node shot.js <code.js> <scenes.js> <out.png> [size] : runs the real watch code and draws it.
const fs = require('fs');
const { chromium } = require('playwright');
(async () => {
  const [code, scenes, out] = process.argv.slice(2);
  const size = +(process.argv[5] || 260);
  const css = fs.readFileSync(__dirname + '/../docs/preview.html', 'utf8').match(/@font-face\{[^}]*\}/g).join('\n');
  const html = '<style>' + css + 'body{margin:0;background:#16181c;color:#fff;font:15px sans-serif;width:1240px}#g{display:flex;flex-wrap:wrap;gap:18px;padding:18px}figure{margin:0;width:285px;text-align:center}canvas{width:270px;height:270px;border-radius:50%;border:6px solid #33363d}</style><div id=g></div>'
    + '<script>' + fs.readFileSync(__dirname + '/rt.js', 'utf8') + '\nwith($G){' + fs.readFileSync(code, 'utf8') + '}\n'
    + 'function shot(name,draw,k){k=k||2;const c=document.createElement("canvas");c.width=c.height=' + size + '*k;const x=c.getContext("2d");x.scale(k,k);const dc=makeDc(x,' + size + ');draw(dc);const f=document.createElement("figure");f.append(c,Object.assign(document.createElement("figcaption"),{textContent:name}));g.append(f);return dc;}\n'
    + 'async function go(){await document.fonts.load("700 20px LS");await document.fonts.load("700 20px RC");await document.fonts.load("400 20px RC");' + fs.readFileSync(scenes, 'utf8') + '}</script>';
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1240, height: 700 } });
  p.on('console', m => console.log(m.text())); p.on('pageerror', e => console.log('PAGE', e.message));
  await p.setContent(html);
  await p.evaluate(() => go().catch(e => console.log('FAIL', e.stack.slice(0, 1500))));
  await p.screenshot({ path: out, fullPage: true });
  if (process.env.EACH) for (const [n, d] of await p.evaluate(() => [...document.querySelectorAll('figure')].map(f => [f.textContent, f.firstChild.toDataURL()]))) fs.writeFileSync(process.env.EACH + '/' + n.replace(/[^\w]+/g, '-') + '.png', Buffer.from(d.split(',')[1], 'base64')); await b.close();
})();
