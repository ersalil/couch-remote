// The phone UI, served by the Mac. Single file, no external requests (works with no internet).
let LOCKED = #"""
<!doctype html><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Couch Remote</title>
<body style="background:#0b0b0f;color:#eee;font:17px system-ui;display:grid;place-items:center;min-height:90vh;text-align:center;padding:16px">
<div><div style="font-size:48px">🔒</div><p>Scan the QR code shown in the Mac's Terminal window<br>to open your remote.</p></div>
"""#

let PAGE = #"""
<!doctype html>
<html lang="en"><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no,viewport-fit=cover">
<meta name="theme-color" content="#0b0b0f">
<meta name="mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
<title>Couch Remote</title>
<link rel="manifest" id="mf">
<style>
:root{--bg:#0b0b0f;--card:#17171d;--btn:#24242c;--btn2:#2e2e38;--fg:#f4f4f6;--dim:#8b8b96;--acc:#7c6cff;--acc2:#5ad1ff;--red:#ff5a5f;--ok:#3ddc84}
*{box-sizing:border-box;-webkit-tap-highlight-color:transparent;-webkit-user-select:none;user-select:none}
html,body{margin:0;height:100%;overflow-x:hidden;background:var(--bg);color:var(--fg);font:16px/1.3 system-ui,-apple-system,Roboto,sans-serif;overscroll-behavior:none}
body{display:flex;flex-direction:column;padding:max(12px,env(safe-area-inset-top)) 16px 0}
header{display:flex;align-items:center;gap:10px;padding:4px 2px 12px}
header b{font-size:17px;flex:1;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.dot{width:10px;height:10px;border-radius:50%;background:var(--red);box-shadow:0 0 10px var(--red);transition:.3s}
.dot.on{background:var(--ok);box-shadow:0 0 10px var(--ok)}
main{flex:1;min-width:0;overflow-y:auto;overflow-x:hidden;padding-bottom:16px}
.tab{display:none;flex-direction:column;gap:12px}.tab.show{display:flex}
.card{background:var(--card);border-radius:22px;padding:16px}
.lbl{display:flex;justify-content:space-between;color:var(--dim);font-size:13px;margin-bottom:8px;letter-spacing:.02em}
.lbl span:last-child{color:var(--fg);font-variant-numeric:tabular-nums}
.row{display:flex;gap:10px}.row+.row{margin-top:10px}
button{flex:1;min-width:0;border:0;border-radius:16px;background:var(--btn);color:var(--fg);font:inherit;font-size:22px;padding:16px 0;min-height:58px;touch-action:manipulation;transition:transform .08s,background .15s}
button:active,button.press{background:var(--btn2);transform:scale(.95)}
button small{display:block;font-size:11px;color:var(--dim);margin-top:2px}
button.big{font-size:34px;min-height:84px;background:linear-gradient(135deg,var(--acc),#a35cff);flex:1.3}
button.on{background:var(--red)}
button.sel{background:var(--acc)}
.chips{display:flex;gap:8px;margin-top:12px}
.chips button{font-size:13px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;min-height:34px;padding:6px 0;border-radius:999px}
input[type=range]{-webkit-appearance:none;appearance:none;width:100%;height:44px;background:transparent;margin:0}
input[type=range]::-webkit-slider-runnable-track{height:10px;border-radius:9px;background:linear-gradient(90deg,var(--acc2) var(--p,50%),var(--btn) var(--p,50%))}
input[type=range]::-webkit-slider-thumb{-webkit-appearance:none;width:30px;height:30px;margin-top:-10px;border-radius:50%;background:#fff;box-shadow:0 2px 8px #0008}
.scrub{position:relative;height:92px;border-radius:18px;background:repeating-linear-gradient(90deg,var(--btn) 0 2px,transparent 2px 22px),var(--bg);display:grid;place-items:center;color:var(--dim);font-size:14px;touch-action:none;overflow:hidden}
.scrub b{font-size:28px;color:var(--fg);font-variant-numeric:tabular-nums}
.pad{flex:1;min-height:52vh;border-radius:22px;background:radial-gradient(circle at 50% 40%,#20202a,#131318);border:1px solid #26262f;touch-action:none;display:grid;place-items:center;color:#4a4a55;font-size:13px;text-align:center;padding:20px;position:relative}
.pad.drag{border-color:var(--acc);box-shadow:inset 0 0 0 2px var(--acc)}
textarea{width:100%;min-height:80px;border-radius:16px;border:1px solid #2a2a33;background:var(--bg);color:var(--fg);font:inherit;padding:12px;-webkit-user-select:text;user-select:text;resize:none}
nav{display:flex;gap:6px;padding:10px 0 max(10px,env(safe-area-inset-bottom));border-top:1px solid #1e1e25;background:var(--bg)}
nav button{font-size:13px;min-height:54px;padding:6px 0;background:transparent;color:var(--dim)}
nav button i{display:block;font-style:normal;font-size:22px}
nav button.sel{background:var(--card);color:var(--fg)}
.warn{display:none;background:#3a2a10;color:#ffcf7a;border-radius:16px;padding:12px 14px;font-size:13px}
.warn.show{display:block}
</style></head>
<body>
<header><span class="dot" id="dot"></span><b id="name">Connecting…</b><span style="color:var(--dim);font-size:12px">Couch Remote</span></header>
<div class="warn" id="ax">Mouse, keys and play/pause need one click on the Mac:<br><b>System Settings → Privacy &amp; Security → Accessibility</b> → turn on Terminal.</div>
<main>
<!-- MEDIA -->
<section class="tab show" id="t-media">
  <div class="card">
    <div class="row">
      <button data-seek="-1">⏪<small>back</small></button>
      <button class="big" data-send="media play">⏯</button>
      <button data-seek="1">⏩<small>forward</small></button>
    </div>
    <div class="row">
      <button data-send="media prev" style="font-size:18px">⏮</button>
      <button data-send="k f" style="font-size:18px">⛶<small>fullscreen</small></button>
      <button data-send="k space" style="font-size:18px">␣<small>space</small></button>
      <button data-send="media next" style="font-size:18px">⏭</button>
    </div>
    <div class="chips" id="mode">
      <button data-mode="arrows">← → Netflix &amp; most</button>
      <button data-mode="yt">J L · YouTube</button>
    </div>
  </div>
  <div class="card">
    <div class="lbl"><span>DRAG TO SEEK</span><span id="scrubhint">← slide →</span></div>
    <div class="scrub" id="scrub"><b id="scrubv">⇆</b></div>
  </div>
  <div class="card">
    <div class="lbl"><span>🔊 VOLUME</span><span id="volv">–</span></div>
    <input type="range" id="vol" min="0" max="100">
    <div class="row"><button data-send="vol down">－</button><button id="mute" data-send="vol mute">🔇</button><button data-send="vol up">＋</button></div>
  </div>
  <div class="card">
    <div class="lbl"><span>☀️ BRIGHTNESS</span><span id="briv">–</span></div>
    <input type="range" id="bri" min="0" max="100">
    <div class="row"><button data-send="bri down">🔅</button><button data-send="sleepdisplay" style="font-size:15px">🌙<small>screen off</small></button><button data-send="bri up">🔆</button></div>
  </div>
</section>
<!-- TRACKPAD -->
<section class="tab" id="t-pad" style="height:100%">
  <div class="pad" id="pad">1 finger: move · tap: click · double-tap: double-click<br>2 fingers: scroll · 2-finger tap: right-click</div>
  <div class="row">
    <button data-send="c l" style="font-size:15px">Left click</button>
    <button id="drag" style="font-size:15px">✊ Hold</button>
    <button data-send="c r" style="font-size:15px">Right click</button>
  </div>
  <div class="card" style="padding:10px 16px">
    <div class="lbl" style="margin:0"><span>SPEED</span><span id="spdv"></span></div>
    <input type="range" id="spd" min="5" max="40">
  </div>
</section>
<!-- KEYS -->
<section class="tab" id="t-keys">
  <div class="card">
    <textarea id="txt" placeholder="Type here, then Send — e.g. a search on YouTube"></textarea>
    <div class="row"><button id="sendtxt" style="font-size:16px">Send</button><button id="sendenter" style="font-size:16px">Send + ⏎</button></div>
  </div>
  <div class="card">
    <div class="row"><button data-send="k esc" style="font-size:16px">esc</button><button data-send="k up">↑</button><button data-send="k back">⌫</button></div>
    <div class="row"><button data-send="k left">←</button><button data-send="k down">↓</button><button data-send="k right">→</button></div>
    <div class="row"><button data-send="k tab" style="font-size:16px">tab</button><button data-send="k space" style="font-size:16px">space</button><button data-send="k enter">⏎</button></div>
    <div class="row"><button data-send="k tab cmd" style="font-size:14px">⌘ Tab<small>switch app</small></button><button data-send="k f cmd ctrl" style="font-size:14px">⌃⌘F<small>fullscreen</small></button><button data-send="k m" style="font-size:14px">M<small>mute video</small></button></div>
  </div>
</section>
</main>
<nav>
  <button class="sel" data-tab="media"><i>▶︎</i>Media</button>
  <button data-tab="pad"><i>🖱</i>Trackpad</button>
  <button data-tab="keys"><i>⌨︎</i>Keys</button>
</nav>
<script>
const K = new URLSearchParams(location.search).get('k') || '';
const $ = id => document.getElementById(id);
const store = { get(k,d){ try{ return localStorage.getItem(k) ?? d }catch(e){ return d } }, set(k,v){ try{ localStorage.setItem(k,v) }catch(e){} } };
$('mf').href = '/manifest.json?k=' + encodeURIComponent(K);
const buzz = (ms=8) => { try{ navigator.vibrate && navigator.vibrate(ms) }catch(e){} };

// --- connection
let ws;
function connect(){
  ws = new WebSocket(`ws://${location.host}/ws?k=${encodeURIComponent(K)}`);
  ws.onopen = () => $('dot').classList.add('on');
  ws.onmessage = e => { const s = JSON.parse(e.data); if (s.t === 'state') show(s); };
  ws.onclose = () => { $('dot').classList.remove('on'); $('name').textContent = 'Reconnecting…'; setTimeout(connect, 1000); };
}
const send = s => { if (ws && ws.readyState === 1) ws.send(s); };
connect();
document.addEventListener('visibilitychange', () => { if (!document.hidden) send('state'); });

let volDrag = false, briDrag = false;
function setFill(el){ el.style.setProperty('--p', el.value + '%'); }
function show(s){
  $('name').textContent = s.name;
  $('ax').classList.toggle('show', !s.ax);
  if (s.vol == null) { $('volv').textContent = 'n/a'; }
  else if (!volDrag) { $('vol').value = s.vol; setFill($('vol')); $('volv').textContent = s.muted ? 'muted' : s.vol; }
  $('mute').classList.toggle('on', !!s.muted);
  if (s.bri == null) { $('briv').textContent = 'keys only'; }
  else if (!briDrag) { $('bri').value = Math.round(s.bri*100); setFill($('bri')); $('briv').textContent = Math.round(s.bri*100); }
}

// --- buttons
document.querySelectorAll('[data-send]').forEach(b => b.addEventListener('click', () => { buzz(); send(b.dataset.send); }));
document.querySelectorAll('nav button').forEach(b => b.addEventListener('click', () => {
  document.querySelectorAll('nav button').forEach(x => x.classList.toggle('sel', x === b));
  document.querySelectorAll('.tab').forEach(t => t.classList.toggle('show', t.id === 't-' + b.dataset.tab));
  store.set('tab', b.dataset.tab);
}));
const savedTab = store.get('tab','media'); document.querySelector(`nav [data-tab="${savedTab}"]`)?.click();

// --- seek mode
let mode = store.get('mode', 'arrows');
function setMode(m){ mode = m; store.set('mode', m); document.querySelectorAll('[data-mode]').forEach(b => b.classList.toggle('sel', b.dataset.mode === m)); }
document.querySelectorAll('[data-mode]').forEach(b => b.addEventListener('click', () => setMode(b.dataset.mode)));
setMode(mode);
const seek = dir => send('k ' + (mode === 'yt' ? (dir < 0 ? 'j' : 'l') : (dir < 0 ? 'left' : 'right')));
document.querySelectorAll('[data-seek]').forEach(b => b.addEventListener('click', () => { buzz(); seek(+b.dataset.seek); }));

// --- drag-to-seek strip: every 28px = one step
(() => {
  const el = $('scrub'); let x0 = null, steps = 0, sent = 0;
  const unit = () => mode === 'yt' ? 10 : 5;
  el.addEventListener('pointerdown', e => { x0 = e.clientX; steps = sent = 0; el.setPointerCapture(e.pointerId); });
  el.addEventListener('pointermove', e => {
    if (x0 == null) return;
    steps = Math.trunc((e.clientX - x0) / 28);
    while (sent < steps) { seek(1); sent++; buzz(5); }
    while (sent > steps) { seek(-1); sent--; buzz(5); }
    $('scrubv').textContent = (steps > 0 ? '+' : steps < 0 ? '−' : '') + Math.abs(steps * unit()) + 's';
  });
  const end = () => { x0 = null; setTimeout(() => { if (x0 == null) $('scrubv').textContent = '⇆'; }, 700); };
  el.addEventListener('pointerup', end); el.addEventListener('pointercancel', end);
})();

// --- sliders (throttled)
function slider(id, cmd, setDrag){
  const el = $(id); let t = 0, pending = null;
  el.addEventListener('input', () => {
    setDrag(true); setFill(el); $(id + 'v').textContent = el.value; pending = el.value;
    const now = Date.now(); if (now - t > 60) { t = now; send(cmd + ' ' + pending); pending = null; }
  });
  el.addEventListener('change', () => { send(cmd + ' ' + el.value); setTimeout(() => setDrag(false), 400); });
}
slider('vol', 'vol set', v => volDrag = v);
slider('bri', 'bri set', v => briDrag = v);

// --- trackpad
(() => {
  const pad = $('pad'), spd = $('spd');
  spd.value = store.get('spd', 18); setFill(spd);
  const spdLabel = () => { $('spdv').textContent = (spd.value/10).toFixed(1) + '×'; setFill(spd); };
  spdLabel(); spd.addEventListener('input', () => { store.set('spd', spd.value); spdLabel(); });

  let last = null, start = 0, maxT = 0, moved = 0, accX = 0, accY = 0, sx = 0, sy = 0, raf = 0, lastTap = 0;
  const flush = () => {
    raf = 0;
    if (accX || accY) { send(`m ${accX.toFixed(1)} ${accY.toFixed(1)}`); accX = accY = 0; }
    if (sx || sy) { send(`s ${Math.round(sy)} ${Math.round(sx)}`); sx = sy = 0; }
  };
  const queue = () => { if (!raf) raf = requestAnimationFrame(flush); };
  const center = ts => { let x = 0, y = 0; for (const t of ts) { x += t.clientX; y += t.clientY; } return { x: x/ts.length, y: y/ts.length, n: ts.length }; };

  pad.addEventListener('touchstart', e => {
    e.preventDefault();
    if (e.touches.length === 1) { start = Date.now(); maxT = 1; moved = 0; }
    maxT = Math.max(maxT, e.touches.length);
    last = center(e.touches);
  }, { passive: false });
  pad.addEventListener('touchmove', e => {
    e.preventDefault();
    const c = center(e.touches);
    if (!last || c.n !== last.n) { last = c; return; }
    const dx = c.x - last.x, dy = c.y - last.y; last = c;
    moved += Math.abs(dx) + Math.abs(dy);
    if (c.n === 1) {
      const sp = spd.value / 10, d = Math.hypot(dx, dy);
      const accel = sp * (1 + Math.min(d / 6, 2.5));        // faster swipe = further
      accX += dx * accel; accY += dy * accel;
    } else {
      sx += dx * 2.2; sy += dy * 2.2;                        // natural scrolling
    }
    queue();
  }, { passive: false });
  pad.addEventListener('touchend', e => {
    e.preventDefault();
    if (e.touches.length) { last = center(e.touches); return; }
    const quick = Date.now() - start < 260 && moved < 12;
    if (quick) {
      buzz(10);
      if (maxT >= 2) send('c r');
      else { send('c l'); lastTap = Date.now(); }
    }
    last = null;
  }, { passive: false });

  // Hold button: press-and-hold drag (toggle)
  const dragBtn = $('drag'); let dragging = false;
  dragBtn.addEventListener('click', () => {
    dragging = !dragging; buzz(15);
    send('drag ' + (dragging ? 1 : 0));
    dragBtn.classList.toggle('sel', dragging); pad.classList.toggle('drag', dragging);
    dragBtn.textContent = dragging ? '✋ Release' : '✊ Hold';
  });
})();

// --- typing
$('sendtxt').addEventListener('click', () => { const t = $('txt').value; if (t) { send('t ' + t); $('txt').value = ''; buzz(); } });
$('sendenter').addEventListener('click', () => { const t = $('txt').value; if (t) send('t ' + t); send('k enter'); $('txt').value = ''; buzz(); });
</script>
</body></html>
"""#
