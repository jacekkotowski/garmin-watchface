// Runtime: Monkey C semantics and a mock of Toybox that draws on a canvas.
class F { constructor(v) { this.v = v; } valueOf() { return this.v; } toString() { return this.v.toFixed(6); } }
class DD extends F {} const $dbl = v => new DD(v); const $f = v => new F(Math.fround(v)), $n = x => x instanceof F ? x.v : x;
const isF = x => x instanceof F;
const ari = (op, i) => (a, b) => {
  if (a == null || b == null) throw new Error('null in arithmetic');
  if (isF(a) || isF(b)) return (a instanceof DD || b instanceof DD ? $dbl : $f)(op($n(a), $n(b)));
  return i(a, b);
};
const str = x => x === null || x === undefined ? 'null' : typeof x === 'object' && x.v === undefined ? '[obj]' : String(x);
const $add = (a, b) => typeof a === 'string' || typeof b === 'string' ? str(a) + str(b) : ari((x, y) => x + y, (x, y) => x + y)(a, b);
const $sub = ari((x, y) => x - y, (x, y) => x - y), $mul = ari((x, y) => x * y, (x, y) => x * y);
const $div = ari((x, y) => x / y, (x, y) => { if (y === 0) throw new Error('div 0'); return Math.trunc(x / y); });
const $mod = ari((x, y) => { throw new Error('float %'); }, (x, y) => x % y);
const $neg = a => isF(a) ? $f(-a.v) : -a;
const $eq = (a, b) => { a = a === undefined ? null : a; b = b === undefined ? null : b; return isF(a) || isF(b) ? a !== null && b !== null && $n(a) === $n(b) : a === b; };
const $k = x => x === undefined ? null : $n(x);
const $set = (o, k, v) => { if (o instanceof Map) { o.set($n(k), v); return v; } k = $n(k); if (k < 0 || k >= o.length) throw new Error('index ' + k); o[k] = v; return v; };
const $get = (o, k) => { if (o instanceof Map) { const v = o.get($n(k)); return v === undefined ? null : v; } k = $n(k); if (k < 0) k += o.length; if (k >= o.length || k < 0) throw new Error('index ' + k); return o[k] === undefined ? null : o[k]; };
const $arr = n => new Array($n(n)).fill(null), $d = l => new Map(l);
const $has = (o, s) => { const k = s.slice(1); return o != null && o[k] !== undefined; };
const $m = (o, s) => { const f = o[s.slice(1)]; return { invoke: (...a) => f.apply(o, a), run: (...a) => f.apply(o, a) }; };
const $def = (T, n, v) => { T[n] = v; };
const $st = 0; const $sup = (C, n) => C.prototype[n] || function () {};
function $class(sup, stat, init, name) {
  const C = function () {};
  let done = false;
  C.ready = () => {
    if (done) return; done = true;
    const S = sup && sup();
    if (S) { if (S.ready) S.ready(); Object.setPrototypeOf(C.prototype, S.prototype); C.sup = S; }
    stat(C.prototype);
  };
  C.make = o => { if (C.sup && C.sup.make) C.sup.make(o); init.call(o); };
  C.cname = name;
  return C;
}
function $new(C, a) {
  if (typeof C !== 'function') throw new Error('no class');
  if (C.ready) { C.ready(); const o = Object.create(C.prototype); C.make(o); if (o.initialize) o.initialize(...a); return o; }
  const o = Object.create(C.prototype); if (o.initialize) o.initialize(...a); return o;
}
const $is = (o, C) => {
  if (o == null) return false;
  if (C === Number$) return typeof o === 'number'; if (C === Float$) return isF(o); if (C === String$) return typeof o === 'string';
  if (C === Boolean$) return typeof o === 'boolean'; if (C === Array$) return Array.isArray(o); if (C === Dict$) return o instanceof Map;
  return o instanceof C || o.kind === C;
};
function Number$() {} function Float$() {} function String$() {} function Boolean$() {} function Array$() {} function Dict$() {}
function fmt(v, f) {
  v = $n(v); const m = /^(.*?)%(0?)(\d*)(?:\.(\d+))?([dfxX])(.*)$/.exec(f);
  let s = m[5] === 'f' ? v.toFixed(m[4] === undefined ? 6 : +m[4]) : m[5] === 'd' ? String(Math.trunc(v)) : Math.trunc(v).toString(16);
  if (m[3]) s = s.padStart(+m[3], m[2] ? '0' : ' ');
  return m[1] + s + m[6];
}
const NUM = {
  toNumber: o => Math.trunc($n(o)), toFloat: o => $f($n(o)), abs: o => isF(o) ? $f(Math.abs(o.v)) : Math.abs(o),
  format: fmt, toString: o => str(o), equals: (o, b) => $eq(o, b), toDouble: o => $f($n(o)), toLong: o => Math.trunc($n(o)),
};
function $call(o, n, a) {
  if (o && o.constructor === Object && ['get','hasKey','size','keys'].includes(n)) return $call(new Map(Object.entries(o)), n, a);
  if (o == null) throw new Error('call ' + n + ' on null');
  if (typeof o === 'number' || isF(o)) return NUM[n](o, ...a);
  if (typeof o === 'string') {
    if (n === 'length') return o.length; if (n === 'equals') return o === a[0]; if (n === 'toString') return o;
    if (n === 'toNumber') { const v = parseInt(o); return isNaN(v) ? null : v; }
    if (n === 'substring') return o.substring(a[0] === null ? 0 : a[0], a[1] === null ? undefined : a[1]); if (n === 'find') { const i = o.indexOf(a[0]); return i < 0 ? null : i; }
    throw new Error('String.' + n);
  }
  if (Array.isArray(o)) {
    if (n === 'size') return o.length; if (n === 'add') { o.push(a[0]); return o; } if (n === 'addAll') { o.push(...a[0]); return o; }
    if (n === 'slice') return o.slice(a[0] === null ? 0 : a[0], a[1] === null ? undefined : a[1]);
    if (n === 'remove') { const i = o.indexOf(a[0]); if (i >= 0) o.splice(i, 1); return i >= 0; }
    throw new Error('Array.' + n);
  }
  if (o instanceof Map) {
    if (n === 'keys') return [...o.keys()]; if (n === 'get') return $get(o, a[0]); if (n === 'hasKey') return o.has($n(a[0])); if (n === 'size') return o.size; if (n === 'put') { o.set($n(a[0]), a[1]); return; }
    throw new Error('Dictionary.' + n);
  }
  if (typeof o === 'function' && o.ready && !o[n]) { o.ready(); return o.prototype[n](...a); }
  if (typeof o[n] !== 'function') throw new Error('no method ' + n);
  return o[n](...a);
}
// ---- Toybox ----
const W = {}; // the world: set by the scenes
const $G = {}, MC = { Math };
const enumOf = p => new Proxy({}, { get: (t, k) => typeof k === 'string' ? t[k] !== undefined ? t[k] : undefined : undefined });
const Graphics = { COLOR_WHITE: 0xFFFFFF, COLOR_BLACK: 0, COLOR_LT_GRAY: 0xAAAAAA, COLOR_DK_GRAY: 0x555555, COLOR_RED: 0xFF0000, COLOR_TRANSPARENT: -1, TEXT_JUSTIFY_CENTER: 1, TEXT_JUSTIFY_VCENTER: 4, ARC_CLOCKWISE: 1, ARC_COUNTER_CLOCKWISE: 0, FONT_TINY: 1, FONT_SMALL: 2, FONT_MEDIUM: 3, FONT_LARGE: 4, FONT_NUMBER_MILD: 5, FONT_NUMBER_MEDIUM: 6, FONT_NUMBER_HOT: 7, FONT_NUMBER_THAI_HOT: 8 };
Graphics.getVectorFont = m => {
  let face = m.get(':face'); if (Array.isArray(face)) face = face.find(x => ['Swiss721Bold', 'RobotoCondensedBold', 'RobotoCondensedRegular'].includes(x));
  return { kind: 'vf', size: m.get(':size'), css: face === 'Swiss721Bold' ? '700 %px LS' : face === 'RobotoCondensedBold' ? '700 %px RC' : '400 %px RC', wide: face === 'Swiss721Bold' };
};
const cssFont = f => (f.css || '400 %px RC').replace('%', String($n(f.size || 30)));
function makeDc(ctx, w) {
  const dc = { n: 0, log: [] };
  const hex = v => '#' + v.toString(16).padStart(6, '0');
  const path = p => { ctx.beginPath(); p.forEach((q, i) => i ? ctx.lineTo($n(q[0]), $n(q[1])) : ctx.moveTo($n(q[0]), $n(q[1]))); ctx.closePath(); };
  let pen = 1, back = 0;
  Object.assign(dc, {
    getWidth: () => w, getHeight: () => w, setAntiAlias() {},
    setColor(f, b) { dc.n++; const bad = [f, b].find(c => c !== -1 && [16, 8, 0].some(s => ((c >> s) & 255) % 85)); if (bad !== undefined) throw new Error('not one of 64 colours ' + bad.toString(16)); ctx.fillStyle = ctx.strokeStyle = hex(f); back = b; },
    clear() { const k = ctx.fillStyle; ctx.fillStyle = hex(back); ctx.fillRect(0, 0, w, w); ctx.fillStyle = k; },
    setPenWidth(p) { if (!Number.isInteger(p)) throw new Error('pen'); pen = p; },
    fillPolygon(p) { if (p.length > 64) throw new Error('points'); path(p); ctx.fill(); },
    fillCircle(x, y, r) { ctx.beginPath(); ctx.arc($n(x), $n(y), $n(r), 0, 7); ctx.fill(); },
    drawCircle(x, y, r) { ctx.lineWidth = pen; ctx.beginPath(); ctx.arc($n(x), $n(y), $n(r), 0, 7); ctx.stroke(); },
    drawArc(x, y, r, d, a, b) { ctx.lineWidth = pen; ctx.beginPath(); ctx.arc($n(x), $n(y), $n(r), -$n(a) * Math.PI / 180, -$n(b) * Math.PI / 180, d !== 1); ctx.stroke(); },
    fillRectangle(x, y, a, b) { ctx.fillRect($n(x), $n(y), $n(a), $n(b)); },
    fillRoundedRectangle(x, y, a, b, r) { ctx.beginPath(); ctx.roundRect($n(x), $n(y), $n(a), $n(b), $n(r)); ctx.fill(); },
    drawLine(a, b, c, d) { ctx.lineWidth = pen; ctx.beginPath(); ctx.moveTo($n(a), $n(b)); ctx.lineTo($n(c), $n(d)); ctx.stroke(); },
    getTextWidthInPixels(t, f) { ctx.font = cssFont(f); return Math.round(ctx.measureText(t).width); },
    getTextDimensions(t, f) { ctx.font = cssFont(f); return [Math.round(ctx.measureText(t).width), 30]; },
    drawText(x, y, f, t) { ctx.font = cssFont(f); ctx.textAlign = 'center'; ctx.textBaseline = 'alphabetic'; ctx.fillText(t, $n(x), $n(y) + $n(f.size || 30) * 0.355); dc.log.push(t); },
  });
  return dc;
}
const System = { UNIT_METRIC: 0, UNIT_STATUTE: 1, println: t => W.print && W.print(t), exit: () => { W.exited = true; }, getTimer: () => W.timer, getClockTime: () => ({ hour: W.h, min: W.m, sec: 0 }), getDeviceSettings: () => ({ requiresBurnInProtection: !!W.amoled, temperatureUnits: 0, distanceUnits: 0, paceUnits: 0, screenWidth: 260, screenHeight: 260, tonesOn: false, phoneConnected: true }), getSystemStats: () => ({ battery: $f(W.battery === undefined ? 80 : W.battery), charging: false }) };
const Math$ = { floor: x => x instanceof DD ? $dbl(Math.floor(x.v)) : isF(x) ? $f(Math.floor(x.v)) : x, PI: $f(Math.PI), sin: x => $f(Math.sin($n(x))), cos: x => $f(Math.cos($n(x))), sqrt: x => $f(Math.sqrt($n(x))), round: x => isF(x) ? $f(Math.round(x.v)) : x, toRadians: x => $f($n(x) * Math.PI / 180), toDegrees: x => $f($n(x) * 180 / Math.PI), atan2: (a, b) => $f(Math.atan2($n(a), $n(b))), ceil: x => $f(Math.ceil($n(x))) };
const moment = v => ({ value: () => v });
function Duration$() {} Duration$.prototype.initialize = function (s) { this.s = s; };
const Time = { FORMAT_SHORT: 0, now: () => moment(W.now), today: () => moment(W.now - W.now % 86400), Duration: Duration$, Gregorian: { info: m => { const d = new Date(m.value() * 1000); return { hour: d.getUTCHours(), min: d.getUTCMinutes(), year: d.getUTCFullYear(), month: d.getUTCMonth() + 1, day: d.getUTCDate(), day_of_week: d.getUTCDay() + 1 }; } } };
const Weather = { getCurrentConditions: () => W.current || null, getHourlyForecast: () => W.hours || null };
function Cond$() {} function Hour$() {} Weather.CurrentConditions = Cond$; Weather.HourlyForecast = Hour$;
['CLEAR', 'PARTLY_CLOUDY', 'MOSTLY_CLOUDY', 'RAIN', 'SNOW', 'WINDY', 'THUNDERSTORMS', 'WINTRY_MIX', 'FOG', 'HAZY', 'HAIL', 'SCATTERED_SHOWERS', 'SCATTERED_THUNDERSTORMS', 'UNKNOWN_PRECIPITATION', 'LIGHT_RAIN', 'HEAVY_RAIN', 'LIGHT_SNOW', 'HEAVY_SNOW', 'LIGHT_RAIN_SNOW', 'HEAVY_RAIN_SNOW', 'CLOUDY', 'RAIN_SNOW', 'PARTLY_CLEAR', 'MOSTLY_CLEAR', 'LIGHT_SHOWERS', 'SHOWERS', 'HEAVY_SHOWERS', 'CHANCE_OF_SHOWERS', 'CHANCE_OF_THUNDERSTORMS', 'MIST', 'DUST', 'DRIZZLE', 'TORNADO', 'SMOKE', 'ICE', 'SAND', 'SQUALL', 'SANDSTORM', 'VOLCANIC_ASH', 'HAZE', 'FAIR', 'HURRICANE', 'TROPICAL_STORM', 'CHANCE_OF_SNOW', 'CHANCE_OF_RAIN_SNOW', 'CLOUDY_CHANCE_OF_RAIN', 'CLOUDY_CHANCE_OF_SNOW', 'CLOUDY_CHANCE_OF_RAIN_SNOW', 'FLURRIES', 'FREEZING_RAIN', 'SLEET', 'ICE_SNOW', 'THIN_CLOUDS', 'UNKNOWN'].forEach((k, i) => { Weather['CONDITION_' + k] = i; });
const base = (...ms) => { const C = function () {}; C.prototype.initialize = function () {}; ms.forEach(m => { C.prototype[m] = function () {}; }); return C; };
const WatchUi = { WatchFace: base('onShow', 'onHide'), View: base('onShow', 'onHide'), WatchFaceDelegate: base(), BehaviorDelegate: base(), InputDelegate: base(), Menu2InputDelegate: base(), requestUpdate() {}, switchToView: (v, d) => { W.show(v, d); }, pushView: (v, d) => { W.show(v, d); }, popView() {}, KEY_ENTER: 4, KEY_ESC: 5, KEY_UP: 13, KEY_DOWN: 8, SWIPE_RIGHT: 1, SLIDE_IMMEDIATE: 0 };
WatchUi.Menu2 = base(); WatchUi.Menu2.prototype.addItem = function (i) { (this.items = this.items || []).push(i); };
WatchUi.MenuItem = function () {}; Object.assign(WatchUi.MenuItem.prototype, { initialize(a, b, c) { this.a = a; this.b = b; this.c = c; }, getId() { return this.c; }, setSubLabel(b) { this.b = b; } });
const toJ = v => v instanceof Map ? Object.fromEntries([...v].map(([k, x]) => [k, toJ(x)])) : Array.isArray(v) ? v.map(toJ) : isF(v) ? { f: v.v } : v, toM = v => v === undefined || v === null ? null : Array.isArray(v) ? v.map(toM) : typeof v === 'object' ? ('f' in v ? $f(v.f) : new Map(Object.entries(v).map(([k, x]) => [k, toM(x)]))) : typeof v === 'number' && !Number.isInteger(v) ? $f(v) : v;
const store = o => ({ getValue: k => toM(o[k]), setValue: (k, v) => { o[k] = toJ(v); }, deleteValue: k => { delete o[k]; } });
W.props = { HeartLimit: 120, Mode: 0, Accent: 0 }; W.store = {};
const Application = { AppBase: base(), Properties: store(W.props), Storage: store(W.store) };
const Activity = { getActivityInfo: () => ({ currentHeartRate: W.rate === undefined ? 60 : W.rate, ambientPressure: W.hpa === null ? null : $f((W.hpa || 1013) * 100), elapsedDistance: $f(W.meters || 0) }), SPORT_RUNNING: 1, SUB_SPORT_GENERIC: 0, SPORT_TRAINING: 10, SUB_SPORT_STRENGTH_TRAINING: 20 };
const ActivityMonitor = { INVALID_HR_SAMPLE: 255, getHeartRateHistory: () => ({ next: () => null }) };
const ActivityRecording = { createSession: m => { const s = { on: false, start() { s.on = true; W.rec = 'on'; return true; }, stop() { s.on = false; return true; }, save() { W.rec = 'saved'; return true; }, discard() { W.rec = 'discarded'; return true; }, isRecording: () => s.on, addLap() { W.laps = (W.laps || 0) + 1; } }; return s; } };
const Complications = { COMPLICATION_TYPE_SUNRISE: 1, COMPLICATION_TYPE_SUNSET: 2, getComplication: i => ({ value: i.t === 1 ? W.sunrise === undefined ? 7 * 3600 : W.sunrise : W.sunset === undefined ? 17 * 3600 : W.sunset }), getComplications: () => { const l = (W.comps || []).slice(); return { next: () => l.shift() || null }; }, exitTo: i => { W.went = i; } };
Complications.Id = function () {}; Complications.Id.prototype.initialize = function (t) { this.t = t; };
const SensorHistory = { ORDER_NEWEST_FIRST: 0, ORDER_OLDEST_FIRST: 1 };
const hist = (a, o) => { const l = a.slice(); if (o.get(':order') === 1) l.reverse(); return { next: () => { const s = l.shift(); return s ? { when: moment(s[0]), data: $f(s[1]) } : null; } }; };
SensorHistory.getPressureHistory = o => hist(W.pressure || [], o); SensorHistory.getElevationHistory = o => hist([], o); SensorHistory.getStressHistory = o => hist(W.stress || [], o);
const Attention = { TONE_KEY: 0, TONE_ALERT_HI: 1, TONE_ALERT_LO: 2, vibrate: p => { (W.buzz = W.buzz || []).push(p.length); }, backlight() {}, playTone() {} };
Attention.VibeProfile = function () {}; Attention.VibeProfile.prototype.initialize = function () {};
const Timer = {}; Timer.Timer = function () {}; Object.assign(Timer.Timer.prototype, { initialize() {}, start(m, p, r) { W.timers = (W.timers || []).filter(t => t.o !== this); W.timers.push({ o: this, m, p: $n(p), r, at: W.timer + $n(p) }); }, stop() { W.timers = (W.timers || []).filter(t => t.o !== this); } });
const Communications = { HTTP_REQUEST_METHOD_GET: 1, HTTP_RESPONSE_CONTENT_TYPE_JSON: 0, makeWebRequest: (u, p, o, cb) => { (W.asked = W.asked || []).push([u, p, cb]); } };
const Cryptography = { randomBytes: n => Array.from({ length: n }, (_, i) => i * 7) };
const Sensor = { SENSOR_HEARTRATE: 1, SENSOR_ONBOARD_HEARTRATE: 2, setEnabledSensors() {}, enableSensorType() {}, getInfo: () => ({ heartRate: W.rate === undefined ? 60 : W.rate, heading: $f(W.heading || 0) }) };
const Position = { LOCATION_CONTINUOUS: 0, LOCATION_DISABLE: 2, QUALITY_USABLE: 3, QUALITY_GOOD: 4, CONFIGURATION_GPS_GLONASS_GALILEO_BEIDOU_L1: 1, hasConfigurationSupport: () => true, enableLocationEvents() {} };
const Lang = { Number: Number$, Float: Float$, String: String$, Boolean: Boolean$, Array: Array$, Dictionary: Dict$ };
const Toybox = { SensorHistory, Weather, Attention };
const $Rez = { Strings: new Proxy({}, { get: (t, k) => k }), Drawables: {} };
const world = { Graphics, System, Math: Math$, Time, Weather, WatchUi, Application, Activity, ActivityMonitor, ActivityRecording, Complications, SensorHistory, Attention, Timer, Communications, Cryptography, Sensor, Position, Lang, Toybox, Number: Number$, Float: Float$, String: String$, Boolean: Boolean$, Array: Array$, Dictionary: Dict$ };
Object.setPrototypeOf($G, world);
function tickTo(t) { // runs the timers
  for (;;) {
    const d = (W.timers || []).filter(x => x.at <= t).sort((a, b) => a.at - b.at)[0]; if (!d) break;
    W.timer = d.at; if (d.r) d.at += d.p; else W.timers = W.timers.filter(x => x !== d);
    d.m.invoke();
  }
  W.timer = t;
}
