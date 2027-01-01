const C = Weather;
function world2(h, m, o) {
  W.h = h; W.m = m; W.timer = 1000000; W.now = 1798761600 + h * 3600 + m * 60; W.rate = 60; W.battery = 80; W.pressure = []; W.stress = []; W.props.Mode = 2; W.props.Accent = 0;
  const cur = new Cond$(); Object.assign(cur, { condition: C.CONDITION_PARTLY_CLOUDY, temperature: 4, observationTime: moment(W.now) }); W.current = cur;
  const sk = ['CLEAR', 'PARTLY_CLOUDY', 'CLOUDY', 'CLOUDY', 'RAIN', 'RAIN', 'RAIN', 'THUNDERSTORMS', 'SNOW', 'FOG', 'CLEAR', 'CLEAR', 'CLEAR'];
  W.hours = sk.map((s, i) => { const x = new Hour$(); return Object.assign(x, { condition: C['CONDITION_' + s], temperature: 3, precipitationChance: i === 4 ? 30 : 80, forecastTime: moment(W.now - m * 60 + (i + 1) * 3600) }); });
  const { props, ...rest } = o || {}; Object.assign(W, rest); Object.assign(W.props, props || {});
}
const dry = () => { W.hours = W.hours.map(x => Object.assign(x, { condition: C.CONDITION_CLEAR })); };
function face(name, h, m, o, f) {
  world2(h, m, o); if (!o || !o.wet) dry(); const v = $new($G.CalmFaceView, []);
  return shot(name, dc => { v.onLayout(dc); if (f) f(v); v.onUpdate(dc); });
}
face('10:08 night', 10, 8); face('10:08 day', 10, 8, { props: { Mode: 1 } }); face('3:42 lime', 15, 42, { props: { Accent: 1 } }); face('3:42 day lime', 15, 42, { props: { Accent: 1, Mode: 1 } });
face('12:00', 12, 0); face('6:30 rain 2h', 6, 30, { wet: 1 }, v => { W.hours = W.hours.slice(0, 1).map(x => Object.assign(x, { condition: C.CONDITION_RAIN, forecastTime: moment(W.now + 7000) })); });
face('8:20 heart 112', 8, 20, { rate: 112 }); face('2:30 heart 145 day', 14, 30, { rate: 145, props: { Mode: 1, Accent: 2 } });
face('9:15 battery', 9, 15, { battery: 8, props: { Accent: 2 } }); face('dusk 35', 16, 25, { props: { Accent: 3 } }); face('dusk day', 16, 25, { props: { Accent: 3, Mode: 1 } }); face('no phone', 1, 50, {}, v => { W.current = null; W.hours = null; });
const wx = v => { v._weatherSince = W.timer; };
face('weather night', 10, 8, { wet: 1 }, wx); face('weather day', 10, 8, { wet: 1, props: { Mode: 1 } }, wx); face('always on', 10, 8, { amoled: 1 }, v => { v._asleep = true; }); face('tools missing', 10, 8, { amoled: 0 }, v => { v._missingSince = W.timer; });
// every minute of half a day
let none = 0, worst = 0;
for (let i = 0; i < 720; i++) { world2(Math.floor(i / 60) + 6, i % 60); dry(); const v = $new($G.CalmFaceView, []); const c = document.createElement('canvas'); c.width = c.height = 260; const dc = makeDc(c.getContext('2d'), 260); v.onLayout(dc); v.onUpdate(dc); if (v._noteAngle === null || v._noteAngle === undefined) none++; }
console.log('minutes without room for the note:', none, 'of 720');
