// Writes docs/preview.html: the watch face as it is, run in the browser. Needs face.js from mc2js.js.
const fs = require('fs'), out = __dirname + '/../docs/preview.html';
const fonts = fs.existsSync(out) ? fs.readFileSync(out, 'utf8').match(/@font-face\{[^}]*\}/g).join('\n') : '';
const scenes = fs.readFileSync(__dirname + '/face.scenes.js', 'utf8'), world = scenes.slice(0, scenes.indexOf("face('"));
const safe = s => s.replace(/<\/script/g, '<\\/script');
fs.writeFileSync(out, `<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Calm Dial preview</title>
<meta name="claude:search" content="An interactive preview of Calm Dial, an analog watch face for Garmin watches. Move the time, switch between a white day dial and a black night dial, choose the color of the marks, and bring up the heart hand, rain, a low battery or the hourly weather page. One large round watch on a dark ground with plain controls. Also called a watch face simulator.">
<style>
${fonts}
*{box-sizing:border-box}
body{margin:0;background:#101214;color:#fff;font:400 20px/1.4 RC,Arial,sans-serif;color-scheme:dark}
main{display:grid;grid-template-columns:minmax(0,1.2fr) minmax(0,1fr);gap:16px 48px;max-width:1160px;margin:auto;padding:24px 16px 48px;align-items:center}
h1{font:700 40px/1.05 RC,Arial,sans-serif;margin:0 0 8px}
canvas{display:block;width:100%;aspect-ratio:1;border-radius:50%;border:12px solid #33373d;cursor:pointer;touch-action:manipulation}
p{margin:0 0 16px;color:#c9ced6}a{color:#0ff}
fieldset{border:0;padding:0;margin:0 0 16px;display:flex;flex-wrap:wrap;gap:8px}legend{padding:0 0 6px}
button{font:700 20px RC,Arial,sans-serif;min-height:48px;padding:0 18px;border:0;border-radius:10px;background:#2a2e34;color:#fff}
button[aria-pressed=true]{background:#fff;color:#000}
button:focus-visible,input:focus-visible,canvas:focus-visible{outline:3px solid #0ff;outline-offset:3px}
label{display:block;margin:0 0 12px}input[type=range]{width:100%;height:44px;accent-color:#0ff;margin:0}
#say{min-height:2.8em;margin:16px 0 0;text-align:center;color:#fff}
@media(max-width:760px){main{grid-template-columns:minmax(0,1fr)}}
</style></head><body><main>
<div><canvas id="c" width="1040" height="1040" role="img" aria-label="The watch face"></canvas><p id="say" role="status">Press the watch where you would hold it.</p></div>
<div><h1>Calm Dial</h1>
<p>The code of the watch face itself, with made-up weather. <a href="tools.html">The tools</a></p>
<label>Time <b id="tv"></b><input id="t" type="range" min="0" max="1439"></label>
<label>Heart <b id="hv"></b><input id="h" type="range" min="50" max="180" value="64"></label>
<fieldset id="Mode"><legend>Dial</legend></fieldset>
<fieldset id="Accent"><legend>Color</legend></fieldset>
<fieldset id="what"><legend>What is going on</legend></fieldset>
</div></main>
<script>
${safe(fs.readFileSync(__dirname + '/rt.js', 'utf8'))}
with($G){${safe(fs.readFileSync(__dirname + '/face.js', 'utf8'))}}
${safe(world)}
</script>
<script>
{
  const $ = i => document.getElementById(i), x = $('c').getContext('2d'); x.scale(4, 4); const dc = makeDc(x, 260);
  const now = new Date(), st = { min: now.getHours() * 60 + now.getMinutes(), Mode: 0, Accent: 0, what: 0, heart: 64, weather: false };
  const sets = { Mode: ['By the sun', 'White', 'Black'], Accent: ['Teal', 'Lime', 'Orange', 'Purple'], what: ['All is well', 'Rain in 2 hours', 'Low battery', 'No phone'] };
  const draw = () => {
    world2(Math.floor(st.min / 60), st.min % 60, { rate: st.heart, battery: st.what === 2 ? 8 : 80, props: { Mode: st.Mode, Accent: st.Accent } });
    if (st.what === 1) W.hours = W.hours.slice(0, 2).map((h, i) => Object.assign(h, { condition: Weather.CONDITION_RAIN, precipitationChance: 80, forecastTime: moment(W.now + (i + 2) * 3600) })); else if (!st.weather) dry();
    if (st.what === 3) { W.current = null; W.hours = null; }
    const v = $new($G.CalmFaceView, []); v.onLayout(dc); if (st.weather) v.toggleWeather(); v.onUpdate(dc);
    $('tv').textContent = (Math.floor(st.min / 60) % 12 || 12) + ':' + String(st.min % 60).padStart(2, '0') + (st.min < 720 ? ' in the morning' : ' after noon'); $('hv').textContent = st.heart;
    for (const k in sets) $(k).querySelectorAll('button').forEach((b, i) => b.setAttribute('aria-pressed', i === st[k]));
  };
  for (const k in sets) sets[k].forEach((n, i) => { const b = document.createElement('button'); b.textContent = n; b.onclick = () => { st[k] = i; draw(); }; $(k).append(b); });
  $('t').value = st.min; $('t').oninput = e => { st.min = +e.target.value; draw(); }; $('h').oninput = e => { st.heart = +e.target.value; draw(); };
  $('c').onclick = e => {
    const r = $('c').getBoundingClientRect(), a = (e.clientX - r.left) / r.width, b = (e.clientY - r.top) / r.height; let t = '';
    if (st.weather || b > 0.65) { st.weather = !st.weather; t = st.weather ? 'The next 12 hours. Press again for the time.' : ''; }
    else t = b < 0.35 ? 'Opens Tactical: compass and wind.' : a > 0.68 ? 'The phone starts recording. One buzz, and back to the time.' : 'Opens Pulse, already counting.';
    $('say').textContent = t; draw();
  };
  Promise.all(['700 20px LS', '700 20px RC', '400 20px RC'].map(f => document.fonts.load(f))).then(draw, draw);
}
</script></body></html>
`);
