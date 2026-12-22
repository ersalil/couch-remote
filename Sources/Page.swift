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
.dial.turning .ticks{background:repeating-conic-gradient(from 0deg,rgba(139,141,255,.65) 0 .9deg,transparent .9deg 10deg)}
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
nav{display:grid;grid-template-columns:repeat(5,1fr);padding:8px 14px max(10px,env(safe-area-inset-bottom));position:relative;border-top:1px solid var(--line);background:rgba(9,9,11,.85);-webkit-backdrop-filter:blur(18px);backdrop-filter:blur(18px)}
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
/* shared tiles */
.tile{display:flex;flex-direction:column;align-items:center;justify-content:center;gap:6px;flex:1;min-width:0;min-height:76px;border-radius:var(--r-md);background:var(--s2);box-shadow:inset 0 1px 0 var(--hi);transition:transform .1s var(--ease),background .15s;color:var(--fg)}
.tile:active{transform:scale(.96);background:var(--s3)}
.tile b{font-size:12.5px;font-weight:600;color:var(--fg2)}
.tile svg{width:24px;height:24px}
.tile.sm{min-height:66px}.tile.sm b{font-size:11.5px}
.tile.on{background:var(--fg);color:#0b0b0d}.tile.on b{color:#3a3a42}
.row2{display:flex;gap:10px}
.grid4{display:grid;grid-template-columns:repeat(4,1fr);gap:8px}
.seg3{display:grid;grid-template-columns:repeat(3,1fr);gap:4px;background:var(--s1);padding:4px;border-radius:14px;box-shadow:inset 0 0 0 1px var(--line)}
.seg3 button{height:36px;border-radius:10px;font-size:13px;font-weight:600;color:var(--fg2)}
.seg3 button.sel{background:var(--s3);color:var(--fg);box-shadow:inset 0 1px 0 var(--hi)}
/* present */
.bignext{flex:1;min-height:200px;border-radius:32px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:10px;color:#0b0b0d;background:radial-gradient(120% 90% at 50% 0%,#ffffff,#d9d9e2);box-shadow:0 20px 50px rgba(0,0,0,.5),inset 0 -3px 10px rgba(0,0,0,.08);touch-action:none;transition:transform .12s var(--ease)}
.bignext:active{transform:scale(.98)}
.bignext .bn-lbl{font-size:28px;font-weight:750;letter-spacing:-.02em}
.bignext svg{width:56px;height:56px;stroke-width:2.4}
.bignext small{font-size:12.5px;color:#5f5f69;font-weight:500}
.bignext.flash{animation:bn .35s var(--ease)}
@keyframes bn{0%{box-shadow:0 0 0 0 rgba(139,141,255,.6)}100%{box-shadow:0 0 0 24px rgba(139,141,255,0)}}
.timer{display:flex;flex-direction:column;align-items:center;gap:2px;padding:12px;border-radius:var(--r-md);background:var(--s1);box-shadow:inset 0 0 0 1px var(--line)}
.timer span{font-size:30px;font-weight:300;letter-spacing:.02em}
.timer small{font-size:11.5px;color:var(--fg3)}
.timer.run span{color:var(--ok)}
/* browse */
.swipe{flex:1;min-height:200px;border-radius:var(--r-lg);display:flex;flex-direction:column;align-items:center;justify-content:center;gap:8px;color:var(--fg3);touch-action:none;
  background:repeating-linear-gradient(180deg,rgba(255,255,255,.035) 0 1px,transparent 1px 28px),linear-gradient(180deg,#151519,#111114);box-shadow:inset 0 0 0 1px var(--line);transition:background-position .1s}
.swipe svg{width:34px;height:34px;stroke-width:1.5}
.swipe b{color:var(--fg2);font-weight:600}.swipe small{font-size:12px}
.tile.wide{flex-direction:row;gap:10px;min-height:56px}.tile.wide b{font-size:13.5px}
.padkbd{position:absolute;top:12px;right:12px;width:40px;height:40px;border-radius:12px;background:var(--s3);display:grid;place-items:center;color:var(--fg2);z-index:2}
/* screen */
.mstage{flex:1;min-height:220px;border-radius:var(--r-lg);background:#050506;box-shadow:inset 0 0 0 1px var(--line);position:relative;overflow:hidden;touch-action:none}
#mimg{position:absolute;left:0;top:0;transform-origin:0 0;max-width:none;display:none;user-select:none;-webkit-user-drag:none;pointer-events:none}
.mstage.live #mimg{display:block}
.mstate{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:10px;padding:24px;text-align:center}
.mstage.live .mstate{display:none}
.mstate .big{width:40px;height:40px;stroke-width:1.5;color:var(--fg3)}
.mstate b{font-size:16px}.mstate p{color:var(--fg2);font-size:13px;line-height:1.5;max-width:300px}
.mstate p em{font-style:normal;color:var(--fg)}
.cta{margin-top:6px;padding:12px 20px;border-radius:14px;background:var(--fg);color:#0b0b0d;font-weight:650}
.mhint{position:absolute;left:50%;bottom:12px;transform:translateX(-50%);width:max-content;max-width:92%;padding:7px 12px;border-radius:999px;background:rgba(20,20,24,.85);color:var(--fg2);font-size:11.5px;text-align:center;pointer-events:none;opacity:0;transition:opacity .4s}
.mstage.live .mhint.show{opacity:1}
.mexit{display:none;position:absolute;top:10px;right:10px;width:40px;height:40px;border-radius:12px;background:rgba(20,20,24,.7);color:#fff;place-items:center;z-index:3}
.mbar{display:grid;grid-template-columns:repeat(4,1fr);gap:8px}
.mtouch{position:absolute;width:34px;height:34px;margin:-17px 0 0 -17px;border-radius:50%;border:2px solid rgba(255,255,255,.85);background:rgba(139,141,255,.25);pointer-events:none;transition:opacity .4s,transform .4s;z-index:2}
.mtouch.out{opacity:0;transform:scale(1.8)}
.mtouch.hold{background:rgba(251,191,36,.35);border-color:#fbbf24}
#mcur{position:absolute;left:0;top:0;width:30px;height:30px;margin:-3px 0 0 -5px;pointer-events:none;z-index:2;display:none;filter:drop-shadow(0 2px 4px rgba(0,0,0,.6))}
#mcur svg{width:30px;height:30px}
#mcur::after{content:"";position:absolute;left:-13px;top:-13px;width:36px;height:36px;border-radius:50%;border:2.5px solid transparent;transition:border-color .2s,background .2s}
#mcur.hold::after{border-color:#fbbf24;background:rgba(251,191,36,.18)}
#mcur.drag::after{border-color:#8b8dff;background:rgba(139,141,255,.22)}
.mstage.live #mcur{display:block}
.mtype{display:none;position:absolute;left:8px;right:8px;bottom:8px;z-index:4;gap:6px;padding:6px;border-radius:16px;background:rgba(18,18,22,.94);-webkit-backdrop-filter:blur(12px);backdrop-filter:blur(12px);box-shadow:0 8px 30px rgba(0,0,0,.5),inset 0 0 0 1px var(--line)}
.mtype.show{display:flex}
.mtype input{flex:1;min-width:0;height:40px;border-radius:11px;background:var(--s2);color:var(--fg);border:0;padding:0 12px;font:inherit;font-size:15px;outline:none}
.mtype button{flex:none;width:40px;height:40px;border-radius:11px;background:var(--s3);color:var(--fg);display:grid;place-items:center;font-size:12px;font-weight:650}
.mtype button svg{width:18px;height:18px}
#mmode{flex:none}
#mmode[data-v="direct"] i{transform:translateX(100%)}
.mfloat{display:none;position:absolute;top:10px;right:10px;flex-direction:column;gap:8px;z-index:3}
.mfloat button{width:42px;height:42px;border-radius:13px;background:rgba(20,20,24,.72);color:#fff;display:grid;place-items:center;-webkit-backdrop-filter:blur(10px);backdrop-filter:blur(10px)}
.mrotate{position:absolute;top:12px;left:50%;transform:translateX(-50%);display:flex;align-items:center;gap:8px;width:max-content;max-width:92%;padding:7px 12px;border-radius:999px;background:rgba(20,20,24,.85);color:var(--fg2);font-size:12px;pointer-events:none;opacity:0;transition:opacity .4s}
.mrotate svg{width:15px;height:15px}
@media (orientation:portrait){.mstage.live .mrotate.show{opacity:1}}
@media (orientation:landscape) and (max-height:600px){
  body.on-screen header,body.on-screen nav,body.on-screen .notice,body.on-screen .mbar,body.on-screen #mmode{display:none!important}
  body.on-screen #v-screen{padding:0}
  body.on-screen .mstage{border-radius:0;box-shadow:none}
  body.on-screen .mstage.live .mfloat{display:flex}
  body.on-screen .mhint{bottom:8px}
}
body.immersive header,body.immersive nav,body.immersive .notice,body.immersive .mbar,body.immersive #mmode{display:none!important}
body.immersive .mstage.live .mfloat{display:flex}
body.immersive .view{padding:0}
body.immersive .mstage{border-radius:0}
/* keys header */
.khead{display:flex;align-items:center;justify-content:space-between;padding:0 2px}
.khead b{font-size:17px;font-weight:650}
.done{padding:8px 16px;border-radius:999px;background:var(--fg);color:#0b0b0d;font-weight:650;font-size:14px}
/* tab bar: 5 items */
nav button{font-size:10.5px}
nav button svg{width:23px;height:23px}
/* welcome */
.welcome{position:fixed;inset:0;z-index:35;background:radial-gradient(120% 60% at 50% 0%,#1d1d26,#09090b 65%);display:none;overflow-y:auto}
.welcome.show{display:block}
.wl-in{max-width:440px;margin:0 auto;padding:max(40px,env(safe-area-inset-top)) 18px 28px}
.wl-logo{width:64px;height:64px;border-radius:20px;background:radial-gradient(circle at 50% 30%,#fff,#dcdce2);color:#0b0b0d;display:grid;place-items:center;margin-bottom:22px;box-shadow:0 14px 40px rgba(139,141,255,.35)}
.wl-logo svg{fill:currentColor;stroke-width:0;width:28px;height:28px}
.welcome h1{font-size:30px;font-weight:750;letter-spacing:-.025em;margin-bottom:6px}
.welcome p{color:var(--fg2);margin-bottom:22px}
.wl-cards{display:grid;gap:10px}
.wl-cards button{display:flex;align-items:center;gap:14px;padding:14px;border-radius:20px;background:var(--s2);box-shadow:inset 0 1px 0 var(--hi);text-align:left;transition:transform .1s var(--ease)}
.wl-cards button:active{transform:scale(.98)}
.wl-cards i{width:48px;height:48px;border-radius:15px;display:grid;place-items:center;flex:none;background:color-mix(in srgb,var(--c) 18%,transparent);color:var(--c)}
.wl-cards i svg{width:24px;height:24px}
.wl-cards b{display:block;font-size:16px;font-weight:650}
.wl-cards small{display:block;color:var(--fg2);font-size:13px;margin-top:1px}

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
  <symbol id="i-slides" viewBox="0 0 24 24"><rect x="3" y="4" width="18" height="12" rx="2"/><path d="M12 16v4M8 20h8M10 8.5v4l3.5-2z"/></symbol>
  <symbol id="i-scroll" viewBox="0 0 24 24"><rect x="6" y="3" width="12" height="18" rx="6"/><path d="M12 7v4"/><path d="M9.5 14.5L12 17l2.5-2.5"/></symbol>
  <symbol id="i-monitor" viewBox="0 0 24 24"><rect x="3" y="4" width="18" height="12" rx="2"/><path d="M8 20h8M12 16v4"/></symbol>
  <symbol id="i-play" viewBox="0 0 24 24"><path d="M7 5.2v13.6c0 .8.9 1.3 1.6.8l9.4-6.8c.6-.4.6-1.2 0-1.6L8.6 4.4C7.9 3.9 7 4.4 7 5.2z" fill="currentColor" stroke="none"/></symbol>
  <symbol id="i-square" viewBox="0 0 24 24"><rect x="5" y="5" width="14" height="14" rx="2"/></symbol>
  <symbol id="i-reset" viewBox="0 0 24 24"><path d="M4 12a8 8 0 1 0 2.4-5.7M4 4v4h4"/></symbol>
  <symbol id="i-top" viewBox="0 0 24 24"><path d="M5 4h14M7 13l5-5 5 5M12 8v12"/></symbol>
  <symbol id="i-bottom" viewBox="0 0 24 24"><path d="M5 20h14M7 11l5 5 5-5M12 16V4"/></symbol>
  <symbol id="i-zin" viewBox="0 0 24 24"><circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5M11 8.5v5M8.5 11h5"/></symbol>
  <symbol id="i-zout" viewBox="0 0 24 24"><circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5M8.5 11h5"/></symbol>
  <symbol id="i-tabs" viewBox="0 0 24 24"><rect x="3" y="7" width="18" height="13" rx="2"/><path d="M3 11h18M7 7V4.5h7V7"/></symbol>
  <symbol id="i-expand" viewBox="0 0 24 24"><path d="M14 4h6v6M10 20H4v-6M20 4l-7 7M4 20l7-7"/></symbol>
  <symbol id="i-shrink" viewBox="0 0 24 24"><path d="M4 14h6v6M20 10h-6V4M10 14l-7 7M14 10l7-7"/></symbol>
  <symbol id="i-hd" viewBox="0 0 24 24"><rect x="3" y="5" width="18" height="14" rx="2.5"/><path d="M7 9v6M7 12h3.5M10.5 9v6M14 9v6h1.5a3 3 0 0 0 0-6z"/></symbol>
  <symbol id="i-cursor" viewBox="0 0 24 24"><path d="M5 3l14 7.5-6 1.7-2.8 6.3z"/></symbol>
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

  <!-- PRESENT -->
  <section class="view" id="v-present">
    <div class="seg3" id="deck"><button data-deck="keynote">Keynote</button><button data-deck="ppt">PowerPoint</button><button data-deck="slides">Google Slides</button></div>
    <button class="bignext" id="nextSlide"><span class="bn-lbl">Next slide</span><svg class="i"><use href="#i-right"/></svg><small>Tap · or swipe left/right</small></button>
    <div class="row2">
      <button class="tile" data-send="k left"><svg class="i"><use href="#i-left"/></svg><b>Back</b></button>
      <button class="tile" id="showBtn"><svg class="i" id="showIcon"><use href="#i-play"/></svg><b id="showLbl">Start show</b></button>
      <button class="tile" id="blackBtn"><svg class="i"><use href="#i-square"/></svg><b>Black screen</b></button>
    </div>
    <button class="timer" id="timer"><span class="num" id="timerV">00:00</span><small id="timerHint">Tap to start the talk timer · hold to reset</small></button>
  </section>

  <!-- BROWSE -->
  <section class="view" id="v-browse">
    <div class="swipe" id="swipe"><svg class="i"><use href="#i-scroll"/></svg><b>Swipe here to scroll</b><small>Up, down, left or right, like on your phone</small></div>
    <div class="grid4">
      <button class="tile sm" data-send="k up cmd"><svg class="i"><use href="#i-top"/></svg><b>Top</b></button>
      <button class="tile sm" data-send="k pageup"><svg class="i"><use href="#i-up"/></svg><b>Page up</b></button>
      <button class="tile sm" data-send="k pagedown"><svg class="i"><use href="#i-down"/></svg><b>Page down</b></button>
      <button class="tile sm" data-send="k down cmd"><svg class="i"><use href="#i-bottom"/></svg><b>Bottom</b></button>
      <button class="tile sm" data-send="k lbracket cmd"><svg class="i"><use href="#i-left"/></svg><b>Back</b></button>
      <button class="tile sm" data-send="k rbracket cmd"><svg class="i"><use href="#i-right"/></svg><b>Forward</b></button>
      <button class="tile sm" data-send="k minus cmd"><svg class="i"><use href="#i-zout"/></svg><b>Smaller</b></button>
      <button class="tile sm" data-send="k equal cmd"><svg class="i"><use href="#i-zin"/></svg><b>Bigger</b></button>
    </div>
    <div class="row2">
      <button class="tile wide" data-send="k tab ctrl"><svg class="i"><use href="#i-tabs"/></svg><b>Next tab</b></button>
      <button class="tile wide kbdbtn"><svg class="i"><use href="#i-kbd"/></svg><b>Keyboard</b></button>
    </div>
  </section>

  <!-- TRACKPAD -->
  <section class="view" id="v-pad">
    <div class="pad" id="pad">
      <div class="chip" id="padChip">Scrolling</div>
      <button class="padkbd kbdbtn" aria-label="Keyboard"><svg class="i"><use href="#i-kbd"/></svg></button>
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

  <!-- SCREEN -->
  <section class="view" id="v-screen">
    <div class="mstage" id="mstage">
      <img id="mimg" alt="" draggable="false">
      <div class="mstate" id="mstate">
        <div class="spin" id="mspin"></div>
        <svg class="i big" id="micon"><use href="#i-monitor"/></svg>
        <b id="mtitle">Connecting to your screen…</b>
        <p id="mtext"></p>
        <button class="cta" id="mcta" hidden>Ask on my Mac</button>
      </div>
      <div id="mcur"><svg viewBox="0 0 24 24"><path d="M5 2.5l14.5 11.2-6.6.9 3.6 6.9-2.6 1.3-3.6-7-5.3 4.4z" fill="#fff" stroke="#000" stroke-width="1.4" stroke-linejoin="round"/></svg></div>
      <div class="mhint" id="mhint"></div>
      <div class="mfloat"><button id="mkbd2" aria-label="Keyboard"><svg class="i"><use href="#i-kbd"/></svg></button><button id="mmode2" aria-label="Switch control style"><svg class="i"><use href="#i-pad"/></svg></button><button id="mfit2" aria-label="Zoom"><svg class="i"><use href="#i-zin"/></svg></button><button id="mleave" aria-label="Back to remote"><svg class="i"><use href="#i-remote"/></svg></button></div>
      <div class="mtype" id="mtype"><input id="mtxt" placeholder="Type — it appears on your Mac" autocomplete="off" autocorrect="off" autocapitalize="off" spellcheck="false" enterkeyhint="enter"><button data-k="back" aria-label="Delete"><svg class="i"><use href="#i-bksp"/></svg></button><button data-k="enter" aria-label="Return"><svg class="i"><use href="#i-enter"/></svg></button><button data-k="esc">esc</button><button id="mtypeX" aria-label="Close keyboard"><svg class="i"><use href="#i-x"/></svg></button></div>
      <div class="mrotate" id="mrotate"><svg class="i"><use href="#i-reset"/></svg>Turn your phone sideways for a bigger screen</div>
    </div>
    <div class="seg-wrap" id="mmode"><i></i><button data-mm="pad">Move a pointer</button><button data-mm="direct">Tap where you point</button></div>
    <div class="mbar">
      <button class="tile sm" id="mkbd"><svg class="i"><use href="#i-kbd"/></svg><b>Keyboard</b></button>
      <button class="tile sm" id="mzoom"><svg class="i"><use href="#i-zout"/></svg><b>Fit</b></button>
      <button class="tile sm" id="mq"><svg class="i"><use href="#i-hd"/></svg><b id="mqLbl">Balanced</b></button>
      <button class="tile sm" id="mfull"><svg class="i"><use href="#i-expand"/></svg><b>Full screen</b></button>
    </div>
  </section>

  <!-- KEYS -->
  <section class="view" id="v-keys">
    <div class="khead"><b>Keyboard</b><button class="done" id="keysDone">Done</button></div>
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
  <button class="sel" data-tab="media"><svg class="i"><use href="#i-remote"/></svg>Watch</button>
  <button data-tab="present"><svg class="i"><use href="#i-slides"/></svg>Present</button>
  <button data-tab="browse"><svg class="i"><use href="#i-scroll"/></svg>Browse</button>
  <button data-tab="pad"><svg class="i"><use href="#i-pad"/></svg>Mouse</button>
  <button data-tab="screen"><svg class="i"><use href="#i-monitor"/></svg>Screen</button>
</nav>

<div class="welcome" id="welcome">
  <div class="wl-in">
    <div class="wl-logo"><svg class="i"><use href="#i-pp"/></svg></div>
    <h1>What are you doing?</h1>
    <p>Pick one. You can switch any time at the bottom.</p>
    <div class="wl-cards">
      <button data-go="media"><i style="--c:#ff7a59"><svg class="i"><use href="#i-remote"/></svg></i><span><b>Watching</b><small>Play, pause, skip, volume</small></span></button>
      <button data-go="present"><i style="--c:#8b8dff"><svg class="i"><use href="#i-slides"/></svg></i><span><b>Presenting</b><small>Next slide, timer, black screen</small></span></button>
      <button data-go="browse"><i style="--c:#34d399"><svg class="i"><use href="#i-scroll"/></svg></i><span><b>Reading &amp; scrolling</b><small>Scroll, back, zoom, tabs</small></span></button>
      <button data-go="pad"><i style="--c:#5ad1ff"><svg class="i"><use href="#i-pad"/></svg></i><span><b>Using my Mac</b><small>Phone becomes a trackpad</small></span></button>
      <button data-go="screen"><i style="--c:#fbbf24"><svg class="i"><use href="#i-monitor"/></svg></i><span><b>See my screen</b><small>Your Mac on your phone, touch to control</small></span></button>
    </div>
  </div>
</div>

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
  ws.onopen = () => { everConnected = true; setOnline(true); send('state'); Screen.reconnect(); };
  ws.onmessage = e => {
    if (typeof e.data !== 'string') { Screen.frame(e.data); return; }
    try { const s = JSON.parse(e.data); if (s.t === 'state') render(s); else if (s.t === 'mirror') Screen.info(s); else if (s.t === 'ptr') Screen.ptr(s); }
    catch (err) { console.error('render', err); }
  };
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
  Screen.setSR(s.sr !== false, s.who);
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

/* ---------- screen mirror (your Mac on the phone, touch to control) ---------- */
const Screen = (() => {
  const stage = $('mstage'), img = $('mimg');
  let active = false, url = null, natW = 0, natH = 0, status = 'idle', srOK = null;
  let z = 1, px = 0, py = 0;                  // zoom + pan of the picture inside the stage
  const cur = { x: .5, y: .5 }; let localT = 0; // where the Mac pointer is (0…1); the phone draws it big
  const curEl = $('mcur');
  let mm = store.get('mmode', 'pad');          // pad: slide anywhere to move the pointer · direct: tap the spot
  const quals = ['fast', 'balanced', 'sharp'], qNames = { fast: 'Smooth', balanced: 'Balanced', sharp: 'Sharp' };
  let q = store.get('mq', 'balanced');

  function fit(){
    if (!natW) return;
    const W = stage.clientWidth, H = stage.clientHeight, base = Math.min(W / natW, H / natH);
    const w = natW * base * z, h = natH * base * z;
    if (z <= 1) { px = (W - w) / 2; py = (H - h) / 2; }
    else { px = Math.min(0, Math.max(W - w, px)); py = Math.min(Math.max(0, (H - h) / 2), Math.max(Math.min(0, H - h), py)); }
    img.style.width = natW * base + 'px'; img.style.height = natH * base + 'px';
    img.style.transform = `translate(${px}px,${py}px) scale(${z})`;
    $('mzoom').querySelector('b').textContent = z > 1.02 ? 'Fit' : 'Zoom';
    $('mfit2').querySelector('use').setAttribute('href', z > 1.02 ? '#i-zout' : '#i-zin');
    $('mzoom').querySelector('use').setAttribute('href', z > 1.02 ? '#i-zout' : '#i-zin');
    placeCur();
  }
  function placeCur(){
    if (!natW) return;
    const r = img.getBoundingClientRect(), s = stage.getBoundingClientRect();
    curEl.style.transform = `translate(${r.left - s.left + cur.x * r.width}px,${r.top - s.top + cur.y * r.height}px)`;
  }
  function ptr(m){ if (Date.now() - localT < 700) return; cur.x = m.x; cur.y = m.y; placeCur(); }
  new ResizeObserver(fit).observe(stage);

  function setState(title, text, opts = {}){
    stage.classList.toggle('live', !!opts.live);
    $('mtitle').textContent = title; $('mtext').innerHTML = text || '';
    $('mspin').style.display = opts.spin ? 'block' : 'none';
    $('micon').style.display = opts.spin ? 'none' : 'block';
    $('mcta').hidden = !opts.cta;
  }
  function paint(){
    if (!active) return;
    if (srOK === false || status === 'denied') return setState('Let your phone see the screen',
      'One-time step on your Mac: switch on <em>' + who + '</em> in <em>System Settings → Privacy &amp; Security → Screen &amp; System Audio Recording</em>. If macOS offers <em>Quit &amp; Reopen</em>, click it.', { cta: true });
    if (status === 'unsupported') return setState('Needs a newer macOS', 'Screen view needs macOS 12.3 or later. Everything else works.');
    if (status === 'error') return setState('Couldn\u2019t start the screen', 'Tap Screen again, or quit and reopen Couch Remote on your Mac.', { cta: false });
    if (status === 'live' && natW) return setState('', '', { live: true });
    setState('Connecting to your screen…', '', { spin: true });
  }
  let who = 'Couch Remote';
  function frame(blob){
    if (!active) return;
    const u = URL.createObjectURL(blob);
    const pre = new Image();
    pre.onload = () => {
      const first = !natW || pre.naturalWidth !== natW;
      natW = pre.naturalWidth; natH = pre.naturalHeight;
      img.src = u; if (url) URL.revokeObjectURL(url); url = u;
      if (first) { status = 'live'; paint(); fit(); showHint(); rotateHint(); }
    };
    pre.src = u;
  }
  let hintT;
  const HINTS = {
    pad: 'Slide anywhere to move the pointer · Tap = click · Hold = right-click · Hold, then slide = drag · Two fingers = scroll · Pinch = zoom',
    direct: 'Tap the spot to click · Hold = right-click · Hold, then move = drag · Swipe or two fingers = scroll · Pinch = zoom' };
  function showHint(force){
    const key = 'mhint-' + mm;
    if (!force && store.get(key, '0') === '1') return;
    $('mhint').textContent = HINTS[mm]; $('mhint').classList.add('show');
    clearTimeout(hintT); hintT = setTimeout(() => $('mhint').classList.remove('show'), 7000); store.set(key, '1');
  }
  function info(m){ status = m.status; paint(); }
  let rotT;
  function rotateHint(){ const r = $('mrotate'); r.classList.add('show'); clearTimeout(rotT); rotT = setTimeout(() => r.classList.remove('show'), 5000); }
  function toggleZoom(){
    buzz(5);
    if (z > 1.02) { z = 1; fit(); return; }
    const W = stage.clientWidth, H = stage.clientHeight, base = Math.min(W / natW, H / natH);
    z = 2.5; px = W / 2 - cur.x * natW * base * z; py = H / 2 - cur.y * natH * base * z; fit();   // zoom in around the pointer
  }
  $('mfit2').addEventListener('click', toggleZoom);
  $('mleave').addEventListener('click', () => { buzz(5); if (document.body.classList.contains('immersive')) exitImmersive(); else showTab('media'); });
  const leaveIcon = () => $('mleave').querySelector('use').setAttribute('href', document.body.classList.contains('immersive') ? '#i-shrink' : '#i-remote');
  function start(){ active = true; status = 'starting'; natW = 0; paint(); send('mirror q ' + q); send('mirror on'); }
  function stop(){ if (!active) return; active = false; send('mirror off'); stage.classList.remove('live'); natW = 0; closeType(); exitImmersive(); }
  function setSR(ok, w){ srOK = ok; who = w || who; if (active) { if (ok && status === 'denied') start(); else paint(); } }

  // quality
  const paintQ = () => { $('mqLbl').textContent = qNames[q]; };
  paintQ();
  $('mq').addEventListener('click', () => { q = quals[(quals.indexOf(q) + 1) % 3]; store.set('mq', q); paintQ(); buzz(5); send('mirror q ' + q); });
  $('mcta').addEventListener('click', () => { send('sr'); buzz(10); $('mtext').innerHTML += '<br><br>Look at your Mac now.'; });
  $('mzoom').addEventListener('click', toggleZoom);

  // phone full screen (landscape-friendly)
  function enterImmersive(){ document.body.classList.add('immersive'); leaveIcon(); try { document.documentElement.requestFullscreen && document.documentElement.requestFullscreen().then(() => { try { screen.orientation.lock('landscape').catch(() => {}); } catch (e) {} }).catch(() => {}); } catch (e) {} setTimeout(fit, 300); }
  function exitImmersive(){ if (!document.body.classList.contains('immersive')) return; document.body.classList.remove('immersive'); leaveIcon(); try { if (document.fullscreenElement) document.exitFullscreen(); } catch (e) {} setTimeout(fit, 300); }
  $('mfull').addEventListener('click', () => { buzz(5); enterImmersive(); });
  document.addEventListener('fullscreenchange', () => { if (!document.fullscreenElement) { document.body.classList.remove('immersive'); leaveIcon(); setTimeout(fit, 300); } });

  // control style
  function setMM(m, announce){
    mm = m; store.set('mmode', m);
    $('mmode').dataset.v = m;
    document.querySelectorAll('[data-mm]').forEach(b => b.classList.toggle('sel', b.dataset.mm === m));
    $('mmode2').querySelector('use').setAttribute('href', m === 'pad' ? '#i-pad' : '#i-touch');
    if (announce) showHint(true);
  }
  document.querySelectorAll('[data-mm]').forEach(b => b.addEventListener('click', () => { buzz(5); setMM(b.dataset.mm, true); }));
  $('mmode2').addEventListener('click', () => { buzz(5); setMM(mm === 'pad' ? 'direct' : 'pad', true); });
  setMM(mm);

  // keyboard over the screen: every letter goes to the Mac as you type
  const tb = $('mtype'), tx = $('mtxt'); let typed = '';
  function openType(){ tb.classList.add('show'); tx.value = ''; typed = ''; tx.focus(); }
  function closeType(){ tb.classList.remove('show'); tx.blur(); }
  [$('mkbd'), $('mkbd2')].forEach(b => b.addEventListener('click', () => { buzz(5); tb.classList.contains('show') ? closeType() : openType(); }));
  $('mtypeX').addEventListener('click', () => { buzz(5); closeType(); });
  tx.addEventListener('input', () => {
    const v = tx.value; let i = 0;
    while (i < typed.length && i < v.length && typed[i] === v[i]) i++;
    for (let n = typed.length - i; n > 0; n--) send('k back');
    if (v.length > i) send('t ' + v.slice(i));
    typed = v;
    if (v.length > 40 && v.endsWith(' ')) { tx.value = ''; typed = ''; }
  });
  tx.addEventListener('keydown', e => {
    if (e.key === 'Enter') { e.preventDefault(); send('k enter'); tx.value = ''; typed = ''; }
    else if (e.key === 'Backspace' && !tx.value) send('k back');
  });
  tb.querySelectorAll('[data-k]').forEach(b => {
    b.addEventListener('mousedown', e => e.preventDefault());         // keep the phone keyboard open
    b.addEventListener('click', () => { buzz(5); send('k ' + b.dataset.k); if (b.dataset.k !== 'back') { tx.value = ''; typed = ''; } else if (typed) { typed = typed.slice(0, -1); tx.value = typed; } tx.focus(); });
  });

  // ---- touch. Two styles:
  //  pad    (default) slide anywhere = move the pointer, so your thumb never hides it. Tap = click where the pointer is.
  //  direct tap the spot to click it.
  //  Both: hold = right-click, hold then move = drag, two fingers = scroll (with momentum), pinch = zoom the picture,
  //        two-finger tap = right-click.
  const norm = (cx, cy) => { const r = img.getBoundingClientRect(); return [(cx - r.left) / r.width, (cy - r.top) / r.height]; };
  const inside = ([x, y]) => x >= 0 && x <= 1 && y >= 0 && y <= 1;
  const clamp01 = v => Math.min(.9995, Math.max(0, v));
  const f3 = v => v.toFixed(4);
  let g = null, holdT = null, raf = 0, sx = 0, sy = 0, paRaf = 0, vx = 0, vy = 0, inert = 0;
  const flushScroll = () => { raf = 0; const iy = Math.round(sy), ix = Math.round(sx); if (iy || ix) { send(`s ${iy} ${ix}`); sy -= iy; sx -= ix; } };
  const ratio = () => { const r = img.getBoundingClientRect(); return r.width ? natW / r.width : 1; };
  const sendPtr = () => { if (paRaf) return; paRaf = requestAnimationFrame(() => { paRaf = 0; send(`pa ${f3(cur.x)} ${f3(cur.y)}`); }); };
  const skip = e => !!(e.target.closest && e.target.closest('button, .mtype'));
  const pair = (a, b) => ({ d: Math.hypot(a.clientX - b.clientX, a.clientY - b.clientY), mx: (a.clientX + b.clientX) / 2, my: (a.clientY + b.clientY) / 2 });

  function ripple(right){
    const r = img.getBoundingClientRect(), s0 = stage.getBoundingClientRect(), d = document.createElement('div');
    d.className = 'mtouch' + (right ? ' hold' : '');
    d.style.left = (r.left - s0.left + cur.x * r.width) + 'px'; d.style.top = (r.top - s0.top + cur.y * r.height) + 'px';
    stage.appendChild(d); requestAnimationFrame(() => d.classList.add('out')); setTimeout(() => d.remove(), 450);
  }
  function follow(){                                    // when zoomed in, slide the picture so the pointer stays in view
    if (z <= 1.02) return;
    const r = img.getBoundingClientRect(), s0 = stage.getBoundingClientRect(), m = 56;
    const cx = r.left - s0.left + cur.x * r.width, cy = r.top - s0.top + cur.y * r.height;
    let moved = false;
    if (cx < m) { px += m - cx; moved = true; } else if (cx > s0.width - m) { px -= cx - (s0.width - m); moved = true; }
    if (cy < m) { py += m - cy; moved = true; } else if (cy > s0.height - m) { py -= cy - (s0.height - m); moved = true; }
    if (moved) fit();
  }
  function nudge(dx, dy, dt){                           // trackpad-style: faster slides go further
    const r = img.getBoundingClientRect(); if (!r.width) return;
    const v = Math.hypot(dx, dy) / Math.max(dt, 8);
    const gain = (prefs.spd / 18) * (0.6 + Math.min(v, 2.5) * 1.2);
    cur.x = clamp01(cur.x + dx / r.width * gain); cur.y = clamp01(cur.y + dy / r.height * gain);
    localT = Date.now(); placeCur(); follow(); sendPtr();
  }
  function scrollBy(dx, dy, dt){                        // the page follows your fingers
    const k = (prefs.natural ? 1 : -1) * ratio();
    sx += dx * k; sy += dy * k; if (!raf) raf = requestAnimationFrame(flushScroll);
    const w = Math.max(dt, 8); vx = .5 * vx + .5 * dx / w; vy = .5 * vy + .5 * dy / w;
  }
  function stopCoast(){ if (inert) cancelAnimationFrame(inert); inert = 0; }
  function coast(){
    stopCoast(); let last = performance.now();
    const step = now => {
      const dt = Math.min(now - last, 40); last = now;
      const f = Math.pow(.994, dt); vx *= f; vy *= f;
      if (Math.hypot(vx, vy) < .04) { inert = 0; return; }
      const k = (prefs.natural ? 1 : -1) * ratio(); sx += vx * dt * k; sy += vy * dt * k; flushScroll();
      inert = requestAnimationFrame(step);
    };
    inert = requestAnimationFrame(step);
  }

  stage.addEventListener('touchstart', e => {
    if (!stage.classList.contains('live') || skip(e)) return;
    e.preventDefault(); stopCoast();
    if (e.touches.length >= 2) {
      clearTimeout(holdT); curEl.classList.remove('hold');
      if (g && g.mode === 'drag') { send(`pd 0 ${f3(cur.x)} ${f3(cur.y)}`); curEl.classList.remove('drag'); }
      const t = pair(e.touches[0], e.touches[1]);
      g = { mode: 'two', t0: Date.now(), d0: t.d, mx0: t.mx, my0: t.my, lx: t.mx, ly: t.my, lt: Date.now(), z0: z, px0: px, py0: py };
      return;
    }
    if (g) return;
    const t = e.touches[0], now = Date.now();
    g = { mode: 'one', x0: t.clientX, y0: t.clientY, x: t.clientX, y: t.clientY, t0: now, lt: now, moved: false, held: false, ok: true };
    if (mm === 'direct') {
      const p = norm(t.clientX, t.clientY); g.ok = inside(p);
      if (g.ok) { cur.x = clamp01(p[0]); cur.y = clamp01(p[1]); localT = now; placeCur(); }
    }
    holdT = setTimeout(() => { if (!g || g.mode !== 'one' || g.moved || !g.ok) return; g.held = true; buzz(25); curEl.classList.add('hold'); }, 420);
  }, { passive: false });

  stage.addEventListener('touchmove', e => {
    if (!g) return; e.preventDefault();
    const now = Date.now();
    if (g.mode === 'two' || g.mode === 'scroll2' || g.mode === 'pinch') {
      if (e.touches.length < 2) return;
      const t = pair(e.touches[0], e.touches[1]);
      if (g.mode === 'two') {
        if (Math.abs(t.d - g.d0) > 30) { g.mode = 'pinch'; Object.assign(g, { d0: t.d, mx0: t.mx, my0: t.my, z0: z, px0: px, py0: py }); }
        else if (Math.hypot(t.mx - g.mx0, t.my - g.my0) > 8) { g.mode = 'scroll2'; g.lx = t.mx; g.ly = t.my; g.lt = now; }
      }
      if (g.mode === 'pinch') {
        const r = stage.getBoundingClientRect(), nz = Math.max(1, Math.min(6, g.z0 * t.d / g.d0));
        const ox = g.mx0 - r.left, oy = g.my0 - r.top;   // keep the spot under your fingers steady
        px = (t.mx - r.left) - (ox - g.px0) * (nz / g.z0); py = (t.my - r.top) - (oy - g.py0) * (nz / g.z0);
        z = nz; fit();
      } else if (g.mode === 'scroll2') {
        scrollBy(t.mx - g.lx, t.my - g.ly, now - g.lt); g.lx = t.mx; g.ly = t.my; g.lt = now;
      }
      return;
    }
    const t = e.touches[0], dx = t.clientX - g.x, dy = t.clientY - g.y, dt = now - g.lt;
    g.x = t.clientX; g.y = t.clientY; g.lt = now;
    if (!g.moved) {
      if (Math.hypot(t.clientX - g.x0, t.clientY - g.y0) < 9) return;
      g.moved = true; clearTimeout(holdT); curEl.classList.remove('hold');
      if (g.held) { g.mode = 'drag'; curEl.classList.add('drag'); send(`pd 1 ${f3(cur.x)} ${f3(cur.y)}`); }
      else g.mode = mm === 'direct' ? 'swipe' : 'move';
    }
    if (g.mode === 'move' || (g.mode === 'drag' && mm === 'pad')) nudge(dx, dy, dt);
    else if (g.mode === 'drag') { const p = norm(t.clientX, t.clientY); cur.x = clamp01(p[0]); cur.y = clamp01(p[1]); localT = now; placeCur(); sendPtr(); }
    else if (g.mode === 'swipe') scrollBy(dx, dy, dt);
  }, { passive: false });

  const end = e => {
    if (!g) return; e.preventDefault();
    if (e.touches.length) return;                       // wait for the last finger
    clearTimeout(holdT); curEl.classList.remove('hold', 'drag');
    const dur = Date.now() - g.t0, recent = Date.now() - g.lt < 90;
    if (g.mode === 'one' && !g.moved && g.ok) {
      if (g.held) { send(`pc ${f3(cur.x)} ${f3(cur.y)} r`); ripple(true); }
      else { buzz(8); send(`pc ${f3(cur.x)} ${f3(cur.y)} l`); ripple(false); }
    } else if (g.mode === 'drag') { send(`pd 0 ${f3(cur.x)} ${f3(cur.y)}`); }
    else if (g.mode === 'two' && dur < 350) { buzz(12); send(`pc ${f3(cur.x)} ${f3(cur.y)} r`); ripple(true); }
    else if ((g.mode === 'scroll2' || g.mode === 'swipe') && recent) coast();
    if (g.mode === 'move') localT = Date.now();
    g = null;
  };
  stage.addEventListener('touchend', end, { passive: false });
  stage.addEventListener('touchcancel', end, { passive: false });

  document.addEventListener('visibilitychange', () => { if (document.hidden) { if (active) { send('mirror off'); } } else if (active) start(); });
  return { start, stop, frame, info, setSR, ptr, reconnect(){ if (active) start(); }, get active(){ return active; } };
})();

/* ---------- tabs ---------- */
let curTab = 'media', lastTab = 'media';
function showTab(t){
  if (t !== 'keys') lastTab = t;
  curTab = t;
  document.querySelectorAll('#tabs button').forEach(b => b.classList.toggle('sel', b.dataset.tab === (t === 'keys' ? lastTab : t)));
  document.querySelectorAll('.view').forEach(v => v.classList.toggle('show', v.id === 'v-' + t));
  if (t === 'screen') Screen.start(); else if (t !== 'keys') Screen.stop();
  document.body.classList.toggle('on-screen', t === 'screen');
  if (t !== 'keys') store.set('tab', t);
  try { Lock.idle(); } catch (e) {}
}
document.querySelectorAll('#tabs button').forEach(b => b.addEventListener('click', () => { buzz(5); showTab(b.dataset.tab); }));
document.querySelectorAll('.kbdbtn').forEach(b => b.addEventListener('click', () => { buzz(5); showTab('keys'); setTimeout(() => $('txt').focus(), 250); }));
$('keysDone').addEventListener('click', () => { buzz(5); $('txt').blur(); showTab(lastTab); });
const TABS = ['media', 'present', 'browse', 'pad', 'screen', 'keys'];
const h0 = location.hash.slice(1);
showTab(TABS.includes(h0) ? h0 : store.get('tab', 'media'));

/* ---------- welcome (first visit) ---------- */
if (store.get('welcomed', '0') !== '1' && !location.search.includes('shot')) $('welcome').classList.add('show');
if (location.hash === '#welcome') $('welcome').classList.add('show');
document.querySelectorAll('[data-go]').forEach(b => b.addEventListener('click', () => {
  buzz(10); store.set('welcomed', '1'); $('welcome').classList.remove('show'); showTab(b.dataset.go);
}));

/* ---------- present ---------- */
(() => {
  const SHOW = { keynote: ['k p cmd alt', 'k esc'], ppt: ['k enter cmd shift', 'k esc'], slides: ['k enter cmd', 'k esc'] };
  let deck = store.get('deck', 'keynote'), showing = false, black = false;
  const paintDeck = () => document.querySelectorAll('[data-deck]').forEach(b => b.classList.toggle('sel', b.dataset.deck === deck));
  document.querySelectorAll('[data-deck]').forEach(b => b.addEventListener('click', () => { deck = b.dataset.deck; store.set('deck', deck); paintDeck(); buzz(5); }));
  paintDeck();
  const nx = $('nextSlide');
  const next = () => { buzz(14); send('k right'); nx.classList.remove('flash'); void nx.offsetWidth; nx.classList.add('flash'); };
  let sx = null;
  nx.addEventListener('touchstart', e => { sx = e.touches[0].clientX; }, { passive: true });
  nx.addEventListener('touchend', e => {
    if (sx == null) return; const dx = e.changedTouches[0].clientX - sx; sx = null;
    e.preventDefault();
    if (dx > 50) { buzz(14); send('k left'); } else next();
  }, { passive: false });
  nx.addEventListener('click', e => { if (e.detail === 0 || !('ontouchstart' in window)) next(); });
  $('showBtn').addEventListener('click', () => {
    buzz(14); showing = !showing; send(SHOW[deck][showing ? 0 : 1]);
    $('showLbl').textContent = showing ? 'End show' : 'Start show';
    $('showIcon').innerHTML = `<use href="#i-${showing ? 'square' : 'play'}"/>`;
    $('showBtn').classList.toggle('on', showing);
    if (showing && !tRun) toggleTimer();
  });
  $('blackBtn').addEventListener('click', () => { buzz(10); black = !black; send('k b'); $('blackBtn').classList.toggle('on', black); });
  // talk timer
  let tRun = false, tStart = 0, tAcc = 0, tInt = null, pressT = null;
  const fmt = ms => { const s = Math.floor(ms / 1000); return String(Math.floor(s / 60)).padStart(2, '0') + ':' + String(s % 60).padStart(2, '0'); };
  const tick = () => { $('timerV').textContent = fmt(tAcc + (tRun ? Date.now() - tStart : 0)); };
  function toggleTimer(){
    if (tRun) { tAcc += Date.now() - tStart; tRun = false; clearInterval(tInt); }
    else { tStart = Date.now(); tRun = true; tInt = setInterval(tick, 500); }
    $('timer').classList.toggle('run', tRun);
    $('timerHint').textContent = tRun ? 'Running · tap to pause · hold to reset' : 'Tap to start the talk timer · hold to reset';
    tick();
  }
  const tm = $('timer');
  tm.addEventListener('pointerdown', () => { pressT = setTimeout(() => { pressT = 'done'; tRun = false; clearInterval(tInt); tAcc = 0; tm.classList.remove('run'); tick(); buzz(30); $('timerHint').textContent = 'Reset · tap to start'; }, 700); });
  tm.addEventListener('pointerup', () => { if (pressT === 'done') { pressT = null; return; } clearTimeout(pressT); pressT = null; buzz(8); toggleTimer(); });
  tm.addEventListener('pointercancel', () => { clearTimeout(pressT); pressT = null; });
})();

/* ---------- browse: swipe to scroll ---------- */
(() => {
  const el = $('swipe'); let last = null, raf = 0, sx = 0, sy = 0, off = 0;
  const flush = () => { raf = 0; if (sx || sy) { send(`s ${Math.round(sy)} ${Math.round(sx)}`); sx = sy = 0; } };
  el.addEventListener('touchstart', e => { e.preventDefault(); const t = e.touches[0]; last = { x: t.clientX, y: t.clientY }; }, { passive: false });
  el.addEventListener('touchmove', e => {
    e.preventDefault(); if (!last) return; const t = e.touches[0];
    const dx = t.clientX - last.x, dy = t.clientY - last.y; last = { x: t.clientX, y: t.clientY };
    const k = prefs.natural ? 3 : -3; sx += dx * k; sy += dy * k;
    off += dy; el.style.backgroundPosition = `0 ${off}px, 0 0`;
    if (!raf) raf = requestAnimationFrame(flush);
  }, { passive: false });
  el.addEventListener('touchend', () => { last = null; }, { passive: true });
})();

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
    if (Math.abs(st.acc) > 8) { stopRepeat(); dial.classList.add('turning'); }
    rot += d; ticks.style.transform = `rotate(${rot}deg)`;
    const steps = Math.trunc(st.acc / STEP);
    while (st.sent < steps) { seek(1); st.sent++; buzz(6); }
    while (st.sent > steps) { seek(-1); st.sent--; buzz(6); }
    if (st.sent) showBadge(st.sent);
  });
  const end = () => {
    if (!st) return;
    stopRepeat(); dial.classList.remove('turning');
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
    if (Screen.active) send('mirror off');
    Awake.set(true);
  }
  function unlock(){
    locked = false; clearInterval(clockT); clearTimeout(dimT);
    scr.classList.remove('show', 'dim'); idle();
    if (Screen.active) Screen.start();
    Awake.set(prefs.awake);
  }
  // No auto-lock while presenting or watching the screen: long gaps there are normal.
  function idle(){ clearTimeout(idleT); if (!locked && prefs.autolock > 0 && !['present', 'screen'].includes(curTab)) idleT = setTimeout(() => { if (!['present', 'screen'].includes(curTab)) lock(); }, prefs.autolock * 1000); }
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
