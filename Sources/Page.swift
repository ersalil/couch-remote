// The phone UI, served by the Mac. One file, no external requests (works with the internet off).

let LOCKED = #"""
<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"><meta name="theme-color" content="#09090b">
<title>Couch Remote</title>
<style>
body{margin:0;min-height:100dvh;display:grid;place-items:center;background:radial-gradient(120% 60% at 50% 0%,#17171d,#09090b 60%);color:#fafafa;font:16px/1.5 system-ui,-apple-system,Roboto,sans-serif;padding:24px;text-align:center}
.ic{width:64px;height:64px;border-radius:20px;margin:0 auto 20px;display:grid;place-items:center;background:#18181c;box-shadow:inset 0 1px 0 #ffffff10}
h1{font-size:20px;margin:0 0 8px;font-weight:650;letter-spacing:-.01em}p{margin:0;color:#a1a1aa;max-width:300px}
</style></head><body><div>
<div class="ic"><svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="#fafafa" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="5" y="11" width="14" height="10" rx="2.5"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/></svg></div>
<h1>Scan to connect</h1><p>Open the QR code shown in Terminal on your Mac with your phone camera.</p>
</div></body></html>
"""#

let PAGE = #"""
<!doctype html>
<html lang="en"><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no,viewport-fit=cover">
<meta name="theme-color" content="#09090b">
<meta name="mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
<title>Couch Remote</title>
<link rel="manifest" id="mf">
<style>
:root{
  --bg:#09090b; --s1:#121215; --s2:#18181c; --s3:#222228; --s4:#2c2c33;
  --line:rgba(255,255,255,.07); --hi:rgba(255,255,255,.06);
  --fg:#fafafa; --fg2:#a1a1aa; --fg3:#5f5f69;
  --acc:#8b8dff; --acc-d:rgba(139,141,255,.16); --ok:#34d399; --warn:#fbbf24;
  --r-lg:28px; --r-md:20px; --r-sm:14px;
  --ease:cubic-bezier(.2,.8,.2,1);
}
*{box-sizing:border-box;-webkit-tap-highlight-color:transparent;-webkit-user-select:none;user-select:none;margin:0}
html,body{height:100%;background:var(--bg);color:var(--fg);font:15px/1.4 system-ui,-apple-system,"SF Pro Text",Roboto,sans-serif;-webkit-font-smoothing:antialiased;overscroll-behavior:none;overflow:hidden}
body{display:flex;flex-direction:column;height:100dvh;background:radial-gradient(130% 50% at 50% -8%,#1a1a22 0%,var(--bg) 62%)}
svg.i{width:22px;height:22px;fill:none;stroke:currentColor;stroke-width:1.9;stroke-linecap:round;stroke-linejoin:round;flex:none}
button{font:inherit;color:inherit;background:none;border:0;cursor:pointer;touch-action:manipulation}
.num{font-variant-numeric:tabular-nums}

/* header */
header{display:flex;align-items:center;gap:12px;padding:max(14px,env(safe-area-inset-top)) 18px 10px}
.dev{display:flex;align-items:center;gap:12px;flex:1;min-width:0}
.dev .logo{width:38px;height:38px;border-radius:12px;background:linear-gradient(180deg,#26262d,#1a1a1f);box-shadow:inset 0 1px 0 var(--hi),0 4px 14px rgba(0,0,0,.4);display:grid;place-items:center}
.dev .logo svg{width:20px;height:20px}
.dev .meta{min-width:0}
.dev b{display:block;font-size:15.5px;font-weight:620;letter-spacing:-.01em;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.dev small{display:flex;align-items:center;gap:6px;color:var(--fg2);font-size:12.5px}
.dot{width:7px;height:7px;border-radius:50%;background:var(--fg3);transition:background .3s}
.on .dot{background:var(--ok);box-shadow:0 0 0 3px rgba(52,211,153,.16)}
.round{width:40px;height:40px;border-radius:50%;display:grid;place-items:center;background:var(--s2);box-shadow:inset 0 1px 0 var(--hi);transition:transform .15s var(--ease),background .15s}
.round:active{transform:scale(.92);background:var(--s3)}
.round svg{width:20px;height:20px}

/* notice */
.notice{display:none;margin:2px 16px 8px;padding:12px 14px;border-radius:var(--r-md);background:linear-gradient(180deg,rgba(251,191,36,.10),rgba(251,191,36,.05));border:1px solid rgba(251,191,36,.22);gap:12px;align-items:flex-start}
.notice.show{display:flex}
.notice svg{color:var(--warn);margin-top:1px}
.notice b{display:block;font-size:13.5px;font-weight:620;margin-bottom:2px}
.notice span{display:block;color:var(--fg2);font-size:12.5px;line-height:1.45}
.notice em{font-style:normal;color:var(--fg)}
.notice .nx{width:30px;height:30px;margin:-4px -6px 0 0;border-radius:50%;display:grid;place-items:center;color:var(--fg2);flex:none}
.notice .nx:active{background:rgba(255,255,255,.08)}
.notice .nx svg{width:16px;height:16px}

main{flex:1;min-height:0;position:relative}
.view{position:absolute;inset:0;display:flex;flex-direction:column;gap:14px;padding:6px 16px 14px;overflow-y:auto;opacity:0;pointer-events:none;transform:translateY(6px);transition:opacity .22s var(--ease),transform .22s var(--ease)}
.view.show{opacity:1;pointer-events:auto;transform:none}

/* MEDIA: dial */
.stage{flex:1;min-height:0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:16px;position:relative}
.dial{--d:min(76vw,310px,42dvh);width:var(--d);height:var(--d);border-radius:50%;position:relative;touch-action:none;
  background:radial-gradient(circle at 50% 28%,#202027,#141418 70%);
  box-shadow:inset 0 1px 0 rgba(255,255,255,.08),inset 0 -10px 30px rgba(0,0,0,.35),0 24px 60px rgba(0,0,0,.55),0 0 0 1px var(--line)}
.dial::before{content:"";position:absolute;inset:0;border-radius:50%;opacity:0;transition:opacity .25s var(--ease);
  background:conic-gradient(from calc(var(--a,0deg) - 45deg),rgba(255,255,255,.075) 0 90deg,transparent 90deg)}
.dial.hit::before{opacity:1;transition:none}
.ticks{position:absolute;inset:0;border-radius:50%;pointer-events:none;transition:transform .08s linear;
  background:repeating-conic-gradient(from 0deg,rgba(255,255,255,.16) 0 .9deg,transparent .9deg 10deg);
  -webkit-mask:radial-gradient(circle,transparent calc(50% - 9px),#000 calc(50% - 9px),#000 calc(50% - 5px),transparent calc(50% - 5px));
          mask:radial-gradient(circle,transparent calc(50% - 9px),#000 calc(50% - 9px),#000 calc(50% - 5px),transparent calc(50% - 5px))}
.dial.spin .ticks{background:repeating-conic-gradient(from 0deg,rgba(139,141,255,.65) 0 .9deg,transparent .9deg 10deg)}
.seg{position:absolute;display:flex;flex-direction:column;align-items:center;gap:2px;color:var(--fg2);pointer-events:none;font-size:11px;font-weight:600;letter-spacing:.04em}
.seg svg{width:24px;height:24px}
.seg.t{top:11%;left:50%;transform:translateX(-50%)}
.seg.b{bottom:11%;left:50%;transform:translateX(-50%)}
.seg.l{left:9%;top:50%;transform:translateY(-50%)}
.seg.r{right:9%;top:50%;transform:translateY(-50%)}
.core{position:absolute;left:50%;top:50%;width:41%;height:41%;transform:translate(-50%,-50%);border-radius:50%;display:grid;place-items:center;color:#0b0b0d;
  background:radial-gradient(circle at 50% 30%,#ffffff,#e4e4e9);box-shadow:0 10px 28px rgba(0,0,0,.5),inset 0 -2px 6px rgba(0,0,0,.12);transition:transform .14s var(--ease)}
.core:active{transform:translate(-50%,-50%) scale(.93)}
.core svg{width:38%;height:38%;stroke-width:0;fill:currentColor}
.badge{position:absolute;top:-4px;left:50%;transform:translate(-50%,6px);padding:7px 14px;border-radius:999px;background:var(--fg);color:#0b0b0d;font-weight:700;font-size:14px;opacity:0;transition:opacity .2s,transform .2s var(--ease);pointer-events:none;z-index:2;display:flex;gap:6px;align-items:center}
.badge.show{opacity:1;transform:translate(-50%,0)}
.badge svg{width:16px;height:16px;stroke-width:2.4}
.hint{color:var(--fg3);font-size:12.5px;text-align:center;transition:opacity .4s}

.bar{display:flex;justify-content:space-between;gap:10px}
.bar .round{width:auto;flex:1;height:52px;border-radius:var(--r-sm)}
.bar .round svg{width:22px;height:22px}
.bar .round{display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px;height:62px}
.bar .round small{font-size:10.5px;font-weight:600;color:var(--fg3);letter-spacing:.01em;white-space:nowrap}
.bar .round.active{background:var(--fg);color:#0b0b0d;box-shadow:0 0 0 4px var(--acc-d)}
.bar .round.active small{color:#3a3a42}
.bar .round.wait{opacity:.6}

/* segmented control */
.segctl{display:flex;align-items:center;gap:10px}
.segctl > span{color:var(--fg3);font-size:12px;font-weight:600;letter-spacing:.04em;text-transform:uppercase;white-space:nowrap}
.seg-wrap{flex:1;display:grid;grid-template-columns:1fr 1fr;position:relative;background:var(--s1);border-radius:12px;padding:3px;box-shadow:inset 0 0 0 1px var(--line)}
.seg-wrap i{position:absolute;top:3px;bottom:3px;left:3px;width:calc(50% - 3px);border-radius:9px;background:var(--s3);box-shadow:inset 0 1px 0 var(--hi),0 2px 8px rgba(0,0,0,.3);transition:transform .25s var(--ease)}
.seg-wrap[data-v="yt"] i{transform:translateX(100%)}
.seg-wrap button{position:relative;z-index:1;height:34px;font-size:13px;font-weight:560;color:var(--fg2);transition:color .2s}
.seg-wrap button.sel{color:var(--fg)}

/* level pills */
.pill{--v:50%;position:relative;height:58px;border-radius:var(--r-md);background:var(--s2);overflow:hidden;touch-action:none;box-shadow:inset 0 1px 0 var(--hi)}
.pill .fill{position:absolute;inset:0 auto 0 0;width:var(--v);background:linear-gradient(180deg,#f4f4f6,#dcdce2);transition:width .12s var(--ease)}
.pill.drag .fill{transition:none}
.pill.mute .fill{background:linear-gradient(180deg,#4a4a53,#3c3c44)}
.pill .lab{position:absolute;inset:0;display:flex;align-items:center;gap:12px;padding:0 18px;color:#fff;mix-blend-mode:difference;font-weight:600;font-size:14.5px;pointer-events:none}
.pill .lab .v{margin-left:auto;font-weight:650}
.pill.off{opacity:.45}

/* TRACKPAD */
.pad{flex:1;min-height:220px;border-radius:var(--r-lg);position:relative;overflow:hidden;touch-action:none;
  background:radial-gradient(rgba(255,255,255,.07) 1px,transparent 1.2px) 0 0/20px 20px,linear-gradient(180deg,#151519,#111114);
  box-shadow:inset 0 0 0 1px var(--line),inset 0 1px 0 var(--hi)}
.pad.lock{box-shadow:inset 0 0 0 2px var(--acc),0 0 0 4px var(--acc-d)}
.pad .tip{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:14px;color:var(--fg3);font-size:13px;text-align:center;transition:opacity .5s;pointer-events:none}
.pad .tip svg{width:30px;height:30px;stroke-width:1.5}
.pad .tip ul{list-style:none;padding:0;display:grid;gap:6px}
.pad .tip li b{color:var(--fg2);font-weight:600}
.pad.used .tip{opacity:0}
.touch{position:absolute;width:46px;height:46px;margin:-23px 0 0 -23px;border-radius:50%;background:radial-gradient(circle,rgba(255,255,255,.22),rgba(255,255,255,.04) 70%);pointer-events:none;transition:opacity .35s,transform .35s}
.touch.out{opacity:0;transform:scale(1.6)}
.chip{position:absolute;top:14px;left:50%;transform:translateX(-50%);padding:6px 12px;border-radius:999px;background:var(--s3);color:var(--fg2);font-size:12px;font-weight:600;opacity:0;transition:opacity .2s;pointer-events:none}
.chip.show{opacity:1}
.clicks{display:grid;grid-template-columns:1fr 64px 1fr;gap:8px;height:62px}
.clicks button{border-radius:var(--r-md);background:var(--s2);box-shadow:inset 0 1px 0 var(--hi);font-weight:600;font-size:14px;color:var(--fg2);transition:background .12s,transform .12s var(--ease);display:grid;place-items:center}
.clicks button:active{background:var(--s3);transform:scale(.97)}
.clicks .lockbtn.sel{background:var(--acc);color:#0b0b0d}

/* KEYS */
.compose{display:flex;gap:8px;align-items:center;background:var(--s2);border-radius:var(--r-md);padding:6px 6px 6px 16px;box-shadow:inset 0 1px 0 var(--hi)}
.compose input{flex:1;min-width:0;background:none;border:0;outline:0;color:var(--fg);font:inherit;font-size:16px;height:44px;-webkit-user-select:text;user-select:text}
.compose input::placeholder{color:var(--fg3)}
.send{width:44px;height:44px;border-radius:14px;background:var(--fg);color:#0b0b0d;display:grid;place-items:center;transition:transform .12s var(--ease)}
.send:active{transform:scale(.92)}
.send svg{stroke-width:2.3}
.toggle-row{display:flex;align-items:center;justify-content:space-between;padding:0 4px;color:var(--fg2);font-size:13.5px}
.sw{position:relative;width:46px;height:28px;border-radius:999px;background:var(--s3);transition:background .2s;flex:none}
.sw::after{content:"";position:absolute;top:3px;left:3px;width:22px;height:22px;border-radius:50%;background:#fff;box-shadow:0 2px 6px rgba(0,0,0,.35);transition:transform .22s var(--ease)}
.sw.on{background:var(--acc)}.sw.on::after{transform:translateX(18px)}
.keys{display:grid;grid-template-columns:repeat(4,1fr);gap:8px}
.key{height:54px;border-radius:var(--r-sm);background:linear-gradient(180deg,#1f1f25,#19191e);box-shadow:inset 0 1px 0 var(--hi),0 2px 0 #0c0c0e;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:2px;font-size:14px;font-weight:560;color:var(--fg);transition:transform .08s,background .1s}
.key small{font-size:10.5px;color:var(--fg3);font-weight:500}
.key:active{transform:translateY(2px);box-shadow:inset 0 1px 0 var(--hi),0 0 0 #0c0c0e;background:#25252c}
.key.w2{grid-column:span 2}.key.w3{grid-column:span 3}
.arrows{display:grid;grid-template-columns:repeat(3,78px);grid-template-rows:54px 54px;gap:8px;justify-content:center}
.arrows .up{grid-area:1/2}.arrows .lf{grid-area:2/1}.arrows .dn{grid-area:2/2}.arrows .rt{grid-area:2/3}
.section{color:var(--fg3);font-size:12px;font-weight:600;letter-spacing:.05em;text-transform:uppercase;padding:4px 4px 0}
.list{background:var(--s1);border-radius:var(--r-md);box-shadow:inset 0 0 0 1px var(--line);overflow:hidden}
.list button{display:flex;width:100%;align-items:center;justify-content:space-between;padding:14px 16px;font-size:14.5px;text-align:left}
.list button+button{border-top:1px solid var(--line)}
.list button:active{background:var(--s2)}
kbd{font:600 12px ui-monospace,SFMono-Regular,Menlo,monospace;color:var(--fg2);background:var(--s3);padding:4px 8px;border-radius:7px;box-shadow:inset 0 -1px 0 rgba(0,0,0,.4)}

/* tab bar */
nav{display:grid;grid-template-columns:repeat(3,1fr);padding:8px 14px max(10px,env(safe-area-inset-bottom));position:relative;border-top:1px solid var(--line);background:rgba(9,9,11,.85);-webkit-backdrop-filter:blur(18px);backdrop-filter:blur(18px)}
nav button{display:flex;flex-direction:column;align-items:center;gap:4px;padding:8px 0 4px;font-size:11.5px;font-weight:600;color:var(--fg3);transition:color .2s;position:relative}
nav button svg{width:24px;height:24px}
nav button.sel{color:var(--fg)}
nav button.sel::before{content:"";position:absolute;top:-9px;width:22px;height:3px;border-radius:0 0 3px 3px;background:var(--fg)}

/* sheet */
.scrim{position:fixed;inset:0;background:rgba(0,0,0,.5);opacity:0;pointer-events:none;transition:opacity .25s;z-index:20}
.sheet{position:fixed;left:0;right:0;bottom:0;z-index:21;background:#141418;border-radius:26px 26px 0 0;padding:10px 20px max(22px,env(safe-area-inset-bottom));box-shadow:0 -1px 0 var(--line),0 -20px 60px rgba(0,0,0,.6);transform:translateY(105%);transition:transform .32s var(--ease)}
.sheet.show{transform:none}.scrim.show{opacity:1;pointer-events:auto}
.grab{width:38px;height:5px;border-radius:5px;background:var(--s4);margin:0 auto 16px}
.sheet h2{font-size:19px;font-weight:650;letter-spacing:-.01em;margin-bottom:16px}
.row{display:flex;align-items:center;justify-content:space-between;gap:16px;padding:14px 0;border-top:1px solid var(--line)}
.row label{font-size:15px}.row small{display:block;color:var(--fg3);font-size:12.5px;margin-top:2px}
.range{width:150px;-webkit-appearance:none;appearance:none;height:28px;background:transparent}
.range::-webkit-slider-runnable-track{height:6px;border-radius:6px;background:linear-gradient(90deg,var(--acc) var(--p),var(--s3) var(--p))}
.range::-webkit-slider-thumb{-webkit-appearance:none;width:24px;height:24px;margin-top:-9px;border-radius:50%;background:#fff;box-shadow:0 2px 8px rgba(0,0,0,.4)}
.foot{color:var(--fg3);font-size:12px;text-align:center;margin-top:14px}

/* offline overlay */
.offline{position:fixed;inset:0;z-index:30;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:14px;padding:32px;text-align:center;background:rgba(9,9,11,.82);-webkit-backdrop-filter:blur(14px);backdrop-filter:blur(14px);opacity:0;pointer-events:none;transition:opacity .3s}
.offline.show{opacity:1;pointer-events:auto}
.offline b{font-size:17px;font-weight:650}
.offline p{color:var(--fg2);font-size:13.5px;max-width:280px;line-height:1.5}
.spin{width:30px;height:30px;border-radius:50%;border:2.5px solid var(--s4);border-top-color:var(--fg);animation:r 0.9s linear infinite}
@keyframes r{to{transform:rotate(360deg)}}
/* bed lock */
.lockscr{position:fixed;inset:0;z-index:40;background:#000;display:flex;flex-direction:column;align-items:center;justify-content:space-between;padding:max(56px,env(safe-area-inset-top)) 22px max(34px,env(safe-area-inset-bottom));touch-action:none;opacity:0;pointer-events:none;transition:opacity .35s}
.lockscr.show{opacity:1;pointer-events:auto}
.lk-top{text-align:center;transition:opacity 1.4s}
.lk-time{font-size:72px;font-weight:250;letter-spacing:-.03em;color:#d4d4d8;line-height:1}
.lk-sub{color:#5f5f69;font-size:14px;display:flex;gap:7px;align-items:center;justify-content:center;margin-top:12px}
.lk-sub svg{width:15px;height:15px}
.lk-bottom{width:100%;display:flex;flex-direction:column;align-items:center;gap:16px;transition:opacity 1.4s}
.lk-help{color:#52525b;font-size:13px;text-align:center;line-height:1.5}
.lk-help b{color:#a1a1aa;font-weight:600}
.lockscr.dim .lk-top,.lockscr.dim .lk-help{opacity:.15}
.lockscr.dim .track{opacity:.35}
.track{position:relative;width:min(100%,360px);height:76px;border-radius:999px;background:#0f0f12;box-shadow:inset 0 0 0 1px rgba(255,255,255,.07);transition:opacity 1.4s}
.track .end{position:absolute;top:0;bottom:0;width:76px;display:grid;place-items:center;color:#3f3f46;transition:color .15s}
.track .end.l{left:0}.track .end.r{right:0}.track .end.hot{color:#fafafa}
.track .end svg{width:24px;height:24px}
.track .tl{position:absolute;top:50%;transform:translateY(-50%);font-size:11.5px;font-weight:650;letter-spacing:.06em;color:#3f3f46;text-transform:uppercase}
.track .tl.l{left:74px}.track .tl.r{right:74px}
.knob{position:absolute;top:7px;left:calc(50% - 31px);width:62px;height:62px;border-radius:50%;background:radial-gradient(circle at 50% 30%,#fff,#d9d9df);color:#0b0b0d;display:grid;place-items:center;box-shadow:0 6px 22px rgba(0,0,0,.7);transition:transform .35s var(--ease)}
.knob.drag{transition:none}
.knob svg{width:24px;height:24px;stroke-width:2.1}
.lk-toast{position:fixed;left:50%;top:44%;transform:translate(-50%,-50%) scale(.9);padding:12px 18px;border-radius:16px;background:#18181c;color:#fafafa;font-weight:600;display:flex;gap:8px;align-items:center;opacity:0;transition:opacity .2s,transform .2s var(--ease);pointer-events:none;z-index:41}
.lk-toast.show{opacity:1;transform:translate(-50%,-50%) scale(1)}
.chips3{display:grid;grid-template-columns:repeat(4,1fr);gap:4px;background:var(--s1);padding:3px;border-radius:11px;box-shadow:inset 0 0 0 1px var(--line);width:190px}
.chips3 button{height:30px;border-radius:8px;font-size:12.5px;font-weight:600;color:var(--fg2)}
.chips3 button.sel{background:var(--s3);color:var(--fg);box-shadow:inset 0 1px 0 var(--hi)}
@media (max-height:640px){.pill{height:52px}.bar .round{height:46px}.stage{gap:10px}}
</style></head>
<body>
<svg width="0" height="0" style="position:absolute">
  <symbol id="i-laptop" viewBox="0 0 24 24"><rect x="4" y="5" width="16" height="11" rx="2"/><path d="M2 19h20"/></symbol>
  <symbol id="i-sliders" viewBox="0 0 24 24"><path d="M4 7h9M17 7h3M4 17h3M11 17h9"/><circle cx="15" cy="7" r="2"/><circle cx="9" cy="17" r="2"/></symbol>
  <symbol id="i-pp" viewBox="0 0 24 24"><path d="M3.5 5.2v13.6c0 .8.9 1.3 1.6.8l9.4-6.8c.6-.4.6-1.2 0-1.6L5.1 4.4c-.7-.5-1.6 0-1.6.8z"/><rect x="16" y="5" width="2.4" height="14" rx="1.1"/><rect x="20" y="5" width="2.4" height="14" rx="1.1"/></symbol>
  <symbol id="i-back" viewBox="0 0 24 24"><path d="M11 7l-5 5 5 5M18 7l-5 5 5 5"/></symbol>
  <symbol id="i-fwd" viewBox="0 0 24 24"><path d="M6 7l5 5-5 5M13 7l5 5-5 5"/></symbol>
  <symbol id="i-plus" viewBox="0 0 24 24"><path d="M12 6v12M6 12h12"/></symbol>
  <symbol id="i-minus" viewBox="0 0 24 24"><path d="M6 12h12"/></symbol>
  <symbol id="i-prev" viewBox="0 0 24 24"><path d="M6 5v14"/><path d="M18.5 6.2v11.6c0 .7-.8 1.1-1.4.7l-8-5.8a.9.9 0 0 1 0-1.4l8-5.8c.6-.4 1.4 0 1.4.7z" fill="currentColor" stroke="none"/></symbol>
  <symbol id="i-next" viewBox="0 0 24 24"><path d="M18 5v14"/><path d="M5.5 6.2v11.6c0 .7.8 1.1 1.4.7l8-5.8a.9.9 0 0 0 0-1.4l-8-5.8c-.6-.4-1.4 0-1.4.7z" fill="currentColor" stroke="none"/></symbol>
  <symbol id="i-full" viewBox="0 0 24 24"><path d="M4 9V5a1 1 0 0 1 1-1h4M20 9V5a1 1 0 0 0-1-1h-4M4 15v4a1 1 0 0 0 1 1h4M20 15v4a1 1 0 0 1-1 1h-4"/></symbol>
  <symbol id="i-moon" viewBox="0 0 24 24"><path d="M20 14.5A8 8 0 1 1 9.5 4a6.5 6.5 0 0 0 10.5 10.5z"/></symbol>
  <symbol id="i-vol" viewBox="0 0 24 24"><path d="M4 9.5h3.5L12 5.5v13l-4.5-4H4z"/><path d="M15.5 9a4.2 4.2 0 0 1 0 6M18.2 6.5a8 8 0 0 1 0 11"/></symbol>
  <symbol id="i-volx" viewBox="0 0 24 24"><path d="M4 9.5h3.5L12 5.5v13l-4.5-4H4z"/><path d="M16 9.5l5 5M21 9.5l-5 5"/></symbol>
  <symbol id="i-sun" viewBox="0 0 24 24"><circle cx="12" cy="12" r="3.8"/><path d="M12 2.5v2M12 19.5v2M4.6 4.6l1.4 1.4M18 18l1.4 1.4M2.5 12h2M19.5 12h2M4.6 19.4L6 18M18 6l1.4-1.4"/></symbol>
  <symbol id="i-remote" viewBox="0 0 24 24"><rect x="7" y="2.5" width="10" height="19" rx="3"/><circle cx="12" cy="8.5" r="2.2"/><path d="M10 14h.01M14 14h.01M10 17.5h.01M14 17.5h.01"/></symbol>
  <symbol id="i-pad" viewBox="0 0 24 24"><rect x="3" y="4" width="18" height="16" rx="3"/><path d="M3 15h18M12 15v5"/></symbol>
  <symbol id="i-kbd" viewBox="0 0 24 24"><rect x="2.5" y="6" width="19" height="12" rx="2.5"/><path d="M6.5 10h.01M10 10h.01M14 10h.01M17.5 10h.01M7.5 14h9"/></symbol>
  <symbol id="i-send" viewBox="0 0 24 24"><path d="M5 12h14M13 6l6 6-6 6"/></symbol>
  <symbol id="i-move" viewBox="0 0 24 24"><path d="M12 3v18M3 12h18M9 6l3-3 3 3M9 18l3 3 3-3M6 9l-3 3 3 3M18 9l3 3-3 3"/></symbol>
  <symbol id="i-touch" viewBox="0 0 24 24"><path d="M9 11V5.5a1.5 1.5 0 0 1 3 0V11m0-1.5a1.5 1.5 0 0 1 3 0V11m0-.5a1.5 1.5 0 0 1 3 0V15a6 6 0 0 1-6 6h-.5a6 6 0 0 1-4.6-2.2L4.5 16a1.6 1.6 0 0 1 2.4-2.1L9 15.5"/></symbol>
  <symbol id="i-shield" viewBox="0 0 24 24"><path d="M12 3l7.5 3.2v5.3c0 4.6-3.2 8.2-7.5 9.5-4.3-1.3-7.5-4.9-7.5-9.5V6.2z"/><path d="M12 8.5v4M12 15.8h.01"/></symbol>
  <symbol id="i-bksp" viewBox="0 0 24 24"><path d="M20 5H9.5a1 1 0 0 0-.8.4L3.5 12l5.2 6.6a1 1 0 0 0 .8.4H20a1 1 0 0 0 1-1V6a1 1 0 0 0-1-1z"/><path d="M12.5 9.5l5 5M17.5 9.5l-5 5"/></symbol>
  <symbol id="i-enter" viewBox="0 0 24 24"><path d="M19 5v6.5a3 3 0 0 1-3 3H5M9 10.5l-4 4 4 4"/></symbol>
  <symbol id="i-lock" viewBox="0 0 24 24"><rect x="5" y="11" width="14" height="10" rx="2.5"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/></symbol>
  <symbol id="i-unlock" viewBox="0 0 24 24"><rect x="5" y="11" width="14" height="10" rx="2.5"/><path d="M8 11V8a4 4 0 0 1 7.8-1.2"/></symbol>
  <symbol id="i-ppo" viewBox="0 0 24 24"><path d="M4 6.5v11l7.5-5.5z"/><path d="M15.5 6.5v11M19.5 6.5v11"/></symbol>
  <symbol id="i-x" viewBox="0 0 24 24"><path d="M6 6l12 12M18 6L6 18"/></symbol>
  <symbol id="i-up" viewBox="0 0 24 24"><path d="M6 15l6-6 6 6"/></symbol>
  <symbol id="i-down" viewBox="0 0 24 24"><path d="M6 9l6 6 6-6"/></symbol>
  <symbol id="i-left" viewBox="0 0 24 24"><path d="M15 6l-6 6 6 6"/></symbol>
  <symbol id="i-right" viewBox="0 0 24 24"><path d="M9 6l6 6-6 6"/></symbol>
</svg>

<header id="hdr">
  <div class="dev">
    <div class="logo"><svg class="i"><use href="#i-laptop"/></svg></div>
    <div class="meta"><b id="name">Your Mac</b><small><span class="dot"></span><span id="status">Connecting…</span></small></div>
  </div>
  <button class="round" id="lockBtn" aria-label="Lock remote"><svg class="i"><use href="#i-lock"/></svg></button>
  <button class="round" id="openSettings" aria-label="Settings"><svg class="i"><use href="#i-sliders"/></svg></button>
</header>

<div class="notice" id="ax">
  <svg class="i"><use href="#i-shield"/></svg>
  <div style="flex:1"><b>One quick step on your Mac</b><span>For mouse, keys and play/pause, switch on <em id="axWho">Couch Remote</em> in <em>System Settings → Privacy &amp; Security → Accessibility</em>. Volume and brightness already work.</span></div>
  <button class="nx" id="axClose" aria-label="Hide"><svg class="i"><use href="#i-x"/></svg></button>
</div>

<main>
  <!-- MEDIA -->
  <section class="view show" id="v-media">
    <div class="stage">
      <div class="badge" id="badge"><svg class="i" id="badgeIcon"><use href="#i-fwd"/></svg><span id="badgeText" class="num">+10s</span></div>
      <div class="dial" id="dial">
        <div class="ticks" id="ticks"></div>
        <span class="seg t"><svg class="i"><use href="#i-plus"/></svg></span>
        <span class="seg b"><svg class="i"><use href="#i-minus"/></svg></span>
        <span class="seg l"><svg class="i"><use href="#i-back"/></svg><span class="unit">10s</span></span>
        <span class="seg r"><svg class="i"><use href="#i-fwd"/></svg><span class="unit">10s</span></span>
        <button class="core" id="core" aria-label="Play or pause"><svg class="i"><use href="#i-pp"/></svg></button>
      </div>
      <div class="hint" id="hint">Tap the ring to skip · Spin it to scrub</div>
    </div>

    <div class="bar">
      <button class="round" data-send="media prev" aria-label="Previous"><svg class="i"><use href="#i-prev"/></svg><small>Previous</small></button>
      <button class="round" id="fsBtn" aria-pressed="false"><svg class="i"><use href="#i-full"/></svg><small id="fsLbl">Fullscreen</small></button>
      <button class="round" id="scrBtn" aria-pressed="false"><svg class="i"><use href="#i-moon"/></svg><small id="scrLbl">Screen off</small></button>
      <button class="round" data-send="media next" aria-label="Next"><svg class="i"><use href="#i-next"/></svg><small>Next</small></button>
    </div>

    <div class="pill" id="vol"><div class="fill"></div><div class="lab"><svg class="i" id="volIcon"><use href="#i-vol"/></svg><span>Volume</span><span class="v num" id="volV">–</span></div></div>
    <div class="pill" id="bri"><div class="fill"></div><div class="lab"><svg class="i"><use href="#i-sun"/></svg><span>Brightness</span><span class="v num" id="briV">–</span></div></div>

    <div class="segctl">
      <span>Skip with</span>
      <div class="seg-wrap" id="mode"><i></i><button data-mode="arrows">Arrow keys</button><button data-mode="yt">YouTube J/L</button></div>
    </div>
  </section>

  <!-- TRACKPAD -->
  <section class="view" id="v-pad">
    <div class="pad" id="pad">
      <div class="chip" id="padChip">Scrolling</div>
      <div class="tip">
        <svg class="i"><use href="#i-touch"/></svg>
        <ul>
          <li><b>Slide</b> to move the pointer</li>
          <li><b>Tap</b> to click · <b>double-tap</b> to open</li>
          <li><b>Two fingers</b> to scroll · <b>two-finger tap</b> right-clicks</li>
        </ul>
      </div>
    </div>
    <div class="clicks">
      <button data-send="c l">Left click</button>
      <button class="lockbtn" id="lock" aria-label="Hold for dragging"><svg class="i"><use href="#i-move"/></svg></button>
      <button data-send="c r">Right click</button>
    </div>
  </section>

  <!-- KEYS -->
  <section class="view" id="v-keys">
    <div class="compose">
      <input id="txt" placeholder="Type something for your Mac" enterkeyhint="send" autocomplete="off" autocorrect="off" autocapitalize="off" spellcheck="false">
      <button class="send" id="sendTxt" aria-label="Send"><svg class="i"><use href="#i-send"/></svg></button>
    </div>
    <div class="toggle-row"><span>Press Return after sending</span><button class="sw" id="autoEnter" aria-label="Press Return after sending"></button></div>

    <div class="keys">
      <button class="key" data-send="k esc">esc</button>
      <button class="key" data-send="k tab">tab</button>
      <button class="key" data-send="k tab cmd">⌘ tab<small>switch app</small></button>
      <button class="key" data-send="k back" aria-label="Delete"><svg class="i"><use href="#i-bksp"/></svg></button>
      <button class="key w3" data-send="k space">space</button>
      <button class="key" data-send="k enter" aria-label="Return"><svg class="i"><use href="#i-enter"/></svg></button>
    </div>
    <div class="arrows">
      <button class="key up" data-send="k up" aria-label="Up"><svg class="i"><use href="#i-up"/></svg></button>
      <button class="key lf" data-send="k left" aria-label="Left"><svg class="i"><use href="#i-left"/></svg></button>
      <button class="key dn" data-send="k down" aria-label="Down"><svg class="i"><use href="#i-down"/></svg></button>
      <button class="key rt" data-send="k right" aria-label="Right"><svg class="i"><use href="#i-right"/></svg></button>
    </div>

    <div class="section">Video shortcuts</div>
    <div class="list">
      <button data-send="k f"><span>Fullscreen video</span><kbd>F</kbd></button>
      <button data-send="k m"><span>Mute video</span><kbd>M</kbd></button>
      <button data-send="k c"><span>Captions on / off</span><kbd>C</kbd></button>
      <button data-send="k f cmd ctrl"><span>Fullscreen window</span><kbd>⌃⌘F</kbd></button>
    </div>
  </section>
</main>

<nav id="tabs">
  <button class="sel" data-tab="media"><svg class="i"><use href="#i-remote"/></svg>Remote</button>
  <button data-tab="pad"><svg class="i"><use href="#i-pad"/></svg>Trackpad</button>
  <button data-tab="keys"><svg class="i"><use href="#i-kbd"/></svg>Keyboard</button>
</nav>

<div class="scrim" id="scrim"></div>
<div class="sheet" id="sheet">
  <div class="grab"></div>
  <h2>Settings</h2>
  <div class="row"><div><label>Pointer speed</label><small id="spdV">1.8×</small></div><input type="range" class="range" id="spd" min="5" max="40"></div>
  <div class="row"><div><label>Auto-lock</label><small>Locks when you stop touching it</small></div><div class="chips3" id="autolock"><button data-v="0">Off</button><button data-v="15">15s</button><button data-v="30">30s</button><button data-v="60">1m</button></div></div>
  <div class="row"><div><label>Keep phone screen on</label><small>No phone unlock needed mid-show</small></div><button class="sw" id="awake"></button></div>
  <div class="row"><div><label>Natural scrolling</label><small>Content follows your fingers</small></div><button class="sw" id="natural"></button></div>
  <div class="row"><div><label>Haptic feedback</label><small>Small vibration on taps</small></div><button class="sw" id="haptics"></button></div>
  <div class="foot">Couch Remote <span id="ver"></span> · Private: stays on your Wi-Fi</div>
</div>

<div class="lockscr" id="lockscr">
  <div class="lk-top">
    <div class="lk-time num" id="lkTime">--:--</div>
    <div class="lk-sub"><svg class="i"><use href="#i-lock"/></svg><span id="lkSub">Remote locked · touches are ignored</span></div>
  </div>
  <div class="lk-bottom">
    <div class="lk-help">Slide <b>right</b> to unlock · Slide <b>left</b> to play/pause</div>
    <div class="track" id="track">
      <div class="end l" id="endL"><svg class="i"><use href="#i-ppo"/></svg></div>
      <span class="tl l">‹ pause</span>
      <span class="tl r">unlock ›</span>
      <div class="end r" id="endR"><svg class="i"><use href="#i-unlock"/></svg></div>
      <div class="knob" id="knob"><svg class="i"><use href="#i-lock"/></svg></div>
    </div>
  </div>
</div>
<div class="lk-toast" id="lkToast"><svg class="i"><use href="#i-ppo"/></svg>Play / pause</div>

<div class="offline" id="offline">
  <div class="spin"></div>
  <b id="offTitle">Connecting to your Mac…</b>
  <p>Keep Couch Remote open in Terminal on your Mac, and keep both devices on the same Wi-Fi.</p>
</div>

<script>
(() => {
const K = new URLSearchParams(location.search).get('k') || '';
const $ = id => document.getElementById(id);
if (location.search.includes('shot')) document.head.insertAdjacentHTML('beforeend', '<style>*{transition:none!important;animation:none!important}</style>');
const store = { get(k, d){ try { const v = localStorage.getItem('cr.' + k); return v == null ? d : v; } catch (e) { return d; } },
                set(k, v){ try { localStorage.setItem('cr.' + k, v); } catch (e) {} } };
$('mf').href = '/manifest.json?k=' + encodeURIComponent(K);

const prefs = { autolock: +store.get('autolock', 30), awake: store.get('awake', '1') === '1', haptics: store.get('haptics', '1') === '1', natural: store.get('natural', '1') === '1', spd: +store.get('spd', 18) };
const buzz = (ms = 8) => { if (prefs.haptics) try { navigator.vibrate && navigator.vibrate(ms); } catch (e) {} };
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

/* ---------- connection ---------- */
let ws, everConnected = false, offTimer;
function setOnline(on){
  $('hdr').classList.toggle('on', on);
  $('status').textContent = on ? 'Connected' : 'Reconnecting…';
  clearTimeout(offTimer);
  if (on) $('offline').classList.remove('show');
  else offTimer = setTimeout(() => { $('offTitle').textContent = everConnected ? 'Reconnecting…' : 'Connecting to your Mac…'; $('offline').classList.add('show'); }, everConnected ? 1200 : 700);
}
function connect(){
  ws = new WebSocket(`ws://${location.host}/ws?k=${encodeURIComponent(K)}`);
  ws.onopen = () => { everConnected = true; setOnline(true); send('state'); };
  ws.onmessage = e => { try { const s = JSON.parse(e.data); if (s.t === 'state') render(s); } catch (err) { console.error('render', err); } };
  ws.onclose = () => { setOnline(false); setTimeout(connect, 1000); };
}
const send = s => { if (ws && ws.readyState === 1) ws.send(s); };
connect();
document.addEventListener('visibilitychange', () => { if (!document.hidden) send('state'); });

/* ---------- state ---------- */
const level = { vol: 50, bri: 50 }, dragging = { vol: false, bri: false };
let muted = false, axHidden = false;
$('axClose').addEventListener('click', () => { axHidden = true; $('ax').classList.remove('show'); buzz(5); });
function paint(id){
  $(id).style.setProperty('--v', level[id] + '%');
  $(id + 'V').textContent = Math.round(level[id]);
}
function render(s){
  $('name').textContent = s.name || 'Your Mac';
  $('ver').textContent = s.v ? 'v' + s.v : '';
  if (s.who) $('axWho').textContent = s.who;
  $('ax').classList.toggle('show', !s.ax && !axHidden);
  muted = !!s.muted;
  $('vol').classList.toggle('mute', muted);
  $('volIcon').innerHTML = `<use href="#i-${muted ? 'volx' : 'vol'}"/>`;
  if (s.vol == null) { $('vol').classList.add('off'); $('volV').textContent = 'Fixed'; }
  else { $('vol').classList.remove('off'); if (!dragging.vol) { level.vol = s.vol; paint('vol'); } if (muted) $('volV').textContent = 'Muted'; }
  setToggle('scrBtn', 'scrLbl', !!s.screenOff, 'Wake screen', 'Screen off');
  setToggle('fsBtn', 'fsLbl', s.fs === true, 'Exit full', 'Fullscreen');
  if (s.bri == null) { $('bri').classList.add('off'); $('briV').textContent = '—'; }
  else if (!dragging.bri) { $('bri').classList.remove('off'); level.bri = Math.round(s.bri * 100); paint('bri'); }
}

/* ---------- two-way buttons (state comes back from the Mac) ---------- */
function setToggle(btn, lbl, on, onText, offText){
  const b = $(btn); b.classList.remove('wait');
  b.classList.toggle('active', on); b.setAttribute('aria-pressed', on);
  $(lbl).textContent = on ? onText : offText;
}
for (const [btn, cmd] of [['scrBtn', 'screen toggle'], ['fsBtn', 'fs toggle']]) {
  $(btn).addEventListener('click', () => { buzz(12); $(btn).classList.add('wait'); send(cmd); });
}

/* ---------- generic buttons ---------- */
document.querySelectorAll('[data-send]').forEach(b => b.addEventListener('click', () => { buzz(); send(b.dataset.send); }));

/* ---------- tabs ---------- */
function showTab(t){
  document.querySelectorAll('#tabs button').forEach(b => b.classList.toggle('sel', b.dataset.tab === t));
  document.querySelectorAll('.view').forEach(v => v.classList.toggle('show', v.id === 'v-' + t));
  store.set('tab', t);
}
document.querySelectorAll('#tabs button').forEach(b => b.addEventListener('click', () => { buzz(5); showTab(b.dataset.tab); }));
const h0 = location.hash.slice(1);
showTab(['media', 'pad', 'keys'].includes(h0) ? h0 : store.get('tab', 'media'));

/* ---------- skip mode ---------- */
let mode = store.get('mode', 'arrows');
function setMode(m){
  mode = m; store.set('mode', m);
  $('mode').dataset.v = m;
  document.querySelectorAll('[data-mode]').forEach(b => b.classList.toggle('sel', b.dataset.mode === m));
  document.querySelectorAll('.unit').forEach(u => u.textContent = m === 'yt' ? '10s' : 'skip');
}
document.querySelectorAll('[data-mode]').forEach(b => b.addEventListener('click', () => { buzz(5); setMode(b.dataset.mode); }));
setMode(mode);
const seek = dir => send('k ' + (mode === 'yt' ? (dir < 0 ? 'j' : 'l') : (dir < 0 ? 'left' : 'right')));

/* ---------- dial ---------- */
(() => {
  const dial = $('dial'), ticks = $('ticks'), badge = $('badge');
  const STEP = 26;                              // degrees of spin per skip
  let st = null, rot = 0, badgeTimer, holdTimer, repeatTimer;
  const angle = e => { const r = dial.getBoundingClientRect(); return Math.atan2(e.clientX - (r.left + r.width / 2), (r.top + r.height / 2) - e.clientY) * 180 / Math.PI; };
  const segOf = a => ((Math.round(a / 90) % 4) + 4) % 4;   // 0 top, 1 right, 2 bottom, 3 left
  const flash = seg => { dial.style.setProperty('--a', seg * 90 + 'deg'); dial.classList.add('hit'); setTimeout(() => dial.classList.remove('hit'), 140); };
  const act = seg => { buzz(10); flash(seg); if (seg === 0) send('vol up'); else if (seg === 2) send('vol down'); else seek(seg === 1 ? 1 : -1); };
  function showBadge(n){
    clearTimeout(badgeTimer);
    $('badgeIcon').innerHTML = `<use href="#i-${n < 0 ? 'back' : 'fwd'}"/>`;
    $('badgeText').textContent = mode === 'yt' ? `${n < 0 ? '−' : '+'}${Math.abs(n) * 10}s` : `${n < 0 ? '−' : '+'}${Math.abs(n)} skip${Math.abs(n) === 1 ? '' : 's'}`;
    badge.classList.add('show');
  }
  const hideBadge = () => { badgeTimer = setTimeout(() => badge.classList.remove('show'), 800); };
  const stopRepeat = () => { clearTimeout(holdTimer); clearInterval(repeatTimer); };

  dial.addEventListener('pointerdown', e => {
    if (e.target.closest('.core')) return;
    dial.setPointerCapture(e.pointerId);
    const a = angle(e);
    st = { a0: a, last: a, acc: 0, sent: 0, t: Date.now(), repeated: false };
    const seg = segOf(a);
    holdTimer = setTimeout(() => {              // press and hold = keep skipping
      if (!st || Math.abs(st.acc) > 8) return;
      st.repeated = true; act(seg);
      repeatTimer = setInterval(() => act(seg), seg % 2 ? 260 : 180);
    }, 420);
  });
  dial.addEventListener('pointermove', e => {
    if (!st) return;
    const a = angle(e); let d = a - st.last;
    if (d > 180) d -= 360; if (d < -180) d += 360;
    st.last = a; st.acc += d;
    if (Math.abs(st.acc) > 8) { stopRepeat(); dial.classList.add('spin'); }
    rot += d; ticks.style.transform = `rotate(${rot}deg)`;
    const steps = Math.trunc(st.acc / STEP);
    while (st.sent < steps) { seek(1); st.sent++; buzz(6); }
    while (st.sent > steps) { seek(-1); st.sent--; buzz(6); }
    if (st.sent) showBadge(st.sent);
  });
  const end = () => {
    if (!st) return;
    stopRepeat(); dial.classList.remove('spin');
    if (!st.repeated && Math.abs(st.acc) <= 8 && Date.now() - st.t < 600) act(segOf(st.a0));
    if (st.sent) { hideBadge(); $('hint').style.opacity = 0; store.set('spun', '1'); }
    st = null;
  };
  dial.addEventListener('pointerup', end); dial.addEventListener('pointercancel', end);
  if (store.get('spun', '0') === '1') $('hint').style.opacity = .6;
  $('core').addEventListener('click', () => { buzz(14); send('media play'); });
})();

/* ---------- level pills ---------- */
function pill(id){
  const el = $(id); let s = null, last = 0;
  const push = () => { const now = Date.now(); if (now - last > 50) { last = now; send(`${id} set ${Math.round(level[id])}`); } };
  el.addEventListener('pointerdown', e => {
    if (el.classList.contains('off')) return;
    el.setPointerCapture(e.pointerId);
    s = { x: e.clientX, v: level[id], r: el.getBoundingClientRect(), moved: false };
  });
  el.addEventListener('pointermove', e => {
    if (!s) return;
    const dx = e.clientX - s.x;
    if (!s.moved && Math.abs(dx) < 5) return;
    if (!s.moved) { s.moved = true; dragging[id] = true; el.classList.add('drag'); }
    const before = Math.round(level[id]);
    level[id] = clamp(s.v + dx / s.r.width * 100, 0, 100);
    paint(id); push();
    const now = Math.round(level[id]);
    if ((now === 0 || now === 100) && now !== before) buzz(12);
  });
  const end = e => {
    if (!s) return;
    if (!s.moved) {
      const x = e.clientX - s.r.left;
      if (id === 'vol' && x < 56) { send('vol mute'); buzz(12); }        // tap the speaker = mute
      else { level[id] = clamp(x / s.r.width * 100, 0, 100); paint(id); send(`${id} set ${Math.round(level[id])}`); buzz(); }
    } else send(`${id} set ${Math.round(level[id])}`);
    el.classList.remove('drag'); s = null;
    setTimeout(() => { dragging[id] = false; }, 500);
  };
  el.addEventListener('pointerup', end); el.addEventListener('pointercancel', end);
}
pill('vol'); pill('bri');

/* ---------- trackpad ---------- */
(() => {
  const pad = $('pad'), chip = $('padChip');
  if (store.get('padUsed', '0') === '1') pad.classList.add('used');
  let last = null, start = 0, maxT = 0, moved = 0, ax = 0, ay = 0, sx = 0, sy = 0, raf = 0;
  const dots = new Map();
  const flush = () => {
    raf = 0;
    if (ax || ay) { send(`m ${ax.toFixed(1)} ${ay.toFixed(1)}`); ax = ay = 0; }
    if (sx || sy) { send(`s ${Math.round(sy)} ${Math.round(sx)}`); sx = sy = 0; }
  };
  const queue = () => { if (!raf) raf = requestAnimationFrame(flush); };
  const center = ts => { let x = 0, y = 0; for (const t of ts) { x += t.clientX; y += t.clientY; } return { x: x / ts.length, y: y / ts.length, n: ts.length }; };
  const place = ts => {
    const r = pad.getBoundingClientRect();
    for (const t of ts) {
      let d = dots.get(t.identifier);
      if (!d) { d = document.createElement('div'); d.className = 'touch'; pad.appendChild(d); dots.set(t.identifier, d); }
      d.style.left = (t.clientX - r.left) + 'px'; d.style.top = (t.clientY - r.top) + 'px';
    }
  };
  const lift = ts => { for (const t of ts) { const d = dots.get(t.identifier); if (d) { d.classList.add('out'); setTimeout(() => d.remove(), 350); dots.delete(t.identifier); } } };

  pad.addEventListener('touchstart', e => {
    e.preventDefault();
    if (!pad.classList.contains('used')) { pad.classList.add('used'); store.set('padUsed', '1'); }
    if (e.touches.length === 1) { start = Date.now(); maxT = 1; moved = 0; }
    maxT = Math.max(maxT, e.touches.length);
    last = center(e.touches); place(e.changedTouches);
  }, { passive: false });
  pad.addEventListener('touchmove', e => {
    e.preventDefault(); place(e.changedTouches);
    const c = center(e.touches);
    if (!last || c.n !== last.n) { last = c; return; }
    const dx = c.x - last.x, dy = c.y - last.y; last = c;
    moved += Math.abs(dx) + Math.abs(dy);
    if (c.n === 1) {
      const sp = prefs.spd / 10, accel = sp * (1 + Math.min(Math.hypot(dx, dy) / 6, 2.5));
      ax += dx * accel; ay += dy * accel;
    } else {
      const k = prefs.natural ? 2.2 : -2.2;
      sx += dx * k; sy += dy * k; chip.classList.add('show');
    }
    queue();
  }, { passive: false });
  const up = e => {
    e.preventDefault(); lift(e.changedTouches);
    if (e.touches.length) { last = center(e.touches); return; }
    chip.classList.remove('show');
    if (Date.now() - start < 260 && moved < 12) { buzz(10); send(maxT >= 2 ? 'c r' : 'c l'); }
    last = null;
  };
  pad.addEventListener('touchend', up, { passive: false });
  pad.addEventListener('touchcancel', up, { passive: false });

  const lock = $('lock'); let locked = false;
  lock.addEventListener('click', () => {
    locked = !locked; buzz(16);
    send('drag ' + (locked ? 1 : 0));
    lock.classList.toggle('sel', locked); pad.classList.toggle('lock', locked);
  });
})();

/* ---------- keyboard ---------- */
(() => {
  const txt = $('txt'), sw = $('autoEnter');
  let autoEnter = store.get('autoEnter', '0') === '1';
  sw.classList.toggle('on', autoEnter);
  sw.addEventListener('click', () => { autoEnter = !autoEnter; sw.classList.toggle('on', autoEnter); store.set('autoEnter', autoEnter ? '1' : '0'); buzz(5); });
  const go = () => { const t = txt.value; if (t) send('t ' + t); if (autoEnter || !t) send('k enter'); txt.value = ''; buzz(); };
  $('sendTxt').addEventListener('click', go);
  txt.addEventListener('keydown', e => { if (e.key === 'Enter') { e.preventDefault(); go(); } });
})();

/* ---------- keep the phone screen on ---------- */
const Awake = (() => {
  let lock = null, vid = null, want = false;
  async function on(){
    want = true;
    try { if ('wakeLock' in navigator && window.isSecureContext) { if (!lock) { lock = await navigator.wakeLock.request('screen'); lock.addEventListener('release', () => { lock = null; }); } return; } } catch (e) {}
    if (!vid) {                                  // plain-HTTP fallback: a tiny looping silent video
      vid = document.createElement('video');
      vid.muted = true; vid.loop = true; vid.setAttribute('playsinline', ''); vid.setAttribute('muted', '');
      vid.style.cssText = 'position:fixed;left:0;bottom:0;width:4px;height:4px;opacity:.01;pointer-events:none;z-index:-1';
      vid.innerHTML = '<source src="/awake.webm" type="video/webm"><source src="/awake.mp4" type="video/mp4">';
      document.body.appendChild(vid);
    }
    vid.play().catch(() => {});
  }
  function off(){ want = false; if (lock) { lock.release().catch(() => {}); lock = null; } if (vid) vid.pause(); }
  document.addEventListener('visibilitychange', () => { if (!document.hidden && want) on(); });
  // browsers need one real tap before media can play
  document.addEventListener('touchend', () => { if (want && vid && vid.paused) vid.play().catch(() => {}); }, { capture: true, passive: true });
  return { set(v){ v ? on() : off(); } };
})();
Awake.set(prefs.awake);

/* ---------- bed lock ---------- */
const Lock = (() => {
  const scr = $('lockscr'), knob = $('knob'), track = $('track'), endL = $('endL'), endR = $('endR');
  let locked = false, idleT, dimT, clockT, g = null;
  const clock = () => { const d = new Date(); $('lkTime').textContent = d.toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' }).replace(/\s?[AP]M$/i, ''); };
  const wake = () => { scr.classList.remove('dim'); clearTimeout(dimT); dimT = setTimeout(() => scr.classList.add('dim'), 5000); };
  function lock(){
    if (locked) return;
    locked = true; clock(); clockT = setInterval(clock, 15000);
    $('sheet').classList.remove('show'); $('scrim').classList.remove('show');
    document.activeElement && document.activeElement.blur && document.activeElement.blur();
    scr.classList.add('show'); wake(); buzz(20);
    Awake.set(true);
  }
  function unlock(){
    locked = false; clearInterval(clockT); clearTimeout(dimT);
    scr.classList.remove('show', 'dim'); idle();
    Awake.set(prefs.awake);
  }
  function idle(){ clearTimeout(idleT); if (!locked && prefs.autolock > 0) idleT = setTimeout(lock, prefs.autolock * 1000); }
  ['touchstart', 'pointerdown', 'keydown', 'input'].forEach(ev => document.addEventListener(ev, () => { if (!locked) idle(); }, { capture: true, passive: true }));
  document.addEventListener('visibilitychange', () => { if (!document.hidden) idle(); });

  // Every touch on the lock screen is swallowed, except a single finger that starts on the knob.
  const reset = () => { g = null; knob.classList.remove('drag'); knob.style.transform = ''; endL.classList.remove('hot'); endR.classList.remove('hot'); };
  scr.addEventListener('touchstart', e => {
    e.preventDefault(); wake();
    if (g && e.touches.length > 1) return reset();           // a second contact cancels
    if (!e.target.closest('#knob') || e.touches.length !== 1) return;
    const t = e.changedTouches[0];
    g = { id: t.identifier, x: t.clientX, dx: 0, max: (track.clientWidth - knob.clientWidth) / 2 - 7 };
    knob.classList.add('drag');
  }, { passive: false });
  scr.addEventListener('touchmove', e => {
    e.preventDefault();
    if (!g) return;
    if (e.touches.length > 1) return reset();
    const t = [...e.touches].find(x => x.identifier === g.id); if (!t) return;
    g.dx = clamp(t.clientX - g.x, -g.max, g.max);
    knob.style.transform = `translateX(${g.dx}px)`;
    const r = g.dx / g.max;
    if (r > .88 && !endR.classList.contains('hot')) buzz(8);
    if (r < -.88 && !endL.classList.contains('hot')) buzz(8);
    endR.classList.toggle('hot', r > .88); endL.classList.toggle('hot', r < -.88);
  }, { passive: false });
  const end = e => {
    e.preventDefault();
    if (!g) return;
    const r = g.dx / g.max;
    if (e.touches.length === 0) {
      if (r > .88) { buzz(30); reset(); return unlock(); }
      if (r < -.88) { buzz(30); send('media play'); const t = $('lkToast'); t.classList.add('show'); setTimeout(() => t.classList.remove('show'), 1100); }
    }
    reset();
  };
  scr.addEventListener('touchend', end, { passive: false });
  scr.addEventListener('touchcancel', end, { passive: false });
  scr.addEventListener('contextmenu', e => e.preventDefault());

  $('lockBtn').addEventListener('click', lock);
  idle();
  return { idle, lock };
})();

/* ---------- settings sheet ---------- */
(() => {
  const sheet = $('sheet'), scrim = $('scrim'), spd = $('spd');
  const open = v => { sheet.classList.toggle('show', v); scrim.classList.toggle('show', v); };
  $('openSettings').addEventListener('click', () => { buzz(5); open(true); });
  scrim.addEventListener('click', () => open(false));
  let y0 = null;
  sheet.addEventListener('touchstart', e => { if (e.target !== spd) y0 = e.touches[0].clientY; }, { passive: true });
  sheet.addEventListener('touchmove', e => { if (y0 != null && e.touches[0].clientY - y0 > 60) { open(false); y0 = null; } }, { passive: true });
  const paintSpd = () => { spd.style.setProperty('--p', ((spd.value - spd.min) / (spd.max - spd.min) * 100) + '%'); $('spdV').textContent = (spd.value / 10).toFixed(1) + '×'; };
  spd.value = prefs.spd; paintSpd();
  spd.addEventListener('input', () => { prefs.spd = +spd.value; store.set('spd', spd.value); paintSpd(); });
  const al = $('autolock');
  const paintAl = () => al.querySelectorAll('button').forEach(b => b.classList.toggle('sel', +b.dataset.v === prefs.autolock));
  al.querySelectorAll('button').forEach(b => b.addEventListener('click', () => { prefs.autolock = +b.dataset.v; store.set('autolock', b.dataset.v); paintAl(); Lock.idle(); buzz(5); }));
  paintAl();
  const aw = $('awake'); aw.classList.toggle('on', prefs.awake);
  aw.addEventListener('click', () => { prefs.awake = !prefs.awake; aw.classList.toggle('on', prefs.awake); store.set('awake', prefs.awake ? '1' : '0'); Awake.set(prefs.awake); buzz(5); });
  for (const key of ['natural', 'haptics']) {
    const b = $(key); b.classList.toggle('on', prefs[key]);
    b.addEventListener('click', () => { prefs[key] = !prefs[key]; b.classList.toggle('on', prefs[key]); store.set(key, prefs[key] ? '1' : '0'); buzz(5); });
  }
})();
if (location.search.includes('shot')) { if (location.hash === '#lock') Lock.lock(); if (location.hash === '#settings') $('openSettings').click(); }
})();
</script>
</body></html>
"""#
